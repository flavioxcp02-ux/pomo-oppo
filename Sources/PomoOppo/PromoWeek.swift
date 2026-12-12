#if DEBUG
import AppKit

/// This week's promo pack: short, funny videos (`--promo <file> lunes|tipos|dato|reto|expectativa`)
/// and still images (`--promo-week <dir>`). Readable text on top of the pixel art, like the 30-second ad.
extension Promo {
    typealias L = Label

    static func head(_ s: String, _ at: Double, y: CGFloat = 250, size: CGFloat = 104) -> L { L(text: s, y: y, size: size, start: at) }
    static func sub(_ s: String, _ at: Double, y: CGFloat = 0) -> L { L(text: s, y: y, size: 62, start: at, heavy: false, follows: true) }

    /// The closing card: name, platforms and a blinking "link en la bio".
    static func endLabels(_ t: Double, from: Double, title: String = "Pomo Oppo", line: String = "Gratis para Mac, Windows y Android") -> [L] {
        var l = [L(text: title, y: 380, size: 116, start: from), L(text: line, y: 560, size: 56, start: from + 0.2, heavy: false)]
        if Int((t - from) * 3) % 3 != 2 { l.append(L(text: "Link en la bio", y: 1350, size: 78, start: from + 0.4)) }
        return l
    }

    static func endShot(_ start: Double, _ end: Double) -> Shot {
        Shot(start: start, end: end, flash: 0.08) { local, t, c in
            scene(.celebrate, .opossum, t, on: &c)
            let logo = Sprites.silhouette.scaled(2)
            c.draw(logo, at: (W - logo.width) / 2, 18 - (local < 0.12 ? 4 : 0))
        }
    }

    /// Seven squares (Monday to Sunday); the first `filled` are filled in, like the app's calendar.
    static func week(filled: Int, y: Int, pop: Double = 1, on c: inout PixelBuffer) {
        let cell = 15, gap = 2, x0 = (W - (7 * cell + 6 * gap)) / 2
        let letters = ["L", "M", "M", "J", "V", "S", "D"]
        for i in 0..<7 {
            let x = x0 + i * (cell + gap)
            let l = PixelFont.render(letters[i], tone: .mid)
            c.draw(l, at: x + (cell - l.width) / 2, y)
            let top = y + 10
            if i < filled {
                let grow = (i == filled - 1 && pop < 1) ? 2 : 0  // the newest square pops in
                c.fill(x - grow, top - grow, cell + grow * 2, cell + grow * 2, .ink)
            } else {
                c.fill(x, top, cell, 1, .mid); c.fill(x, top + cell - 1, cell, 1, .mid)
                c.fill(x, top, 1, cell, .mid); c.fill(x + cell - 1, top, 1, cell, .mid)
            }
        }
    }

    static func sceneAt(_ mood: Mood, _ a: Animal, _ t: Double, y: Int, scale: Int = 2, dark: Bool = false, on c: inout PixelBuffer) {
        let s = SceneBuilder.build(mood: mood, animal: a, frame: Int(t * 5), hour: 12, dark: dark).scaled(scale)
        c.draw(s, at: (W - s.width) / 2, y)
    }

    // MARK: Video 1: "Yo el lunes a las 8 AM"

    static let lunesShots: [Shot] = [
        Shot(start: 0, end: 3, flash: 0.1, shakeFrom: 0.3) { local, t, c in
            closeUp(.drama(.playDead, revealed: false), .opossum, t, scale: local < 0.12 ? 2 : 3, centerX: 32, on: &c)
        },
        Shot(start: 3, end: 6, flash: 0.08) { _, t, c in scene(.focus, .opossum, t, on: &c) },
        Shot(start: 6, end: 8.5) { _, t, c in scene(.celebrate, .opossum, t, on: &c) },
        endShot(8.5, 11),
    ]
    static func lunesLabels(_ t: Double) -> [L] {
        switch t {
        case ..<3: return [head("Yo el lunes a las 8 AM", 0.15, size: 90)]
        case ..<6: return [head("Yo después de un pomodoro con Oppo", 3.0)]
        case ..<8.5: return [head("Productivo y feliz", 6.0), sub("(Oppo también)", 6.4, y: 420)]
        default: return endLabels(t, from: 8.5)
        }
    }
    static let lunesCues: [(Double, Sfx)] = [(0.05, .drama), (3, .start), (6, .goal), (8.5, .cycle)]

    // MARK: Video 2: "Tipos de compañeros de estudio"

