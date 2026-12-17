// The Pomodoro timer, daily goal, pals and the dramatic moments.
// A faithful port of the Mac app's TimerEngine.swift. It has no Electron dependencies, so it can be
// tested with plain Node: storage, the clock, delays and side effects (sounds, windows) are injected.
"use strict";

const LANGS = ["en", "es", "pt"];

const DEFAULTS = {
  focusMinutes: 25, shortBreakMinutes: 5, longBreakMinutes: 15, longBreakEvery: 4,
  dailyGoalMinutes: 120, deadlineMinutes: 21 * 60, autoStartNext: false, soundsOn: true, endPopup: true,
  paletteID: "auto", language: "auto", devMode: false, onboarded: false, animal: "opossum",
};

const ANIMALS = [
  { id: "opossum", name: "OPPO", species: "OPOSSUM", unlock: { kind: "free", n: 1 } },
  { id: "raccoon", name: "ROCCO", species: "RACCOON", unlock: { kind: "pomodoros", n: 10 } },
  { id: "fox", name: "FENN", species: "FOX", unlock: { kind: "goalDays", n: 3 } },
  { id: "mouse", name: "NIBBLES", species: "MOUSE", unlock: { kind: "streak", n: 5 } },
  // Android only (premium in Google Play): the phone engine has them, Windows doesn't show them.
  // Premium pals have harder goals.
  { id: "capybara", name: "CAPI", species: "CAPYBARA", unlock: { kind: "pomodoros", n: 50 }, androidOnly: true },
  { id: "bunny", name: "POMPÓN", species: "BUNNY", unlock: { kind: "goalDays", n: 10 }, androidOnly: true },
  { id: "dachshund", name: "MOCHI", species: "DACHSHUND", unlock: { kind: "streak", n: 10 }, androidOnly: true },
  { id: "cat", name: "TIMBU", species: "CAT", unlock: { kind: "studyDays", n: 30 }, androidOnly: true },
];
const animalById = (id) => ANIMALS.find((a) => a.id === id) || ANIMALS[0];

function unlockProgress(u, s) {
  switch (u.kind) {
    case "free": return { done: 1, needed: 1 };
    case "pomodoros": return { done: Math.min(s.pomodoros, u.n), needed: u.n };
    case "goalDays": return { done: Math.min(s.goalDays, u.n), needed: u.n };
    case "studyDays": return { done: Math.min(s.studyDays || 0, u.n), needed: u.n };
    default: return { done: Math.min(s.bestStreak, u.n), needed: u.n };
  }
}

const DRAMA_KINDS = ["playDead"];
const cap = (name) => name[0] + name.slice(1).toLowerCase();

const pad = (n) => String(n).padStart(2, "0");
const dayKey = (d) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
const addDays = (d, n) => { const x = new Date(d); x.setDate(x.getDate() + n); return x; };
const startOfDay = (d) => new Date(d.getFullYear(), d.getMonth(), d.getDate());
/** Whole days between two "yyyy-mm-dd" keys (DST-safe). */
function daysBetween(a, b) {
  const [y1, m1, d1] = a.split("-").map(Number), [y2, m2, d2] = b.split("-").map(Number);
  return Math.round((Date.UTC(y2, m2 - 1, d2) - Date.UTC(y1, m1 - 1, d1)) / 86400000);
}
function formatMinutes(seconds) {
  const m = Math.floor(seconds / 60);
  return m >= 60 ? `${Math.floor(m / 60)}H ${pad(m % 60)}M` : `${m}M`;
}
const emptyDay = () => ({ focusSeconds: 0, pomodoros: 0, celebrated: false, dramaShown: false });

