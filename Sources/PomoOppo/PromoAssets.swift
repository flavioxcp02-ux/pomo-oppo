#if DEBUG
import AppKit
import ImageIO
import UniformTypeIdentifiers

/// `--promo-assets <dir>`: images for editing promo videos (CapCut, Premiere, Canva...).
/// Characters and logos have transparent backgrounds; cards and backgrounds are vertical 1080x1920.
enum PromoAssets {
    static let moods: [(String, Mood, Int)] = [  // name, mood, frames in a loop (5 per second)
        ("idle", .idle, 40), ("focus", .focus, 40), ("rest", .rest, 40), ("party", .celebrate, 20),
        ("drama", .drama(.playDead, revealed: false), 20), ("reveal", .drama(.playDead, revealed: true), 20),
    ]

    static func run(_ root: URL) {
        let fm = FileManager.default
        func dir(_ name: String) -> URL {
            let d = root.appendingPathComponent(name)
            try? fm.createDirectory(at: d, withIntermediateDirectories: true)
            return d
        }
        let light = Theme.light, dark = Theme.dark

        // 1. Characters: every pal in every mood, transparent PNG (1024x640), light and dark art.
        let chars = dir("1-characters")
        for a in Animal.allCases {
            for (name, mood, _) in moods {
                for (suffix, theme) in [("light", light), ("dark", dark)] {
                    let b = scene(mood, a, dark: theme.isDark)
                    write(b.pngData(scale: 16, theme: theme), chars, "\(a.rawValue)-\(name)-\(suffix).png")
                }
            }
        }

        // 2. Animations: transparent looping GIFs (768x480).
        let anims = dir("2-animations")
        for a in Animal.allCases {
            for (name, mood, count) in moods {
                for (suffix, theme) in [("light", light), ("dark", dark)] {
                    let frames = (0..<count).map { scene(mood, a, $0, dark: theme.isDark) }
                    gif(frames, scale: 12, theme: theme, to: anims.appendingPathComponent("\(a.rawValue)-\(name)-\(suffix).gif"))
                }
            }
        }

        // 3. Logos: the app icon, the silhouette and the POMO OPPO wordmark.
        let logo = dir("3-logo")
        write(appIconBuffer().pngData(width: 1024, height: 1024, theme: light), logo, "app-icon-1024.png")
        for (suffix, tone) in [("dark-ink", Tone.ink), ("cream", Tone.paper)] {
            var s = PixelBuffer(width: Sprites.silhouette.width, height: Sprites.silhouette.height)
            s.draw(Sprites.silhouette, at: 0, 0, as: tone)
            write(s.pngData(scale: 48, theme: light), logo, "silhouette-\(suffix).png")
            write(PixelFont.render("POMO OPPO", tone: tone).pngData(scale: 24, theme: light), logo, "wordmark-\(suffix).png")
        }
        var stacked = PixelBuffer(width: 64, height: 54)
        stacked.draw(scene(.idle, .opossum), at: 0, 0)
        let word = PixelFont.render("POMO OPPO")
        stacked.draw(word, at: (64 - word.width) / 2, 44)
        write(stacked.pngData(scale: 16, theme: light), logo, "logo-oppo-and-name-light.png")
        var stackedDark = PixelBuffer(width: 64, height: 54)
        stackedDark.draw(scene(.idle, .opossum, dark: true), at: 0, 0)
        stackedDark.draw(PixelFont.render("POMO OPPO", tone: .ink), at: (64 - word.width) / 2, 44)
        write(stackedDark.pngData(scale: 16, theme: dark), logo, "logo-oppo-and-name-dark.png")

        // 4. Backgrounds: every palette, plain, and with the floor line (1080x1920).
        let bgs = dir("4-backgrounds")
        for t in Theme.all {
            let plain = PixelBuffer(width: 135, height: 240, fill: .paper)
            write(plain.pngData(scale: 8, theme: t), bgs, "\(t.id)-plain.png")
            var floor = plain
            floor.fill(10, 170, 115, 1, .ink)
            for x in stride(from: 14, to: 122, by: 4) { floor[x, 173] = .mid }
            write(floor.pngData(scale: 8, theme: t), bgs, "\(t.id)-floor.png")
        }

        // 5. Compositions: the four pals, the 12 palettes, every mood in a row.
        let comps = dir("5-compositions")
        var lineup = PixelBuffer(width: 4 * 64, height: 40)
        for (i, a) in Animal.allCases.enumerated() {
            lineup.draw(scene(.idle, a), at: i * 64, 0)
        }
        write(lineup.pngData(scale: 8, theme: light), comps, "pals-lineup-transparent.png")
        var moodsRow = PixelBuffer(width: 4 * 64, height: 40)
        for (i, m) in [Mood.focus, .rest, .celebrate, .drama(.playDead, revealed: false)].enumerated() {
            moodsRow.draw(scene(m, .opossum), at: i * 64, 0)
        }
        write(moodsRow.pngData(scale: 8, theme: light), comps, "oppo-moods-transparent.png")
        write(paletteGrid(), comps, "12-palettes-1080x1920.png")
        for a in Animal.allCases {  // a vertical card per pal, on its own background
            var card = PixelBuffer(width: 135, height: 240, fill: .paper)
            let big = scaled(scene(.idle, a), 2)
            card.draw(big, at: (135 - big.width) / 2, 70)
            let nameLine = scaled(PixelFont.render(a.name.uppercased()), 2)
            card.draw(nameLine, at: (135 - nameLine.width) / 2, 160)
            write(card.pngData(scale: 8, theme: light), comps, "pal-card-\(a.rawValue)-1080x1920.png")
        }

        // 6. Story cards: the key moments of the 30-second ad, with readable text (1080x1920).
        Promo.select("ad")
        let cards = dir("6-story-cards")
        for (i, shot) in Promo.shots.enumerated() {
            let t = shot.start + (shot.end - shot.start) * 0.8
            write(fullFrame(at: t), cards, String(format: "%02d.png", i + 1))
        }
        print("Wrote the promo assets to \(root.path)")
    }

