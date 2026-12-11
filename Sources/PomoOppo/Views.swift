import SwiftUI
import ServiceManagement

let contentWidth: CGFloat = 256

func formatMinutes(_ seconds: Double) -> String {
    let m = Int(seconds) / 60
    return m >= 60 ? String(format: "%dH %02dM", m / 60, m % 60) : "\(m)M"
}

func caption(for mood: Mood, engine: TimerEngine) -> String {
    let name = engine.animal.name
    switch mood {
    case .idle:
        if engine.goalReached { return "Goal done. \(name) is proud of you!" }
        return engine.phase == .focus ? "\(name) is ready when you are." : "Break time. Start when ready."
    case .focus: return "Shh... \(name) is hard at work."
    case .rest: return "\(name) is napping."
    case .celebrate: return "Daily goal reached!"
    case .drama(let kind, let revealed): return revealed ? kind.reveal(engine.animal) : kind.tragedy(engine.animal)
    }
}

// MARK: - Menu bar

enum MenuIcon {
    private static let logo = Sprites.silhouette.templateImage(scale: 1)

    /// The silhouette logo, plus the countdown in pixel digits while a timer runs.
    static func image(time: String?) -> NSImage {
        guard let time else { return logo }
        let digits = PixelFont.render(time)
        let s: CGFloat = 1.5
        let sil = Sprites.silhouette
        let gap: CGFloat = 5
        let size = NSSize(width: CGFloat(sil.width) + gap + CGFloat(digits.width) * s, height: 16)
        let img = NSImage(size: size, flipped: true) { _ in
            NSColor.black.setFill()
            for y in 0..<sil.height {
                for x in 0..<sil.width where sil[x, y] != nil {
                    NSRect(x: CGFloat(x), y: CGFloat(y + 1), width: 1, height: 1).fill()
                }
            }
            let ox = CGFloat(sil.width) + gap
            for y in 0..<digits.height {
                for x in 0..<digits.width where digits[x, y] != nil {
                    NSRect(x: ox + CGFloat(x) * s, y: 3 + CGFloat(y) * s, width: s, height: s).fill()
                }
            }
            return true
        }
        img.isTemplate = true
        return img
    }
}

struct MenuBarLabel: View {
    @ObservedObject var engine: TimerEngine

    var body: some View {
        Image(nsImage: MenuIcon.image(time: engine.runState == .idle ? nil : engine.remainingText))
            .accessibilityLabel("Pomo Oppo")
    }
}

// MARK: - Scene

struct SceneView: View {
    let mood: Mood
    let animal: Animal
    var scale: CGFloat = 4
    @Environment(\.theme) private var theme

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.2)) { ctx in
            let frame = Int(ctx.date.timeIntervalSinceReferenceDate * 5)
            let hour = Calendar.current.component(.hour, from: ctx.date)
            PixelView(buffer: SceneBuilder.build(mood: mood, animal: animal, frame: frame, hour: hour, dark: theme.isDark),
                      scale: scale)
        }
        .accessibilityLabel("Pixel art of \(animal.name)")
    }
}

// MARK: - Popover

enum Tab: String, CaseIterable { case timer = "TIMER", stats = "STATS", pals = "PALS", setup = "SETUP" }

struct PopoverView: View {
    @ObservedObject var engine: TimerEngine
    @State private var tab: Tab = .timer
    @Environment(\.theme) private var theme

    var body: some View {
        if engine.onboarded {
            tabs
        } else {
            WelcomeView(engine: engine)
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                .frame(width: contentWidth + 40)
        }
    }