class Engine {
  /**
   * @param {object} o
   * @param {{load: () => object|null, save: (data: object) => void}} o.store
   * @param {() => Date} [o.now]
   * @param {(ms: number, fn: Function) => any} [o.later]
   * @param {object} [o.hooks] play(sfx, loud), notify(title, body), showEndPopup(), closeEndPopup(),
   *   showDrama(), closeDrama(), changed()
   */
  /**
   * `phone: true` (Android) changes two things: time keeps counting while the screen is off (a phone sleeps
   * all the time, a computer doesn't), and the running timer is saved, so it survives the app being closed.
   */
  /**
   * `strings` is the texts table from data.js (key: [English, Español, Português]); `systemLang` the system's
   * language code (e.g. "es-AR"), used when the language setting is "auto".
   */
  constructor({ store, now = () => new Date(), later = (ms, fn) => setTimeout(fn, ms), hooks = {}, phone = false,
    strings = {}, systemLang = "en" }) {
    this.strings = strings;
    this.systemLang = String(systemLang || "en").slice(0, 2).toLowerCase();
    this.store = store;
    this.phone = phone;
    this.pals = phone ? ANIMALS : ANIMALS.filter((a) => !a.androidOnly);
    this.now = now;
    this.later = later;
    this.hooks = hooks;
    const saved = store.load() || {};
    this.days = saved.days || {};
    const s = { ...DEFAULTS, ...(saved.settings || {}) };
    // Durations move in steps of 5 minutes; anything else is rounded to fit.
    for (const k of ["focusMinutes", "shortBreakMinutes", "longBreakMinutes"]) s[k] = Math.max(5, Math.round(s[k] / 5) * 5);
    this.settings = s;
    this.unlocked = new Set(["opossum", ...(saved.unlocked || [])]);

    this.phase = "focus";
    this.runState = "idle";
    this.cycleCount = 0;
    this.drama = null;
    this.celebrating = false;
    this.hasNewPal = false;
    this.justFinished = null;
    this.previewMood = null;
    this.sessionFocusSeconds = 0;
    this.endDate = null;
    this.unsavedTicks = 0;

    const now0 = this.now();
    this.dayKey = dayKey(now0);
    this.today = this.loadRecord(this.dayKey);
    this.lastTick = now0;
    this.lastDeadlineCheck = now0;
    this.remaining = this.duration(this.phase);
    if (phone && saved.timer) this.restoreTimer(saved.timer, now0);
    this.checkUnlocks(false);
  }

  restoreTimer(t, now0) {
    if (t.dayKey !== this.dayKey) return;  // a new day starts a fresh cycle
    if (["focus", "shortBreak", "longBreak"].includes(t.phase)) this.phase = t.phase;
    this.cycleCount = t.cycleCount | 0;
    this.sessionFocusSeconds = Math.max(0, +t.sessionFocusSeconds || 0);
    this.remaining = Math.max(0, +t.remaining || 0) || this.duration(this.phase);
    if (t.lastDeadlineCheck) this.lastDeadlineCheck = new Date(Math.min(+t.lastDeadlineCheck, now0.getTime()));
    if (t.runState === "running" && t.endDate) {
      this.runState = "running";
      this.endDate = new Date(+t.endDate);
      this.lastTick = new Date(Math.min(+t.lastTick || now0.getTime(), now0.getTime()));
    } else if (t.runState === "paused") {
      this.runState = "paused";
    }
  }

  // ---------- Storage ----------

  loadRecord(key) { return { ...emptyDay(), ...(this.days[key] || {}) }; }
  persist() {
    this.days[this.dayKey] = { ...this.today };
    const data = { settings: this.settings, days: this.days, unlocked: [...this.unlocked] };
    if (this.phone) {
      data.timer = {
        dayKey: this.dayKey, phase: this.phase, runState: this.runState, cycleCount: this.cycleCount,
        remaining: this.remaining, sessionFocusSeconds: this.sessionFocusSeconds,
        endDate: this.endDate ? this.endDate.getTime() : null, lastTick: this.lastTick ? this.lastTick.getTime() : null,
        lastDeadlineCheck: this.lastDeadlineCheck ? this.lastDeadlineCheck.getTime() : null,
      };
    }
    this.store.save(data);
  }
  saveToday() { this.unsavedTicks = 0; this.persist(); }
  emit() { this.hooks.changed && this.hooks.changed(); }
  play(sfx, loud = false) { if (this.settings.soundsOn && this.hooks.play) this.hooks.play(sfx, loud); }
  notify(title, body) { this.hooks.notify && this.hooks.notify(title, body); }

