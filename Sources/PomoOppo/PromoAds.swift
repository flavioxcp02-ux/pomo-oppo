#if DEBUG
import AppKit

/// Persuasive ads: why a student needs Pomo Oppo and what it does (`--promo <file> porque|estudiante|funciones|corto`).
/// Honest persuasion only: a real problem, the benefit first, small steps, visible progress, zero risk and a clear call
/// to action. No invented reviews, user counts or statistics. Real screenshots come from promo/4-kit-de-marca/7-screenshots.
extension Promo {
    static let shotsDir = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("promo/4-kit-de-marca/7-screenshots")

    static func shotImage(_ path: String, crop: CGRect? = nil) -> NSImage {
        guard let img = NSImage(contentsOf: shotsDir.appendingPathComponent(path)) else {
            print("  warning: missing screenshot \(path)")
            return NSImage(size: NSSize(width: 10, height: 10))
        }
        guard let crop, let cg = img.cgImage(forProposedRect: nil, context: nil, hints: nil), let part = cg.cropping(to: crop) else { return img }
        return NSImage(cgImage: part, size: NSSize(width: crop.width, height: crop.height))
    }

    static let macTimer = shotImage("mac/es-whole.png")
    static let macMonth = shotImage("mac/es-stats-month.png")
    static let macPals = shotImage("mac/es-pals.png")
    static let notification = shotImage("android/07a-progress.png", crop: CGRect(x: 42, y: 700, width: 996, height: 330))
    static let widget = shotImage("android/12-widget-running.png")

    /// A screenshot centered horizontally, `width` wide, its top at `y`.
    static func pic(_ img: NSImage, _ at: Double, y: CGFloat, width: CGFloat, crisp: Bool = true) -> Picture {
        let h = width * img.size.height / max(1, img.size.width)
        return Picture(image: img, rect: CGRect(x: (1080 - width) / 2, y: y, width: width, height: h), start: at, crisp: crisp)
    }

    /// The closing card, the same in every ad: free, no account, no ads, then where to get it.
    static func adEnd(_ t: Double, from: Double) -> [L] {
        var l = [L(text: "Pomo Oppo", y: 410, size: 120, start: from),
                 L(text: "Gratis · sin cuentas · sin anuncios", y: 580, size: 54, start: from + 0.25, heavy: false),
                 L(text: "Mac · Windows · Android", y: 655, size: 54, start: from + 0.45, heavy: false)]
        if Int((t - from) * 3) % 3 != 2 { l.append(L(text: "Descargala: link en la bio", y: 1350, size: 72, start: from + 0.7)) }
        return l
    }

    static func blank(_ start: Double, _ end: Double) -> Shot { Shot(start: start, end: end, flash: 0.06) { _, _, _ in } }

    static func clockLabel(_ seconds: Double, y: CGFloat = 1330) -> L {
        let s = Int(seconds.rounded(.up))
        return L(text: String(format: "%02d:%02d", s / 60, s % 60), y: y, size: 120, start: 0)
    }

    // MARK: "Por qué" (30 s): problem, agitation, solution, proof of how it works, zero risk, call to action.

