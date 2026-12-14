#if DEBUG
import AVFoundation
import AppKit

/// `--promo <file.mp4>`: renders a vertical (1080x1920) promo video for TikTok / Reels,
/// using the app's own pixel art, font and chiptune sounds. Debug builds only.
enum Promo {
    // The video is drawn on a small pixel canvas and scaled up 8x, so it stays crisp.
    static let W = 135, H = 240, S = 8, fps = 30

    /// Which cut is being rendered (`--promo <file> [drama|productive]`).
    static var duration = 26.0
    static var musicFrom = 7.2
    static var shots: [Shot] = dramaShots
    static var cues: [(Double, Sfx)] = dramaCues

    /// Faster music with a kick drum, for the punchier cuts.
    static var hype = false
    /// The palette of every shot that doesn't pick its own (the PLUM ads use a dark one).
    static var baseTheme: Theme = .light

    static func select(_ name: String) {
        hype = false
        labels = nil
        pictures = nil
        voiceOver = nil
        noMusic = false
        baseTheme = .light
        if selectPlum(name) { return }
        if selectTecnicas(name) { return }
        if selectDatos(name) { return }
        if selectBrocoli(name) { return }
        if selectAd(name) { return }
        if selectWeek(name) { return }
        switch name {
        case "productive":
            shots = productiveShots; cues = productiveCues; duration = 29.5; musicFrom = 0
        case "pov":
            shots = povShots; cues = povCues; duration = 16; musicFrom = 0; hype = true
        case "reasons":
            shots = reasonsShots; cues = reasonsCues; duration = 20.5; musicFrom = 0; hype = true
        case "ai":
            shots = aiShots; cues = aiCues; duration = 18; musicFrom = 0; hype = true
        case "ad":
            shots = adShots; cues = adCues; duration = 30; musicFrom = 0; hype = true; labels = adLabels
        default:
            shots = dramaShots; cues = dramaCues; duration = 26; musicFrom = 7.2
        }
    }

    // MARK: Timeline

    /// One shot of the video: when it plays, and what it draws (given the time inside the shot).
    struct Shot {
        let start: Double
        let end: Double
        var theme: (Double) -> Theme = { _ in Promo.baseTheme }
        /// Seconds of inverted colors at the start of the shot (a camera flash).
        var flash = 0.0
        /// Shakes the whole frame (from this many seconds into the shot).
        var shakeFrom: Double? = nil
        let draw: (Double, Double, inout PixelBuffer) -> Void  // (local time, global time, canvas)
    }

    static let palettes = Theme.all

    /// Cut 1: opens with the drama.
    static let dramaShots: [Shot] = [
        // 1. The hook: Oppo "dead".
        Shot(start: 0, end: 2.6) { _, t, c in
            caption(["NO ESTUDIÉ", "HOY Y ESTO", "PASÓ..."], on: &c)
            scene(.drama(.playDead, revealed: false), .opossum, t, on: &c)
        },
        Shot(start: 2.6, end: 4.6) { _, t, c in
            caption(["LE HICE", "ESTO A MI", "ZARIGÜEYA"], on: &c)
            scene(.drama(.playDead, revealed: false), .opossum, t, on: &c)
        },
        // 2. The reveal.
        Shot(start: 4.6, end: 7.2) { _, t, c in
            caption(["¡MENTIRA!", "SE HACÍA EL", "MUERTO"], on: &c)
            scene(.drama(.playDead, revealed: true), .opossum, t, on: &c)
        },
        // 3. What it is.
        Shot(start: 7.2, end: 9.6) { local, _, c in
            let logo = Sprites.silhouette.scaled(4)
            let pop = local < 0.15 ? 6 : 0  // a little drop-in
            c.draw(logo, at: (W - logo.width) / 2, 50 - pop)
            text(["POMO OPPO"], y: 122, scale: 2, on: &c)
            text(["UN POMODORO 8-BIT", "PARA TU MAC"], y: 150, scale: 1, tone: .mid, on: &c)
        },
        // 4. Studying together, with the timer running (fast).
        Shot(start: 9.6, end: 13.4) { local, t, c in
            caption(["OPPO", "ESTUDIA", "CONMIGO"], on: &c)
            scene(.focus, .opossum, t, on: &c)
            let left = max(0, 25 * 60 * (1 - local / 3.8))
            timer(left, on: &c)
        },
        // 5. Time's up: the chime and the pop-up.
        Shot(start: 13.4, end: 15.6) { local, t, c in
            caption(["Y TE AVISA", "CUANDO", "TERMINA"], on: &c)
            scene(.focus, .opossum, t, on: &c)
            if Int(local * 4) % 2 == 0 || local > 1 { timer(0, on: &c) }
            if local > 0.25 { popup(["¡POMODORO", "TERMINADO!"], on: &c) }
        },
        // 6. Break time.
        Shot(start: 15.6, end: 17.6) { _, t, c in
            caption(["DESCANSO =", "SIESTITA"], on: &c)
            scene(.rest, .opossum, t, on: &c)
        },
        // 7. The pals.
        Shot(start: 17.6, end: 20.6) { local, t, c in
            caption(["DESBLOQUEÁS", "AMIGOS CON", "TU RACHA"], on: &c)
            let pals: [Animal] = [.raccoon, .fox, .mouse]
            let a = pals[min(2, Int(local))]
            scene(.idle, a, t, on: &c)
            text([a.name], y: 170, scale: 2, tone: .mid, on: &c)
        },
        // 8. Palettes.
        Shot(start: 20.6, end: 22.4, theme: { local in palettes[Int(local / 0.3) % palettes.count] }) { local, t, c in
            caption(["12 PALETAS", "DE COLORES"], on: &c)
            scene(.celebrate, .opossum, t, dark: palettes[Int(local / 0.3) % palettes.count].isDark, on: &c)
            text([palettes[Int(local / 0.3) % palettes.count].name], y: 170, scale: 2, tone: .mid, on: &c)
        },
        // 9. The end card.
        Shot(start: 22.4, end: 26) { _, t, c in
            text(["POMO OPPO"], y: 38, scale: 2, on: &c)
            text(["GRATIS PARA MAC"], y: 66, scale: 1, tone: .mid, on: &c)
            scene(.celebrate, .opossum, t, on: &c)
            text(["LINK EN LA BIO"], y: 170, scale: 1, on: &c)
        },
    ]