    static let tiposShots: [Shot] = [
        Shot(start: 0, end: 2.5, flash: 0.1) { local, t, c in
            closeUp(.idle, .opossum, t, scale: local < 0.12 ? 3 : 4, centerX: 30, on: &c)
        },
        Shot(start: 2.5, end: 5.5, theme: { _ in .dark }, flash: 0.08) { _, t, c in scene(.focus, .raccoon, t, dark: true, on: &c) },
        Shot(start: 5.5, end: 8.5, flash: 0.08) { _, t, c in scene(.focus, .fox, t, on: &c) },
        Shot(start: 8.5, end: 11.5, flash: 0.08) { _, t, c in scene(.rest, .mouse, t, on: &c) },
        Shot(start: 11.5, end: 14, flash: 0.08, shakeFrom: 0.4) { local, t, c in
            scene(local > 0.4 ? .drama(.playDead, revealed: false) : .idle, .opossum, t, on: &c)
        },
        endShot(14, 17),
    ]
    static func tiposLabels(_ t: Double) -> [L] {
        switch t {
        case ..<2.5: return [head("Tipos de compañeros de estudio", 0.15, y: 240)]
        case ..<5.5: return [head("El nocturno 🌙", 2.5), sub("estudia a las 3 AM con lentes de sol", 2.9, y: 420),
                             L(text: "Rocco", y: 1350, size: 90, start: 2.7)]
        case ..<8.5:
            var l = [head("El de último momento", 5.5), sub("estudia toda la noche antes del examen", 5.9), L(text: "Fenn", y: 1450, size: 70, start: 5.7, heavy: false)]
            if Int((t - 5.5) * 3) % 2 == 0 { l.append(L(text: "23:59", y: 1330, size: 110, start: 5.5)) }
            return l
        case ..<11.5: return [head("El de “solo 5 minutitos”", 8.5), sub("descansa más de lo que estudia", 8.9),
                              L(text: "Nibbles", y: 1350, size: 90, start: 8.7)]
        case ..<14: return [head("Y el dramático", 11.5), sub("si no estudia, se hace el muerto", 11.9), L(text: "Oppo", y: 1350, size: 90, start: 11.7)]
        default:
            var l = [head("¿Cuál sos vos?", 14, y: 410, size: 116), sub("Contamelo en los comentarios 👇", 14.3, y: 590)]
            if Int((t - 14) * 3) % 3 != 2 { l.append(L(text: "Pomo Oppo · link en la bio", y: 1350, size: 64, start: 14.5)) }
            return l
        }
    }
    static let tiposCues: [(Double, Sfx)] = [(0, .start), (2.5, .click), (5.5, .click), (8.5, .click), (11.9, .drama), (14, .cycle)]

    // MARK: Video 3: "Dato curioso"

    static let datoShots: [Shot] = [
        Shot(start: 0, end: 3, flash: 0.1) { local, t, c in
            closeUp(.idle, .opossum, t, scale: local < 0.12 ? 3 : 4, centerX: 30, on: &c)
        },
        Shot(start: 3, end: 6.5, flash: 0.08, shakeFrom: 0.2) { _, t, c in scene(.drama(.playDead, revealed: false), .opossum, t, on: &c) },
        Shot(start: 6.5, end: 9.5) { local, t, c in
            closeUp(.drama(.playDead, revealed: false), .opossum, t, scale: local < 0.12 ? 2 : 3, centerX: 32, on: &c)
        },
        Shot(start: 9.5, end: 12.5, flash: 0.08) { local, t, c in
            closeUp(.drama(.playDead, revealed: true), .opossum, t, scale: local < 0.12 ? 2 : 3, centerX: 32, on: &c)
        },
        endShot(12.5, 15),
    ]
    static func datoLabels(_ t: Double) -> [L] {
        switch t {
        case ..<3: return [head("Dato curioso 🤓", 0.15, y: 280, size: 116), sub("sobre las zarigüeyas", 0.6, y: 450)]
        case ..<6.5: return [head("Cuando se asustan, se hacen las muertas", 3.0)]
        case ..<9.5: return [head("¡Y pueden quedarse así hasta 4 horas!", 6.5)]
        case ..<12.5: return [head("Oppo solo lo hace si no cumplís tu meta", 9.5, size: 92), sub("(y después te guiña el ojo)", 10.0, y: 600)]
        default: return endLabels(t, from: 12.5)
        }
    }
    static let datoCues: [(Double, Sfx)] = [(0, .start), (3.05, .drama), (6.5, .click), (9.5, .reveal), (12.5, .cycle)]

    // MARK: Video 4: "Reto de la semana"

