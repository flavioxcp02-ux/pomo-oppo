import Foundation

enum DramaKind: String, CaseIterable {
    case playDead

    func tragedy(_ a: Animal) -> String {
        switch self {
        case .playDead: tr("drama.tragedy", ["name": a.name])
        }
    }

    func reveal(_ a: Animal) -> String {
        switch self {
        case .playDead:
            a == .opossum ? tr("drama.revealOppo") : tr("drama.revealPal", ["name": a.name])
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
    static var palY: Int { tableY - legLength - 13 }  // top of the 14-row side sprite: feet rest on the desk

    /// True while a dark-palette picture is drawn: there noses take the snout color (in ink they'd vanish).
    private static var drawingDark = false
    static func inDark<T>(_ dark: Bool, _ draw: () -> T) -> T {
        let was = drawingDark
        drawingDark = dark
        defer { drawingDark = was }
        return draw()
    }

    static func build(mood: Mood, animal: Animal, frame: Int, hour: Int, dark: Bool) -> PixelBuffer {
        let was = drawingDark
        drawingDark = dark
        defer { drawingDark = was }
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
            let keysX = palX + animal.legsX[0] - 3  // under the front paws, wherever this pal has them
            a.draw(Sprites.keyboard, at: keysX, tableY - 2)
            let tap = typing ? (frame / 2) % 2 : -1  // which front paw is up
            drawPal(&a, animal, at: palX, palY, eyes: frame % 35 == 0 ? .closed : .open, legs: legLength,
                    swish: swish, frontLegs: [tap == 0 ? 1 : 2, tap == 1 ? 1 : 2])
            if typing && frame % 4 < 2 { a[keysX + 4 + 4 * max(tap, 0), tableY - 2] = .ink }  // key pressed

        case .rest:
            drawPal(&a, animal, at: palX, palY + legLength - 1, eyes: .closed, legs: 0)  // lying flat on the desk
            a.draw(Sprites.mug, at: 8, tableY - 5)
            if frame % 6 < 3 { a[9, tableY - 7] = .mid; a[10, tableY - 8] = .mid } else { a[10, tableY - 7] = .mid; a[9, tableY - 8] = .mid }
            for i in 0..<2 {
                let t = (frame + i * 10) % 20
                a.draw(Sprites.zee, at: palX + 2 + t / 4, palY - 1 - t / 3)
            }

        case .celebrate:
            let hop = frame % 4 < 2 ? 0 : -3
            pal(&a, animal, eyes: .happy, dy: hop, swish: swish)
            for i in 0..<3 {
                let t = (frame + i * 7) % 21
                a.draw(Sprites.heart, at: [6, 52, 58][i] + (t / 5) % 2, 24 - t)
            }

        case .drama(.playDead, revealed: false):
            // Belly-up with its legs in the air: the opossum classic.
            let body = standing(animal, eyes: .dead, legs: 6).flippedVertically()
            let twitch = frame % 15 == 0 ? 1 : 0
            a.draw(body, at: palX - (animal == .mouse ? 2 : 0), tableY - body.height - twitch)

        case .drama(.playDead, revealed: true):
            pal(&a, animal, eyes: .wink, dy: (frame / 8) % 2, swish: swish)
            for (i, s) in [(10, 10), (50, 8), (56, 18)].enumerated() where (frame / 3 + i) % 2 == 0 {
                a.draw(Sprites.sparkle, at: s.0, s.1)
            }
        }

        base.draw(dark ? a.swappingInkAndPaper() : a, at: 0, 0)
        return base.cropped(top: 4, height: 32)  // no sky any more: trim the empty edges
    }

    // MARK: - Pals

    /// The side sprite with an eye style (eyes at Animal.eyesX, usually columns 6 and 10). Template coordinates
    /// are moved down by the pal's headroom (rows above the template's top).
    static func face(_ animal: Animal, eyes: EyeStyle, tongue: Bool = false, sniff: Bool = false) -> PixelBuffer {
        let side = animal.side
        let h = animal.headroom
        var t = PixelBuffer(width: side.width, height: side.height - h)  // drawn in template coordinates...
        t.draw(side, at: 0, -h)
        var b = drawFace(t, animal, eyes: eyes, tongue: tongue, sniff: sniff)
        if h > 0 {  // ...then the headroom rows go back on top
            var out = PixelBuffer(width: b.width, height: b.height + h)
            out.draw(side, at: 0, 0)
            out.draw(b, at: 0, h)
            b = out
        }
        return b
    }

    private static func drawFace(_ base: PixelBuffer, _ animal: Animal, eyes: EyeStyle, tongue: Bool, sniff: Bool) -> PixelBuffer {
        var b = base
        let K = animal.eyeTone
        let ey = animal.eyeY
        if animal.hasCheeks { b[6, 9] = .mid; b[11, 9] = .mid }  // rosy cheeks
        if drawingDark { for (x, y) in animal.darkNose { b[x, y] = .snout } }  // the nose, in the snout color on dark palettes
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
        let winkX = animal.eyesX.count > 1 ? animal.eyesX[0] : -1  // with one eye, the wink is the happy one
        for ex in animal.eyesX where animal != .raccoon {  // each eye is 2 x 2, left column at ex
            switch eyes {
            case .open: b.fill(ex, ey, 2, 2, K)
            case .reading: b.fill(ex, ey + 1, 2, 1, K)
            case .closed: b.fill(ex, ey + 1, 2, 1, K)
            case .happy: b[ex - 1, ey + 1] = K; b[ex, ey] = K; b[ex + 1, ey] = K; b[ex + 2, ey + 1] = K
            case .dead:
                for (dx, dy) in [(-1, -1), (1, -1), (0, 0), (-1, 1), (1, 1)] { b[ex + dx, ey + dy] = K }
            case .wink:
                if ex == winkX { b.fill(ex, ey, 2, 2, K) } else { b[ex - 1, ey + 1] = K; b[ex, ey] = K; b[ex + 1, ey] = K; b[ex + 2, ey + 1] = K }
            }
        }
        if tongue && animal.hasTongue {
            b = b.cropped(height: b.height + 2)
            b[3, 12] = .mid
            b[3, 13] = .mid
        }
        if sniff && animal.sniffs { b[0, 9] = .mid }  // nose twitch
        return b
    }

    /// Side sprite + legs + tail, for portraits and the belly-up pose.
    static func standing(_ animal: Animal, eyes: EyeStyle, tongue: Bool = false, legs: Int = legLength) -> PixelBuffer {
        let h = animal.headroom, trim = min(animal.legTrim, max(legs - 1, 0))
        var b = PixelBuffer(width: 42, height: 14 + legs + h - trim)
        drawPal(&b, animal, at: 2, h - trim, eyes: eyes, legs: legs, tongue: tongue)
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
        // Short-legged pals sit lower, so their feet still reach the desk.
        let trim = min(animal.legTrim, max(legs - 1, 0))
        let y = y + trim
        if let tail = animal.tail {
            let t = swish ? swished(tail) : tail
            b.draw(t, at: x + 26, y + 12 - t.height)
        }
        let body = face(animal, eyes: eyes, tongue: tongue, sniff: sniff)
        for (i, lx) in animal.legsX.enumerated() {  // dark legs with pink feet
            let len = (i < (frontLegs?.count ?? 0) ? frontLegs![i] : legs) - trim
            guard len > 0 else { continue }
            b.fill(x + lx, y + 13, 2, len, .solid)
            b.fill(x + lx - 1, y + 13 + len - 1, 2, 1, .mid)
        }
        b.draw(body, at: x, y - animal.headroom)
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
/// The month's calendar: a square per day, filled on the days with at least one pomodoro.
/// Past days without one are outlined, later days are just their number, today is underlined.
enum CalendarChart {
    static let cell = 16, cellH = 14, gap = 2

    /// `lead`: blank squares before the 1st (0 when the month starts on a Monday).
    static func build(days: [(date: Date, record: DayRecord, isToday: Bool, isFuture: Bool)], lead: Int) -> PixelBuffer {
        let rows = (lead + days.count + 6) / 7
        let top = 11
        var b = PixelBuffer(width: 7 * cell + 6 * gap, height: top + rows * (cellH + gap))
        for (i, letter) in tr("stats.days").enumerated() {
            b.draw(PixelFont.render(String(letter)), at: i * (cell + gap) + 6, 0, as: .mid)
        }
        for (i, day) in days.enumerated() {
            let slot = lead + i
            let x = (slot % 7) * (cell + gap), y = top + (slot / 7) * (cellH + gap)
            let done = day.record.pomodoros >= 1
            var number: Tone = .mid
            if done {
                b.fill(x, y, cell, cellH, .ink); number = .paper
            } else if day.isFuture {
                number = .mid
            } else {
                b.fill(x, y, cell, 1, .mid); b.fill(x, y + cellH - 1, cell, 1, .mid)
                b.fill(x, y, 1, cellH, .mid); b.fill(x + cell - 1, y, 1, cellH, .mid)
            }
            if day.isToday {
                if !done { number = .ink }
                b.fill(x, y + cellH + 1, cell, 1, .ink)
            }
            let n = PixelFont.render("\(i + 1)")
            b.draw(n, at: x + (cell - n.width + 1) / 2, y + 4, as: number)
        }
        return b
    }
}

enum StatsChart {
    static func build(days: [(date: Date, record: DayRecord, isToday: Bool)], goalSeconds: Double) -> PixelBuffer {
        var b = PixelBuffer(width: 140, height: 60)
        let base = 47, area = 38
        let maxV = max(goalSeconds * 1.25, days.map(\.record.focusSeconds).max() ?? 0, 3600)
        func h(_ v: Double) -> Int { Int((v / maxV * Double(area)).rounded()) }

        let goalY = base - h(goalSeconds)
        for x in stride(from: 0, to: 140, by: 4) { b.fill(x, goalY, 2, 1, .mid) }
        b.fill(0, base, 140, 1, .ink)

        let letters = tr("stats.days").map(String.init)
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