    /// Sound effects and when they play.
    static let dramaCues: [(Double, Sfx)] = [
        (0.05, .drama), (4.6, .reveal), (7.2, .start), (9.6, .click), (13.4, .complete),
        (17.6, .unlock), (20.6, .goal), (22.4, .cycle),
    ] + (0..<6).map { (20.6 + Double($0) * 0.3, Sfx.click) }

    /// Cut 2: opens positive ("this virtual opossum helps you be more productive"); playing dead is a late gag.
    static let productiveShots: [Shot] = [
        Shot(start: 0, end: 2.4) { _, t, c in
            caption(["ESTA", "ZARIGÜEYA", "VIRTUAL..."], on: &c)
            scene(.idle, .opossum, t, on: &c)
        },
        Shot(start: 2.4, end: 5.0) { _, t, c in
            caption(["TE AYUDA", "A SER MÁS", "PRODUCTIVO"], on: &c)
            scene(.focus, .opossum, t, on: &c)
        },
        Shot(start: 5.0, end: 7.4) { local, _, c in
            let logo = Sprites.silhouette.scaled(4)
            c.draw(logo, at: (W - logo.width) / 2, 50 - (local < 0.15 ? 6 : 0))
            text(["POMO OPPO"], y: 122, scale: 2, on: &c)
            text(["UN POMODORO 8-BIT", "PARA TU MAC"], y: 150, scale: 1, tone: .mid, on: &c)
        },
        Shot(start: 7.4, end: 11.2) { local, t, c in
            caption(["TRABAJA", "A TU LADO"], on: &c)
            scene(.focus, .opossum, t, on: &c)
            timer(max(0, 25 * 60 * (1 - local / 3.8)), on: &c)
        },
        Shot(start: 11.2, end: 13.4) { local, t, c in
            caption(["Y TE AVISA", "CUANDO", "TERMINA"], on: &c)
            scene(.focus, .opossum, t, on: &c)
            if Int(local * 4) % 2 == 0 || local > 1 { timer(0, on: &c) }
            if local > 0.25 { popup(["¡POMODORO", "TERMINADO!"], on: &c) }
        },
        Shot(start: 13.4, end: 15.4) { _, t, c in
            caption(["DESCANSO =", "SIESTITA"], on: &c)
            scene(.rest, .opossum, t, on: &c)
        },
        Shot(start: 15.4, end: 18.4) { local, t, c in
            caption(["DESBLOQUEÁS", "AMIGOS CON", "TU RACHA"], on: &c)
            let pals: [Animal] = [.raccoon, .fox, .mouse]
            let a = pals[min(2, Int(local))]
            scene(.idle, a, t, on: &c)
            text([a.name], y: 170, scale: 2, tone: .mid, on: &c)
        },
        Shot(start: 18.4, end: 20.6) { _, t, c in
            caption(["SI CUMPLÍS", "TU META:", "¡FIESTA!"], on: &c)
            scene(.celebrate, .opossum, t, on: &c)
        },
        Shot(start: 20.6, end: 22.6) { _, t, c in
            caption(["Y SI NO..."], on: &c)
            scene(.drama(.playDead, revealed: false), .opossum, t, on: &c)
        },
        Shot(start: 22.6, end: 24.4) { _, t, c in
            caption(["(TRANQUI,", "ESTÁ BIEN)"], on: &c)
            scene(.drama(.playDead, revealed: true), .opossum, t, on: &c)
        },
        Shot(start: 24.4, end: 26.2, theme: { local in palettes[Int(local / 0.25) % palettes.count] }) { local, t, c in
            let th = palettes[Int(local / 0.25) % palettes.count]
            caption(["12 PALETAS", "DE COLORES"], on: &c)
            scene(.focus, .opossum, t, dark: th.isDark, on: &c)
            text([th.name], y: 170, scale: 2, tone: .mid, on: &c)
        },
        Shot(start: 26.2, end: 29.5) { _, t, c in
            text(["POMO OPPO"], y: 38, scale: 2, on: &c)
            text(["GRATIS PARA MAC"], y: 66, scale: 1, tone: .mid, on: &c)
            scene(.celebrate, .opossum, t, on: &c)
            text(["LINK EN LA BIO"], y: 170, scale: 1, on: &c)
        },
    ]

    static let productiveCues: [(Double, Sfx)] = [
        (0.1, .reveal), (2.4, .start), (5.0, .unlock), (7.4, .click), (11.2, .complete),
        (15.4, .unlock), (18.4, .goal), (20.6, .drama), (22.6, .reveal), (26.2, .cycle),
    ] + (0..<7).map { (24.4 + Double($0) * 0.25, Sfx.click) }

    // MARK: Punchy cuts (TikTok / Reels / Shorts)

    /// The end card shared by the punchy cuts.
    static func endCard(_ local: Double, _ t: Double, on c: inout PixelBuffer) {
        scene(.celebrate, .opossum, t, on: &c)
        let logo = Sprites.silhouette.scaled(2)
        c.draw(logo, at: (W - logo.width) / 2, 20 - (local < 0.12 ? 4 : 0))
        bold(["POMO OPPO"], y: 58, scale: 2, on: &c)
        text(["GRATIS PARA MAC"], y: 84, scale: 1, tone: .mid, on: &c)
        if Int(local * 3) % 3 != 2 { bold(["LINK EN LA BIO"], y: 172, scale: 1, on: &c) }
    }

