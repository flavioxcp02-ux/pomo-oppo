import SwiftUI

/// A hand-made 5x7 bitmap font. Everything the app writes uses it.
enum PixelFont {
    static let glyphWidth = 5, glyphHeight = 7, advance = 6, lineGap = 3

    enum Align { case leading, center, trailing }

    static let source: [Character: String] = [
        "A": ".###.|#...#|#...#|#####|#...#|#...#|#...#",
        "B": "####.|#...#|#...#|####.|#...#|#...#|####.",
        "C": ".###.|#...#|#....|#....|#....|#...#|.###.",
        "D": "####.|#...#|#...#|#...#|#...#|#...#|####.",
        "E": "#####|#....|#....|####.|#....|#....|#####",
        "F": "#####|#....|#....|####.|#....|#....|#....",
        "G": ".###.|#...#|#....|#.###|#...#|#...#|.####",
        "H": "#...#|#...#|#...#|#####|#...#|#...#|#...#",
        "I": ".###.|..#..|..#..|..#..|..#..|..#..|.###.",
        "J": "..###|...#.|...#.|...#.|...#.|#..#.|.##..",
        "K": "#...#|#..#.|#.#..|##...|#.#..|#..#.|#...#",
        "L": "#....|#....|#....|#....|#....|#....|#####",
        "M": "#...#|##.##|#.#.#|#.#.#|#...#|#...#|#...#",
        "N": "#...#|#...#|##..#|#.#.#|#..##|#...#|#...#",
        "O": ".###.|#...#|#...#|#...#|#...#|#...#|.###.",
        "P": "####.|#...#|#...#|####.|#....|#....|#....",
        "Q": ".###.|#...#|#...#|#...#|#.#.#|#..#.|.##.#",
        "R": "####.|#...#|#...#|####.|#.#..|#..#.|#...#",
        "S": ".####|#....|#....|.###.|....#|....#|####.",
        "T": "#####|..#..|..#..|..#..|..#..|..#..|..#..",
        "U": "#...#|#...#|#...#|#...#|#...#|#...#|.###.",
        "V": "#...#|#...#|#...#|#...#|#...#|.#.#.|..#..",
        "W": "#...#|#...#|#...#|#.#.#|#.#.#|#.#.#|.#.#.",
        "X": "#...#|#...#|.#.#.|..#..|.#.#.|#...#|#...#",
        "Y": "#...#|#...#|.#.#.|..#..|..#..|..#..|..#..",
        "Z": "#####|....#|...#.|..#..|.#...|#....|#####",
        "0": ".###.|#...#|#..##|#.#.#|##..#|#...#|.###.",
        "1": "..#..|.##..|..#..|..#..|..#..|..#..|.###.",
        "2": ".###.|#...#|....#|...#.|..#..|.#...|#####",
        "3": "####.|....#|....#|.###.|....#|....#|####.",
        "4": "...#.|..##.|.#.#.|#..#.|#####|...#.|...#.",
        "5": "#####|#....|####.|....#|....#|#...#|.###.",
        "6": ".###.|#....|#....|####.|#...#|#...#|.###.",
        "7": "#####|....#|...#.|..#..|.#...|.#...|.#...",
        "8": ".###.|#...#|#...#|.###.|#...#|#...#|.###.",
        "9": ".###.|#...#|#...#|.####|....#|....#|.###.",
        ":": ".....|..#..|..#..|.....|..#..|..#..|.....",
        ".": ".....|.....|.....|.....|.....|.##..|.##..",
        ",": ".....|.....|.....|.....|.##..|..#..|.#...",
        "!": "..#..|..#..|..#..|..#..|..#..|.....|..#..",
        "?": ".###.|#...#|....#|...#.|..#..|.....|..#..",
        "¿": "..#..|.....|..#..|.#...|#....|#...#|.###.",
        "¡": "..#..|.....|..#..|..#..|..#..|..#..|..#..",
        "Á": "...#.|..#..|.###.|#...#|#...#|#####|#...#|#...#|#...#",
        "É": "...#.|..#..|#####|#....|#....|####.|#....|#....|#####",
        "Í": "...#.|..#..|.###.|..#..|..#..|..#..|..#..|..#..|.###.",
        "Ó": "...#.|..#..|.###.|#...#|#...#|#...#|#...#|#...#|.###.",
        "Ú": "...#.|..#..|#...#|#...#|#...#|#...#|#...#|#...#|.###.",
        "Ü": ".#.#.|#...#|#...#|#...#|#...#|#...#|#...#|.###.",
        "Ñ": ".##.#|#..#.|#...#|#...#|##..#|#.#.#|#..##|#...#|#...#",
        // Portuguese
        "Ã": ".##.#|#..#.|.###.|#...#|#...#|#####|#...#|#...#|#...#",
        "Õ": ".##.#|#..#.|.###.|#...#|#...#|#...#|#...#|#...#|.###.",
        "Â": "..#..|.#.#.|.###.|#...#|#...#|#####|#...#|#...#|#...#",
        "Ê": "..#..|.#.#.|#####|#....|#....|####.|#....|#....|#####",
        "Ô": "..#..|.#.#.|.###.|#...#|#...#|#...#|#...#|#...#|.###.",
        "À": ".#...|..#..|.###.|#...#|#...#|#####|#...#|#...#|#...#",
        "Ç": ".###.|#...#|#....|#....|#...#|.###.|..##.",  // the cedilla fits in the last row
        "'": "..#..|..#..|.#...|.....|.....|.....|.....",
        "\"": ".#.#.|.#.#.|.#.#.|.....|.....|.....|.....",
        "-": ".....|.....|.....|.###.|.....|.....|.....",
        "/": "....#|....#|...#.|..#..|.#...|#....|#....",
        "%": "##..#|##..#|...#.|..#..|.#...|#..##|#..##",
        "+": ".....|..#..|..#..|#####|..#..|..#..|.....",
        "=": ".....|.....|#####|.....|#####|.....|.....",
        "(": "...#.|..#..|.#...|.#...|.#...|..#..|...#.",
        ")": ".#...|..#..|...#.|...#.|...#.|..#..|.#...",
        "<": "...#.|..#..|.#...|#....|.#...|..#..|...#.",
        ">": ".#...|..#..|...#.|....#|...#.|..#..|.#...",
        "*": ".....|..#..|#.#.#|.###.|#.#.#|..#..|.....",
        "♥": ".....|.#.#.|#####|#####|.###.|..#..|.....",
        "@": ".###.|#...#|#.###|#.#.#|#.###|#....|.###.",
        "$": "..#..|.####|#.#..|.###.|..#.#|####.|..#..",  // for prices in Google Play
        "€": "..###|.#...|####.|.#...|####.|.#...|..###",
        "x": ".....|.....|#...#|.#.#.|..#..|.#.#.|#...#",  // small times sign
        " ": ".....|.....|.....|.....|.....|.....|.....",
    ]

