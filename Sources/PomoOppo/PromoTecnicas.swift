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

    static func techShot(_ tech: Tech, _ start: Double, _ end: Double) -> Shot {
        Shot(start: start, end: end, flash: 0.06) { local, t, c in
            switch tech.visual {
            case .reading: scene(.focus, .opossum, t, dark: tecDark, on: &c)
            case .calendar:
                scene(.focus, .opossum, t, dark: tecDark, on: &c)
                week(filled: min(7, Int(local * 2.4) + 1), y: 80, on: &c)
            case .phone:
                if local < 2.6 { quietPhone(on: &c, local: local) } else { scene(.focus, .opossum, t, dark: tecDark, on: &c) }
            case .explain: scene(.idle, local < 2.2 ? .opossum : .raccoon, t, dark: tecDark, on: &c)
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
            Shot(start: 12, end: 14.5, flash: 0.06) { _, t, c in scene(.focus, .opossum, t, dark: tecDark, on: &c) },
            Shot(start: 14.5, end: 16.5, flash: 0.06) { _, t, c in scene(.rest, .opossum, t, dark: tecDark, on: &c) },
            Shot(start: 16.5, end: 20.5, flash: 0.08) { local, t, c in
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
            case ..<14.5: return [head("3. Pomodoro con Oppo", 12, y: 200, size: 96), sub("25 minutos de foco y una zarigüeya estudia con vos", 12.3),
                                  plumClock(max(0, 25 * 60 * (1 - (t - 12) / 2.5)))]
            case ..<16.5: return [head("5 de descanso", 14.5, y: 220, size: 100), sub("Oppo duerme la siesta. Vos también", 14.8)]
            default: return plumEnd(t, from: 16.5, ask: ask, answer: answer)
            }
        }
    }

    static let tecCues: [(Double, Sfx)] = [(0, .start), (3, .click), (7.5, .click), (12, .start), (14.5, .breakOver), (16.5, .goal)]


    /// Slows a whole cut down by `f` (more time to read every line): shots, labels, sound cues and music all stretch.
    /// Pop-ins and camera flashes keep their real speed.
    static func stretch(_ f: Double) {
        shots = shots.map { s in
            let draw = s.draw, theme = s.theme
            return Shot(start: s.start * f, end: s.end * f, theme: { theme($0 / f) }, flash: s.flash,
                        shakeFrom: s.shakeFrom.map { $0 * f }) { local, t, c in draw(local / f, t / f, &c) }
        }
        cues = cues.map { ($0.0 * f, $0.1) }
        if let l = labels { labels = { t in l(t / f).map { var x = $0; x.start *= f; return x } } }
        if let p = pictures { pictures = { t in p(t / f).map { var x = $0; x.start *= f; return x } } }
        duration *= f; musicFrom *= f
    }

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
        shots = tecShots(v.0, v.1); cues = tecCues; duration = 20.5
        labels = tecLabels(v.0, v.1, hookSub: v.3, ask: v.4, answer: v.5)
        baseTheme = v.2; musicFrom = 0; hype = true
        stretch(1.35)
        return true
    }
}
#endif