    /// Cut 3, "POV": a fast montage that ends on the play-dead gag.
    static let povShots: [Shot] = [
        Shot(start: 0, end: 1.7, flash: 0.1) { local, t, c in
            closeUp(.idle, .opossum, t, scale: local < 0.12 ? 3 : 4, centerX: 30, on: &c)
            bold(["POV:"], y: 30, scale: 3, on: &c)
        },
        Shot(start: 1.7, end: 3.8) { local, t, c in
            scene(.idle, .opossum, t, on: &c)
            if local < 1.05 { bold(["TU COMPI", "DE ESTUDIO", "ES UNA..."], y: 30, scale: 2, on: &c) }
            else { bold(["ZARIGÜEYA"], y: 40, scale: 2, on: &c) }
        },
        Shot(start: 3.8, end: 5.8) { local, t, c in
            closeUp(.focus, .opossum, t, scale: local < 0.12 ? 2 : 3, centerX: 22, on: &c)
            bold(["TRABAJA", "CUANDO VOS", "TRABAJÁS"], y: 30, scale: 2, on: &c)
            timer(max(0, 25 * 60 * (1 - local / 2.0)), on: &c)
        },
        Shot(start: 5.8, end: 7.6) { _, t, c in
            bold(["DUERME", "CUANDO", "DESCANSÁS"], y: 30, scale: 2, on: &c)
            scene(.rest, .opossum, t, on: &c)
        },
        Shot(start: 7.6, end: 9.6, theme: { local in palettes[Int(local / 0.2) % palettes.count] }) { local, t, c in
            bold(["FESTEJA", "TUS METAS"], y: 30, scale: 2, on: &c)
            scene(.celebrate, .opossum, t, dark: palettes[Int(local / 0.2) % palettes.count].isDark, on: &c)
        },
        Shot(start: 9.6, end: 11.8, flash: 0.12, shakeFrom: 0.5) { local, t, c in
            bold(["Y SI NO", "CUMPLÍS..."], y: 30, scale: 2, on: &c)
            if local > 0.5 { closeUp(.drama(.playDead, revealed: false), .opossum, t, scale: 3, centerX: 32, on: &c) }
            else { scene(.idle, .opossum, t, on: &c) }
        },
        Shot(start: 11.8, end: 13.4) { local, t, c in
            closeUp(.drama(.playDead, revealed: true), .opossum, t, scale: local < 0.12 ? 3 : 4, centerX: 30, on: &c)
            bold(["...SE HACE", "EL MUERTO"], y: 30, scale: 2, on: &c)
        },
        Shot(start: 13.4, end: 16, flash: 0.08) { local, t, c in endCard(local, t, on: &c) },
    ]

    static let povCues: [(Double, Sfx)] = [
        (0.0, .start), (1.7, .click), (3.8, .start), (5.8, .complete), (7.6, .goal),
        (9.6, .click), (10.1, .drama), (11.8, .reveal), (13.4, .cycle),
    ] + (0..<9).map { (7.6 + Double($0) * 0.2, Sfx.click) }

    /// A big number that fills the screen between reasons.
    static func bigNumber(_ n: String, on c: inout PixelBuffer) {
        bold(["#" + n], y: 84, scale: 7, on: &c)
    }

    /// Cut 4, "3 reasons": a listicle.
    static let reasonsShots: [Shot] = [
        Shot(start: 0, end: 2.4, theme: { local in local < 0.6 ? palettes[Int(local / 0.1) % palettes.count] : .light }) { local, t, c in
            bold(["3 RAZONES", "PARA USAR", "POMO OPPO"], y: 30, scale: 2, on: &c)
            scene(.idle, .opossum, t, dark: local < 0.6 && palettes[Int(local / 0.1) % palettes.count].isDark, on: &c)
        },
        Shot(start: 2.4, end: 2.9, flash: 0.08) { _, _, c in bigNumber("1", on: &c) },
        Shot(start: 2.9, end: 6.4) { local, t, c in
            bold(["TRABAJA", "A TU LADO"], y: 30, scale: 2, on: &c)
            scene(.focus, .opossum, t, on: &c)
            timer(max(0, 25 * 60 * (1 - local / 3.5)), on: &c)
        },
        Shot(start: 6.4, end: 6.9, flash: 0.08) { _, _, c in bigNumber("2", on: &c) },
        Shot(start: 6.9, end: 10.2) { local, t, c in
            bold(["TE AVISA", "CUANDO", "TERMINA"], y: 30, scale: 2, on: &c)
            scene(.focus, .opossum, t, on: &c)
            if Int(local * 4) % 2 == 0 || local > 1 { timer(0, on: &c) }
            if local > 0.4 { popup(["¡POMODORO", "TERMINADO!"], on: &c) }
        },
        Shot(start: 10.2, end: 10.7, flash: 0.08) { _, _, c in bigNumber("3", on: &c) },
        Shot(start: 10.7, end: 13.2, shakeFrom: 1.0) { local, t, c in
            bold(["SI NO", "CUMPLÍS TU", "META..."], y: 30, scale: 2, on: &c)
            if local > 1.0 { scene(.drama(.playDead, revealed: false), .opossum, t, on: &c) }
            else { scene(.idle, .opossum, t, on: &c) }
        },
        Shot(start: 13.2, end: 15.2) { local, t, c in
            closeUp(.drama(.playDead, revealed: true), .opossum, t, scale: local < 0.12 ? 3 : 4, centerX: 30, on: &c)
            bold(["(SE HACE", "EL MUERTO)"], y: 30, scale: 2, on: &c)
        },
        Shot(start: 15.2, end: 17.8, flash: 0.08) { local, t, c in
            bold(["BONUS:", "GANÁS", "AMIGOS"], y: 30, scale: 2, on: &c)
            let pals: [Animal] = [.raccoon, .fox, .mouse]
            let a = pals[min(2, Int(local / 0.87))]
            scene(.idle, a, t, on: &c)
            bold([a.name], y: 170, scale: 2, on: &c)
        },
        Shot(start: 17.8, end: 20.5, flash: 0.08) { local, t, c in endCard(local, t, on: &c) },
    ]