    private static let glyphs: [Character: [[Bool]]] = source.mapValues { s in
        s.split(separator: "|").map { row in row.map { $0 == "#" } }
    }

    /// Uppercases and swaps characters the font doesn't have.
    static func normalize(_ s: String) -> String {
        var out = ""
        for ch in s {
            switch ch {
            case "…": out += "..."
            case "—", "–": out += "-"
            case "’", "‘": out += "'"
            case "\u{201C}", "\u{201D}": out += "\""
            case "\n": out.append("\n")
            case "x" where out.last?.isNumber == true: out.append("x")  // "3x"
            default:
                let up = Character(String(ch).uppercased())
                if glyphs[up] != nil { out.append(up) } else if glyphs[ch] != nil { out.append(ch) }
            }
        }
        return out
    }

    /// Greedy word wrap.
    static func wrap(_ text: String, maxChars: Int) -> [String] {
        var lines: [String] = []
        for paragraph in normalize(text).split(separator: "\n", omittingEmptySubsequences: false) {
            var line = ""
            for word in paragraph.split(separator: " ") {
                let candidate = line.isEmpty ? String(word) : line + " " + word
                if candidate.count <= maxChars || line.isEmpty {
                    line = candidate
                } else {
                    lines.append(line)
                    line = String(word)
                }
            }
            lines.append(line)
        }
        return lines
    }