    static let porqueShots: [Shot] = [
        Shot(start: 0, end: 3.2, flash: 0.1) { local, t, c in
            closeUp(.idle, .opossum, t, scale: local < 0.12 ? 3 : 4, centerX: 30, on: &c)
        },
        Shot(start: 3.2, end: 6.4, flash: 0.06) { _, t, c in scene(.rest, .opossum, t, on: &c) },
        Shot(start: 6.4, end: 10) { _, t, c in scene(.focus, .opossum, t, on: &c) },
        blank(10, 13.5),
        blank(13.5, 16.5),
        blank(16.5, 20),
        Shot(start: 20, end: 23, flash: 0.06) { local, t, c in
            scene(.celebrate, .opossum, t, on: &c)
            week(filled: min(7, Int(local * 3) + 1), y: 72, on: &c)
        },
        blank(23, 26),
        endShot(26, 30),
    ]
    static func porqueLabels(_ t: Double) -> [L] {
        switch t {
        case ..<3.2: return [head("¿Abriste el libro hace una hora y todavía no empezaste?", 0.1, y: 200, size: 86)]
        case ..<6.4: return [head("No es falta de ganas", 3.2), sub("empezar es lo que más cuesta", 3.6, y: 420)]
        case ..<10: return [head("El truco: 25 minutos de foco", 6.4, y: 200, size: 90), sub("y después, 5 de descanso", 6.8, y: 420),
                            clockLabel(25 * 60 * (1 - (t - 6.4) / 3.6))]
        case ..<13.5: return [head("Tocás EMPEZAR y Oppo estudia con vos", 10, y: 170, size: 84)]
        case ..<16.5: return [head("Te avisa cuando termina", 13.5, y: 220, size: 92), sub("aunque estés en otra app", 13.8, y: 400)]
        case ..<20: return [head("Ves tu progreso cada día", 16.5, y: 170, size: 88), sub("con 1 pomodoro, el cuadrito del día se llena", 16.8, y: 290)]
        case ..<23: return [head("Y no vas a querer cortar tu racha", 20, y: 200, size: 90)]
        case ..<26: return [head("Desbloqueás amigos mientras estudiás", 23, y: 170, size: 84)]
        default: return adEnd(t, from: 26)
        }
    }
    static func porquePictures(_ t: Double) -> [Picture] {
        switch t {
        case 10..<13.5: return [pic(macTimer, 10.2, y: 420, width: 780)]
        case 13.5..<16.5: return [pic(notification, 13.7, y: 640, width: 940, crisp: false)]
        case 16.5..<20: return [pic(macMonth, 16.7, y: 560, width: 720)]
        case 23..<26: return [pic(macPals, 23.2, y: 420, width: 780)]
        default: return []
        }
    }
    static let porqueCues: [(Double, Sfx)] = [(0, .start), (3.2, .click), (6.4, .start), (10, .click), (13.6, .complete),
                                               (16.5, .click), (20, .goal), (23, .unlock), (26, .cycle)]

    // MARK: "Estudiante" (21 s): three reasons, each one a benefit.

    static let estudianteShots: [Shot] = [
        Shot(start: 0, end: 3, flash: 0.1) { local, t, c in
            closeUp(.idle, .opossum, t, scale: local < 0.12 ? 3 : 4, centerX: 30, on: &c)
        },
        Shot(start: 3, end: 8, flash: 0.08) { _, t, c in scene(.focus, .opossum, t, on: &c) },
        blank(8, 13),
        Shot(start: 13, end: 18, flash: 0.08) { _, t, c in scene(.celebrate, .opossum, t, on: &c) },
        endShot(18, 21.5),
    ]
    static func estudianteLabels(_ t: Double) -> [L] {
        func number(_ n: String, _ at: Double) -> L { L(text: n, y: 120, size: 150, start: at) }
        switch t {
        case ..<3: return [head("3 razones por las que necesitás Pomo Oppo si estudiás", 0.1, y: 200, size: 86)]
        case ..<8: return [number("1", 3), head("Empezar se vuelve fácil", 3.2, y: 320, size: 88),
                           sub("un toque y Oppo se pone a estudiar con vos", 3.5, y: 440)]
        case ..<13: return [number("2", 8), head("Ves tu progreso", 8.2, y: 320, size: 88), sub("semana, mes y racha", 8.5, y: 440)]
        case ..<18: return [number("3", 13), head("Te motiva sin presionarte", 13.2, y: 320, size: 88),
                            sub("amigos para desbloquear y una fiesta cuando llegás a tu meta", 13.5, y: 440)]
        default: return adEnd(t, from: 18)
        }
    }
    static func estudiantePictures(_ t: Double) -> [Picture] {
        (8..<13).contains(t) ? [pic(macMonth, 8.3, y: 560, width: 720)] : []
    }
    static let estudianteCues: [(Double, Sfx)] = [(0, .start), (3, .click), (8, .click), (13, .goal), (18, .cycle)]

    // MARK: "Funciones" (25 s): a quick tour, one feature every 2.2 seconds.