    /// Oppo once per palette: a 3x4 grid that fills a vertical frame.
    static func paletteGrid() -> Data? {
        let cellW = 360, cellH = 480
        guard let ctx = CGContext(data: nil, width: 1080, height: 1920, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.interpolationQuality = .none
        for (i, t) in Theme.all.prefix(12).enumerated() {
            let x = (i % 3) * cellW, y = 1920 - (i / 3 + 1) * cellH
            let p = t.rgb(.paper)
            ctx.setFillColor(CGColor(srgbRed: CGFloat(p.r) / 255, green: CGFloat(p.g) / 255, blue: CGFloat(p.b) / 255, alpha: 1))
            ctx.fill(CGRect(x: x, y: y, width: cellW, height: cellH))
            var b = PixelBuffer(width: 64, height: 54)
            b.draw(SceneBuilder.build(mood: .idle, animal: .opossum, frame: 6, hour: 12, dark: t.isDark), at: 0, 0)
            let name = PixelFont.render(t.name)
            b.draw(name, at: (64 - name.width) / 2, 44)
            if let data = b.pngData(scale: 5, theme: t), let img = NSBitmapImageRep(data: data)?.cgImage {
                ctx.draw(img, in: CGRect(x: x + (cellW - 320) / 2, y: y + (cellH - 270) / 2, width: 320, height: 270))
            }
        }
        guard let img = ctx.makeImage() else { return nil }
        return NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])
    }

    /// One frame of the selected promo cut at full size, with its readable text.
    static func fullFrame(at t: Double) -> Data? {
        let outW = Promo.W * Promo.S, outH = Promo.H * Promo.S
        let data = UnsafeMutablePointer<UInt8>.allocate(capacity: outW * outH * 4)
        defer { data.deallocate() }
        Promo.render(at: t, into: data, stride: outW * 4)
        guard let ctx = CGContext(data: data, width: outW, height: outH, bitsPerComponent: 8, bytesPerRow: outW * 4,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
              let img = ctx.makeImage() else { return nil }
        return NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])
    }

    /// A looping GIF; transparent pixels stay transparent. 5 frames per second, like the app.
    static func gif(_ frames: [PixelBuffer], scale: Int, theme: Theme, to url: URL) {
        guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString, frames.count, nil) else { return }
        CGImageDestinationSetProperties(dest, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        let props = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 0.2, kCGImagePropertyGIFUnclampedDelayTime: 0.2]] as CFDictionary
        for f in frames {
            if let data = f.pngData(scale: scale, theme: theme), let img = NSBitmapImageRep(data: data)?.cgImage {
                CGImageDestinationAddImage(dest, img, props)
            }
        }
        CGImageDestinationFinalize(dest)
    }

    /// The scene with its background removed: paper pixels reachable from the edges become transparent
    /// (the white of Oppo's face stays, because an outline closes it).
    static func cutout(_ b: PixelBuffer) -> PixelBuffer {
        var out = b
        var stack: [(Int, Int)] = []
        for x in 0..<b.width { stack.append((x, 0)); stack.append((x, b.height - 1)) }
        for y in 0..<b.height { stack.append((0, y)); stack.append((b.width - 1, y)) }
        var seen = Set<Int>()
        while let (x, y) = stack.popLast() {
            guard x >= 0, y >= 0, x < b.width, y < b.height, !seen.contains(y * b.width + x) else { continue }
            seen.insert(y * b.width + x)
            guard b[x, y] == nil || b[x, y] == .paper else { continue }
            out[x, y] = nil
            stack += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
        }
        return out
    }

    static func scene(_ m: Mood, _ a: Animal, _ f: Int = 6, dark: Bool = false) -> PixelBuffer {
        cutout(SceneBuilder.build(mood: m, animal: a, frame: f, hour: 12, dark: dark))
    }

    static func scaled(_ b: PixelBuffer, _ k: Int) -> PixelBuffer {
        var out = PixelBuffer(width: b.width * k, height: b.height * k)
        for y in 0..<b.height { for x in 0..<b.width { if let t = b[x, y] { out.fill(x * k, y * k, k, k, t) } } }
        return out
    }

    static func write(_ data: Data?, _ dir: URL, _ name: String) {
        try? data?.write(to: dir.appendingPathComponent(name))
    }
}
#endif
