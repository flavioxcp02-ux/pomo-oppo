import SwiftUI
import AppKit

/// Every pixel is one of three palette tones. `shadow` and `shine` are the darkest and the
/// brightest of them, which swap places between light and dark mode (used for sky and stars).
/// `solid` is ink that stays ink when a character is swapped for dark mode (legs, so they never vanish).
/// `snout` is a 4th color, a little darker than mid: noses and snouts on dark palettes, where ink would vanish.
enum Tone: UInt8 { case paper, mid, ink, shadow, shine, solid, snout }

struct RGB: Hashable {
    let r: UInt8, g: UInt8, b: UInt8

    init(_ hex: UInt32) {
        r = UInt8((hex >> 16) & 0xff)
        g = UInt8((hex >> 8) & 0xff)
        b = UInt8(hex & 0xff)
    }

    /// Relative luminance (WCAG).
    var luminance: Double {
        func ch(_ v: UInt8) -> Double {
            let c = Double(v) / 255
            return c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * ch(r) + 0.7152 * ch(g) + 0.0722 * ch(b)
    }

    func contrast(with o: RGB) -> Double {
        let a = luminance, b = o.luminance
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    var color: Color { Color(.sRGB, red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255) }

    /// Partway to another color (0 = this one, 1 = the other).
    func mixed(with o: RGB, _ t: Double) -> RGB {
        func m(_ a: UInt8, _ b: UInt8) -> UInt32 { UInt32((Double(a) + (Double(b) - Double(a)) * t).rounded()) }
        return RGB(m(r, o.r) << 16 | m(g, o.g) << 8 | m(b, o.b))
    }
}

/// A 3-color palette. Every pixel and every bit of UI uses only these colors.
struct Theme: Equatable, Identifiable {
    let id: String
    let name: String
    let paper: RGB, mid: RGB, ink: RGB
    let isDark: Bool

    // Light: ink is the darkest. Dark: paper is the darkest.
    static let light = Theme(id: "oppo", name: "OPPO", paper: RGB(0xf6f4d2), mid: RGB(0xf19c79), ink: RGB(0xa44a3f), isDark: false)
    /// The default dark palette (AUTO in dark mode): soft white and grey on near-black.
    static let dark = Theme(id: "coal", name: "COAL", paper: RGB(0x1e1e1e), mid: RGB(0x8c8c8c), ink: RGB(0xf2f2f2), isDark: true)

    static let all: [Theme] = [
        light,
        dark,
        Theme(id: "mint", name: "MINT", paper: RGB(0xeef6ee), mid: RGB(0x86c5a4), ink: RGB(0x2f4f43), isDark: false),
        Theme(id: "lavender", name: "LAVENDER", paper: RGB(0xf4f0fb), mid: RGB(0xb9a3e3), ink: RGB(0x4b3f72), isDark: false),
        Theme(id: "candy", name: "CANDY", paper: RGB(0xfdf0f4), mid: RGB(0xf29cba), ink: RGB(0x7a2e5c), isDark: false),
        Theme(id: "matcha", name: "MATCHA", paper: RGB(0xf3f1e0), mid: RGB(0xa7bb6e), ink: RGB(0x3e4a2f), isDark: false),
        Theme(id: "pocket", name: "POCKET", paper: RGB(0xe0f0c8), mid: RGB(0x8bac4a), ink: RGB(0x2a4020), isDark: false),
        Theme(id: "stone", name: "STONE", paper: RGB(0xffffff), mid: RGB(0xa9a9a9), ink: RGB(0x3a3a3a), isDark: false),
        Theme(id: "ocean", name: "OCEAN", paper: RGB(0x10233a), mid: RGB(0x4fb0bd), ink: RGB(0xe6f4f1), isDark: true),
        Theme(id: "cocoa", name: "COCOA", paper: RGB(0x2b1d16), mid: RGB(0xc98b5e), ink: RGB(0xf3e3cf), isDark: true),
        Theme(id: "sunset", name: "SUNSET", paper: RGB(0x2a1b3d), mid: RGB(0xf2a65a), ink: RGB(0xffe8d6), isDark: true),
        // Was NIGHT, the first dark palette (its id stays "night" so a saved choice keeps working).
        Theme(id: "night", name: "PLUM", paper: RGB(0x1e1b2e), mid: RGB(0xd9785f), ink: RGB(0xf6f4d2), isDark: true),
    ]

    func rgb(_ tone: Tone) -> RGB {
        switch tone {
        case .paper: paper
        case .mid: mid
        case .ink: ink
        case .shadow: isDark ? paper : ink
        case .shine: isDark ? ink : paper
        case .solid: ink
        case .snout: mid.mixed(with: isDark ? paper : ink, 0.35)  // a little darker than mid
        }
    }

    func color(_ tone: Tone) -> Color { rgb(tone).color }

    /// Mid-tone text only where it's readable (4.5:1); otherwise secondary text falls back to ink.
    var midTextIsReadable: Bool { mid.contrast(with: paper) >= 4.5 }

    func textColor(_ tone: Tone) -> Color {
        tone == .mid && !midTextIsReadable ? ink.color : color(tone)
    }

    /// The primary button: a mid fill when its label reads well on it, otherwise an ink fill.
    var primaryFill: Color {
        let label = isDark ? paper : ink
        return label.contrast(with: mid) >= 4.5 ? mid.color : ink.color
    }

    /// Text that sits on `primaryFill`.
    var onMid: Color {
        let label = isDark ? paper : ink
        return label.contrast(with: mid) >= 4.5 ? label.color : paper.color
    }
}

private struct ThemeKey: EnvironmentKey { static let defaultValue = Theme.light }
private struct PixelTextColorKey: EnvironmentKey { static let defaultValue: Color? = nil }

extension EnvironmentValues {
    var theme: Theme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }

    /// Overrides the color of PixelText inside, e.g. on a filled button.
    var pixelTextColor: Color? {
        get { self[PixelTextColorKey.self] }
        set { self[PixelTextColorKey.self] = newValue }
    }
}

/// A small grid of tones (nil = transparent).
struct PixelBuffer {
    let width: Int
    let height: Int
    private(set) var pixels: [Tone?]

