#if DEBUG
import AppKit

/// Short ads in the dark PLUM palette (`--promo <file> historia|aburridas|pov|diagnostico|playstore`).
/// Built on what works for app ads on TikTok / Reels / Shorts: the hook is on screen from the very first frame,
/// 11 to 16 seconds long, a text story or relatable moment first and the app as proof after, and an ending that
/// asks an easy question so people comment. Honest: no invented reviews, users or numbers.
extension Promo {
    static let plum = Theme.all.first { $0.id == "night" } ?? .dark

    static func plumScene(_ mood: Mood, _ t: Double, animal a: Animal = .opossum, on c: inout PixelBuffer) {
        scene(mood, a, t, dark: true, on: &c)
    }
    static func plumOpen(_ start: Double, _ end: Double, _ mood: Mood = .idle) -> Shot {
        Shot(start: start, end: end, flash: 0.08) { local, t, c in
            closeUp(mood, .opossum, t, scale: local < 0.12 ? 3 : 4, centerX: 30, dark: true, on: &c)
        }
    }
    static func plumWeek(_ start: Double, _ end: Double) -> Shot {
        Shot(start: start, end: end, flash: 0.06) { local, t, c in
            plumScene(.celebrate, t, on: &c)
            week(filled: min(7, Int(local * 3) + 1), y: 72, on: &c)
        }
    }
    static func plumDrama(_ start: Double, _ end: Double) -> Shot {
        Shot(start: start, end: end, flash: 0.1, shakeFrom: 0.5) { local, t, c in
            plumScene(local > 0.5 ? .drama(.playDead, revealed: false) : .idle, t, on: &c)
        }
    }
    static func plumReveal(_ start: Double, _ end: Double) -> Shot {
        Shot(start: start, end: end, flash: 0.06) { local, t, c in
            closeUp(.drama(.playDead, revealed: true), .opossum, t, scale: local < 0.12 ? 2 : 3, centerX: 32, dark: true, on: &c)
        }
    }
    static func plumPals(_ start: Double, _ end: Double, every: Double = 0.7) -> Shot {
        Shot(start: start, end: end, flash: 0.06) { local, t, c in
            let pals: [Animal] = [.opossum, .raccoon, .fox, .mouse]
            plumScene(.idle, t, animal: pals[min(3, Int(local / every))], on: &c)
        }
    }
    static func plumEndShot(_ start: Double, _ end: Double) -> Shot {
        Shot(start: start, end: end, flash: 0.08) { local, t, c in
            plumScene(.celebrate, t, on: &c)
            let logo = Sprites.silhouette.scaled(2)
            c.draw(logo, at: (W - logo.width) / 2, 18 - (local < 0.12 ? 4 : 0))
        }
    }
    /// The closing card: the question people answer in the comments, then the name and a blinking "link en la bio".
    static func plumEnd(_ t: Double, from: Double, ask: String, answer: String) -> [L] {
        var l = [L(text: ask, y: 450, size: 88, start: from),
                 L(text: answer, y: 0, size: 76, start: from + 0.3, follows: true),
                 L(text: "Pomo Oppo · gratis", y: 1470, size: 64, start: from + 0.6, heavy: false)]
        if Int((t - from) * 3) % 3 != 2 { l.append(L(text: "Link en la bio", y: 1560, size: 76, start: from + 0.8)) }
        return l
    }
    static func plumClock(_ seconds: Double) -> L { clockLabel(seconds, y: 1470) }

    // MARK: "Historia" (16 s): a text story (the promise, the reality), then the app as proof.