  /** The language the texts are in: the setting, or the system's language when it's "auto". */
  get lang() {
    const l = this.settings.language;
    return LANGS.includes(l) ? l : LANGS.includes(this.systemLang) ? this.systemLang : "en";
  }
  /** A text in the current language, with its {placeholders} filled in. */
  tr(key, vars = {}) {
    const row = this.strings[key];
    let s = row ? row[LANGS.indexOf(this.lang)] : key;
    for (const [k, v] of Object.entries(vars)) s = s.split(`{${k}}`).join(String(v));
    return s;
  }
  phaseTitle(phase) { return this.tr("phase." + phase); }
  species(a) { return this.tr("species." + a.id); }
  unlockText(u) {
    return u.kind === "free" ? this.tr("unlock.free") : this.tr("unlock." + u.kind, { n: u.n });
  }

  // ---------- Settings ----------

  /** Applies a batch of settings (SETUP's APPLY, palette, pal, dev mode...). */
  set(changes) {
    const limits = {
      focusMinutes: [5, 120], shortBreakMinutes: [5, 60], longBreakMinutes: [5, 90], longBreakEvery: [2, 12],
      dailyGoalMinutes: [15, 960], deadlineMinutes: [0, 24 * 60 - 15],
    };
    for (const [k, v] of Object.entries(changes)) {
      if (!(k in DEFAULTS)) continue;
      if (limits[k]) this.settings[k] = Math.min(limits[k][1], Math.max(limits[k][0], Math.round(Number(v))));
      else this.settings[k] = v;
    }
    if ("devMode" in changes && !this.settings.devMode) {
      this.previewMood = null;
      if (!this.unlocked.has(this.settings.animal)) this.settings.animal = "opossum";
    }
    if (this.runState === "idle") this.remaining = this.duration(this.phase);
    this.persist();
    this.emit();
  }

  // ---------- Derived values ----------

  get animal() { return animalById(this.settings.animal); }
  get goalSeconds() { return this.settings.dailyGoalMinutes * 60; }
  get goalReached() { return this.today.focusSeconds >= this.goalSeconds; }
  get goalProgress() { return Math.min(1, this.today.focusSeconds / Math.max(this.goalSeconds, 1)); }
  isGoalDay(r) { return r.celebrated || r.focusSeconds >= this.goalSeconds; }

  get mood() {
    if (this.drama) return this.drama.revealed ? "playDead-reveal" : "playDead";
    if (this.previewMood) return this.previewMood;
    if (this.celebrating) return "celebrate";
    if (this.runState === "running") return this.phase === "focus" ? "focus" : "rest";
    return "idle";
  }

  get remainingText() {
    const s = Math.ceil(this.remaining - 1e-9);
    return `${pad(Math.floor(s / 60))}:${pad(s % 60)}`;
  }
  get deadlineText() { return `${pad(Math.floor(this.settings.deadlineMinutes / 60))}:${pad(this.settings.deadlineMinutes % 60)}`; }
  get deadlineDate() { return new Date(startOfDay(this.now()).getTime() + this.settings.deadlineMinutes * 60000); }

  /** Consecutive days (ending today or yesterday) where the goal was reached. */
  get streak() {
    let count = this.goalReached ? 1 : 0;
    let day = addDays(this.now(), -1);
    for (let i = 0; i < 3650; i++) {
      if (!this.isGoalDay(this.loadRecord(dayKey(day)))) break;
      count++;
      day = addDays(day, -1);
    }
    return count;
  }

  duration(phase) {
    const s = this.settings;
    return (phase === "focus" ? s.focusMinutes : phase === "shortBreak" ? s.shortBreakMinutes : s.longBreakMinutes) * 60;
  }

  caption() {
    const name = this.animal.name;
    const m = this.mood;
    if (m === "playDead") return this.tragedy();
    if (m === "playDead-reveal") return this.animal.id === "opossum" ? this.tr("drama.revealOppo") : this.tr("drama.revealPal", { name });
    if (m === "focus") return this.tr("cap.focus", { name });
    if (m === "rest") return this.tr("cap.rest", { name });
    if (m === "celebrate") return this.tr("cap.party");
    if (this.goalReached) return this.tr("cap.goalDone", { name });
    if (this.runState === "paused") return this.tr("cap.paused", { name });
    return this.phase === "focus" ? this.tr("cap.ready", { name }) : this.tr("cap.breakIdle");
  }
  tragedy() { return this.tr("drama.tragedy", { name: this.animal.name }); }
  /** The break after this focus session. In a preview the timer is still on focus, so work it out. */
  get nextBreak() {
    return this.phase !== "focus" ? this.phase
      : (this.cycleCount + 1) % Math.max(this.settings.longBreakEvery, 1) === 0 ? "longBreak" : "shortBreak";
  }