    static let reasonsCues: [(Double, Sfx)] = [
        (0.0, .start), (2.4, .click), (2.9, .start), (6.4, .click), (7.3, .complete),
        (10.2, .click), (11.7, .drama), (13.2, .reveal), (15.2, .unlock), (17.8, .cycle),
    ] + (0..<6).map { (Double($0) * 0.1, Sfx.click) }

    /// Cut 5, "I made it with AI": the honest backstory.
    static let aiShots: [Shot] = [
        Shot(start: 0, end: 2.2, flash: 0.1) { local, t, c in
            closeUp(.focus, .opossum, t, scale: 3, centerX: 22, on: &c)
            bold(["HICE UNA", "APP CON IA"], y: 30, scale: 2, on: &c)
            if local > 0.9 { bold(["SOLO POR", "DIVERSIÓN"], y: 168, scale: 1, on: &c) }
        },
        Shot(start: 2.2, end: 4.4) { local, t, c in
            closeUp(.idle, .opossum, t, scale: local < 0.12 ? 3 : 4, centerX: 30, on: &c)
            bold(["QUERÍA", "ALGO CUTE"], y: 30, scale: 2, on: &c)
        },
        Shot(start: 4.4, end: 6.0) { _, t, c in
            bold(["PARA MIS", "SESIONES", "DE ESTUDIO"], y: 30, scale: 2, on: &c)
            scene(.focus, .opossum, t, on: &c)
        },
        Shot(start: 6.0, end: 7.8, flash: 0.1) { local, _, c in
            let logo = Sprites.silhouette.scaled(4)
            c.draw(logo, at: (W - logo.width) / 2, 50 - (local < 0.15 ? 6 : 0))
            bold(["POMO OPPO"], y: 122, scale: 2, on: &c)
            text(["UN POMODORO 8-BIT", "PARA TU MAC"], y: 150, scale: 1, tone: .mid, on: &c)
        },
        Shot(start: 7.8, end: 10.0) { local, t, c in
            bold(["VIVE EN TU", "BARRA DE", "MENÚ"], y: 30, scale: 2, on: &c)
            scene(.focus, .opossum, t, on: &c)
            timer(max(0, 25 * 60 * (1 - local / 2.2)), on: &c)
        },
        Shot(start: 10.0, end: 11.8) { _, t, c in
            bold(["SE ECHA", "SIESTITAS"], y: 30, scale: 2, on: &c)
            scene(.rest, .opossum, t, on: &c)
        },
        Shot(start: 11.8, end: 14.0) { local, t, c in
            bold(["TIENE", "AMIGOS"], y: 30, scale: 2, on: &c)
            let pals: [Animal] = [.raccoon, .fox, .mouse]
            let a = pals[min(2, Int(local / 0.74))]
            scene(.idle, a, t, on: &c)
            bold([a.name], y: 170, scale: 2, on: &c)
        },
        Shot(start: 14.0, end: 15.6, theme: { local in palettes[Int(local / 0.15) % palettes.count] }) { local, t, c in
            bold(["Y ES", "GRATIS"], y: 30, scale: 3, on: &c)
            scene(.celebrate, .opossum, t, dark: palettes[Int(local / 0.15) % palettes.count].isDark, on: &c)
        },
        Shot(start: 15.6, end: 18, flash: 0.08) { local, t, c in
            endCard(local, t, on: &c)
        },
    ]

    static let aiCues: [(Double, Sfx)] = [
        (0.0, .start), (2.2, .reveal), (4.4, .click), (6.0, .unlock), (7.8, .start),
        (9.9, .complete), (11.8, .unlock), (14.0, .goal), (15.6, .cycle),
    ] + (0..<10).map { (14.0 + Double($0) * 0.15, Sfx.click) }

    // MARK: The 30-second ad (pixel art, readable text)

    /// Smooth, readable text drawn on top of the pixel art at full resolution (1080x1920).
    struct Label {
        var text: String
        var y: CGFloat          // top of the text, in video pixels
        var size: CGFloat
        var start: Double       // when it appears (it pops in)
        var heavy = true        // headlines are heavy with a soft shadow; the rest semibold
        var follows = false     // placed right under the label before it (ignores y), however many lines that one took
    }

    /// The readable text layer for the current cut, as a function of global time (nil: pixel text only).
    static var labels: ((Double) -> [Label])? = nil

    /// A real screenshot of the app, framed, drawn over the pixel art (below the text).
    struct Picture {
        var image: NSImage
        var rect: CGRect        // where it goes, in video pixels (top-left origin)
        var start: Double       // when it slides in
        var crisp = true        // pixel art upscaled without blur
    }
    static var pictures: ((Double) -> [Picture])? = nil
    /// A recorded voice-over (any format AVFoundation reads) and when it starts. The music ducks under it.
    static var voiceOver: (url: URL, at: Double)? = nil
    static var noMusic = false

    static func loadVoice(_ url: URL) -> [Float] {
        guard let f = try? AVAudioFile(forReading: url),
              let b = AVAudioPCMBuffer(pcmFormat: f.processingFormat, frameCapacity: AVAudioFrameCount(f.length)),
              (try? f.read(into: b)) != nil, let ch = b.floatChannelData else { print("  warning: can't read \(url.path)"); return [] }
        let src = Array(UnsafeBufferPointer(start: ch[0], count: Int(b.frameLength)))
        let ratio = f.processingFormat.sampleRate / Double(rate)
        return (0..<Int(Double(src.count) / ratio)).map { i in
            let p = Double(i) * ratio, k = Int(p), t = Float(p - Double(k))
            return k + 1 < src.count ? src[k] * (1 - t) + src[k + 1] * t : src[min(k, src.count - 1)]
        }
    }

    /// A pop-up box in pixels; its words come from the text layer.
    static func popupBox(on c: inout PixelBuffer) {
        let w = 112, h = 22, x = (W - w) / 2, y = 96
        c.fill(x, y, w, h, .ink)
        c.fill(x + 1, y + 1, w - 2, h - 2, .paper)
        c.fill(x + 2, y + h, w - 2, 1, .mid)
    }