    static let funcionesStarts: [Double] = [2.5, 4.7, 6.9, 9.1, 11.3, 13.5, 15.7, 17.9, 20.1]
    static let funcionesShots: [Shot] = [
        Shot(start: 0, end: 2.5, flash: 0.1) { local, t, c in
            closeUp(.idle, .opossum, t, scale: local < 0.12 ? 3 : 4, centerX: 30, on: &c)
        },
        Shot(start: 2.5, end: 4.7, flash: 0.06) { _, t, c in scene(.focus, .opossum, t, on: &c) },
        blank(4.7, 6.9),
        Shot(start: 6.9, end: 9.1, flash: 0.06) { _, t, c in scene(.rest, .opossum, t, on: &c) },
        Shot(start: 9.1, end: 11.3, flash: 0.06) { local, t, c in
            scene(.idle, .opossum, t, on: &c)
            week(filled: min(7, Int(local * 3) + 1), y: 72, on: &c)
        },
        blank(11.3, 13.5),
        blank(13.5, 15.7),
        Shot(start: 15.7, end: 17.9, theme: { local in palettes[Int(local / 0.18) % palettes.count] }, flash: 0.06) { local, t, c in
            scene(.focus, .opossum, t, dark: palettes[Int(local / 0.18) % palettes.count].isDark, on: &c)
        },
        blank(17.9, 20.1),
        Shot(start: 20.1, end: 22.3, flash: 0.06) { _, t, c in scene(.celebrate, .opossum, t, on: &c) },
        endShot(22.3, 25.5),
    ]
    static func funcionesLabels(_ t: Double) -> [L] {
        func feature(_ s: String, _ at: Double) -> L { L(text: s, y: 230, size: 88, start: at) }
        switch t {
        case ..<2.5: return [head("Todo lo que hace Pomo Oppo", 0.1, y: 220, size: 96), sub("en 20 segundos", 0.4, y: 440)]
        case ..<4.7: return [feature("⏱ Temporizador pomodoro", 2.5), clockLabel(25 * 60 * (1 - (t - 2.5) / 2.2))]
        case ..<6.9: return [feature("🔔 Te avisa al terminar", 4.7)]
        case ..<9.1: return [feature("😴 Descansos cortos y largos", 6.9)]
        case ..<11.3: return [feature("🎯 Meta diaria y racha", 9.1)]
        case ..<13.5: return [L(text: "📅 Calendario del mes", y: 170, size: 88, start: 11.3)]
        case ..<15.7: return [L(text: "🦝 4 amigos para desbloquear", y: 170, size: 84, start: 13.5)]
        case ..<17.9: return [feature("🎨 12 paletas de colores", 15.7)]
        case ..<20.1: return [feature("📱 Widget para Android", 17.9)]
        case ..<22.3: return [feature("🌎 Español, inglés y portugués", 20.1)]
        default: return adEnd(t, from: 22.3)
        }
    }
    static func funcionesPictures(_ t: Double) -> [Picture] {
        switch t {
        case 4.7..<6.9: return [pic(notification, 4.8, y: 640, width: 940, crisp: false)]
        case 11.3..<13.5: return [pic(macMonth, 11.4, y: 420, width: 780)]
        case 13.5..<15.7: return [pic(macPals, 13.6, y: 420, width: 780)]
        case 17.9..<20.1: return [pic(widget, 18.0, y: 620, width: 900)]
        default: return []
        }
    }
    static let funcionesCues: [(Double, Sfx)] = [(0, .start)] + funcionesStarts.map { ($0, Sfx.click) } + [(4.8, .complete), (22.3, .cycle)]

    // MARK: "Corto" (15 s): hook, three benefits, call to action.