  // ---------- Stats ----------

  /** Monday-to-Sunday days of a week. `offset` 0 is this week, -1 last week, and so on. */
  week(offset) {
    const now = this.now();
    const monday = addDays(startOfDay(now), -((now.getDay() + 6) % 7) + offset * 7);
    return Array.from({ length: 7 }, (_, i) => {
      const d = addDays(monday, i);
      const k = dayKey(d);
      return { key: k, date: d.toISOString(), record: k === this.dayKey ? { ...this.today } : this.loadRecord(k), isToday: k === this.dayKey };
    });
  }

  /** Every day of a month, for the calendar. `offset` 0 is this month, -1 last month, and so on. */
  month(offset) {
    const now = this.now();
    const first = new Date(now.getFullYear(), now.getMonth() + offset, 1);
    const count = new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate();
    const todayStart = startOfDay(now).getTime();
    const days = Array.from({ length: count }, (_, i) => {
      const d = new Date(first.getFullYear(), first.getMonth(), i + 1);
      const k = dayKey(d);
      return { key: k, record: k === this.dayKey ? { ...this.today } : this.loadRecord(k), isToday: k === this.dayKey,
        isFuture: d.getTime() > todayStart };
    });
    // lead: blank squares before the 1st (0 when the month starts on a Monday)
    return { year: first.getFullYear(), month: first.getMonth(), lead: (first.getDay() + 6) % 7, days };
  }

  lifetimeStats() {
    const records = { ...this.days, [this.dayKey]: this.today };
    const s = { pomodoros: 0, focusSeconds: 0, goalDays: 0, bestStreak: 0, studyDays: 0 };
    let run = 0, previous = null;
    for (const key of Object.keys(records).sort()) {
      const r = { ...emptyDay(), ...records[key] };
      s.pomodoros += r.pomodoros;
      s.focusSeconds += r.focusSeconds;
      if (r.pomodoros > 0) s.studyDays++;
      if (!this.isGoalDay(r)) { run = 0; previous = null; continue; }
      s.goalDays++;
      run = previous && daysBetween(previous, key) === 1 ? run + 1 : 1;
      previous = key;
      s.bestStreak = Math.max(s.bestStreak, run);
    }
    return s;
  }

  // ---------- Controls ----------

  start() {
    if (this.runState === "running") return;
    if (this.justFinished && !this.settings.autoStartNext) {  // started from the tray: the pop-up has done its job
      this.justFinished = null;
      this.hooks.closeEndPopup && this.hooks.closeEndPopup();
    }
    if (this.remaining <= 0) this.remaining = this.duration(this.phase);
    this.endDate = new Date(this.now().getTime() + this.remaining * 1000);
    this.lastTick = this.now();
    this.runState = "running";
    this.celebrating = false;
    if (this.phone) this.saveToday();
    this.play("start");
    this.emit();
  }

  pause() {
    if (this.runState !== "running" || !this.endDate) return;
    this.remaining = Math.max(0, (this.endDate - this.now()) / 1000);
    this.endDate = null;
    this.runState = "paused";
    this.saveToday();
    this.play("pause");
    this.emit();
  }

  toggle() { this.runState === "running" ? this.pause() : this.start(); }

  /** Restarts the current session. During focus, the time it had added to TODAY (and STATS) is taken back. */
  reset() {
    this.endDate = null;
    this.runState = "idle";
    this.remaining = this.duration(this.phase);
    if (this.sessionFocusSeconds > 0) {
      this.today.focusSeconds = Math.max(0, this.today.focusSeconds - this.sessionFocusSeconds);
      this.sessionFocusSeconds = 0;
      if (!this.goalReached) { this.today.celebrated = false; this.celebrating = false; }
      this.saveToday();
    } else if (this.phone) this.saveToday();
    this.emit();
  }