    static let retoShots: [Shot] = [
        Shot(start: 0, end: 3, flash: 0.1) { _, t, c in
            scene(.idle, .opossum, t, on: &c)
            week(filled: 0, y: 72, on: &c)
        },
        Shot(start: 3, end: 10) { local, t, c in
            scene(.focus, .opossum, t, on: &c)
            week(filled: min(7, Int(local) + 1), y: 72, pop: local - Double(Int(local)) < 0.15 ? 0 : 1, on: &c)
        },
        Shot(start: 10, end: 12.5, flash: 0.1) { _, t, c in
            scene(.celebrate, .opossum, t, on: &c)
            week(filled: 7, y: 72, on: &c)
        },
        endShot(12.5, 15.5),
    ]
    static func retoLabels(_ t: Double) -> [L] {
        switch t {
        case ..<3: return [head("Reto de la semana", 0.15, y: 220, size: 96), sub("1 pomodoro por día, 7 días seguidos", 0.5, y: 400)]
        case ..<10: return [head("Cada día con un pomodoro…", 3.0, y: 200, size: 84), sub("se llena su cuadrito", 3.4, y: 400)]
        case ..<12.5: return [head("¡7 de 7!", 10.0, y: 260, size: 130), sub("racha cumplida y Oppo de fiesta", 10.3, y: 420)]
        default:
            var l = [head("¿Te sumás? 💪", 12.5, y: 410, size: 116), sub("Etiquetá a tu compañero de estudio", 12.8, y: 590)]
            if Int((t - 12.5) * 3) % 3 != 2 { l.append(L(text: "Pomo Oppo · link en la bio", y: 1350, size: 64, start: 13.0)) }
            return l
        }
    }
    static let retoCues: [(Double, Sfx)] = [(0, .start)] + (0..<7).map { (3.0 + Double($0), Sfx.click) } + [(10, .goal), (12.5, .cycle)]

    // MARK: Video 5: "Expectativa vs realidad"

    static let expectativaShots: [Shot] = [
        Shot(start: 0, end: 3, flash: 0.1) { _, t, c in scene(.celebrate, .opossum, t, on: &c) },
        Shot(start: 3, end: 6, flash: 0.1) { _, t, c in scene(.rest, .opossum, t, on: &c) },
        Shot(start: 6, end: 9.5) { local, t, c in
            scene(.focus, .opossum, t, on: &c)
            week(filled: local > 1.2 ? 1 : 0, y: 72, pop: local > 1.2 && local < 1.35 ? 0 : 1, on: &c)
        },
        endShot(9.5, 12),
    ]
    static func expectativaLabels(_ t: Double) -> [L] {
        switch t {
        case ..<3: return [head("Expectativa:", 0.15), sub("estudiar 8 horas seguidas", 0.5, y: 400)]
        case ..<6: return [head("Realidad:", 3.0), sub("1 pomodoro y una siesta", 3.3, y: 400)]
        case ..<9.5: return [head("Con Oppo, 1 pomodoro ya cuenta", 6.0, y: 200, size: 84), sub("y el cuadro del día se llena igual", 6.4, y: 400)]
        default: return endLabels(t, from: 9.5)
        }
    }
    static let expectativaCues: [(Double, Sfx)] = [(0, .goal), (3, .click), (6, .start), (7.2, .complete), (9.5, .cycle)]

    /// Picks one of this week's cuts. Returns false if the name isn't one of them.
    static func selectWeek(_ name: String) -> Bool {
        switch name {
        case "lunes": shots = lunesShots; cues = lunesCues; duration = 11; labels = lunesLabels
        case "tipos": shots = tiposShots; cues = tiposCues; duration = 17; labels = tiposLabels
        case "dato": shots = datoShots; cues = datoCues; duration = 15; labels = datoLabels
        case "reto": shots = retoShots; cues = retoCues; duration = 15.5; labels = retoLabels
        case "expectativa": shots = expectativaShots; cues = expectativaCues; duration = 12; labels = expectativaLabels
        default: return false
        }
        musicFrom = 0; hype = true
        return true
    }

    // MARK: Still images

    /// One still: a canvas drawing and readable labels, rendered at 1080x1920.
    static func still(_ labels: [L], theme: Theme = .light, draw: @escaping (inout PixelBuffer) -> Void) -> Data? {
        shots = [Shot(start: 0, end: 1, theme: { _ in theme }) { _, _, c in draw(&c) }]
        let fixed = labels.map { var l = $0; l.start = 0; return l }
        Promo.labels = { _ in fixed }
        return PromoAssets.fullFrame(at: 0.6)
    }