    static let cortoShots: [Shot] = [
        Shot(start: 0, end: 3, flash: 0.1) { local, t, c in
            closeUp(.idle, .opossum, t, scale: local < 0.12 ? 3 : 4, centerX: 30, on: &c)
        },
        Shot(start: 3, end: 6, flash: 0.06) { _, t, c in scene(.focus, .opossum, t, on: &c) },
        blank(6, 9),
        Shot(start: 9, end: 12, flash: 0.06) { local, t, c in
            let pals: [Animal] = [.raccoon, .fox, .mouse]
            scene(.idle, pals[min(2, Int(local))], t, on: &c)
        },
        endShot(12, 15.5),
    ]
    static func cortoLabels(_ t: Double) -> [L] {
        switch t {
        case ..<3: return [head("¿Te cuesta ponerte a estudiar?", 0.1, y: 220, size: 96)]
        case ..<6: return [head("Oppo estudia con vos", 3, y: 220, size: 96), sub("25 minutos de foco y un descanso", 3.3, y: 420),
                           clockLabel(25 * 60 * (1 - (t - 3) / 3))]
        case ..<9: return [head("Ves tu progreso cada día", 6, y: 170, size: 88)]
        case ..<12:
            let names = ["Rocco", "Fenn", "Nibbles"]
            return [head("Y desbloqueás amigos", 9, y: 220, size: 96), L(text: names[min(2, Int(t - 9))], y: 1350, size: 90, start: 9 + Double(min(2, Int(t - 9))))]
        default: return adEnd(t, from: 12)
        }
    }
    static func cortoPictures(_ t: Double) -> [Picture] {
        (6..<9).contains(t) ? [pic(macMonth, 6.1, y: 420, width: 760)] : []
    }
    static let cortoCues: [(Double, Sfx)] = [(0, .start), (3, .start), (6, .click), (9, .unlock), (10, .click), (11, .click), (12, .cycle)]

    // MARK: "Anuncio 30 s" (updated): the original 30-second ad with the current app.

    static let anuncioShots: [Shot] = [
        Shot(start: 0, end: 3, flash: 0.1) { local, t, c in
            closeUp(.idle, .opossum, t, scale: local < 0.12 ? 3 : 4, centerX: 30, on: &c)
        },
        Shot(start: 3, end: 6, flash: 0.06) { _, t, c in scene(.idle, .opossum, t, on: &c) },
        Shot(start: 6, end: 9.5, flash: 0.06) { _, t, c in scene(.focus, .opossum, t, on: &c) },
        blank(9.5, 12.5),
        Shot(start: 12.5, end: 15, flash: 0.06) { _, t, c in scene(.rest, .opossum, t, on: &c) },
        blank(15, 18),
        Shot(start: 18, end: 20, flash: 0.06) { _, t, c in scene(.celebrate, .opossum, t, on: &c) },
        Shot(start: 20, end: 22, flash: 0.1, shakeFrom: 0.5) { local, t, c in
            scene(local > 0.5 ? .drama(.playDead, revealed: false) : .idle, .opossum, t, on: &c)
        },
        Shot(start: 22, end: 24, flash: 0.06) { local, t, c in
            closeUp(.drama(.playDead, revealed: true), .opossum, t, scale: local < 0.12 ? 2 : 3, centerX: 32, on: &c)
        },
        Shot(start: 24, end: 26.4, flash: 0.06) { local, t, c in
            let pals: [Animal] = [.raccoon, .fox, .mouse]
            scene(.idle, pals[min(2, Int(local / 0.8))], t, on: &c)
        },
        Shot(start: 26.4, end: 28, theme: { local in palettes[Int(local / 0.15) % palettes.count] }, flash: 0.06) { local, t, c in
            scene(.focus, .opossum, t, dark: palettes[Int(local / 0.15) % palettes.count].isDark, on: &c)
        },
        endShot(28, 31),
    ]
    static func anuncioLabels(_ t: Double) -> [L] {
        switch t {
        case ..<3: return [head("¿Te cuesta concentrarte?", 0.15, y: 280, size: 116)]
        case ..<6: return [head("Conocé a Oppo", 3, y: 250), sub("tu compañero de estudio pixel art", 3.4),
                           L(text: "Mac · Windows · Android", y: 1350, size: 70, start: 3.8)]
        case ..<9.5: return [head("Iniciá un pomodoro", 6, y: 250), sub("y Oppo trabaja con vos", 6.4),
                             clockLabel(max(0, 25 * 60 * (1 - (t - 6) / 3.5)))]
        case ..<12.5: return [head("Te avisa cuando termina", 9.5, y: 220, size: 96), sub("aunque estés en otra app", 9.8)]
        case ..<15: return [head("Descansá", 12.5, y: 250), sub("Oppo también se toma su siestita", 12.9)]
        case ..<18: return [head("Mirá tu progreso", 15, y: 170, size: 96), sub("con 1 pomodoro, el cuadrito del día se llena", 15.3)]
        case ..<20: return [head("Cumplí tu meta del día", 18, y: 250), sub("y Oppo lo festeja con vos", 18.4)]
        case ..<22: return [head("¿Y si no la cumplís?", 20, y: 250), sub("Oppo no lo soporta…", 20.5)]
        case ..<24: return [head("¡Tranqui! Se hace el muerto", 22, y: 250), sub("es una zarigüeya, ¿qué esperabas?", 22.4)]
        case ..<26.4:
            let names = ["Rocco", "Fenn", "Nibbles"], i = min(2, Int((t - 24) / 0.8))
            return [head("Desbloqueá amigos", 24, y: 250), sub("manteniendo tu racha", 24.4),
                    L(text: names[i], y: 1350, size: 90, start: 24 + Double(i) * 0.8)]
        case ..<28: return [head("12 paletas de colores", 26.4, y: 250, size: 100), sub("en español, inglés y portugués", 26.7)]
        default: return adEnd(t, from: 28)
        }
    }
    static func anuncioPictures(_ t: Double) -> [Picture] {
        switch t {
        case 9.5..<12.5: return [pic(notification, 9.7, y: 700, width: 940, crisp: false)]
        case 15..<18: return [pic(macMonth, 15.2, y: 600, width: 700)]
        default: return []
        }
    }
    static let anuncioCues: [(Double, Sfx)] = [(0, .start), (3, .click), (6, .start), (9.7, .complete), (12.5, .breakOver),
                                                (15, .click), (18, .goal), (20.5, .drama), (22, .reveal), (24, .unlock), (26.4, .click), (28, .cycle)]

