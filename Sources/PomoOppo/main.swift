import AppKit
import SwiftUI

/// Builds the app icon: the opossum silhouette on a pixel-rounded tile (32 x 32).
func appIconBuffer() -> PixelBuffer {
    var b = PixelBuffer(width: 32, height: 32)
    let insets = [3, 2, 1]  // pixel-rounded corners
    for y in 1...30 {
        let fromEdge = min(y - 1, 30 - y)
        let inset = fromEdge < insets.count ? insets[fromEdge] : 0
        b.fill(1 + inset, y, 30 - 2 * inset, 1, .ink)
        if fromEdge >= 1 {
            let inner = fromEdge - 1 < insets.count ? max(insets[fromEdge - 1], inset) : inset
            b.fill(2 + inner, y, 28 - 2 * inner, 1, .paper)
        }
    }
    b.fill(3, 24, 26, 1, .mid)  // ground
    b.draw(Sprites.silhouette, at: 3, 9)
    return b
}

let args = CommandLine.arguments

// `PomoOppo --icon <dir.iconset>` writes the app icon images (used by build.sh).
#if DEBUG
/// `--selftest`: simulates progress in throwaway storage and checks that every pal unlocks on time.
if args.contains("--selftest") {
    Chiptune.muted = true
    var failures = 0
    func check(_ ok: Bool, _ what: String) {
        print(ok ? "  ok   \(what)" : "  FAIL \(what)")
        if !ok { failures += 1 }
    }
    /// One reused scratch domain, wiped before each scenario (and at the end).
    let suite = "PomoOppo.selftest"
    func freshDefaults() -> UserDefaults {
        let d = UserDefaults(suiteName: suite)!
        d.removePersistentDomain(forName: suite)
        return d
    }
    func put(_ d: UserDefaults, daysAgo: Int, focusMinutes: Double, pomodoros: Int = 0) {
        let date = Calendar.current.date(byAdding: .day, value: -daysAgo, to: Date())!
        let rec = DayRecord(focusSeconds: focusMinutes * 60, pomodoros: pomodoros)
        d.set(try! JSONEncoder().encode(rec), forKey: "day." + TimerEngine.key(for: date))
    }
    func finishFocus(_ e: TimerEngine) {
        e.start(); e.testFinishPhase()
        if e.phase != .focus { e.skip() }  // straight back to focus
    }

    print("Fresh install")
    var d = freshDefaults()
    var e = TimerEngine(defaults: d, runsTimer: false)
    check(e.unlocked == [.opossum], "only Oppo at the start")
    e.choose(.fox)
    check(e.animal == .opossum, "a locked pal can't be picked")

    print("Rocco: 10 pomodoros")
    for i in 1...10 {
        finishFocus(e)
        if i == 9 { check(!e.unlocked.contains(.raccoon), "still locked after 9") }
    }
    check(e.today.pomodoros == 10, "10 pomodoros counted today")
    check(e.unlocked.contains(.raccoon), "unlocked after the 10th")
    check(e.hasNewPal, "PALS tab flags the new pal")
    e.choose(.raccoon)
    check(e.animal == .raccoon, "an unlocked pal can be picked")

    print("Pomodoros add up across days")
    d = freshDefaults()
    put(d, daysAgo: 3, focusMinutes: 50, pomodoros: 4)
    put(d, daysAgo: 1, focusMinutes: 75, pomodoros: 5)
    e = TimerEngine(defaults: d, runsTimer: false)
    check(!e.unlocked.contains(.raccoon), "locked at 9 over two days")
    finishFocus(e)
    check(e.unlocked.contains(.raccoon), "unlocked with the 10th, today")

    print("Skipping doesn't count")
    d = freshDefaults(); e = TimerEngine(defaults: d, runsTimer: false)
    for _ in 1...12 { e.start(); e.skip() }
    check(e.today.pomodoros == 0 && !e.unlocked.contains(.raccoon), "skipped sessions earn nothing")

    print("Fenn: goal hit on 3 days (not in a row)")
    d = freshDefaults()
    put(d, daysAgo: 9, focusMinutes: 130)
    put(d, daysAgo: 5, focusMinutes: 30)   // missed
    put(d, daysAgo: 4, focusMinutes: 125)
    e = TimerEngine(defaults: d, runsTimer: false)
    check(!e.unlocked.contains(.fox), "locked with 2 goal days")
    e.testAddFocus(119 * 60)
    check(!e.unlocked.contains(.fox), "still locked 1 minute short today")
    e.testAddFocus(60)
    check(e.unlocked.contains(.fox), "unlocked the moment today's goal is hit")
    check(e.today.celebrated, "today counts as celebrated")

    print("Nibbles: 5-day streak")
    d = freshDefaults()
    for ago in 1...4 { put(d, daysAgo: ago, focusMinutes: 120) }
    e = TimerEngine(defaults: d, runsTimer: false)
    check(e.streak == 4, "streak is 4 coming into today (got \(e.streak))")
    check(!e.unlocked.contains(.mouse), "locked at 4")
    e.testAddFocus(120 * 60)
    check(e.streak == 5, "streak is 5 after today (got \(e.streak))")
    check(e.unlocked.contains(.mouse), "unlocked on day 5")

    print("A broken streak doesn't unlock")
    d = freshDefaults()
    for ago in [1, 2, 4, 5, 6] { put(d, daysAgo: ago, focusMinutes: 120) }   // gap 3 days ago
    e = TimerEngine(defaults: d, runsTimer: false)
    check(e.lifetimeStats().bestStreak == 3, "best streak 3 (got \(e.lifetimeStats().bestStreak))")
    check(!e.unlocked.contains(.mouse), "Nibbles stays locked")
    check(e.unlocked.contains(.fox), "but 5 goal days unlock Fenn")

    print("Unlocks are kept")
    d = freshDefaults(); e = TimerEngine(defaults: d, runsTimer: false)
    for _ in 1...10 { finishFocus(e) }
    e.saveToday()
    let again = TimerEngine(defaults: d, runsTimer: false)
    check(again.unlocked.contains(.raccoon), "Rocco is still there after a relaunch")
    check(again.today.pomodoros == 10, "today's pomodoros are still there")

    print("RESET takes back the unfinished pomodoro's time")
    d = freshDefaults(); e = TimerEngine(defaults: d, runsTimer: false)
    finishFocus(e)
    e.testAddFocus(25 * 60)             // a finished pomodoro's time
    e.start(); e.testTickFocus(10 * 60)  // 10 minutes into the next one
    check(e.today.focusSeconds == 35 * 60, "35 minutes before reset")
    e.reset()
    check(e.today.focusSeconds == 25 * 60, "back to 25: only the unfinished session is removed")
    check(e.week(offset: 0).first { $0.isToday }!.record.focusSeconds == 25 * 60, "STATS agrees")
    check(e.today.pomodoros == 1, "finished pomodoros stay")
    e.reset()
    check(e.today.focusSeconds == 25 * 60, "a second reset removes nothing more")
    e.start(); e.testTickFocus(3 * 60); e.skip(); e.reset()
    check(e.today.focusSeconds == 28 * 60, "a skipped session keeps its time")

    print("RESET after the goal was met in that session")
    d = freshDefaults(); e = TimerEngine(defaults: d, runsTimer: false)
    e.testAddFocus(110 * 60)
    e.start(); e.testTickFocus(15 * 60)
    check(e.today.celebrated, "goal met mid-session")
    e.reset()
    check(e.today.focusSeconds == 110 * 60 && !e.today.celebrated && e.streak == 0, "reset takes the goal back")
    check(TimerEngine(defaults: d, runsTimer: false).today.focusSeconds == 110 * 60, "and it's saved")

    print("Developer mode")
    d = freshDefaults(); e = TimerEngine(defaults: d, runsTimer: false)
    e.devMode = true; e.choose(.mouse)
    check(e.animal == .mouse, "can preview a locked pal")
    e.devMode = false
    check(e.animal == .opossum && e.unlocked == [.opossum], "turning it off restores real progress")

    print("Languages")
    let notPixel = ["n.", "tray.", "set.supportHelp", "set.shareHelp", "sig.write", "set.decrease", "set.increase", "set.prev", "set.next",
                    "timer.remaining", "art", "pal.label", "pal.locked", "stats.prev", "stats.next", "stats.chart", "stats.calendar"]
    var missing: Set<Character> = []
    for (key, row) in L10n.table {
        check(row.count == Lang.allCases.count, "\(key) has \(Lang.allCases.count) languages") ; if row.count != 3 { continue }
        if notPixel.contains(where: { key.hasPrefix($0) }) { continue }
        for text in row {
            let bare = text.replacingOccurrences(of: "\\{[a-z]+\\}", with: "", options: .regularExpression)
            for ch in bare.uppercased() where ch != " " && PixelFont.source[ch] == nil && !"….’“”".contains(ch) { missing.insert(ch) }
        }
    }
    for name in L10n.names.values { for ch in name where PixelFont.source[ch] == nil { missing.insert(ch) } }
    check(missing.isEmpty, "the pixel font can draw every text (missing: \(String(missing.sorted())))")
    d = freshDefaults(); e = TimerEngine(defaults: d, runsTimer: false)
    e.language = "es"
    check(Phase.focus.title == "ENFOQUE" && Animal.raccoon.species == "MAPACHE", "Spanish texts")
    e.language = "pt"
    check(Phase.shortBreak.title == "PAUSA CURTA" && Unlock.streak(5).text == "FAÇA UMA SEQUÊNCIA DE 5 DIAS", "Portuguese texts")
    e.language = "en"
    check(tr("timer.streak", ["n": 3]) == "STREAK 3", "English texts with a number")
    check(TimerEngine(defaults: d, runsTimer: false).language == "en", "the language is saved")
    e.language = "auto"
    check(L10n.lang == Lang.system, "AUTO follows the system language")

    print("Month calendar")
    d = freshDefaults()
    let cal = Calendar.current
    let dayOfMonth = cal.component(.day, from: Date())
    if dayOfMonth >= 3 {
        put(d, daysAgo: 1, focusMinutes: 120)   // goal met yesterday
        put(d, daysAgo: 2, focusMinutes: 25, pomodoros: 1)    // one pomodoro
    }
    e = TimerEngine(defaults: d, runsTimer: false)
    let m = e.month(offset: 0)
    check(m.days.count == cal.range(of: .day, in: .month, for: Date())!.count, "every day of this month")
    check(m.days.filter(\.isToday).count == 1 && m.days[dayOfMonth - 1].isToday, "today is marked")
    check(m.days.filter(\.isFuture).count == m.days.count - dayOfMonth, "later days are in the future")
    if dayOfMonth >= 3 {
        check(m.days[dayOfMonth - 2].record.focusSeconds == 120 * 60, "yesterday's focus is there")
        let met = m.days.filter { $0.record.focusSeconds >= e.goalSeconds }.count
        check(met == 1, "one day with the goal met")
        check(m.days.filter { $0.record.pomodoros >= 1 }.count == 1, "one day with a pomodoro (it fills its square)")
        let lead0 = (cal.component(.weekday, from: m.start) + 5) % 7
        let b = CalendarChart.build(days: m.days, lead: lead0)
        let slot = lead0 + dayOfMonth - 3, x = (slot % 7) * 18, y = 11 + (slot / 7) * 16
        check(b[x, y] == .ink && b[x + 8, y + 2] == .ink, "a day with one pomodoro is filled in")
    }
    let last = e.month(offset: -1)
    check(cal.component(.month, from: last.start) == cal.component(.month, from: cal.date(byAdding: .month, value: -1, to: Date())!),
          "last month")
    let lead = (cal.component(.weekday, from: m.start) + 5) % 7
    let chart = CalendarChart.build(days: m.days, lead: lead)
    check(chart.width == 124 && chart.height == 11 + ((lead + m.days.count + 6) / 7) * 16, "the calendar fits")

    UserDefaults.standard.removePersistentDomain(forName: suite)
    print(failures == 0 ? "\nAll checks passed." : "\n\(failures) check(s) FAILED.")
    exit(failures == 0 ? 0 : 1)
}
#endif