    static func runWeekStills(_ dir: URL) {
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        func save(_ data: Data?, _ name: String) { try? data?.write(to: dir.appendingPathComponent(name)) }
        let t = 1.2  // a frame where everyone has their eyes open

        save(still([head("Yo el lunes a las 8 AM", 0, size: 90), L(text: "Pomo Oppo", y: 1400, size: 64, start: 0, heavy: false)]) { c in
            closeUp(.drama(.playDead, revealed: false), .opossum, t, scale: 3, centerX: 32, on: &c)
        }, "01-meme-lunes.png")

        save(still([head("POV: Oppo te ve agarrar el celular en pleno pomodoro", 0, y: 200, size: 84),
                    L(text: "Pomo Oppo", y: 1400, size: 64, start: 0, heavy: false)]) { c in
            closeUp(.idle, .opossum, t, scale: 4, centerX: 30, on: &c)
        }, "02-meme-pov-celular.png")

        save(still([L(text: "Expectativa", y: 170, size: 96, start: 0), sub("8 horas de estudio", 0, y: 290),
                    L(text: "Realidad", y: 980, size: 96, start: 0), sub("1 pomodoro y una siesta", 0, y: 1100)]) { c in
            sceneAt(.celebrate, .opossum, t, y: 48, on: &c)
            sceneAt(.rest, .opossum, t, y: 148, on: &c)
        }, "03-meme-expectativa-realidad.png")

        save(still([head("Dato curioso 🤓", 0, y: 200, size: 110),
                    sub("Las zarigüeyas se hacen las muertas cuando se asustan… ¡hasta 4 horas!", 0, y: 360),
                    L(text: "Oppo solo lo hace si no cumplís tu meta 😌", y: 1380, size: 56, start: 0, heavy: false)]) { c in
            sceneAt(.drama(.playDead, revealed: false), .opossum, t, y: 104, on: &c)
        }, "04-dato-curioso.png")

        save(still([head("Reto Oppo", 0, y: 200, size: 116), sub("1 pomodoro por día durante 7 días", 0, y: 350),
                    L(text: "Compartilo en tu historia y marcá cada día que cumplas ✅", y: 1380, size: 52, start: 0, heavy: false)]) { c in
            week(filled: 0, y: 72, on: &c)
            sceneAt(.focus, .opossum, t, y: 104, on: &c)
        }, "05-reto-semana-plantilla.png")

        save(still([head("Mi racha", 0, y: 230, size: 96), sub("vs. mi motivación un viernes", 0, y: 360)]) { c in
            week(filled: 5, y: 72, on: &c)
            sceneAt(.rest, .opossum, t, y: 104, on: &c)
        }, "06-meme-viernes.png")

        // Carousel (swipe): "¿Qué compañero de estudio sos?"
        save(still([head("¿Qué compañero de estudio sos?", 0, y: 200, size: 100), sub("Deslizá 👉", 0, y: 470)]) { c in
            for (i, a) in Animal.allCases.enumerated() {
                c.draw(SceneBuilder.build(mood: .idle, animal: a, frame: 6, hour: 12, dark: false), at: i % 2 == 0 ? 2 : 69, 92 + (i / 2) * 44)
            }
        }, "07-carrusel-1-portada.png")
        let pals: [(Animal, String, String, Mood)] = [
            (.opossum, "Oppo, la zarigüeya", "Constante y un poquito dramático. Si no llegás a tu meta, se hace el muerto.", .focus),
            (.raccoon, "Rocco, el mapache", "Estudia de noche con lentes de sol. Se desbloquea con 10 pomodoros.", .focus),
            (.fox, "Fenn, el zorro", "Astuto y enfocado. Se desbloquea cumpliendo tu meta 3 días.", .idle),
            (.mouse, "Nibbles, el ratón", "Chiquito pero constante. Se desbloquea con una racha de 5 días.", .rest),
        ]
        for (i, p) in pals.enumerated() {
            save(still([head(p.1, 0, y: 220, size: 96), sub(p.2, 0, y: 380)], theme: p.0 == .raccoon ? .dark : .light) { c in
                sceneAt(p.3, p.0, t, y: 104, dark: p.0 == .raccoon, on: &c)
            }, "07-carrusel-\(i + 2)-\(p.0.rawValue).png")
        }
        save(still([head("Estudiá con ellos gratis", 0, y: 220, size: 96), sub("Pomo Oppo para Mac, Windows y Android", 0, y: 470),
                    L(text: "Link en la bio", y: 1350, size: 78, start: 0)]) { c in
            sceneAt(.celebrate, .opossum, t, y: 100, on: &c)
        }, "07-carrusel-6-final.png")
        print("Wrote this week's images to \(dir.path)")
    }
}
#endif