    /// Characters used in sprite strings.
    static let charMap: [Character: Tone] = [
        "K": .ink, "M": .mid, "L": .paper, "D": .shadow, "I": .shine, "N": .snout,
        // Older sprite letters, mapped into the 3-tone palette.
        "k": .ink, "G": .mid, "g": .ink, "W": .paper, "H": .paper, "h": .mid, "E": .ink,
        "P": .paper, "p": .mid, "R": .mid, "B": .mid, "b": .ink, "w": .paper, "l": .mid,
        "Y": .mid, "S": .mid, "#": .ink, "J": .solid,
    ]

    init(width: Int, height: Int, fill: Tone? = nil) {
        self.width = width
        self.height = height
        pixels = Array(repeating: fill, count: max(0, width * height))
    }

    init(sprite rows: [String]) {
        let w = rows.map(\.count).max() ?? 0
        self.init(width: w, height: rows.count)
        for (y, row) in rows.enumerated() {
            for (x, ch) in row.enumerated() {
                if let t = Self.charMap[ch] { pixels[y * w + x] = t }
            }
        }
    }

    subscript(x: Int, y: Int) -> Tone? {
        get {
            guard x >= 0, y >= 0, x < width, y < height else { return nil }
            return pixels[y * width + x]
        }
        set {
            guard x >= 0, y >= 0, x < width, y < height else { return }
            pixels[y * width + x] = newValue
        }
    }

    mutating func fill(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ t: Tone) {
        guard w > 0, h > 0 else { return }
        for yy in y..<(y + h) {
            for xx in x..<(x + w) { self[xx, yy] = t }
        }
    }

