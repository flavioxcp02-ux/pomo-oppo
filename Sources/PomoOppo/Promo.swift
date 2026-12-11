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

    static func select(_ name: String) {
        switch name {
        case "productive":
            shots = productiveShots; cues = productiveCues; duration = 29.5; musicFrom = 0
        default:
            shots = dramaShots; cues = dramaCues; duration = 26; musicFrom = 7.2
        }
    }

    // MARK: Timeline

    /// One shot of the video: when it plays, and what it draws (given the time inside the shot).
    struct Shot {
        let start: Double
        let end: Double
        var theme: (Double) -> Theme = { _ in .light }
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
        shot.draw(t - shot.start, t, &canvas)
        return (canvas, shot.theme(t - shot.start))
    }

    /// Key frames as PNGs, to check the layout quickly.
    static func stills(_ dir: URL) {
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for t in stride(from: 1.0, to: duration, by: 2.4) {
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
            let (canvas, theme) = frame(at: Double(f) / Double(fps))
            var pb: CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &pb)
            guard let buffer = pb else { continue }
            CVPixelBufferLockBaseAddress(buffer, [])
            let base = CVPixelBufferGetBaseAddress(buffer)!.assumingMemoryBound(to: UInt8.self)
            let stride = CVPixelBufferGetBytesPerRow(buffer)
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
            CVPixelBufferUnlockBaseAddress(buffer, [])
            adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(f), timescale: CMTimeScale(fps)))
            if f % 150 == 0 { print("  frame \(f)/\(frames)") }
        }
        input.markAsFinished()
        let done = DispatchSemaphore(value: 0)
        writer.finishWriting { done.signal() }
        done.wait()
    }

    // MARK: Audio

    static let rate = 44_100

    /// The app's sound effects on top of a soft chiptune loop.
    static func mixAudio() -> [Float] {
        var mix = [Float](repeating: 0, count: Int(duration * Double(rate)))
        // Background music, from the title card on.
        let music = chiptuneLoop(from: musicFrom, to: duration)
        for (i, v) in music.enumerated() where i < mix.count { mix[i] += v }
        for (at, sfx) in cues {
            let samples = decode(Chiptune.shared.render(sfx))
            let gain: Float = sfx == .click ? 0.25 : 0.85
            let start = Int(at * Double(rate))
            for (i, v) in samples.enumerated() where start + i < mix.count { mix[start + i] += v * gain }
        }
        let peak = mix.map(abs).max() ?? 1
        return mix.map { $0 / max(peak, 1) * 0.9 }
    }

    /// A gentle loop: square-wave arpeggios over a triangle bass (C - Am - F - G).
    static func chiptuneLoop(from: Double, to: Double) -> [Float] {
        var out = [Float](repeating: 0, count: Int(to * Double(rate)))
        let chords: [[Double]] = [[261.6, 329.6, 392.0], [220.0, 261.6, 329.6], [174.6, 220.0, 261.6], [196.0, 246.9, 293.7]]
        let step = 0.15  // seconds per arpeggio note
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