#if DEBUG
/// `--sounds <folder>`: writes every sound effect as a .wav file.
if let i = args.firstIndex(of: "--sounds"), args.count > i + 1 {
    let dir = URL(fileURLWithPath: args[i + 1])
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    for sfx in Sfx.allCases {
        try? Chiptune.shared.render(sfx).write(to: dir.appendingPathComponent("\(sfx).wav"))
    }
    exit(0)
}
#endif

#if DEBUG
if let i = args.firstIndex(of: "--site-data"), args.count > i + 1 {
    SiteExport.run(URL(fileURLWithPath: args[i + 1]))
    exit(0)
}
if let i = args.firstIndex(of: "--promo-stills"), args.count > i + 1 {
    Promo.select(args.count > i + 2 ? args[i + 2] : "drama")
    Promo.stills(URL(fileURLWithPath: args[i + 1]))
    exit(0)
}
#if DEBUG
if let i = args.firstIndex(of: "--music"), args.count > i + 2 {  // --music <out.f32> <seconds>: the promo chiptune bed, 44.1 kHz mono float
    Promo.hype = true
    let loop = Promo.chiptuneLoop(from: 0, to: Double(args[i + 2]) ?? 30)
    try? loop.withUnsafeBufferPointer { Data(buffer: $0) }.write(to: URL(fileURLWithPath: args[i + 1]))
    exit(0)
}
if let i = args.firstIndex(of: "--demo"), args.count > i + 1 {
    MainActor.assumeIsolated { DemoShots.run(URL(fileURLWithPath: args[i + 1])) }
    exit(0)
}
if let i = args.firstIndex(of: "--promo-week"), args.count > i + 1 {
    Promo.runWeekStills(URL(fileURLWithPath: args[i + 1]))
    exit(0)
}
if let i = args.firstIndex(of: "--promo-assets"), args.count > i + 1 {
    PromoAssets.run(URL(fileURLWithPath: args[i + 1]))
    exit(0)
}
#endif
if let i = args.firstIndex(of: "--itch-art"), args.count > i + 1 {
    SiteExport.runItch(URL(fileURLWithPath: args[i + 1]))
    exit(0)
}
if let i = args.firstIndex(of: "--app-data"), args.count > i + 1 {
    SiteExport.runApp(URL(fileURLWithPath: args[i + 1]))
    exit(0)
}