  /** Jumps to the next phase. Skipping a focus session doesn't count it as a pomodoro. */
  skip() {
    this.sessionFocusSeconds = 0;  // skipped focus time still counts toward TODAY
    this.endDate = null;
    this.runState = "idle";
    if (this.phase === "focus") {
      this.phase = (this.cycleCount + 1) % Math.max(this.settings.longBreakEvery, 1) === 0 ? "longBreak" : "shortBreak";
    } else {
      this.phase = "focus";
    }
    this.remaining = this.duration(this.phase);
    this.saveToday();
    this.emit();
  }

  choose(id) {
    if (!this.unlocked.has(id) && !this.settings.devMode) return;
    this.set({ animal: id });
  }

  previewDrama() { this.triggerDrama(); }

  /** Shows the end-of-focus pop-up and plays its sound once, without touching the timer. */
  previewEndPopup() {
    this.justFinished = "focus";
    this.play("complete", true);
    this.hooks.showEndPopup && this.hooks.showEndPopup();
    this.emit();
  }

  dismissDrama() {
    this.drama = null;
    this.hooks.closeDrama && this.hooks.closeDrama();
    this.emit();
  }

  /** Closes the pop-up. `startNext` starts the session that comes next (break or focus). */
  dismissEndPopup(startNext) {
    this.justFinished = null;
    this.hooks.closeEndPopup && this.hooks.closeEndPopup();
    if (startNext && this.runState !== "running") this.start();
    this.emit();
  }

  // ---------- Test hooks (the same ones the Mac self-test uses) ----------

  testAddFocus(seconds) { this.today.focusSeconds += seconds; this.checkGoal(); }
  testTickFocus(seconds) { this.today.focusSeconds += seconds; this.sessionFocusSeconds += seconds; this.checkGoal(); }
  testFinishPhase() { this.completePhase(false); }

  // ---------- Ticking ----------

  tick() {
    const now = this.now();
    this.rollDayIfNeeded(now);
    if (this.runState === "running" && this.endDate) {
      if (this.phase === "focus") {
        // On a computer, cap each step so time it spent asleep isn't counted as focus. A phone counts it all
        // (its screen goes off while you study), but never past the end of the session.
        const until = Math.min(now.getTime(), this.endDate.getTime());
        const step = Math.min(Math.max(0, (until - this.lastTick) / 1000), this.phone ? Infinity : 5);
        this.today.focusSeconds += step;
        this.sessionFocusSeconds += step;
        if (++this.unsavedTicks >= 15) this.saveToday();
        this.checkGoal();
      }
      this.remaining = Math.max(0, (this.endDate - now) / 1000);
      if (this.remaining <= 0) this.completePhase(true);
    }
    this.lastTick = now;
    this.checkDeadline(now);
    this.emit();
  }

  completePhase(announce) {
    this.sessionFocusSeconds = 0;
    this.endDate = null;
    const finished = this.phase;
    const name = cap(this.animal.name);
    if (this.phase === "focus") {
      this.today.pomodoros++;
      this.cycleCount++;
      this.phase = this.cycleCount % Math.max(this.settings.longBreakEvery, 1) === 0 ? "longBreak" : "shortBreak";
      this.notify(this.tr(this.phase === "longBreak" ? "n.cycle" : "n.pomodoro"),
        this.tr("n.pomodoroBody", { break: this.phaseTitle(this.phase).toLowerCase(), name }));
      this.play(this.phase === "longBreak" ? "cycle" : "complete", true);
    } else {
      this.phase = "focus";
      this.notify(this.tr("n.breakOver"), this.tr("n.breakOverBody", { name }));
      this.play("breakOver", true);
    }
    this.saveToday();
    this.remaining = this.duration(this.phase);
    this.runState = "idle";
    this.checkUnlocks(true);
    if (this.settings.autoStartNext) this.start();
    if (this.settings.endPopup && announce) this.announceEnd(finished);
    this.emit();
  }