    static func hasAccent(_ line: String) -> Bool { line.contains { (glyphs[$0]?.count ?? 0) > glyphHeight } }

    /// The rows on top of the first line that only hold accents. PixelText draws them above its frame,
    /// so words with and without accents line up.
    static func accentTop(_ lines: [String]) -> Int { lines.first.map(hasAccent) == true ? 3 : 0 }

    /// Glyphs taller than 7 rows are accented capitals: the extra rows on top (the accent) are drawn
    /// in the gap above the letter. Lines are spaced wider when a later line has accents, so they never touch.
    static func render(_ lines: [String], align: Align = .leading, tone: Tone = .ink) -> PixelBuffer {
        let maxLen = lines.map(\.count).max() ?? 0
        let top = accentTop(lines)
        let pitch = glyphHeight + lineGap + (lines.dropFirst().contains(where: hasAccent) ? 3 : 0)
        let w = max(1, maxLen * advance - 1)
        let h = max(1, top + (lines.count - 1) * pitch + glyphHeight)
        var b = PixelBuffer(width: w, height: h)
        for (li, line) in lines.enumerated() {
            let lineW = line.count * advance - 1
            var x = align == .leading ? 0 : (align == .center ? (w - lineW) / 2 : w - lineW)
            let y = top + li * pitch
            for ch in line {
                if let g = glyphs[ch] {
                    let accent = g.count - glyphHeight  // rows above the letter (0, 1 or 2)
                    for (gy, row) in g.enumerated() {
                        let py = y + gy - accent - (gy < accent ? 1 : 0)
                        for (gx, on) in row.enumerated() where on { b[x + gx, py] = tone }
                    }
                }
                x += advance
            }
        }
        return b
    }

    static func render(_ text: String, align: Align = .leading, tone: Tone = .ink) -> PixelBuffer {
        render(wrap(text, maxChars: 10_000), align: align, tone: tone)
    }
}

/// Text drawn with the pixel font. Give `width` to wrap lines to that many points.
struct PixelText: View {
    let text: String
    var scale: CGFloat = 2
    var width: CGFloat? = nil
    var align: PixelFont.Align = .center
    var tone: Tone = .ink

    @Environment(\.theme) private var theme
    @Environment(\.pixelTextColor) private var override

    init(_ text: String, scale: CGFloat = 2, width: CGFloat? = nil, align: PixelFont.Align = .center, tone: Tone = .ink) {
        self.text = text
        self.scale = scale
        self.width = width
        self.align = align
        self.tone = tone
    }

    var body: some View {
        let maxChars = width.map { max(1, Int(($0 / scale + 1) / CGFloat(PixelFont.advance))) } ?? 10_000
        let lines = PixelFont.wrap(text, maxChars: maxChars)
        let buffer = PixelFont.render(lines, align: align)
        let top = CGFloat(PixelFont.accentTop(lines)) * scale
        let color = override ?? theme.textColor(tone)
        let frameAlign: Alignment = align == .center ? .center : (align == .leading ? .leading : .trailing)
        Canvas { ctx, _ in
            ctx.drawPixels(buffer, scale: scale) { _ in color }
        }
        .frame(width: CGFloat(buffer.width) * scale, height: CGFloat(buffer.height) * scale)
        .padding(.top, -top)
        .frame(width: width, alignment: frameAlign)
        .accessibilityElement()
        .accessibilityLabel(text)
    }
}
