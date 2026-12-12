#if DEBUG
import AppKit
import SwiftUI

/// `--demo <dir>`: images for a demo video (CapCut): Oppo in every mood, the stats filling up over a few days,
/// and the palettes. Uses its own settings ("pomo-demo"), never the user's data. Vertical 1080x1920.
@MainActor
enum DemoShots {
    static let suite = "pomo-demo"

    static func run(_ root: URL, language: String = "es") {
        let fm = FileManager.default
        func dir(_ name: String) -> URL {
            let d = root.appendingPathComponent(name)
            try? fm.createDirectory(at: d, withIntermediateDirectories: true)
            return d
        }
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        func engine() -> TimerEngine {
            let e = TimerEngine(defaults: defaults, runsTimer: false)
            e.onboarded = true; e.language = language; e.paletteID = "oppo"
            return e
        }
        func put(daysAgo: Int, minutes: Double, pomodoros: Int) {
            let date = Calendar.current.date(byAdding: .day, value: -daysAgo, to: Date())!
            defaults.set(try! JSONEncoder().encode(DayRecord(focusSeconds: minutes * 60, pomodoros: pomodoros)),
                         forKey: "day." + TimerEngine.key(for: date))
        }

        // 1. Oppo in every mood: clean (just Oppo) and inside the app.
        let moods = dir("1-oppo")
        let list: [(String, Mood)] = [("1-normal", .idle), ("2-trabajando", .focus), ("3-durmiendo", .rest),
                                      ("4-muerto", .drama(.playDead, revealed: false)), ("5-guinando-el-ojo", .drama(.playDead, revealed: true)),
                                      ("6-festejando", .celebrate)]
        let e0 = engine()
        for (name, mood) in list {
            for (suffix, theme) in [("claro", Theme.light), ("oscuro", Theme.dark)] {
                var b = PixelBuffer(width: 135, height: 240, fill: .paper)
                let s = SceneBuilder.build(mood: mood, animal: .opossum, frame: 6, hour: 12, dark: theme.isDark).scaled(2)
                b.draw(s, at: (135 - s.width) / 2, 80)
                try? b.pngData(scale: 8, theme: theme)?.write(to: moods.appendingPathComponent("\(name)-\(suffix).png"))
            }
            e0.previewMood = mood
            let isDrama: Bool = { if case .drama = mood { return true } else { return false } }()
            let view = isDrama ? AnyView(DramaView(engine: e0)) : AnyView(TimerTab(engine: e0))
            write(view, e0, moods.appendingPathComponent("\(name)-en-la-app.png"))
        }

        // 2. The stats filling up: day 1, day 3, a full week, twelve days.
        let stats = dir("2-estadisticas")
        let stages: [(String, [(Int, Double, Int)])] = [
            ("1-primer-dia", [(0, 25, 1)]),
            ("2-tres-dias", [(2, 50, 2), (1, 25, 1), (0, 75, 3)]),
            ("3-semana-completa", (0..<7).map { ($0, Double([50, 125, 25, 100, 75, 125, 50][$0]), [2, 5, 1, 4, 3, 5, 2][$0]) }),
            ("4-doce-dias", (0..<12).map { ($0, Double([50, 125, 25, 100, 75, 125, 50, 75, 25, 125, 100, 50][$0]), [2, 5, 1, 4, 3, 5, 2, 3, 1, 5, 4, 2][$0]) }),
        ]
        for (name, days) in stages {
            defaults.removePersistentDomain(forName: suite)
            for (ago, minutes, pomos) in days { put(daysAgo: ago, minutes: minutes, pomodoros: pomos) }
            let e = engine()
            write(AnyView(StatsTab(engine: e)), e, stats.appendingPathComponent("\(name)-semana.png"))
            write(AnyView(StatsTab(engine: e, month: true)), e, stats.appendingPathComponent("\(name)-mes.png"))
        }

        // 3. The palettes: the timer in each one, and all twelve together.
        let pals = dir("3-paletas")
        defaults.removePersistentDomain(forName: suite)
        let ep = engine()
        for (i, t) in Theme.all.enumerated() {
            ep.paletteID = t.id
            write(AnyView(TimerTab(engine: ep)), ep, pals.appendingPathComponent(String(format: "%02d-%@.png", i + 1, t.name.lowercased())))
        }
        try? PromoAssets.paletteGrid()?.write(to: pals.appendingPathComponent("00-las-12-paletas.png"))

        defaults.removePersistentDomain(forName: suite)
        print("Wrote the demo images to \(root.path)")
    }

    /// A screen of the app at 3x, centered on a 1080x1920 background in the palette's paper color.
    static func write(_ view: AnyView, _ engine: TimerEngine, _ url: URL) {
        let theme = Theme.all.first { $0.id == engine.paletteID } ?? .light
        let r = ImageRenderer(content: ThemedRoot(engine: engine) {
            view.padding(.horizontal, 20).padding(.vertical, 16).frame(width: contentWidth + 40)
        })
        r.scale = 3
        guard let shot = r.cgImage,
              let ctx = CGContext(data: nil, width: 1080, height: 1920, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return }
        let p = theme.rgb(.paper)
        ctx.setFillColor(CGColor(srgbRed: CGFloat(p.r) / 255, green: CGFloat(p.g) / 255, blue: CGFloat(p.b) / 255, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: 1080, height: 1920))
        ctx.interpolationQuality = .none
        let w = CGFloat(shot.width), h = CGFloat(shot.height)
        let k = min(1, 1080 / w, 1800 / h)
        ctx.draw(shot, in: CGRect(x: (1080 - w * k) / 2, y: (1920 - h * k) / 2, width: w * k, height: h * k))
        if let img = ctx.makeImage() {
            try? NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])?.write(to: url)
        }
    }
}
#endif
