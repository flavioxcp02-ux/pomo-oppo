#if DEBUG
import AppKit

/// "Mejores técnicas de estudio para concentrarse" (`--promo <file> tecnicas-1|tecnicas-2|tecnicas-3|tecnicas-4`), about 20 s.
/// A list video: two real, well-studied study techniques, and the third is the pomodoro with Oppo. Each version pairs
/// different techniques and uses a different palette, so the weekly review can see which one works best.
/// Honest: the techniques and what they say are real; no invented numbers, reviews or users.
extension Promo {
    enum TechVisual { case reading, calendar, phone, explain }
    struct Tech { let name: String; let how: String; let visual: TechVisual }

    static let recall = Tech(name: "Recuerdo activo", how: "Cerrá el libro y escribí todo lo que te acordás", visual: .reading)
    static let spaced = Tech(name: "Repetición espaciada", how: "Repasá al otro día, a los 3 días y a la semana", visual: .calendar)
    static let doNotDisturb = Tech(name: "Modo No molestar", how: "Silenciá las notificaciones: cada aviso te saca del foco", visual: .phone)
    static let feynman = Tech(name: "Técnica Feynman", how: "Explicalo simple, como a alguien de 10 años", visual: .explain)

    static var tecDark: Bool { baseTheme.isDark }

    /// A little pixel phone: notifications pile up, then they go quiet (a moon, "do not disturb").
    static func quietPhone(on c: inout PixelBuffer, local: Double) {
        let w = 30, h = 52, x = (W - w) / 2, y = 108 - (local < 0.12 ? 4 : 0)
        c.fill(x, y, w, h, .ink)
        c.fill(x + 2, y + 5, w - 4, h - 11, .paper)
        c.fill(x + 11, y + 2, 8, 1, .paper)            // speaker
        c.fill(x + 13, y + h - 4, 4, 2, .paper)        // button
        if local < 1.2 {                                // notifications popping in, one after another
            for (i, len) in [18, 14, 16, 12].enumerated() where local > Double(i) * 0.25 {
                c.fill(x + 6, y + 9 + i * 6, len, 3, .mid)
            }
        } else {                                        // silenced: a crescent moon in the middle
            let cx = x + w / 2, cy = y + 22
            for dy in -9...9 { for dx in -9...9 where dx * dx + dy * dy <= 81 {
                let ox = dx - 5, oy = dy + 3
                if ox * ox + oy * oy > 56 { c.fill(cx + dx, cy + dy, 1, 1, .mid) }
            } }
        }
    }

    /// Active recall: a closed book, and a page that fills with notes from memory.
    static func recallPicture(on c: inout PixelBuffer, local: Double) {
        let pop = local < 0.12 ? 4 : 0
        // The closed book.
        let bx = 14, by = 118 - pop, bw = 40, bh = 48
        c.fill(bx, by, bw, bh, .ink)
        c.fill(bx + 2, by + 2, bw - 4, bh - 4, .mid)
        c.fill(bx + 6, by + 2, 2, bh - 4, .ink)          // spine line
        c.fill(bx + 14, by + 12, 18, 3, .paper)          // title
        c.fill(bx + 14, by + 18, 12, 2, .paper)
        c.fill(bx + 4, by + bh, bw - 2, 2, .mid)         // pages under the cover
        // The page being written, line by line.
        let px = 66, py = 104 - pop, pw = 54, ph = 66
        c.fill(px, py, pw, ph, .ink)
        c.fill(px + 2, py + 2, pw - 4, ph - 4, .paper)
        let lines = [40, 32, 44, 26, 38, 30, 20]
        let shown = min(lines.count, Int(local * 2.2) + 1)
        for i in 0..<shown {
            let full = i < shown - 1, w = full ? lines[i] : Int(Double(lines[i]) * min(1, (local * 2.2).truncatingRemainder(dividingBy: 1) + 0.2))
            c.fill(px + 6, py + 8 + i * 8, w, 3, .mid)
        }
        // The pencil, at the end of the line being written.
        let i = shown - 1, tipX = px + 6 + min(lines[i], Int(Double(lines[i]) * min(1, (local * 2.2).truncatingRemainder(dividingBy: 1) + 0.2)))
        let tipY = py + 8 + i * 8
        for k in 0..<12 { c.fill(tipX + k, tipY - k - 2, 3, 3, .ink) }
        c.fill(tipX, tipY - 1, 2, 2, .ink)
    }

    /// Feynman: a speech bubble, explaining it simply to a pal.
    static func speechBubble(on c: inout PixelBuffer, local: Double) {
        let w = 46, h = 22, x = 44, y = 76
        c.fill(x, y, w, h, .ink)
        c.fill(x + 2, y + 2, w - 4, h - 4, .paper)
        for k in 0..<6 { c.fill(x + 4 + k, y + h + k - 1, 6 - k, 2, .ink) }   // the tail, down to the speaker
        let dots = Int(local * 3) % 4                                           // "..." while explaining
        for d in 0..<dots { c.fill(x + 12 + d * 8, y + 9, 4, 4, .mid) }
    }