    /// Stamps another buffer on top (transparent pixels skipped). `as` recolors it to one tone.
    mutating func draw(_ other: PixelBuffer, at x: Int, _ y: Int, as tone: Tone? = nil) {
        for oy in 0..<other.height {
            for ox in 0..<other.width {
                if let t = other[ox, oy] { self[x + ox, y + oy] = tone ?? t }
            }
        }
    }

    /// Swaps ink and paper (dark mode characters: cream bodies with dark details).
    func swappingInkAndPaper() -> PixelBuffer {
        var out = self
        out.pixels = pixels.map { t in
            switch t {
            case .ink: .paper
            case .paper: .ink
            default: t
            }
        }
        return out
    }

    func rotatedClockwise() -> PixelBuffer {
        var out = PixelBuffer(width: height, height: width)
        for y in 0..<height {
            for x in 0..<width { out[height - 1 - y, x] = self[x, y] }
        }
        return out
    }

    func flippedHorizontally() -> PixelBuffer {
        var out = PixelBuffer(width: width, height: height)
        for y in 0..<height {
            for x in 0..<width { out[width - 1 - x, y] = self[x, y] }
        }
        return out
    }

    func cropped(height h: Int) -> PixelBuffer {
        var out = PixelBuffer(width: width, height: h)
        out.draw(self, at: 0, 0)
        return out
    }

    /// A one-color template image for the menu bar. `scale` is points per pixel.
    func templateImage(scale: CGFloat) -> NSImage {
        let buffer = self
        let img = NSImage(size: NSSize(width: CGFloat(width) * scale, height: CGFloat(height) * scale), flipped: true) { _ in
            NSColor.black.setFill()
            for y in 0..<buffer.height {
                for x in 0..<buffer.width where buffer[x, y] != nil {
                    NSRect(x: CGFloat(x) * scale, y: CGFloat(y) * scale, width: scale, height: scale).fill()
                }
            }
            return true
        }
        img.isTemplate = true
        return img
    }

    /// PNG with nearest-neighbour scaling to any size (snapshots and app icon).
    func pngData(width outW: Int, height outH: Int, theme: Theme) -> Data? {
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: outW, pixelsHigh: outH, bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
            bytesPerRow: outW * 4, bitsPerPixel: 32
        ), let data = rep.bitmapData else { return nil }
        for y in 0..<outH {
            for x in 0..<outW {
                let i = (y * outW + x) * 4
                if let t = self[x * width / outW, y * height / outH] {
                    let c = theme.rgb(t)
                    data[i] = c.r; data[i + 1] = c.g; data[i + 2] = c.b; data[i + 3] = 255
                } else {
                    data[i] = 0; data[i + 1] = 0; data[i + 2] = 0; data[i + 3] = 0
                }
            }
        }
        return rep.representation(using: .png, properties: [:])
    }

    func pngData(scale: Int, theme: Theme) -> Data? {
        pngData(width: width * scale, height: height * scale, theme: theme)
    }
}

extension GraphicsContext {
    func drawPixels(_ b: PixelBuffer, scale s: CGFloat, origin: CGPoint = .zero, color: (Tone) -> Color) {
        var paths: [Tone: Path] = [:]
        for y in 0..<b.height {
            for x in 0..<b.width {
                guard let t = b[x, y] else { continue }
                paths[t, default: Path()].addRect(
                    CGRect(x: origin.x + CGFloat(x) * s, y: origin.y + CGFloat(y) * s, width: s, height: s))
            }
        }
        for (t, p) in paths {
            fill(p, with: .color(color(t)), style: FillStyle(antialiased: false))
        }
    }
}

/// Draws a PixelBuffer in the current theme, at a fixed scale (points per pixel).
struct PixelView: View {
    let buffer: PixelBuffer
    var scale: CGFloat = 2
    /// Draw every pixel in this one tone (silhouettes).
    var tint: Tone? = nil
    @Environment(\.theme) private var theme

    var body: some View {
        Canvas { ctx, _ in
            ctx.drawPixels(buffer, scale: scale) { theme.color(tint ?? $0) }
        }
        .frame(width: CGFloat(buffer.width) * scale, height: CGFloat(buffer.height) * scale)
    }
}