    static let adShots: [Shot] = [
        Shot(start: 0, end: 3, flash: 0.1) { local, t, c in
            closeUp(.idle, .opossum, t, scale: local < 0.12 ? 3 : 4, centerX: 30, on: &c)
        },
        Shot(start: 3, end: 6.5) { _, t, c in scene(.idle, .opossum, t, on: &c) },
        Shot(start: 6.5, end: 10.5) { _, t, c in scene(.focus, .opossum, t, on: &c) },
        Shot(start: 10.5, end: 13.5) { local, t, c in
            scene(.focus, .opossum, t, on: &c)
            if local > 0.3 { popupBox(on: &c) }
        },
        Shot(start: 13.5, end: 16.5) { _, t, c in scene(.rest, .opossum, t, on: &c) },
        Shot(start: 16.5, end: 19.5) { _, t, c in scene(.celebrate, .opossum, t, on: &c) },
        Shot(start: 19.5, end: 21.7, flash: 0.1, shakeFrom: 0.5) { local, t, c in
            if local > 0.5 { scene(.drama(.playDead, revealed: false), .opossum, t, on: &c) }
            else { scene(.idle, .opossum, t, on: &c) }
        },
        Shot(start: 21.7, end: 24.0) { local, t, c in
            closeUp(.drama(.playDead, revealed: true), .opossum, t, scale: local < 0.12 ? 2 : 3, centerX: 32, on: &c)
        },
        Shot(start: 24.0, end: 26.4, flash: 0.08) { local, t, c in
            let pals: [Animal] = [.raccoon, .fox, .mouse]
            scene(.idle, pals[min(2, Int(local / 0.8))], t, on: &c)
        },
        Shot(start: 26.4, end: 27.9, theme: { local in palettes[Int(local / 0.13) % palettes.count] }) { local, t, c in
            scene(.focus, .opossum, t, dark: palettes[Int(local / 0.13) % palettes.count].isDark, on: &c)
        },
        Shot(start: 27.9, end: 30, flash: 0.08) { local, t, c in
            scene(.celebrate, .opossum, t, on: &c)
            let logo = Sprites.silhouette.scaled(2)
            c.draw(logo, at: (W - logo.width) / 2, 18 - (local < 0.12 ? 4 : 0))
        },
    ]

    static func adLabels(_ t: Double) -> [Label] {
        func head(_ s: String, _ at: Double, y: CGFloat = 250, size: CGFloat = 104) -> Label { Label(text: s, y: y, size: size, start: at) }
        func sub(_ s: String, _ at: Double, y: CGFloat = 420) -> Label { Label(text: s, y: y, size: 64, start: at, heavy: false) }
        func clock(_ seconds: Double) -> Label {
            let s = Int(seconds.rounded(.up))
            return Label(text: String(format: "%02d:%02d", s / 60, s % 60), y: 1350, size: 120, start: 0)
        }
        switch t {
        case ..<3:
            return [head("¿Te cuesta concentrarte?", 0.15, y: 280, size: 116)]
        case ..<6.5:
            return [head("Conocé a Oppo", 3.0), sub("una zarigüeya pixel art que vive en la barra de menú de tu Mac", 3.5, y: 400)]
        case ..<10.5:
            return [head("Iniciá un pomodoro", 6.5), sub("y Oppo trabaja con vos", 7.0),
                    clock(max(0, 25 * 60 * (1 - (t - 6.5) / 4)))]
        case ..<13.5:
            var l = [head("Te avisa cuando termina", 10.5), sub("con un sonidito y un aviso", 11.0, y: 560)]
            if t > 10.8 { l.append(Label(text: "¡Pomodoro terminado!", y: 822, size: 54, start: 10.8)) }
            if Int((t - 10.5) * 4) % 2 == 0 || t > 11.5 { l.append(clock(0)) }
            return l
        case ..<16.5:
            return [head("Descansá", 13.5), sub("Oppo también se toma su siestita", 14.0)]
        case ..<19.5:
            return [head("Cumplí tu meta del día", 16.5), sub("y Oppo lo festeja con vos", 17.0, y: 560)]
        case ..<21.7:
            return [head("¿Y si no la cumplís?", 19.5), sub("Oppo no lo soporta…", 20.0, y: 560)]
        case ..<24.0:
            return [head("¡Tranqui! Se hace el muerto", 21.7), sub("es una zarigüeya, ¿qué esperabas?", 22.2, y: 560)]
        case ..<26.4:
            let pals: [Animal] = [.raccoon, .fox, .mouse]
            let a = pals[min(2, Int((t - 24.0) / 0.8))]
            return [head("Desbloqueá amigos", 24.0), sub("manteniendo tu racha", 24.4, y: 560),
                    Label(text: a.name.capitalized, y: 1350, size: 90, start: 24.0 + Double(min(2, Int((t - 24.0) / 0.8))) * 0.8)]
        case ..<27.9:
            return [head("12 paletas de colores", 26.4)]
        default:
            var l = [Label(text: "Pomo Oppo", y: 420, size: 120, start: 27.9),
                     Label(text: "Gratis para Mac", y: 580, size: 60, start: 28.1, heavy: false)]
            if Int((t - 27.9) * 3) % 3 != 2 { l.append(Label(text: "Link en la bio", y: 1350, size: 78, start: 28.3)) }
            return l
        }
    }

    static let adCues: [(Double, Sfx)] = [
        (0.0, .start), (3.0, .reveal), (6.5, .start), (10.8, .complete), (13.5, .click),
        (16.5, .goal), (20.0, .drama), (21.7, .reveal), (24.0, .unlock), (24.8, .click), (25.6, .click),
        (27.9, .cycle),
    ] + (0..<11).map { (26.4 + Double($0) * 0.13, Sfx.click) }

    // MARK: Drawing helpers