    static let historiaShots: [Shot] = [
        plumOpen(0, 2.4),
        Shot(start: 2.4, end: 4.6, flash: 0.06) { _, t, c in plumScene(.rest, t, on: &c) },
        Shot(start: 4.6, end: 7.2, flash: 0.06) { _, t, c in plumScene(.focus, t, on: &c) },
        plumWeek(7.2, 9.6),
        plumDrama(9.6, 11.4),
        plumReveal(11.4, 13),
        plumEndShot(13, 16.5),
    ]
    static func historiaLabels(_ t: Double) -> [L] {
        switch t {
        case ..<2.4: return [head("Me prometí estudiar 4 horas", 0, y: 220, size: 100)]
        case ..<4.6: return [head("Estudié 20 minutos", 2.4, y: 220, size: 100), sub("y el resto, el celular", 2.7)]
        case ..<7.2: return [head("Así que hice una app", 4.6, y: 200, size: 100), sub("una zarigüeya que estudia conmigo", 4.9),
                             plumClock(max(0, 25 * 60 * (1 - (t - 4.6) / 2.6)))]
        case ..<9.6: return [head("Ahora no quiero cortar mi racha", 7.2, y: 170, size: 90)]
        case ..<11.4: return [head("¿Y si no cumplo mi meta?", 9.6, y: 220, size: 96), sub("Oppo no lo soporta…", 10.1)]
        case ..<13: return [head("Tranqui: se hace el muerto", 11.4, y: 220, size: 96), sub("es una zarigüeya", 11.7)]
        default: return plumEnd(t, from: 13, ask: "¿La querés en Play Store?", answer: "Comentá OPPO")
        }
    }
    static let historiaCues: [(Double, Sfx)] = [(0, .start), (2.4, .pause), (4.6, .start), (7.2, .goal), (10.1, .drama), (11.4, .reveal), (13, .cycle)]

    // MARK: "Aburridas" (13 s): a contrarian hook.

    static let aburridasShots: [Shot] = [
        plumOpen(0, 2.6),
        Shot(start: 2.6, end: 5.2, flash: 0.06) { _, t, c in plumScene(.focus, t, on: &c) },
        Shot(start: 5.2, end: 7.6, flash: 0.06) { _, t, c in plumScene(.rest, t, on: &c) },
        plumWeek(7.6, 10),
        plumEndShot(10, 13.5),
    ]
    static func aburridasLabels(_ t: Double) -> [L] {
        switch t {
        case ..<2.6: return [head("Las apps para estudiar son aburridas", 0, y: 200, size: 96)]
        case ..<5.2: return [head("Esta tiene una zarigüeya", 2.6, y: 220, size: 96), sub("que estudia con vos", 2.9),
                             plumClock(max(0, 25 * 60 * (1 - (t - 2.6) / 2.6)))]
        case ..<7.6: return [head("Duerme la siesta en tus descansos", 5.2, y: 200, size: 92)]
        case ..<10: return [head("Y festeja cuando cumplís tu meta", 7.6, y: 170, size: 88)]
        default: return plumEnd(t, from: 10, ask: "¿Qué animal sumarías como compañero?", answer: "Te leo en los comentarios")
        }
    }
    static let aburridasCues: [(Double, Sfx)] = [(0, .start), (2.6, .start), (5.2, .breakOver), (7.6, .goal), (10, .cycle)]

    // MARK: "POV" (12 s): a relatable moment, late at night with nothing studied.

    static let povPlumShots: [Shot] = [
        Shot(start: 0, end: 2.6, flash: 0.08) { _, t, c in plumScene(.idle, t, on: &c) },
        plumDrama(2.6, 4.6),
        plumReveal(4.6, 6.6),
        Shot(start: 6.6, end: 9, flash: 0.06) { _, t, c in plumScene(.focus, t, on: &c) },
        plumEndShot(9, 12.5),
    ]
    static func povPlumLabels(_ t: Double) -> [L] {
        switch t {
        case ..<2.6: return [head("POV: son las 23:00 y no estudiaste nada", 0, y: 180, size: 92)]
        case ..<4.6: return [head("Tu compañero de estudio:", 2.6, y: 220, size: 96)]
        case ..<6.6: return [head("Mentira, se hacía el muerto", 4.6, y: 220, size: 96), sub("pero mañana cumplís, ¿no?", 4.9)]
        case ..<9: return [head("Pomo Oppo", 6.6, y: 220, size: 110), sub("un pomodoro que estudia con vos", 6.9),
                           plumClock(max(0, 25 * 60 * (1 - (t - 6.6) / 2.4)))]
        default: return plumEnd(t, from: 9, ask: "¿Cuántas horas estudiaste hoy?", answer: "Comentá tu número")
        }
    }
    static let povPlumCues: [(Double, Sfx)] = [(0, .click), (3.1, .drama), (4.6, .reveal), (6.6, .start), (9, .cycle)]

