import Foundation

enum DramaKind: String, CaseIterable {
    case playDead, ghost, avalanche

    func tragedy(_ a: Animal) -> String {
        switch self {
        case .playDead: "You missed today's goal... \(a.name) couldn't handle it."
        case .ghost: "Goal missed. \(a.name) left for the great library in the sky."
        case .avalanche: "Goal missed. \(a.name) got buried under unfinished work."
        }
    }

    func reveal(_ a: Animal) -> String {
        switch self {
        case .playDead:
            a == .opossum
                ? "...psst. Opossums play dead when stressed. Oppo is fine! Tomorrow is a new day."
                : "...psst. \(a.name) learned to play dead from Oppo. All fine! Tomorrow is a new day."
        case .ghost: "Wait, that's just \(a.name) under a bedsheet. Spooky, but alive!"
        case .avalanche: "\(a.name) dug out! A bit dusty, but ready for tomorrow."
        }
    }
}

enum Mood: Equatable {
    case idle, focus, rest, celebrate
    case drama(DramaKind, revealed: Bool)
}

enum EyeStyle { case open, reading, closed, happy, dead, wink }

/// Builds the 64 x 40 pixel scene for a mood and animation frame (5 frames per second).
/// Minimal: a table line, a little sun or moon, and the pal seen from the side.
enum SceneBuilder {
    static let width = 64, height = 40
    static let tableY = 31
    static let legLength = 3
    static let palX = 21
    static var palY: Int { tableY - legLength - 14 }  // top of the 14-row side sprite

    static func build(mood: Mood, animal: Animal, frame: Int, hour: Int, dark: Bool) -> PixelBuffer {
        var base = PixelBuffer(width: width, height: height, fill: .paper)
        base.fill(2, tableY, 60, 1, .ink)
        for x in stride(from: 6, to: 58, by: 3) { base[x, tableY + 2] = .mid }

        var a = PixelBuffer(width: width, height: height)  // actors
        let swish = (frame / 4) % 2 == 1
        let sniff = frame % 20 < 4 && frame % 2 == 0

        switch mood {
        case .idle:
            pal(&a, animal, eyes: frame % 25 < 2 ? .closed : .open, dy: (frame / 8) % 2, swish: swish, sniff: sniff)

        case .focus:
            // At a retro computer, typing in short bursts. Text fills the screen, then it scrolls.
            let typing = frame % 40 < 30
            let typed = (frame % 120) / 3  // characters, ~1.6 per second
            a.draw(Sprites.computer, at: 4, tableY - 13)
            let sx = 7, sy = tableY - 13 + 3
            for i in 0..<min(typed, 32) {  // four lines of eight
                let row = i / 8
                if i % 8 != 7 || row % 2 == 1 { a[sx + i % 8, sy + row] = .mid }  // ragged line ends
            }
            if (frame / 3) % 2 == 0 && typed < 32 { a[sx + typed % 8, sy + typed / 8] = .paper }  // cursor
            a.draw(Sprites.keyboard, at: palX + 8, tableY - 2)
            let tap = typing ? (frame / 2) % 2 : -1  // which front paw is up
            drawPal(&a, animal, at: palX, palY, eyes: frame % 35 == 0 ? .closed : .open, legs: legLength,
                    swish: swish, frontLegs: [tap == 0 ? 1 : 2, tap == 1 ? 1 : 2])
            if typing && frame % 4 < 2 { a[palX + 12 + 4 * max(tap, 0), tableY - 2] = .ink }  // key pressed

        case .rest:
            pal(&a, animal, eyes: .closed, dy: legLength, swish: false)  // lying flat on the desk
            a.draw(Sprites.mug, at: 8, tableY - 5)
            if frame % 6 < 3 { a[9, tableY - 7] = .mid; a[10, tableY - 8] = .mid } else { a[10, tableY - 7] = .mid; a[9, tableY - 8] = .mid }
            for i in 0..<2 {
                let t = (frame + i * 10) % 20
                a.draw(Sprites.zee, at: palX + 2 + t / 4, palY - 1 - t / 3)
            }

        case .celebrate:
            let hop = frame % 4 < 2 ? 0 : -3
            pal(&a, animal, eyes: .happy, dy: hop, swish: swish)
            a.draw(Sprites.partyHat, at: palX + 8, palY - 4 + hop)
            for i in 0..<3 {
                let t = (frame + i * 7) % 21
                a.draw(Sprites.heart, at: [6, 52, 58][i] + (t / 5) % 2, 24 - t)
            }

        case .drama(.playDead, revealed: false):
            // Belly-up with its legs in the air: the opossum classic.
            let body = standing(animal, eyes: .dead, tongue: true, legs: 6).flippedVertically()
            let twitch = frame % 15 == 0 ? 1 : 0
            a.draw(body, at: palX - (animal == .mouse ? 2 : 0), tableY - body.height + twitch)
            a.draw(Sprites.flower, at: palX + 16, tableY - body.height + 7)
            for i in 0..<2 {
                let ang = Double(frame) * 0.7 + Double(i) * .pi
                a[palX + 7 + Int((5 * cos(ang)).rounded()), tableY - 18 + Int((2 * sin(ang * 1.3)).rounded())] = .ink
            }

        case .drama(.ghost, revealed: false):
            // Oppo under a bedsheet, floating gently. The tail poking out is the giveaway.
            let bob = [0, -1, -2, -1][(frame / 3) % 4]
            let gx = palX - 1, gy = tableY - Sprites.ghost.height - 3 + bob
            if let tail = animal.tail { a.draw(tail, at: palX + 24, tableY - tail.height - 1) }
            for x in stride(from: gx + 4, to: gx + 30, by: 2) { a[x, tableY - 1] = .mid }  // its shadow
            a.draw(Sprites.ghost, at: gx, gy)
            a.draw(Sprites.halo, at: gx + 7, gy - 5)

        case .drama(.avalanche, revealed: false):
            if let tail = animal.tail { a.draw(tail, at: palX + 26, tableY - tail.height - 1) }
            for x in animal.legsX.prefix(2) { a.fill(palX + x - 1, tableY - 1, 2, 1, .mid) }  // little feet
            let pile: [(Int, Int)] = [(18, 28), (20, 24), (17, 26), (21, 22), (19, 22), (23, 16), (21, 18)]
            for (i, p) in pile.enumerated() {
                book(&a, x: p.0, y: tableY - 4 - i * 3, w: p.1, fill: i % 2 == 0 ? .mid : .paper)
            }
            if frame % 20 < 10 {
                for (dx, dy) in [(-2, 0), (-3, -1), (0, -2)] {
                    a[16 + dx - frame % 10 / 2, tableY - 1 + dy] = .mid
                    a[47 - dx + frame % 10 / 2, tableY - 1 + dy] = .mid
                }
            }

        case .drama(.playDead, revealed: true):
            pal(&a, animal, eyes: .wink, dy: (frame / 8) % 2, swish: swish)
            for (i, s) in [(10, 10), (50, 8), (56, 18)].enumerated() where (frame / 3 + i) % 2 == 0 {
                a.draw(Sprites.sparkle, at: s.0, s.1)
            }

        case .drama(.ghost, revealed: true):
            pal(&a, animal, eyes: .wink, swish: swish)
            a.fill(6, tableY - 3, 9, 3, .paper)  // the crumpled sheet
            for (x, y) in [(5, 29), (5, 30), (15, 29), (15, 30), (6, 28), (7, 27), (8, 27), (9, 27), (10, 27), (11, 28), (12, 28), (13, 28), (14, 28), (9, 29)] {
                a[x, y] = .ink
            }

        case .drama(.avalanche, revealed: true):
            pal(&a, animal, eyes: .happy, swish: swish)
            a.draw(Sprites.bookClosed, at: palX + 5, palY - 3)  // balanced on the head
            for i in 0..<3 { book(&a, x: 4 + i % 2, y: tableY - 4 - i * 3, w: 12, fill: i % 2 == 0 ? .mid : .paper) }
        }

        base.draw(dark ? a.swappingInkAndPaper() : a, at: 0, 0)
        return base.cropped(top: 4, height: 32)  // no sky any more: trim the empty edges
    }