    /// Centered lines, spaced a bit wider than in the app so accents have room.
    static func text(_ lines: [String], y: Int, scale: Int, tone: Tone = .ink, on c: inout PixelBuffer) {
        for (i, line) in lines.enumerated() {
            var b = PixelFont.render([PixelFont.normalize(line)], align: .center, tone: tone)
            let top = b.height - PixelFont.glyphHeight  // room taken by accents above the letters
            b = b.scaled(scale)
            c.draw(b, at: (W - b.width) / 2, y + i * 12 * scale - top * scale)
        }
    }

    /// Text with a drop shadow in the mid tone, so it pops.
    static func bold(_ lines: [String], y: Int, scale k: Int, on c: inout PixelBuffer) {
        let d = max(1, k / 2)
        for (i, line) in lines.enumerated() {
            var b = PixelFont.render([PixelFont.normalize(line)], align: .center, tone: .ink)
            let top = b.height - PixelFont.glyphHeight
            b = b.scaled(k)
            if b.width + d > W - 4 { print("  warning: \"\(line)\" is too wide for the frame") }
            let x = (W - b.width) / 2, yy = y + i * 12 * k - top * k
            c.draw(b, at: x + d, yy + d, as: .mid)
            c.draw(b, at: x, yy)
        }
    }

    /// The scene zoomed in, centered on scene column `centerX`.
    static func closeUp(_ mood: Mood, _ animal: Animal, _ t: Double, scale: Int, centerX: Int, dark: Bool = false, on c: inout PixelBuffer) {
        let s = SceneBuilder.build(mood: mood, animal: animal, frame: Int(t * 5), hour: 12, dark: dark).scaled(scale)
        let bottom = 100 + 64  // the desk stays where it is in the normal shots
        c.draw(s, at: W / 2 - centerX * scale, bottom - s.height)
    }

    static func caption(_ lines: [String], on c: inout PixelBuffer) {
        text(lines, y: 30, scale: 2, on: &c)
    }

    static func scene(_ mood: Mood, _ animal: Animal, _ t: Double, dark: Bool = false, on c: inout PixelBuffer) {
        let s = SceneBuilder.build(mood: mood, animal: animal, frame: Int(t * 5), hour: 12, dark: dark).scaled(2)
        c.draw(s, at: (W - s.width) / 2, 100)
    }

    static func timer(_ seconds: Double, on c: inout PixelBuffer) {
        let s = Int(seconds.rounded(.up))
        text([String(format: "%02d:%02d", s / 60, s % 60)], y: 168, scale: 2, on: &c)
    }

    static func popup(_ lines: [String], on c: inout PixelBuffer) {
        let body = PixelFont.render(lines.map(PixelFont.normalize), align: .center, tone: .ink)
        let w = body.width + 12, h = body.height + 10
        let x = (W - w) / 2, y = 98
        c.fill(x, y, w, h, .ink)
        c.fill(x + 1, y + 1, w - 2, h - 2, .paper)
        c.fill(x + 2, y + h, w - 2, 1, .mid)  // a little shadow
        c.draw(body, at: x + 6, y + 5)
    }

    // MARK: Rendering

    static func frame(at t: Double) -> (PixelBuffer, Theme) {
        let shot = shots.last { t >= $0.start } ?? shots[0]
        var canvas = PixelBuffer(width: W, height: H, fill: .paper)
        let local = t - shot.start
        shot.draw(local, t, &canvas)
        if let from = shot.shakeFrom, local >= from, local < from + 0.6 {
            let k = Int((local - from) * 30)
            let dx = [2, -2, 1, -1, 2, 0, -1, 1, 0][k % 9], dy = [1, -1, 0, 1, -1, 0][k % 6]
            var moved = PixelBuffer(width: W, height: H, fill: .paper)
            moved.draw(canvas, at: dx, dy)
            canvas = moved
        }
        if local < shot.flash {
            for y in 0..<H { for x in 0..<W {
                canvas[x, y] = canvas[x, y] == .ink ? .paper : (canvas[x, y] == .paper ? .ink : canvas[x, y])
            } }
        }
        return (canvas, shot.theme(local))
    }

    /// Key frames as PNGs, to check the layout quickly.
    static func stills(_ dir: URL) {
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for t in stride(from: 0.5, to: duration, by: 1.0) {
            let (c, theme) = frame(at: t)
            try? c.pngData(scale: 3, theme: theme)?.write(to: dir.appendingPathComponent(String(format: "t%04.1f.png", t)))
        }
    }

    static func run(output: URL) {
        let tmp = FileManager.default.temporaryDirectory
        let videoURL = tmp.appendingPathComponent("pomo-promo-video.mov")
        let audioURL = tmp.appendingPathComponent("pomo-promo-audio.wav")
        try? FileManager.default.removeItem(at: videoURL)
        try? FileManager.default.removeItem(at: output)

        writeVideo(to: videoURL)
        try! wav(mixAudio()).write(to: audioURL)
        mux(video: videoURL, audio: audioURL, to: output)
        print("Wrote \(output.path)")
    }

