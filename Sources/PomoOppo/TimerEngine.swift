import Foundation
import AppKit

enum Phase: String {
    case focus, shortBreak, longBreak

    var title: String { tr("phase." + rawValue) }
}

enum RunState { case idle, running, paused }

struct DramaState: Equatable {
    var kind: DramaKind
    var revealed = false
}

/// What happened on one calendar day.
struct DayRecord: Codable {
    var focusSeconds: Double = 0
    var pomodoros = 0
    var celebrated = false
    var dramaShown = false
}

/// The Pomodoro timer, daily goal, pals and the dramatic moments.
final class TimerEngine: ObservableObject {
    static let shared = TimerEngine()

    private let defaults: UserDefaults
    private let runsTimer: Bool

    // MARK: Settings (saved automatically)

    @Published var focusMinutes: Int { didSet { save(focusMinutes, "focusMinutes"); refreshIdleDuration() } }
    @Published var shortBreakMinutes: Int { didSet { save(shortBreakMinutes, "shortBreakMinutes"); refreshIdleDuration() } }
    @Published var longBreakMinutes: Int { didSet { save(longBreakMinutes, "longBreakMinutes"); refreshIdleDuration() } }
    @Published var longBreakEvery: Int { didSet { save(longBreakEvery, "longBreakEvery") } }
    @Published var dailyGoalMinutes: Int { didSet { save(dailyGoalMinutes, "dailyGoalMinutes") } }
    /// Minutes after midnight when the goal is checked.
    @Published var deadlineMinutes: Int { didSet { save(deadlineMinutes, "deadlineMinutes") } }
    @Published var autoStartNext: Bool { didSet { save(autoStartNext, "autoStartNext") } }
    /// Shows a small always-on-top window (and repeats the sound) when a session ends.
    @Published var endPopup: Bool { didSet { save(endPopup, "endPopup") } }
    @Published var soundsOn: Bool { didSet { save(soundsOn, "soundsOn") } }
    /// "auto" (OPPO by day, COAL when macOS is dark) or a palette id from `Theme.all`.
    @Published var paletteID: String { didSet { save(paletteID, "paletteID") } }
    /// "auto" (the system's language) or a `Lang` code. Changes the app's texts right away.
    @Published var language: String {
        didSet {
            save(language, "language")
            L10n.lang = lang
        }
    }
    var lang: Lang { Lang(rawValue: language) ?? .system }
    /// Unlocks every pal for previewing (real progress is untouched) and shows animation previews.
    @Published var devMode: Bool {
        didSet {
            save(devMode, "devMode")
            if !devMode {
                previewMood = nil
                if !unlocked.contains(animal) { animal = .opossum }
            }
        }
    }
    @Published var previewMood: Mood?
    /// False until the welcome screen has been dismissed once.
    @Published var onboarded: Bool { didSet { save(onboarded, "onboarded") } }
    @Published var animal: Animal { didSet { save(animal.rawValue, "animal") } }

    // MARK: State

    @Published private(set) var phase: Phase = .focus
    @Published private(set) var runState: RunState = .idle
    @Published private(set) var remaining: TimeInterval = 0
    @Published private(set) var today = DayRecord()
    @Published private(set) var cycleCount = 0
    @Published private(set) var drama: DramaState?
    @Published private(set) var celebrating = false
    @Published private(set) var unlocked: Set<Animal> = [.opossum]
    @Published var hasNewPal = false
    /// The session that just ended, while its pop-up is showing.
    @Published private(set) var justFinished: Phase?

    private var dayKey = ""
    /// Focus time counted today by the current, unfinished focus session.
    private(set) var sessionFocusSeconds: Double = 0
    private var endDate: Date?
    private var lastTick = Date()
    private var lastDeadlineCheck = Date()
    private var unsavedTicks = 0
    private var timer: Timer?