    // MARK: - Pals

    /// The side sprite with an eye style (eyes at columns 6 and 10).
    static func face(_ animal: Animal, eyes: EyeStyle, tongue: Bool = false, sniff: Bool = false) -> PixelBuffer {
        var b = animal.side
        let K = animal.eyeTone
        b[6, 9] = .mid; b[11, 9] = .mid  // rosy cheeks
        for ex in [6, 10] where animal == .raccoon {  // shades on: only a glint, or the mood drawn on the lenses
            switch eyes {
            case .open, .reading: b[ex, 6] = K
            case .closed: break
            case .happy: b[ex - 1, 7] = K; b[ex, 6] = K; b[ex + 1, 6] = K; b[ex + 2, 7] = K
            case .dead:
                for (dx, dy) in [(0, -1), (2, -1), (1, 0), (0, 1), (2, 1)] where 6 + dy >= 6 { b[ex + dx - 1, 6 + dy] = K }
            case .wink: if ex == 6 { b[ex, 6] = K }
            }
        }
        for ex in [6, 10] where animal != .raccoon {  // each eye is 2 x 2, left column at ex
            switch eyes {
            case .open: b.fill(ex, 6, 2, 2, K)
            case .reading: b.fill(ex, 7, 2, 1, K)
            case .closed: b.fill(ex, 7, 2, 1, K)
            case .happy: b[ex - 1, 7] = K; b[ex, 6] = K; b[ex + 1, 6] = K; b[ex + 2, 7] = K
            case .dead:
                for (dx, dy) in [(-1, -1), (1, -1), (0, 0), (-1, 1), (1, 1)] { b[ex + dx, 6 + dy] = K }
            case .wink:
                if ex == 6 { b.fill(ex, 6, 2, 2, K) } else { b[ex - 1, 7] = K; b[ex, 6] = K; b[ex + 1, 6] = K; b[ex + 2, 7] = K }
            }
        }
        if tongue && animal.hasTongue {
            b = b.cropped(height: b.height + 2)
            b[3, 12] = .mid
            b[3, 13] = .mid
        }
        if sniff { b[0, 9] = .mid }  // nose twitch
        return b
    }