    static func writeVideo(to url: URL) {
        let outW = W * S, outH = H * S
        let writer = try! AVAssetWriter(outputURL: url, fileType: .mov)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: outW, AVVideoHeightKey: outH,
            AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 10_000_000],
        ])
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: outW, kCVPixelBufferHeightKey as String: outH,
        ])
        writer.add(input)
        writer.startWriting()
        writer.startSession(atSourceTime: .zero)

        let frames = Int(duration * Double(fps))
        for f in 0..<frames {
            while !input.isReadyForMoreMediaData { Thread.sleep(forTimeInterval: 0.002) }
            var pb: CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &pb)
            guard let buffer = pb else { continue }
            CVPixelBufferLockBaseAddress(buffer, [])
            let base = CVPixelBufferGetBaseAddress(buffer)!.assumingMemoryBound(to: UInt8.self)
            render(at: Double(f) / Double(fps), into: base, stride: CVPixelBufferGetBytesPerRow(buffer))
            CVPixelBufferUnlockBaseAddress(buffer, [])
            adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(f), timescale: CMTimeScale(fps)))
            if f % 150 == 0 { print("  frame \(f)/\(frames)") }
        }
        input.markAsFinished()
        let done = DispatchSemaphore(value: 0)
        writer.finishWriting { done.signal() }
        done.wait()
    }

    /// One full-size BGRA frame: the pixel canvas scaled up, then the readable text layer.
    static func render(at t: Double, into base: UnsafeMutablePointer<UInt8>, stride: Int) {
        let outW = W * S, outH = H * S
        let (canvas, theme) = frame(at: t)
        let paper = theme.rgb(.paper)
        for y in 0..<H {
            let row = base + y * S * stride
            for x in 0..<W {
                let c = canvas[x, y].map(theme.rgb) ?? paper
                for k in 0..<S {
                    let p = row + (x * S + k) * 4
                    p[0] = c.b; p[1] = c.g; p[2] = c.r; p[3] = 255
                }
            }
            for k in 1..<S { memcpy(row + k * stride, row, outW * 4) }
        }
        guard labels != nil || pictures != nil, let ctx = CGContext(
            data: base, width: outW, height: outH, bitsPerComponent: 8, bytesPerRow: stride,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        ) else { return }
        ctx.translateBy(x: 0, y: CGFloat(outH))
        ctx.scaleBy(x: 1, y: -1)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)
        func color(_ tone: Tone, _ alpha: CGFloat) -> NSColor {
            let c = theme.rgb(tone)
            return NSColor(srgbRed: CGFloat(c.r) / 255, green: CGFloat(c.g) / 255, blue: CGFloat(c.b) / 255, alpha: alpha)
        }
        for p in pictures?(t) ?? [] where t >= p.start {
            let k = min(1, (t - p.start) / 0.2)
            let ease = 1 - pow(1 - k, 3)
            let r = p.rect.offsetBy(dx: 0, dy: CGFloat(1 - ease) * 60)
            NSGraphicsContext.current?.imageInterpolation = p.crisp ? .none : .high
            let shadow = NSBezierPath(roundedRect: r.offsetBy(dx: 10, dy: 14), xRadius: 28, yRadius: 28)
            color(.mid, 0.9 * CGFloat(ease)).setFill(); shadow.fill()
            NSGraphicsContext.saveGraphicsState()
            let clip = NSBezierPath(roundedRect: r, xRadius: 28, yRadius: 28)
            clip.addClip()
            p.image.draw(in: r, from: .zero, operation: .sourceOver, fraction: CGFloat(ease), respectFlipped: true, hints: nil)
            NSGraphicsContext.restoreGraphicsState()
            clip.lineWidth = 8
            color(.ink, CGFloat(ease)).setStroke(); clip.stroke()
        }
        var previousBottom: CGFloat = 0
        for l in labels?(t) ?? [] {
            var font0 = NSFont.systemFont(ofSize: l.size, weight: l.heavy ? .heavy : .semibold)
            if let d = font0.fontDescriptor.withDesign(.rounded), let f = NSFont(descriptor: d, size: l.size) { font0 = f }
            let para0 = NSMutableParagraphStyle(); para0.alignment = .center; para0.lineHeightMultiple = 0.95
            let y = l.follows ? previousBottom + 22 : l.y
            let height = NSAttributedString(string: l.text, attributes: [.font: font0, .paragraphStyle: para0])
                .boundingRect(with: CGSize(width: CGFloat(outW) - 140, height: 900), options: .usesLineFragmentOrigin).height
            previousBottom = y + height
            guard t >= l.start else { continue }
            var l = l
            l.y = y
            let p = min(1, (t - l.start) / 0.15)
            let ease = 1 - pow(1 - p, 3)  // pops up into place
            var font = NSFont.systemFont(ofSize: l.size, weight: l.heavy ? .heavy : .semibold)
            if let d = font.fontDescriptor.withDesign(.rounded), let f = NSFont(descriptor: d, size: l.size) { font = f }
            let para = NSMutableParagraphStyle()
            para.alignment = .center
            para.lineHeightMultiple = 0.95
            let rect = CGRect(x: 70, y: l.y + CGFloat(1 - ease) * 40, width: CGFloat(outW) - 140, height: 900)
            func draw(_ tone: Tone, _ offset: CGFloat) {
                NSAttributedString(string: l.text, attributes: [
                    .font: font, .paragraphStyle: para, .foregroundColor: color(tone, CGFloat(ease)),
                ]).draw(with: rect.offsetBy(dx: offset * 0.6, dy: offset), options: .usesLineFragmentOrigin)
            }
            if l.heavy { draw(.mid, max(5, l.size * 0.07)) }
            draw(.ink, 0)
        }
        NSGraphicsContext.restoreGraphicsState()
    }

    /// Full-size frames as PNGs (with the text layer), to check a cut.
    static func fullStills(_ dir: URL, every step: Double) {
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let outW = W * S, outH = H * S
        var t = 0.5
        while t < duration {
            let data = UnsafeMutablePointer<UInt8>.allocate(capacity: outW * outH * 4)
            render(at: t, into: data, stride: outW * 4)
            let ctx = CGContext(data: data, width: outW, height: outH, bitsPerComponent: 8, bytesPerRow: outW * 4,
                                space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
            let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
            try? rep.representation(using: .png, properties: [:])?.write(to: dir.appendingPathComponent(String(format: "t%04.1f.png", t)))
            data.deallocate()
            t += step
        }
    }

    // MARK: Audio

    static let rate = 44_100

    /// The app's sound effects on top of a soft chiptune loop.
    static func mixAudio() -> [Float] {
        var mix = [Float](repeating: 0, count: Int(duration * Double(rate)))
        // Background music, from the title card on.
        let music = chiptuneLoop(from: musicFrom, to: duration)
        var voice = [Float](repeating: 0, count: mix.count)
        if let v = voiceOver {
            let start = Int(v.at * Double(rate))  // negative: the recording's first moments are skipped
            for (i, s) in loadVoice(v.url).enumerated() where start + i >= 0 && start + i < voice.count { voice[start + i] = s }
        }
        let hasVoice = voiceOver != nil
        // Under a voice the music sits low and ducks a bit more while someone is speaking.
        var env: Float = 0, duck: Float = 1
        let envRelease = Float(exp(-1 / (0.4 * Double(rate)))), duckSmooth = Float(exp(-1 / (0.12 * Double(rate))))
        for (i, v) in music.enumerated() where i < mix.count {
            var g: Float = 1
            if hasVoice {
                let a = abs(voice[i]); env = a > env ? a : env * envRelease
                duck = duckSmooth * duck + (1 - duckSmooth) * (env > 0.05 ? 0.45 : 1)
                g = 0.32 * duck
            }
            if !noMusic { mix[i] += v * g }
        }
        for (at, sfx) in cues {
            let samples = decode(Chiptune.shared.render(sfx))
            let gain: Float = (sfx == .click ? 0.25 : 0.85) * (hasVoice ? 0.35 : 1)
            let start = Int(at * Double(rate))
            for (i, v) in samples.enumerated() where start + i < mix.count { mix[start + i] += v * gain }
        }
        for i in 0..<mix.count { mix[i] += voice[i] }
        let peak = mix.map(abs).max() ?? 1
        // A voice on its own is only turned up as a whole (like the volume knob): its loudest peak reaches -0.9 dB.
        return mix.map { $0 / (noMusic ? max(peak, 1e-6) : max(peak, 1)) * 0.9 }
    }

    /// A gentle loop: square-wave arpeggios over a triangle bass (C - Am - F - G).
    static func chiptuneLoop(from: Double, to: Double) -> [Float] {
        var out = [Float](repeating: 0, count: Int(to * Double(rate)))
        let chords: [[Double]] = [[261.6, 329.6, 392.0], [220.0, 261.6, 329.6], [174.6, 220.0, 261.6], [196.0, 246.9, 293.7]]
        let step = hype ? 0.125 : 0.15  // seconds per arpeggio note
        var t = from
        var n = 0
        while t < to {
            let chord = chords[(n / 8) % 4]
            let freq = chord[n % 3] * 2
            let bass = chord[0] / 2
            let s0 = Int(t * Double(rate)), len = Int(step * Double(rate))
            for i in 0..<len where s0 + i < out.count {
                let tt = Double(i) / Double(rate)
                let env = Float(exp(-tt * 9))
                let sq: Float = (tt * freq).truncatingRemainder(dividingBy: 1) < 0.25 ? 1 : -1
                let ph = (Double(s0 + i) / Double(rate) * bass).truncatingRemainder(dividingBy: 1)
                let tri = Float(4 * abs(ph - 0.5) - 1)
                let fadeOut = Float(min(1, (to - Double(s0 + i) / Double(rate)) / 1.5))
                let fadeIn = Float(min(1, (Double(s0 + i) / Double(rate) - from) / 0.5))
                out[s0 + i] += (sq * env * 0.07 + tri * 0.06) * fadeOut * fadeIn
                if hype && n % 4 == 0 && tt < 0.12 {  // a kick on every beat: a falling sine thump
                    let f = 150 * exp(-tt * 30) + 45
                    out[s0 + i] += Float(sin(2 * .pi * f * tt) * exp(-tt * 28)) * 0.22 * fadeOut
                }
            }
            t += step
            n += 1
        }
        return out
    }

    /// The app's 8-bit 22 kHz WAVs, as floats at 44.1 kHz.
    static func decode(_ wav: Data) -> [Float] {
        let pcm = wav.dropFirst(44)
        var out: [Float] = []
        out.reserveCapacity(pcm.count * 2)
        for b in pcm {
            let v = (Float(b) - 128) / 128
            out.append(v); out.append(v)
        }
        return out
    }

    static func wav(_ samples: [Float]) -> Data {
        var d = Data()
        func u32(_ v: Int) { withUnsafeBytes(of: UInt32(v).littleEndian) { d.append(contentsOf: $0) } }
        func u16(_ v: Int) { withUnsafeBytes(of: UInt16(v).littleEndian) { d.append(contentsOf: $0) } }
        d.append(contentsOf: Array("RIFF".utf8)); u32(36 + samples.count * 2)
        d.append(contentsOf: Array("WAVEfmt ".utf8)); u32(16); u16(1); u16(1)
        u32(rate); u32(rate * 2); u16(2); u16(16)
        d.append(contentsOf: Array("data".utf8)); u32(samples.count * 2)
        for s in samples {
            let v = Int16(max(-1, min(1, s)) * 32_000)
            withUnsafeBytes(of: v.littleEndian) { d.append(contentsOf: $0) }
        }
        return d
    }

    static func mux(video: URL, audio: URL, to output: URL) {
        let comp = AVMutableComposition()
        let v = AVURLAsset(url: video), a = AVURLAsset(url: audio)
        let range = CMTimeRange(start: .zero, duration: CMTime(seconds: duration, preferredTimescale: 600))
        let vt = comp.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
        try! vt.insertTimeRange(range, of: v.tracks(withMediaType: .video)[0], at: .zero)
        let at = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
        try! at.insertTimeRange(range, of: a.tracks(withMediaType: .audio)[0], at: .zero)
        let export = AVAssetExportSession(asset: comp, presetName: AVAssetExportPresetHighestQuality)!
        export.outputURL = output
        export.outputFileType = .mp4
        let done = DispatchSemaphore(value: 0)
        export.exportAsynchronously { done.signal() }
        done.wait()
        if let e = export.error { print("Export failed: \(e)") }
    }
}

extension PixelBuffer {
    /// Each pixel becomes a k x k block.
    func scaled(_ k: Int) -> PixelBuffer {
        guard k > 1 else { return self }
        var out = PixelBuffer(width: width * k, height: height * k)
        for y in 0..<height * k {
            for x in 0..<width * k { out[x, y] = self[x / k, y / k] }
        }
        return out
    }
}
#endif