  /** Pops up the "session done" window and repeats the sound a couple of times until it's dismissed. */
  announceEnd(finished) {
    this.justFinished = finished;
    this.hooks.showEndPopup && this.hooks.showEndPopup();
    const sound = finished === "focus" ? (this.phase === "longBreak" ? "cycle" : "complete") : "breakOver";
    for (const delay of [15000, 35000]) {
      this.later(delay, () => {
        if (this.justFinished !== finished || (this.runState === "running" && !this.settings.autoStartNext)) return;
        this.play(sound, true);
      });
    }
  }

  checkGoal() {
    if (this.today.celebrated || !this.goalReached) return;
    this.today.celebrated = true;
    this.saveToday();
    this.celebrating = true;
    this.play("goal");
    this.notify(this.tr("n.goal"), this.tr("n.goalBody", { name: cap(this.animal.name) }));
    this.later(15000, () => { this.celebrating = false; this.emit(); });
    this.checkUnlocks(true);
  }

  checkUnlocks(announce) {
    const stats = this.lifetimeStats();
    const fresh = this.pals.filter((a) => !this.unlocked.has(a.id) && (() => {
      const p = unlockProgress(a.unlock, stats); return p.done >= p.needed;
    })());
    if (!fresh.length) return;
    fresh.forEach((a) => this.unlocked.add(a.id));
    this.persist();
    if (!announce) return;
    this.hasNewPal = true;
    this.later(1200, () => {
      this.play("unlock");
      for (const a of fresh) {
        this.notify(this.tr("n.pal"), this.tr("n.palBody", { name: cap(a.name), species: this.species(a).toLowerCase() }));
      }
    });
  }

  /** Fires once, at the moment the deadline is crossed, if the goal isn't met. */
  checkDeadline(now) {
    const deadline = this.deadlineDate;
    const crossed = this.lastDeadlineCheck < deadline && now >= deadline;
    this.lastDeadlineCheck = now;
    if (!crossed || this.goalReached || this.today.dramaShown || this.drama) return;
    this.today.dramaShown = true;
    this.saveToday();
    this.triggerDrama();
  }

  triggerDrama() {
    const kind = DRAMA_KINDS[Math.floor(Math.random() * DRAMA_KINDS.length)];
    this.drama = { kind, revealed: false };
    this.play("drama");
    this.notify(this.tr("n.drama", { name: cap(this.animal.name) }), this.tragedy());
    this.hooks.showDrama && this.hooks.showDrama();
    this.emit();
    this.later(6000, () => {
      if (!this.drama || this.drama.kind !== kind) return;
      this.drama.revealed = true;
      this.play("reveal");
      this.emit();
    });
  }

  rollDayIfNeeded(now) {
    const key = dayKey(now);
    if (key === this.dayKey) return;
    this.saveToday();
    this.dayKey = key;
    this.today = this.loadRecord(key);
    this.sessionFocusSeconds = 0;  // yesterday's part of the session stays with yesterday
    this.cycleCount = 0;
  }

  // ---------- What the windows show ----------

  snapshot() {
    const life = this.lifetimeStats();
    return {
      settings: { ...this.settings },
      lang: this.lang,
      phase: this.phase, phaseTitle: this.phaseTitle(this.phase), runState: this.runState,
      remainingText: this.remainingText, mood: this.mood, caption: this.caption(),
      animal: this.animal.id, animalName: this.animal.name,
      today: { ...this.today }, goalSeconds: this.goalSeconds, goalReached: this.goalReached, goalProgress: this.goalProgress,
      todayText: `${formatMinutes(this.today.focusSeconds)} / ${formatMinutes(this.goalSeconds)}`,
      streak: this.streak, deadlineText: this.deadlineText,
      cycleCount: this.cycleCount, drama: this.drama, justFinished: this.justFinished,
      nextBreakLen: formatMinutes(this.duration(this.nextBreak)), nextBreakTitle: this.phaseTitle(this.nextBreak),
      hasNewPal: this.hasNewPal, previewMood: this.previewMood,
      pals: this.pals.map((a) => ({
        id: a.id, name: a.name, species: this.species(a), unlocked: this.unlocked.has(a.id),
        unlockText: this.unlockText(a.unlock), progress: unlockProgress(a.unlock, life),
      })),
      lifetime: life,
    };
  }
}

module.exports = { Engine, ANIMALS, DEFAULTS, LANGS, formatMinutes, dayKey, unlockProgress };