    static func techShot(_ tech: Tech, _ start: Double, _ end: Double) -> Shot {
        Shot(start: start, end: end, flash: 0.06) { local, t, c in
            switch tech.visual {
            case .reading: recallPicture(on: &c, local: local)
            case .calendar:
                scene(.focus, .opossum, t, dark: tecDark, on: &c)
                week(filled: min(7, Int(local * 2.4) + 1), y: 80, on: &c)
            case .phone:
                if local < 2.6 { quietPhone(on: &c, local: local) } else { scene(.focus, .opossum, t, dark: tecDark, on: &c) }
            case .explain:
                scene(.idle, local < 2.2 ? .opossum : .raccoon, t, dark: tecDark, on: &c)
                speechBubble(on: &c, local: local)
            }
        }
    }

    static func tecShots(_ a: Tech, _ b: Tech) -> [Shot] {
        [
            Shot(start: 0, end: 3, flash: 0.08) { local, t, c in
                closeUp(.idle, .opossum, t, scale: local < 0.12 ? 3 : 4, centerX: 30, dark: tecDark, on: &c)
            },
            techShot(a, 3, 7.5),
            techShot(b, 7.5, 12),
            Shot(start: 12, end: 17, flash: 0.06) { _, t, c in scene(.focus, .opossum, t, dark: tecDark, on: &c) },
            Shot(start: 17, end: 20, flash: 0.06) { _, t, c in scene(.rest, .opossum, t, dark: tecDark, on: &c) },
            Shot(start: 20, end: 24, flash: 0.08) { local, t, c in
                scene(.celebrate, .opossum, t, dark: tecDark, on: &c)
                let logo = Sprites.silhouette.scaled(2)
                c.draw(logo, at: (W - logo.width) / 2, 18 - (local < 0.12 ? 4 : 0))
            },
        ]
    }

    static func numbered(_ n: Int, _ tech: Tech) -> String {
        "\(n). \(tech.name)"
    }

    static func tecLabels(_ a: Tech, _ b: Tech, hookSub: String, ask: String, answer: String) -> (Double) -> [L] {
        { t in
            switch t {
            case ..<3: return [head("Mejores técnicas de estudio para concentrarse", 0, y: 170, size: 96), sub(hookSub, 0.5)]
            case ..<7.5: return [head(numbered(1, a), 3, y: 200, size: 96), sub(a.how, 3.4)]
            case ..<12: return [head(numbered(2, b), 7.5, y: 200, size: 96), sub(b.how, 7.9)]
            case ..<17: return [head("3. Pomodoro con Oppo", 12, y: 200, size: 96), sub("25 minutos de foco y una zarigüeya estudia con vos", 12.3),
                                  plumClock(max(0, 25 * 60 * (1 - (t - 12) / 5)))]
            case ..<20: return [head("5 de descanso", 17, y: 220, size: 100), sub("Oppo duerme la siesta. Vos también", 17.3)]
            default: return plumEnd(t, from: 20, ask: ask, answer: answer)
            }
        }
    }

    static let tecCues: [(Double, Sfx)] = [(0, .start), (3, .click), (7.5, .click), (12, .start), (17, .breakOver), (20, .goal)]


    static func selectTecnicas(_ name: String) -> Bool {
        let theme: (String) -> Theme = { id in Theme.all.first { $0.id == id } ?? .light }
        let v: (Tech, Tech, Theme, String, String, String)
        switch name {
        case "tecnicas-1": v = (recall, spaced, plum, "la #3 es mi favorita", "¿Cuál vas a probar primero?", "Comentá 1, 2 o 3")
        case "tecnicas-2": v = (doNotDisturb, recall, theme("matcha"), "guardalo para tu próximo examen", "¿Cuál usás vos?", "Comentá 1, 2 o 3")
        case "tecnicas-3": v = (feynman, doNotDisturb, theme("ocean"), "la #3 es mi favorita", "¿Qué técnica me faltó?", "Te leo en los comentarios")
        case "tecnicas-4": v = (spaced, feynman, .light, "guardalo para tu próximo examen", "¿Cuál vas a probar primero?", "Comentá 1, 2 o 3")
        default: return false
        }
        shots = tecShots(v.0, v.1); cues = tecCues; duration = 24
        labels = tecLabels(v.0, v.1, hookSub: v.3, ask: v.4, answer: v.5)
        baseTheme = v.2; musicFrom = 0; hype = true
        return true
    }
}
#endif