    // MARK: "Diagnóstico" (15 s): "if this is you", then how it works in four steps.

    static let diagnosticoShots: [Shot] = [
        plumOpen(0, 2.6),
        Shot(start: 2.6, end: 5.2, flash: 0.06) { _, t, c in plumScene(.focus, t, on: &c) },
        Shot(start: 5.2, end: 7.6, flash: 0.06) { _, t, c in plumScene(.rest, t, on: &c) },
        plumWeek(7.6, 10.2),
        plumPals(10.2, 12),
        plumEndShot(12, 15.5),
    ]
    static func diagnosticoLabels(_ t: Double) -> [L] {
        switch t {
        case ..<2.6: return [head("Si abrís el libro y terminás en el celular…", 0, y: 170, size: 90), sub("esto es para vos", 0.4)]
        case ..<5.2: return [head("Un toque: 25 minutos de foco", 2.6, y: 200, size: 92), sub("y Oppo estudia con vos", 2.9),
                             plumClock(max(0, 25 * 60 * (1 - (t - 2.6) / 2.6)))]
        case ..<7.6: return [head("5 de descanso", 5.2, y: 220, size: 100), sub("Oppo duerme una siesta", 5.5)]
        case ..<10.2: return [head("Tu racha crece cada día", 7.6, y: 200, size: 92)]
        case ..<12:
            let names = ["Oppo", "Rocco", "Fenn", "Nibbles"], i = min(3, Int((t - 10.2) / 0.7))
            return [head("Y desbloqueás amigos", 10.2, y: 220, size: 96), L(text: names[i], y: 1470, size: 90, start: 10.2 + Double(i) * 0.7)]
        default: return plumEnd(t, from: 12, ask: "¿La subo a Play Store?", answer: "Comentá SÍ")
        }
    }
    static let diagnosticoCues: [(Double, Sfx)] = [(0, .start), (2.6, .start), (5.2, .breakOver), (7.6, .goal), (10.2, .unlock),
                                                    (10.9, .click), (11.6, .click), (12, .cycle)]

    // MARK: "Play Store" (12 s): the direct ask for 12 testers (week 3).

    static let playstoreShots: [Shot] = [
        plumOpen(0, 2.6),
        Shot(start: 2.6, end: 5.6, flash: 0.06) { _, t, c in plumScene(.focus, t, on: &c) },
        plumPals(5.6, 8.4),
        plumEndShot(8.4, 12),
    ]
    static func playstoreLabels(_ t: Double) -> [L] {
        switch t {
        case ..<2.6: return [head("¿Subo Pomo Oppo a Play Store?", 0, y: 200, size: 100)]
        case ..<5.6: return [head("Necesito 12 personas", 2.6, y: 200, size: 100), sub("que la prueben 2 semanas en Android", 2.9)]
        case ..<8.4: return [head("Si llegamos a 12, la subo", 5.6, y: 220, size: 96), sub("gratis, como siempre", 5.9)]
        default: return plumEnd(t, from: 8.4, ask: "¿Te sumás?", answer: "Comentá YO")
        }
    }
    static let playstoreCues: [(Double, Sfx)] = [(0, .start), (2.6, .click), (5.6, .unlock), (6.3, .click), (7, .click), (8.4, .goal)]

    static func selectPlum(_ name: String) -> Bool {
        switch name {
        case "historia": shots = historiaShots; cues = historiaCues; duration = 16.5; labels = historiaLabels
        case "aburridas": shots = aburridasShots; cues = aburridasCues; duration = 13.5; labels = aburridasLabels
        case "pov-plum": shots = povPlumShots; cues = povPlumCues; duration = 12.5; labels = povPlumLabels
        case "diagnostico": shots = diagnosticoShots; cues = diagnosticoCues; duration = 15.5; labels = diagnosticoLabels
        case "playstore": shots = playstoreShots; cues = playstoreCues; duration = 12; labels = playstoreLabels
        default: return false
        }
        baseTheme = plum; musicFrom = 0; hype = true
        stretch(1.5)  // more time to read each line
        return true
    }
}
#endif