    /// `defaults` and `runsTimer` exist so the self-test can drive a throwaway engine.
    init(defaults: UserDefaults = .standard, runsTimer: Bool = true) {
        self.defaults = defaults
        self.runsTimer = runsTimer
        defaults.register(defaults: [
            "focusMinutes": 25, "shortBreakMinutes": 5, "longBreakMinutes": 15, "longBreakEvery": 4,
            "dailyGoalMinutes": 120, "deadlineMinutes": 21 * 60, "autoStartNext": false, "soundsOn": true, "endPopup": true,
            "animal": "opossum", "devMode": false,
        ])
        // Durations move in steps of 5 minutes; older settings (e.g. 23) are rounded to fit.
        func five(_ key: String) -> Int { max(5, Int((Double(defaults.integer(forKey: key)) / 5).rounded()) * 5) }
        focusMinutes = five("focusMinutes")
        shortBreakMinutes = five("shortBreakMinutes")
        longBreakMinutes = five("longBreakMinutes")
        longBreakEvery = defaults.integer(forKey: "longBreakEvery")
        dailyGoalMinutes = defaults.integer(forKey: "dailyGoalMinutes")
        deadlineMinutes = defaults.integer(forKey: "deadlineMinutes")
        autoStartNext = defaults.bool(forKey: "autoStartNext")
        endPopup = defaults.bool(forKey: "endPopup")
        soundsOn = defaults.bool(forKey: "soundsOn")
        let legacy = ["light": "oppo", "dark": "coal"][defaults.string(forKey: "themeMode") ?? ""]
        paletteID = defaults.string(forKey: "paletteID") ?? legacy ?? "auto"
        language = defaults.string(forKey: "language") ?? "auto"
        devMode = defaults.bool(forKey: "devMode")
        onboarded = defaults.bool(forKey: "onboarded")
        animal = Animal(rawValue: defaults.string(forKey: "animal") ?? "") ?? .opossum
        let saved = (defaults.stringArray(forKey: "unlocked") ?? []).compactMap(Animal.init(rawValue:))
        unlocked = Set(saved).union([.opossum])

        L10n.lang = Lang(rawValue: language) ?? .system
        dayKey = Self.key(for: Date())
        today = loadRecord(dayKey)
        remaining = duration(for: .focus)
        checkUnlocks(announce: false)

        guard runsTimer else { return }
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.tick() }
        t.tolerance = 0.1
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    // MARK: Derived values

    var goalSeconds: Double { Double(dailyGoalMinutes * 60) }
    var goalReached: Bool { today.focusSeconds >= goalSeconds }
    var goalProgress: Double { min(1, today.focusSeconds / max(goalSeconds, 1)) }

    var mood: Mood {
        if let d = drama { return .drama(d.kind, revealed: d.revealed) }
        if let p = previewMood { return p }
        if celebrating { return .celebrate }
        switch (phase, runState) {
        case (.focus, .running): return .focus
        case (.shortBreak, .running), (.longBreak, .running): return .rest
        default: return .idle
        }
    }