if let i = args.firstIndex(of: "--promo-frames"), args.count > i + 2 {
    Promo.select(args[i + 2])
    Promo.fullStills(URL(fileURLWithPath: args[i + 1]), every: 1.0)
    exit(0)
}

if let i = args.firstIndex(of: "--promo"), args.count > i + 1 {
    Promo.select(args.count > i + 2 ? args[i + 2] : "drama")
    Promo.run(output: URL(fileURLWithPath: args[i + 1]))
    exit(0)
}
#endif

if let i = args.firstIndex(of: "--icon"), args.count > i + 1 {
    let dir = URL(fileURLWithPath: args[i + 1])
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let icon = appIconBuffer()
    for size in [16, 32, 128, 256, 512] {
        for mult in [1, 2] {
            let px = size * mult
            let name = mult == 1 ? "icon_\(size)x\(size).png" : "icon_\(size)x\(size)@2x.png"
            try? icon.pngData(width: px, height: px, theme: .light)?.write(to: dir.appendingPathComponent(name))
        }
    }
    exit(0)
}

// `PomoOppo --snapshot <dir>` renders scenes and screens to PNGs (handy when drawing sprites).
if let i = args.firstIndex(of: "--snapshot") {
    let dir = URL(fileURLWithPath: args.count > i + 1 ? args[i + 1] : ".")
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    func write(_ data: Data?, _ name: String) { try? data?.write(to: dir.appendingPathComponent(name)) }

    let moods: [(String, Mood)] = [("idle", .idle), ("focus", .focus), ("rest", .rest), ("celebrate", .celebrate)]
        + DramaKind.allCases.flatMap { k in
            [("\(k.rawValue)-tragedy", Mood.drama(k, revealed: false)), ("\(k.rawValue)-reveal", Mood.drama(k, revealed: true))]
        }
    for (tname, theme) in [("light", Theme.light), ("dark", Theme.dark)] {
        for (name, mood) in moods {
            write(SceneBuilder.build(mood: mood, animal: .opossum, frame: 5, hour: 22, dark: theme.isDark).pngData(scale: 6, theme: theme), "\(tname)-\(name).png")
        }
        for f in [12, 28, 36, 52] {  // focus animation over time
            write(SceneBuilder.build(mood: .focus, animal: .opossum, frame: f, hour: 22, dark: theme.isDark).pngData(scale: 6, theme: theme), "\(tname)-focus-f\(f).png")
        }
        for a in Animal.allCases {
            write(SceneBuilder.build(mood: .focus, animal: a, frame: 5, hour: 12, dark: theme.isDark).pngData(scale: 6, theme: theme), "\(tname)-pal-\(a.rawValue).png")
        }
    }
    write(Sprites.silhouette.pngData(scale: 10, theme: .light), "silhouette.png")
    write(appIconBuffer().pngData(scale: 16, theme: .light), "app-icon.png")

    // Whole screens, rendered through SwiftUI.
    MainActor.assumeIsolated {
        let engine = TimerEngine.shared
        let shots: [(String, String, String)] = [("light", "oppo", "en"), ("dark", "coal", "en"), ("stone", "stone", "en"),
                                                  ("plum", "night", "en"), ("es", "oppo", "es"), ("pt", "coal", "pt")]
        for (tname, mode, language) in shots {
            engine.paletteID = mode
            engine.language = language
            engine.devMode = false
            let views: [(String, AnyView)] = [
                ("timer", AnyView(TimerTab(engine: engine))), ("stats", AnyView(StatsTab(engine: engine))),
                ("stats-month", AnyView(StatsTab(engine: engine, month: true))),
                ("pals", AnyView(PalsTab(engine: engine))), ("setup", AnyView(SetupTab(engine: engine))),
                ("setup-edited", AnyView(SetupTab(engine: engine) { $0.focusMinutes += 5 })),
                ("popup", AnyView(SessionEndView(engine: engine))),
                ("welcome", AnyView(WelcomeView(engine: engine))),
                ("whole", AnyView(PopoverView(engine: engine))),  // with the tab bar
            ]
            for (vname, v) in views {
                let framed = vname == "whole" ? AnyView(v) : AnyView(v.padding(.horizontal, 20).padding(.vertical, 16).frame(width: contentWidth + 40))
                let r = ImageRenderer(content: ThemedRoot(engine: engine) { framed })
                r.scale = 2
                if let cg = r.cgImage {
                    write(NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:]), "ui-\(tname)-\(vname).png")
                }
            }
        }
        engine.paletteID = "auto"
        engine.language = "auto"
        engine.devMode = false
    }
    print("Wrote snapshots to \(dir.path)")
    exit(0)
}

PomoOppoApp.main()