    private var tabs: some View {
        VStack(spacing: 14) {
            HStack(spacing: 0) {
                ForEach(Tab.allCases, id: \.self) { t in
                    Button {
                        tab = t
                        if t == .pals { engine.hasNewPal = false }
                    } label: {
                        VStack(spacing: 4) {
                            PixelText(t == .pals && engine.hasNewPal ? "PALS*" : t.rawValue, scale: 1.5)
                            Rectangle().fill(tab == t ? theme.color(.ink) : .clear).frame(width: 20, height: 2)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PixelLinkStyle(dimmed: tab != t))
                }
            }

            switch tab {
            case .timer: TimerTab(engine: engine)
            case .stats: StatsTab(engine: engine)
            case .pals: PalsTab(engine: engine)
            case .setup: SetupTab(engine: engine)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .frame(width: contentWidth + 40)
    }
}

struct TimerTab: View {
    @ObservedObject var engine: TimerEngine

    var body: some View {
        VStack(spacing: 14) {
            SceneView(mood: engine.mood, animal: engine.animal)
            if engine.devMode { DevBar(engine: engine) }
            PixelText(caption(for: engine.mood, engine: engine), scale: 1.5, width: contentWidth)
                .frame(height: 30, alignment: .top)

            if engine.drama?.revealed == true {
                Button { engine.dismissDrama() } label: { PixelText("PHEW. OKAY!") }
                    .buttonStyle(PixelPrimaryStyle())
            }

            VStack(spacing: 8) {
                PixelText(engine.phase.title, scale: 1.5, tone: .mid)
                PixelText(engine.remainingText, scale: 6)
                    .accessibilityLabel("\(engine.remainingText) remaining")
                HStack(spacing: 5) {
                    let every = max(engine.longBreakEvery, 1)
                    ForEach(0..<every, id: \.self) { i in
                        PixelView(buffer: i < engine.cycleCount % every ? Sprites.dotFull : Sprites.dotEmpty, scale: 1.5)
                    }
                }
            }

            HStack(spacing: 6) {
                Button(action: engine.reset) { PixelText("RESET", scale: 1.5) }
                    .buttonStyle(PixelLinkStyle(dimmed: true))
                Button(action: engine.toggle) {
                    PixelText(engine.runState == .running ? "PAUSE" : "START").frame(width: 64)
                }
                .buttonStyle(PixelPrimaryStyle())
                .keyboardShortcut(.space, modifiers: [])
                Button(action: engine.skip) { PixelText("SKIP", scale: 1.5) }
                    .buttonStyle(PixelLinkStyle(dimmed: true))
            }

            VStack(spacing: 6) {
                HStack {
                    PixelText("TODAY", scale: 1.5)
                    Spacer()
                    PixelText("\(formatMinutes(engine.today.focusSeconds)) / \(formatMinutes(engine.goalSeconds))", scale: 1.5)
                }
                PixelProgress(value: engine.goalProgress)
                HStack {
                    PixelText("STREAK \(engine.streak)", scale: 1.5, tone: .mid)
                    Spacer()
                    PixelText(engine.goalReached ? "GOAL MET" : "CHECK \(engine.deadlineText)", scale: 1.5, tone: .mid)
                }
            }
        }
    }
}

// MARK: - Stats

struct StatsTab: View {
    @ObservedObject var engine: TimerEngine
    @State private var offset = 0

    var body: some View {
        let days = engine.week(offset: offset)
        let total = days.reduce(0) { $0 + $1.record.focusSeconds }
        let pomos = days.reduce(0) { $0 + $1.record.pomodoros }
        let met = days.filter { $0.record.focusSeconds >= engine.goalSeconds }.count
        let elapsed = offset < 0 ? 7 : (days.firstIndex { $0.isToday } ?? 6) + 1
        let life = engine.lifetimeStats()

        VStack(spacing: 14) {
            HStack {
                Button { offset -= 1 } label: { PixelText("<", scale: 1.5) }
                    .buttonStyle(PixelLinkStyle(dimmed: true))
                    .accessibilityLabel("Previous week")
                Spacer()
                PixelText(offset == 0 ? "THIS WEEK" : weekLabel(days.first!.date, days.last!.date), scale: 1.5)
                Spacer()
                Button { offset += 1 } label: { PixelText(">", scale: 1.5) }
                    .buttonStyle(PixelLinkStyle(dimmed: true))
                    .disabled(offset >= 0)
                    .opacity(offset >= 0 ? 0 : 1)
                    .accessibilityLabel("Next week")
            }

            PixelView(buffer: StatsChart.build(days: days, goalSeconds: engine.goalSeconds), scale: 1.8)
                .accessibilityLabel("Focus time per day")

            VStack(spacing: 10) {
                row("TOTAL", formatMinutes(total))
                row("DAILY AVG", formatMinutes(total / Double(max(elapsed, 1))))
                row("GOALS MET", "\(met)/7")
                row("POMODOROS", "\(pomos)")
                Spacer().frame(height: 4)
                row("ALL TIME", formatMinutes(life.focusSeconds), dim: true)
                row("BEST STREAK", "\(life.bestStreak)", dim: true)
            }
        }
    }

    private func row(_ l: String, _ r: String, dim: Bool = false) -> some View {
        HStack {
            PixelText(l, scale: 1.5, tone: dim ? .mid : .ink)
            Spacer()
            PixelText(r, scale: 1.5, tone: dim ? .mid : .ink)
        }
    }

    private func weekLabel(_ a: Date, _ b: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "MMM d"
        return "\(f.string(from: a)) - \(f.string(from: b))"
    }
}

// MARK: - Pals

struct PalsTab: View {
    @ObservedObject var engine: TimerEngine
    @Environment(\.theme) private var theme

    var body: some View {
        let stats = engine.lifetimeStats()
        LazyVGrid(columns: [GridItem(.fixed(120), spacing: 16), GridItem(.fixed(120))], spacing: 18) {
            ForEach(Animal.allCases) { a in
                card(a, stats: stats)
            }
        }
    }

    private func card(_ a: Animal, stats: LifetimeStats) -> some View {
        let isOpen = engine.unlocked.contains(a) || engine.devMode
        let selected = engine.animal == a
        let progress = a.unlock.progress(stats)
        var portrait = SceneBuilder.standing(a, eyes: isOpen ? .open : .closed)
        if theme.isDark { portrait = portrait.swappingInkAndPaper() }
        return Button {
            engine.choose(a)
        } label: {
            VStack(spacing: 6) {
                PixelView(buffer: portrait, scale: 2.5, tint: isOpen ? nil : .mid).frame(height: 44, alignment: .bottom)
                PixelText(isOpen ? a.name : "???", scale: 1.5, tone: isOpen ? .ink : .mid)
                Rectangle().fill(selected ? theme.color(.ink) : .clear).frame(width: 20, height: 2)
                if !isOpen {
                    PixelText("\(a.unlock.text) \(progress.done)/\(progress.needed)", scale: 1.5, width: 116, tone: .mid)
                }
            }
            .frame(width: 120, height: 124, alignment: .top)
        }
        .buttonStyle(PixelLinkStyle())
        .disabled(!isOpen)
        .accessibilityLabel(isOpen ? "\(a.name) the \(a.species)" : "Locked. \(a.unlock.text)")
    }
}

// MARK: - Settings

/// The settings SETUP edits. Changes stay here until APPLY copies them to the engine.
struct SettingsDraft: Equatable {
    var focusMinutes, shortBreakMinutes, longBreakMinutes, longBreakEvery: Int
    var dailyGoalMinutes, deadlineMinutes: Int
    var autoStartNext, soundsOn, endPopup: Bool

    init(_ e: TimerEngine) {
        focusMinutes = e.focusMinutes; shortBreakMinutes = e.shortBreakMinutes
        longBreakMinutes = e.longBreakMinutes; longBreakEvery = e.longBreakEvery
        dailyGoalMinutes = e.dailyGoalMinutes; deadlineMinutes = e.deadlineMinutes
        autoStartNext = e.autoStartNext; soundsOn = e.soundsOn; endPopup = e.endPopup
    }

    func apply(to e: TimerEngine) {
        e.focusMinutes = focusMinutes; e.shortBreakMinutes = shortBreakMinutes
        e.longBreakMinutes = longBreakMinutes; e.longBreakEvery = longBreakEvery
        e.dailyGoalMinutes = dailyGoalMinutes; e.deadlineMinutes = deadlineMinutes
        e.autoStartNext = autoStartNext; e.soundsOn = soundsOn; e.endPopup = endPopup
    }
}

struct SetupTab: View {
    @ObservedObject var engine: TimerEngine
    @State private var draft: SettingsDraft

    /// `preview` edits the draft up front (used by `--snapshot` to show unsaved changes).
    init(engine: TimerEngine, preview: ((inout SettingsDraft) -> Void)? = nil) {
        self.engine = engine
        var d = SettingsDraft(engine)
        preview?(&d)
        _draft = State(initialValue: d)
    }

    private var hasChanges: Bool { draft != SettingsDraft(engine) }
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    /// Developer mode is hidden in release builds: hold Option while opening SETUP to reveal it.
    @State private var showDevOption: Bool = {
        #if DEBUG
        return true
        #else
        return NSEvent.modifierFlags.contains(.option)
        #endif
    }()

    var body: some View {
        VStack(spacing: 6) {
            PixelStepper("FOCUS", value: $draft.focusMinutes, range: 5...120, step: 5) { "\($0)M" }
            PixelStepper("SHORT BREAK", value: $draft.shortBreakMinutes, range: 5...60, step: 5) { "\($0)M" }
            PixelStepper("LONG BREAK", value: $draft.longBreakMinutes, range: 5...90, step: 5) { "\($0)M" }
            PixelStepper("LONG EVERY", value: $draft.longBreakEvery, range: 2...12) { "\($0)" }
            PixelStepper("DAILY GOAL", value: $draft.dailyGoalMinutes, range: 15...960, step: 15) {
                formatMinutes(Double($0 * 60))
            }
            PixelStepper("CHECK AT", value: $draft.deadlineMinutes, range: 0...(24 * 60 - 15), step: 15) {
                String(format: "%02d:%02d", $0 / 60, $0 % 60)
            }
            PaletteRow(paletteID: $engine.paletteID)
                .padding(.bottom, 6)
            PixelCheckbox(label: "AUTO-START NEXT", isOn: $draft.autoStartNext)
            PixelCheckbox(label: "8-BIT SOUNDS", isOn: $draft.soundsOn)
            PixelCheckbox(label: "POP-UP WHEN DONE", isOn: $draft.endPopup)
            HStack {
                Spacer()
                Button { draft.apply(to: engine) } label: { PixelText("APPLY", scale: 1.5) }
                    .buttonStyle(PixelPrimaryStyle())
                    .disabled(!hasChanges)
                    .opacity(hasChanges ? 1 : 0.5)
                    .keyboardShortcut(.return, modifiers: [])
            }
            .padding(.vertical, 6)
            PixelCheckbox(label: "LAUNCH AT LOGIN", isOn: $launchAtLogin)
                .disabled(!Notifier.isBundledApp)
                .onChange(of: launchAtLogin) { on in
                    do {
                        if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                    } catch {
                        launchAtLogin = SMAppService.mainApp.status == .enabled
                    }
                }
            if showDevOption || engine.devMode {
                PixelCheckbox(label: "DEVELOPER MODE", isOn: $engine.devMode)
            }
            if engine.devMode {
                PixelText("ALL PALS UNLOCKED FOR PREVIEW. USE THE DEV BAR ON TIMER.", scale: 1, width: contentWidth, align: .leading, tone: .mid)
            }
            HStack {
                if Links.supportURL != nil {
                    Button { Links.open(Links.supportURL) } label: { PixelText("SUPPORT OPPO ♥", scale: 1.5) }
                        .buttonStyle(PixelLinkStyle(dimmed: true))
                        .help("Oppo is free. If it helps you study, you can buy its maker a coffee.")
                }
                Spacer()
                Button {
                    engine.saveToday()
                    NSApp.terminate(nil)
                } label: { PixelText("QUIT", scale: 1.5) }
                    .buttonStyle(PixelLinkStyle(dimmed: true))
            }
            .padding(.top, 8)
            SignatureView()
                .padding(.top, 10)
        }
    }
}

/// A small signature at the very bottom of SETUP: version, author and a clickable e-mail.
struct SignatureView: View {
    var body: some View {
        VStack(spacing: 4) {
            PixelText(["POMO OPPO", Links.appVersion.map { "V" + $0 }].compactMap { $0 }.joined(separator: " ")
                      + " - BY \(Links.authorName)", scale: 1, tone: .mid)
            Button { Links.open(Links.emailURL) } label: { PixelText(Links.authorEmail, scale: 1, tone: .mid) }
                .buttonStyle(.plain)
                .onHover { inside in if inside { NSCursor.pointingHand.push() } else { NSCursor.pop() } }
                .help("Write to \(Links.authorName)")
                .accessibilityLabel("E-mail \(Links.authorName)")
        }
        .frame(maxWidth: .infinity)
    }
}

/// Shown the first time the app opens.
struct WelcomeView: View {
    @ObservedObject var engine: TimerEngine

    var body: some View {
        VStack(spacing: 14) {
            SceneView(mood: .idle, animal: .opossum)
            PixelText("HI! I'M OPPO.")
            VStack(alignment: .leading, spacing: 10) {
                step("1", "SET A DAILY GOAL AND A CHECK TIME IN SETUP.")
                step("2", "PRESS START. I'LL WORK RIGHT NEXT TO YOU.")
                step("3", "MISS YOUR GOAL BY CHECK TIME AND... SOMETHING DRAMATIC HAPPENS TO ME.")
                step("*", "KEEP IT UP TO UNLOCK NEW PALS!")
            }
            Button {
                engine.onboarded = true
                Chiptune.shared.play(.start)
            } label: { PixelText("LET'S GO!") }
                .buttonStyle(PixelPrimaryStyle())
                .padding(.top, 4)
        }
    }

    private func step(_ n: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            PixelText(n, scale: 1.5, tone: .mid)
            PixelText(text, scale: 1.5, width: contentWidth - 20, align: .leading)
        }
    }
}

/// "PALETTE   < NAME >" with a swatch of its three colors.
struct PaletteRow: View {
    @Binding var paletteID: String

    private var ids: [String] { ["auto"] + Theme.all.map(\.id) }

    var body: some View {
        let i = ids.firstIndex(of: paletteID) ?? 0
        let current = Theme.all.first { $0.id == paletteID }
        VStack(spacing: 6) {
            HStack(spacing: 0) {
                PixelText("PALETTE", scale: 1.5)
                Spacer(minLength: 4)
                Button { paletteID = ids[(i - 1 + ids.count) % ids.count] } label: { PixelText("<", scale: 1.5) }
                    .buttonStyle(PixelLinkStyle(dimmed: true))
                    .accessibilityLabel("Previous palette")
                PixelText(current?.name ?? "AUTO", scale: 1.5).frame(width: 86)
                Button { paletteID = ids[(i + 1) % ids.count] } label: { PixelText(">", scale: 1.5) }
                    .buttonStyle(PixelLinkStyle(dimmed: true))
                    .accessibilityLabel("Next palette")
            }
            HStack(spacing: 4) {
                Spacer()
                ForEach(current.map { [$0] } ?? [Theme.light, Theme.dark]) { t in
                    HStack(spacing: 0) {
                        ForEach([t.ink, t.mid, t.paper], id: \.self) { c in
                            Rectangle().fill(c.color).frame(width: 12, height: 8)
                        }
                    }
                    .padding(2)
                    .background(NotchedRect().fill(t.ink.color))
                }
            }
        }
    }
}

/// Developer shortcuts on the TIMER tab: switch pals and preview every animation.
struct DevBar: View {
    @ObservedObject var engine: TimerEngine

    var body: some View {
        VStack(spacing: 2) {
            HStack(spacing: 0) {
                Button { cyclePal(-1) } label: { PixelText("<", scale: 1.5) }
                    .buttonStyle(PixelLinkStyle(dimmed: true))
                Spacer()
                PixelText("DEV: \(engine.animal.name)", scale: 1.5, tone: .mid)
                Spacer()
                Button { cyclePal(1) } label: { PixelText(">", scale: 1.5) }
                    .buttonStyle(PixelLinkStyle(dimmed: true))
            }
            HStack(spacing: 0) {
                mood("IDLE", nil)
                mood("FOCUS", .focus)
                mood("REST", .rest)
                mood("PARTY", .celebrate)
                Button { engine.previewDrama() } label: { PixelText("DRAMA", scale: 1) }
                    .buttonStyle(PixelLinkStyle(dimmed: true))
                    .frame(maxWidth: .infinity)
                Button { engine.previewEndPopup() } label: { PixelText("DONE", scale: 1) }
                    .buttonStyle(PixelLinkStyle(dimmed: true))
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private func mood(_ label: String, _ m: Mood?) -> some View {
        Button { engine.previewMood = m } label: { PixelText(label, scale: 1) }
            .buttonStyle(PixelLinkStyle(dimmed: engine.previewMood != m))
            .frame(maxWidth: .infinity)
    }

    private func cyclePal(_ step: Int) {
        let all = Animal.allCases
        let i = all.firstIndex(of: engine.animal) ?? 0
        engine.choose(all[(i + step + all.count) % all.count])
    }
}

// MARK: - Drama window

struct DramaView: View {
    @ObservedObject var engine: TimerEngine

    var body: some View {
        VStack(spacing: 16) {
            SceneView(mood: engine.mood, animal: engine.animal, scale: 5)
            PixelText(caption(for: engine.mood, engine: engine), width: 300)
                .frame(height: 64, alignment: .top)
            Button { engine.dismissDrama() } label: { PixelText("PHEW. OKAY!") }
                .buttonStyle(PixelPrimaryStyle())
                .opacity(engine.drama?.revealed == true ? 1 : 0)
                .disabled(engine.drama?.revealed != true)
        }
        .padding(.horizontal, 20)
        .padding(.top, 34)
        .padding(.bottom, 20)
    }
}

/// The little always-on-top "session done" window.
struct SessionEndView: View {
    @ObservedObject var engine: TimerEngine

    private var focusDone: Bool { engine.justFinished == .focus }
    /// The break after this focus session. In a preview the timer is still on focus, so work it out.
    private var nextBreak: Phase {
        if engine.phase != .focus { return engine.phase }
        return (engine.cycleCount + 1) % max(engine.longBreakEvery, 1) == 0 ? .longBreak : .shortBreak
    }

    var body: some View {
        VStack(spacing: 10) {
            SceneView(mood: focusDone ? .rest : .focus, animal: engine.animal, scale: 3)
            PixelText(focusDone ? (engine.phase == .longBreak ? "CYCLE COMPLETE!" : "POMODORO DONE!") : "BREAK'S OVER!")
            PixelText(focusDone
                      ? "NICE WORK. TIME FOR A \(formatMinutes(engine.duration(for: nextBreak))) \(nextBreak.title)."
                      : "\(engine.animal.name) IS BACK AT THE DESK. READY?",
                      scale: 1.5, width: 230, tone: .mid)
            HStack(spacing: 16) {
                Button { engine.dismissEndPopup(startNext: false) } label: { PixelText("LATER", scale: 1.5) }
                    .buttonStyle(PixelLinkStyle(dimmed: true))
                if engine.runState == .running {
                    Button { engine.dismissEndPopup(startNext: false) } label: { PixelText("OK", scale: 1.5) }
                        .buttonStyle(PixelPrimaryStyle())
                } else {
                    Button { engine.dismissEndPopup(startNext: true) } label: {
                        PixelText(focusDone ? "START BREAK" : "START FOCUS", scale: 1.5)
                    }
                    .buttonStyle(PixelPrimaryStyle())
                }
            }
            .padding(.top, 2)
        }
        .padding(16)
        .frame(width: 270)
    }
}

final class SessionEndWindowController {
    static let shared = SessionEndWindowController()
    private var window: NSPanel?

    /// Floats above every app and Space, without stealing keyboard focus.
    func show(engine: TimerEngine) {
        if window == nil {
            let w = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 270, height: 200),
                            styleMask: [.nonactivatingPanel, .titled, .fullSizeContentView],
                            backing: .buffered, defer: false)
            w.titlebarAppearsTransparent = true
            w.titleVisibility = .hidden
            w.isReleasedWhenClosed = false
            w.level = .statusBar
            w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            w.isMovableByWindowBackground = true
            w.hidesOnDeactivate = false
            let host = NSHostingView(rootView: ThemedRoot(engine: engine) { SessionEndView(engine: engine) }.ignoresSafeArea())
            w.contentView = host
            w.setContentSize(host.fittingSize)
            window = w
        }
        if let w = window, let screen = NSScreen.main {
            let f = screen.visibleFrame
            w.setFrameOrigin(NSPoint(x: f.maxX - w.frame.width - 16, y: f.maxY - w.frame.height - 12))
            w.orderFrontRegardless()
        }
    }

    func close() { window?.orderOut(nil) }
}

final class DramaWindowController {
    static let shared = DramaWindowController()
    private var window: NSWindow?

    func show(engine: TimerEngine) {
        if window == nil {
            let w = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 360, height: 380),
                            styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
            w.titlebarAppearsTransparent = true
            w.titleVisibility = .hidden
            w.isReleasedWhenClosed = false
            w.level = .floating
            let root = ThemedRoot(engine: engine) { DramaView(engine: engine) }.ignoresSafeArea()
            w.contentView = NSHostingView(rootView: root)
            window = w
        }
        window?.center()
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func close() { window?.orderOut(nil) }
}