    /// Side sprite + legs + tail, for portraits and the belly-up pose.
    static func standing(_ animal: Animal, eyes: EyeStyle, tongue: Bool = false, legs: Int = legLength) -> PixelBuffer {
        var b = PixelBuffer(width: 42, height: 14 + legs)
        drawPal(&b, animal, at: 2, 0, eyes: eyes, legs: legs, tongue: tongue)
        return b.trimmedWidth()
    }

    private static func pal(_ a: inout PixelBuffer, _ animal: Animal, eyes: EyeStyle, dy: Int = 0,
                            swish: Bool, sniff: Bool = false) {
        drawPal(&a, animal, at: palX, palY + dy, eyes: eyes, legs: legLength - dy, swish: swish, sniff: sniff)
    }

    /// `frontLegs` overrides the length of the two front legs (e.g. resting on a keyboard).
    private static func drawPal(_ b: inout PixelBuffer, _ animal: Animal, at x: Int, _ y: Int, eyes: EyeStyle,
                                legs: Int, swish: Bool = false, sniff: Bool = false, tongue: Bool = false,
                                frontLegs: [Int]? = nil) {
        if let tail = animal.tail {
            let t = swish ? swished(tail) : tail
            b.draw(t, at: x + 26, y + 12 - t.height)
        }
        let body = face(animal, eyes: eyes, tongue: tongue, sniff: sniff)
        for (i, lx) in animal.legsX.enumerated() {  // dark legs with pink feet
            let len = i < (frontLegs?.count ?? 0) ? frontLegs![i] : legs
            guard len > 0 else { continue }
            b.fill(x + lx, y + 13, 2, len, .solid)
            b.fill(x + lx - 1, y + 13 + len - 1, 2, 1, .mid)
        }
        b.draw(body, at: x, y)
        if animal == .mouse {
            for (dx, dy) in [(-1, 9), (-2, 8), (-1, 11), (-2, 12)] { b[x + dx, y + dy] = .mid }
        }
    }

    /// The tail's top rows lean one pixel to the right.
    private static func swished(_ t: PixelBuffer) -> PixelBuffer {
        var out = PixelBuffer(width: t.width + 1, height: t.height)
        for y in 0..<t.height {
            for x in 0..<t.width { out[x + (y < t.height / 2 ? 1 : 0), y] = t[x, y] }
        }
        return out
    }

    private static func book(_ a: inout PixelBuffer, x: Int, y: Int, w: Int, fill: Tone) {
        a.fill(x, y, w, 3, .ink)
        a.fill(x + 1, y + 1, w - 2, 1, fill)
    }
}

extension PixelBuffer {
    func cropped(top: Int, height h: Int) -> PixelBuffer {
        var out = PixelBuffer(width: width, height: h)
        out.draw(self, at: 0, -top)
        return out
    }

    func flippedVertically() -> PixelBuffer {
        var out = PixelBuffer(width: width, height: height)
        for y in 0..<height {
            for x in 0..<width { out[x, height - 1 - y] = self[x, y] }
        }
        return out
    }

    /// Drops empty columns on both sides.
    func trimmedWidth() -> PixelBuffer {
        func empty(_ x: Int) -> Bool { (0..<height).allSatisfy { self[x, $0] == nil } }
        var l = 0, r = width
        while l < r - 1 && empty(l) { l += 1 }
        while r > l + 1 && empty(r - 1) { r -= 1 }
        var out = PixelBuffer(width: r - l, height: height)
        out.draw(self, at: -l, 0)
        return out
    }
}

/// The weekly bar chart (140 x 60).
enum StatsChart {
    static func build(days: [(date: Date, record: DayRecord, isToday: Bool)], goalSeconds: Double) -> PixelBuffer {
        var b = PixelBuffer(width: 140, height: 60)
        let base = 47, area = 38
        let maxV = max(goalSeconds * 1.25, days.map(\.record.focusSeconds).max() ?? 0, 3600)
        func h(_ v: Double) -> Int { Int((v / maxV * Double(area)).rounded()) }

        let goalY = base - h(goalSeconds)
        for x in stride(from: 0, to: 140, by: 4) { b.fill(x, goalY, 2, 1, .mid) }
        b.fill(0, base, 140, 1, .ink)

        let letters = ["M", "T", "W", "T", "F", "S", "S"]
        for (i, day) in days.enumerated() {
            let x = 5 + i * 20
            let bh = h(day.record.focusSeconds)
            let met = day.record.focusSeconds >= goalSeconds && goalSeconds > 0
            if bh > 0 { b.fill(x, base - bh, 10, bh, met ? .ink : .mid) }
            if met { b.draw(Sprites.star, at: x + 2, base - bh - 7) }
            b.draw(PixelFont.render(letters[i]), at: x + 3, base + 4, as: day.isToday ? .ink : .mid)
            if day.isToday { b.fill(x + 3, base + 12, 5, 1, .ink) }
        }
        return b
    }
}