    var remainingText: String {
        let s = Int(remaining.rounded(.up))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    var deadlineDate: Date {
        Calendar.current.startOfDay(for: Date()).addingTimeInterval(Double(deadlineMinutes * 60))
    }

    var deadlineText: String { String(format: "%02d:%02d", deadlineMinutes / 60, deadlineMinutes % 60) }

    /// Consecutive days (ending today or yesterday) where the goal was reached.
    var streak: Int {
        var count = goalReached ? 1 : 0
        var day = Calendar.current.date(byAdding: .day, value: -1, to: Date())!
        for _ in 0..<3650 {
            guard isGoalDay(loadRecord(Self.key(for: day))) else { break }
            count += 1
            day = Calendar.current.date(byAdding: .day, value: -1, to: day)!
        }
        return count
    }

    func duration(for phase: Phase) -> TimeInterval {
        switch phase {
        case .focus: Double(focusMinutes * 60)
        case .shortBreak: Double(shortBreakMinutes * 60)
        case .longBreak: Double(longBreakMinutes * 60)
        }
    }

    // MARK: Stats

    /// Monday-to-Sunday days of a week. `offset` 0 is this week, -1 last week, and so on.
    func week(offset: Int) -> [(date: Date, record: DayRecord, isToday: Bool)] {
        var cal = Calendar(identifier: .iso8601)
        cal.timeZone = .current
        let ref = cal.date(byAdding: .weekOfYear, value: offset, to: Date())!
        let start = cal.dateInterval(of: .weekOfYear, for: ref)!.start
        return (0..<7).map { i in
            let d = cal.date(byAdding: .day, value: i, to: start)!
            let k = Self.key(for: d)
            return (d, k == dayKey ? today : loadRecord(k), k == dayKey)
        }
    }

    /// Every day of a month, for the calendar. `offset` 0 is this month, -1 last month, and so on.
    func month(offset: Int) -> (start: Date, days: [(date: Date, record: DayRecord, isToday: Bool, isFuture: Bool)]) {
        let cal = Calendar.current
        let thisMonth = cal.dateInterval(of: .month, for: Date())!.start
        let start = cal.date(byAdding: .month, value: offset, to: thisMonth)!
        let count = cal.range(of: .day, in: .month, for: start)!.count
        let todayStart = cal.startOfDay(for: Date())
        let days = (0..<count).map { i -> (date: Date, record: DayRecord, isToday: Bool, isFuture: Bool) in
            let d = cal.date(byAdding: .day, value: i, to: start)!
            let k = Self.key(for: d)
            return (d, k == dayKey ? today : loadRecord(k), k == dayKey, d > todayStart)
        }
        return (start, days)
    }

    func lifetimeStats() -> LifetimeStats {
        var records: [String: DayRecord] = [:]
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix("day.") {
            records[String(key.dropFirst(4))] = loadRecord(String(key.dropFirst(4)))
        }
        records[dayKey] = today
        var s = LifetimeStats()
        var run = 0
        var previous: Date?
        let parser = DateFormatter()
        parser.locale = Locale(identifier: "en_US_POSIX")
        parser.dateFormat = "yyyy-MM-dd"
        for key in records.keys.sorted() {
            let r = records[key]!
            s.pomodoros += r.pomodoros
            s.focusSeconds += r.focusSeconds
            if r.pomodoros > 0 { s.studyDays += 1 }
            guard isGoalDay(r), let date = parser.date(from: key) else { run = 0; previous = nil; continue }
            s.goalDays += 1
            if let p = previous, Calendar.current.dateComponents([.day], from: p, to: date).day == 1 {
                run += 1
            } else {
                run = 1
            }
            previous = date
            s.bestStreak = max(s.bestStreak, run)
        }
        return s
    }

    private func isGoalDay(_ r: DayRecord) -> Bool { r.celebrated || r.focusSeconds >= goalSeconds }

    // MARK: Controls

    func start() {
        guard runState != .running else { return }
        if justFinished != nil, !autoStartNext {  // started from the menu bar: the pop-up has done its job
            justFinished = nil
            SessionEndWindowController.shared.close()
        }
        if remaining <= 0 { remaining = duration(for: phase) }
        endDate = Date().addingTimeInterval(remaining)
        lastTick = Date()
        runState = .running
        celebrating = false
        Chiptune.shared.play(.start)
    }

    func pause() {
        guard runState == .running, let end = endDate else { return }
        remaining = max(0, end.timeIntervalSinceNow)
        endDate = nil
        runState = .paused
        saveToday()
        Chiptune.shared.play(.pause)
    }

    func toggle() { runState == .running ? pause() : start() }

    /// Restarts the current session. During focus, the time it had added to TODAY (and STATS) is taken back.
    func reset() {
        endDate = nil
        runState = .idle
        remaining = duration(for: phase)
        guard sessionFocusSeconds > 0 else { return }
        today.focusSeconds = max(0, today.focusSeconds - sessionFocusSeconds)
        sessionFocusSeconds = 0
        if !goalReached {
            today.celebrated = false
            celebrating = false
        }
        saveToday()
    }

    /// Jumps to the next phase. Skipping a focus session doesn't count it as a pomodoro.
    func skip() {
        sessionFocusSeconds = 0  // skipped focus time still counts toward TODAY
        endDate = nil
        runState = .idle
        if phase == .focus {
            phase = (cycleCount + 1) % max(longBreakEvery, 1) == 0 ? .longBreak : .shortBreak
        } else {
            phase = .focus
        }
        remaining = duration(for: phase)
        saveToday()
    }

    func choose(_ a: Animal) {
        guard unlocked.contains(a) || devMode else { return }
        animal = a
    }

    func previewDrama() { triggerDrama() }

    /// Shows the end-of-focus pop-up and plays its sound once, without touching the timer.
    func previewEndPopup() {
        justFinished = .focus
        Chiptune.shared.play(.complete, loud: true)
        SessionEndWindowController.shared.show(engine: self)
    }

    #if DEBUG
    /// Self-test hooks: pretend `seconds` of focus passed, or that the current session ran out.
    func testAddFocus(_ seconds: Double) { today.focusSeconds += seconds; checkGoal() }
    /// Like `testAddFocus`, but as time ticked by in the running session.
    func testTickFocus(_ seconds: Double) { today.focusSeconds += seconds; sessionFocusSeconds += seconds; checkGoal() }
    func testFinishPhase() { completePhase() }
    #endif

    func dismissDrama() {
        drama = nil
        DramaWindowController.shared.close()
    }

    func saveToday() {
        unsavedTicks = 0
        if let data = try? JSONEncoder().encode(today) {
            defaults.set(data, forKey: "day." + dayKey)
        }
    }

    // MARK: Ticking

    private func tick() {
        let now = Date()
        rollDayIfNeeded(now)

        if runState == .running, let end = endDate {
            if phase == .focus {
                // Cap each step so time the Mac spent asleep isn't counted as focus.
                let step = min(max(0, now.timeIntervalSince(lastTick)), 5)
                today.focusSeconds += step
                sessionFocusSeconds += step
                unsavedTicks += 1
                if unsavedTicks >= 15 { saveToday() }
                checkGoal()
            }
            remaining = max(0, end.timeIntervalSince(now))
            if remaining <= 0 { completePhase() }
        }
        lastTick = now
        checkDeadline(now)
    }

    private func completePhase() {
        sessionFocusSeconds = 0
        endDate = nil
        let finished = phase
        if phase == .focus {
            today.pomodoros += 1
            cycleCount += 1
            phase = cycleCount % max(longBreakEvery, 1) == 0 ? .longBreak : .shortBreak
            Notifier.send(title: tr(phase == .longBreak ? "n.cycle" : "n.pomodoro"),
                          body: tr("n.pomodoroBody", ["break": phase.title.lowercased(), "name": animal.name.capitalized]))
            Chiptune.shared.play(phase == .longBreak ? .cycle : .complete, loud: true)
        } else {
            phase = .focus
            Notifier.send(title: tr("n.breakOver"), body: tr("n.breakOverBody", ["name": animal.name.capitalized]))
            Chiptune.shared.play(.breakOver, loud: true)
        }
        saveToday()
        remaining = duration(for: phase)
        runState = .idle
        checkUnlocks(announce: true)
        if autoStartNext { start() }
        if endPopup && runsTimer { announceEnd(of: finished) }
    }

    /// Pops up the "session done" window and repeats the sound a couple of times until it's dismissed.
    private func announceEnd(of finished: Phase) {
        justFinished = finished
        SessionEndWindowController.shared.show(engine: self)
        let sound: Sfx = finished == .focus ? (phase == .longBreak ? .cycle : .complete) : .breakOver
        for delay in [15.0, 35.0] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self, self.justFinished == finished, self.runState != .running || self.autoStartNext else { return }
                Chiptune.shared.play(sound, loud: true)
            }
        }
    }

    /// Closes the pop-up. `startNext` starts the session that comes next (break or focus).
    func dismissEndPopup(startNext: Bool) {
        justFinished = nil
        SessionEndWindowController.shared.close()
        if startNext && runState != .running { start() }
    }

    private func checkGoal() {
        guard !today.celebrated, goalReached else { return }
        today.celebrated = true
        saveToday()
        celebrating = true
        Chiptune.shared.play(.goal)
        Notifier.send(title: tr("n.goal"), body: tr("n.goalBody", ["name": animal.name.capitalized]))
        DispatchQueue.main.asyncAfter(deadline: .now() + 15) { [weak self] in self?.celebrating = false }
        checkUnlocks(announce: true)
    }

    private func checkUnlocks(announce: Bool) {
        let stats = lifetimeStats()
        let fresh = Animal.desktop.filter { !unlocked.contains($0) && $0.unlock.isMet(stats) }
        guard !fresh.isEmpty else { return }
        unlocked.formUnion(fresh)
        defaults.set(unlocked.map(\.rawValue), forKey: "unlocked")
        guard announce else { return }
        hasNewPal = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            Chiptune.shared.play(.unlock)
            for a in fresh {
                Notifier.send(title: tr("n.pal"), body: tr("n.palBody", ["name": a.name.capitalized, "species": a.species.lowercased()]))
            }
        }
    }

    /// Fires once, at the moment the deadline is crossed, if the goal isn't met.
    private func checkDeadline(_ now: Date) {
        defer { lastDeadlineCheck = now }
        let deadline = deadlineDate
        guard lastDeadlineCheck < deadline, now >= deadline,
              !goalReached, !today.dramaShown, drama == nil else { return }
        today.dramaShown = true
        saveToday()
        triggerDrama()
    }

    private func triggerDrama() {
        let kind = DramaKind.allCases.randomElement()!
        drama = DramaState(kind: kind)
        Chiptune.shared.play(.drama)
        Notifier.send(title: tr("n.drama", ["name": animal.name.capitalized]), body: kind.tragedy(animal))
        DramaWindowController.shared.show(engine: self)
        DispatchQueue.main.asyncAfter(deadline: .now() + 6) { [weak self] in
            guard let self, self.drama?.kind == kind else { return }
            self.drama?.revealed = true
            Chiptune.shared.play(.reveal)
        }
    }

    private func rollDayIfNeeded(_ now: Date) {
        let key = Self.key(for: now)
        guard key != dayKey else { return }
        saveToday()
        dayKey = key
        today = loadRecord(key)
        sessionFocusSeconds = 0  // yesterday's part of the session stays with yesterday
        cycleCount = 0
    }

    private func refreshIdleDuration() {
        if runState == .idle { remaining = duration(for: phase) }
    }

    // MARK: Storage

    private func save(_ value: Any, _ key: String) { defaults.set(value, forKey: key) }

    private func loadRecord(_ key: String) -> DayRecord {
        guard let data = defaults.data(forKey: "day." + key),
              let rec = try? JSONDecoder().decode(DayRecord.self, from: data) else { return DayRecord() }
        return rec
    }

    static func key(for date: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }
}