    // MARK: "Voz" (30.5 s): the user's own voice-over (promo/2-voz/PomoOppo-voz-mejorada.wav), one scene per phrase.
    // The voice explains everything: no music, no sound effects and almost no text, just the app on screen.
    // It uses the untouched recording; its speech starts 0.87 s in, so it starts 0.57 s early to land at 0.3 s.

    static let vozShots: [Shot] = [
        Shot(start: 0, end: 3.4, flash: 0.1) { local, t, c in
            closeUp(.idle, .opossum, t, scale: local < 0.12 ? 3 : 4, centerX: 30, on: &c)
        },
        Shot(start: 3.4, end: 7.8, flash: 0.06) { _, t, c in scene(.focus, .opossum, t, on: &c) },
        blank(7.8, 11.5),
        blank(11.5, 15.4),
        Shot(start: 15.4, end: 17.0, flash: 0.06) { _, t, c in scene(.rest, .opossum, t, on: &c) },
        blank(17.0, 19.7),
        Shot(start: 19.7, end: 22.4, flash: 0.06) { local, t, c in
            scene(.celebrate, .opossum, t, on: &c)
            week(filled: min(7, Int(local * 3) + 1), y: 72, on: &c)
        },
        blank(22.4, 24.9),
        Shot(start: 24.9, end: 27.4, theme: { local in palettes[Int(local / 0.2) % palettes.count] }, flash: 0.06) { local, t, c in
            scene(.focus, .opossum, t, dark: palettes[Int(local / 0.2) % palettes.count].isDark, on: &c)
        },
        endShot(27.4, 30.5),
    ]
    static func vozLabels(_ t: Double) -> [L] {
        switch t {
        case ..<3.4: return [head("Pomo Oppo", 0.15, y: 250, size: 124)]
        case 3.4..<7.8: return [clockLabel(max(0, 25 * 60 * (1 - (t - 3.4) / 4.4)))]
        case 27.4...:
            var l = [L(text: "Pomo Oppo", y: 410, size: 120, start: 27.4)]
            if Int((t - 27.4) * 3) % 3 != 2 { l.append(L(text: "Link en la bio", y: 1350, size: 76, start: 27.7)) }
            return l
        default: return []
        }
    }
    static func vozPictures(_ t: Double) -> [Picture] {
        switch t {
        case 7.8..<11.5: return [pic(macTimer, 8.0, y: 420, width: 780)]
        case 11.5..<15.4: return [pic(notification, 11.7, y: 700, width: 940, crisp: false)]
        case 17.0..<19.7: return [pic(macMonth, 17.2, y: 560, width: 720)]
        case 22.4..<24.9: return [pic(macPals, 22.6, y: 420, width: 780)]
        default: return []
        }
    }
    static let vozCues: [(Double, Sfx)] = [(0, .start), (3.4, .click), (7.8, .click), (11.7, .complete), (15.4, .click), (17.0, .click),
                                            (19.7, .goal), (22.4, .unlock), (24.9, .click), (27.4, .cycle)]

    // MARK: "Explica" (16.5 s): follows the user's own intro clip. What Pomo Oppo is, why to get it, where.

    static let explicaShots: [Shot] = [
        Shot(start: 0, end: 2.6, flash: 0.12) { local, t, c in
            closeUp(.idle, .opossum, t, scale: local < 0.12 ? 3 : 4, centerX: 30, on: &c)
        },
        Shot(start: 2.6, end: 5.4, flash: 0.06) { _, t, c in scene(.focus, .opossum, t, on: &c) },
        blank(5.4, 8.0),
        blank(8.0, 10.6),
        blank(10.6, 12.8),
        endShot(12.8, 16.5),
    ]
    static func explicaLabels(_ t: Double) -> [L] {
        switch t {
        case ..<2.6: return [head("Pomo Oppo", 0.1, y: 230, size: 124), sub("un pomodoro con una zarigüeya pixel art", 0.4)]
        case ..<5.4: return [head("Estudiás 25 minutos", 2.6, y: 230, size: 100), sub("y Oppo estudia con vos", 2.9),
                             clockLabel(max(0, 25 * 60 * (1 - (t - 2.6) / 2.8)))]
        case ..<8.0: return [head("Te avisa cuando termina", 5.4, y: 220, size: 96)]
        case ..<10.6: return [head("Ves tu progreso cada día", 8.0, y: 170, size: 92)]
        case ..<12.8: return [head("Y desbloqueás amigos", 10.6, y: 170, size: 96)]
        default: return adEnd(t, from: 12.8)
        }
    }
    static func explicaPictures(_ t: Double) -> [Picture] {
        switch t {
        case 5.4..<8.0: return [pic(notification, 5.6, y: 620, width: 940, crisp: false)]
        case 8.0..<10.6: return [pic(macMonth, 8.2, y: 420, width: 760)]
        case 10.6..<12.8: return [pic(macPals, 10.8, y: 420, width: 780)]
        default: return []
        }
    }
    static let explicaCues: [(Double, Sfx)] = [(0, .start), (2.6, .click), (5.6, .complete), (8.0, .click), (10.6, .unlock), (12.8, .cycle)]

    static func selectAd(_ name: String) -> Bool {
        switch name {
        case "explica": shots = explicaShots; cues = explicaCues; duration = 16.5; labels = explicaLabels; pictures = explicaPictures
        case "voz":
            shots = vozShots; cues = []; duration = 30.5; labels = vozLabels; pictures = vozPictures
            let file = ProcessInfo.processInfo.environment["POMO_VOICE"].map { URL(fileURLWithPath: $0) }
                ?? shotsDir.deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("2-voz/PomoOppo-voz-original-sin-procesar.wav")
            voiceOver = (file, -0.57)
            noMusic = true
        case "anuncio": shots = anuncioShots; cues = anuncioCues; duration = 31; labels = anuncioLabels; pictures = anuncioPictures
        case "porque": shots = porqueShots; cues = porqueCues; duration = 30; labels = porqueLabels; pictures = porquePictures
        case "estudiante": shots = estudianteShots; cues = estudianteCues; duration = 21.5; labels = estudianteLabels; pictures = estudiantePictures
        case "funciones": shots = funcionesShots; cues = funcionesCues; duration = 25.5; labels = funcionesLabels; pictures = funcionesPictures
        case "corto": shots = cortoShots; cues = cortoCues; duration = 15.5; labels = cortoLabels; pictures = cortoPictures
        default: return false
        }
        musicFrom = 0; hype = true
        return true
    }
}
#endif
