// The same scenarios as the Mac app's `--selftest`, run against the Windows engine.
// Run with: npm test
"use strict";
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("fs");
const path = require("path");
const { Engine, dayKey, LANGS } = require("../app/engine.js");

/** The art and texts the apps use (exported from the Mac app). */
const DATA = (() => {
  const src = fs.readFileSync(path.join(__dirname, "..", "app", "data.js"), "utf8");
  return JSON.parse(src.slice(src.indexOf("=") + 1).trim().replace(/;$/, ""));
})();

/** Throwaway in-memory storage. */
function memoryStore(initial = null) {
  let data = initial ? JSON.parse(JSON.stringify(initial)) : null;
  return { load: () => (data ? JSON.parse(JSON.stringify(data)) : null), save: (d) => { data = JSON.parse(JSON.stringify(d)); }, peek: () => data };
}
function daysAgo(n) { const d = new Date(); d.setDate(d.getDate() - n); return dayKey(d); }
function withDays(entries) {
  const days = {};
  for (const [ago, minutes, pomodoros = 0] of entries) days[daysAgo(ago)] = { focusSeconds: minutes * 60, pomodoros, celebrated: false, dramaShown: false };
  return memoryStore({ days });
}
const engine = (store = memoryStore()) => new Engine({ store, later: () => {} });
function finishFocus(e) {
  e.start(); e.testFinishPhase();
  if (e.phase !== "focus") e.skip();  // straight back to focus
}

test("fresh install", () => {
  const e = engine();
  assert.deepEqual([...e.unlocked], ["opossum"], "only Oppo at the start");
  e.choose("fox");
  assert.equal(e.animal.id, "opossum", "a locked pal can't be picked");
});

test("Rocco: 10 pomodoros", () => {
  const e = engine();
  for (let i = 1; i <= 10; i++) {
    finishFocus(e);
    if (i === 9) assert.ok(!e.unlocked.has("raccoon"), "still locked after 9");
  }
  assert.equal(e.today.pomodoros, 10, "10 pomodoros counted today");
  assert.ok(e.unlocked.has("raccoon"), "unlocked after the 10th");
  assert.ok(e.hasNewPal, "PALS tab flags the new pal");
  e.choose("raccoon");
  assert.equal(e.animal.id, "raccoon", "an unlocked pal can be picked");
});

test("pomodoros add up across days", () => {
  const e = engine(withDays([[3, 50, 4], [1, 75, 5]]));
  assert.ok(!e.unlocked.has("raccoon"), "locked at 9 over two days");
  finishFocus(e);
  assert.ok(e.unlocked.has("raccoon"), "unlocked with the 10th, today");
});

test("skipping doesn't count", () => {
  const e = engine();
  for (let i = 0; i < 12; i++) { e.start(); e.skip(); }
  assert.ok(e.today.pomodoros === 0 && !e.unlocked.has("raccoon"), "skipped sessions earn nothing");
});

test("Fenn: goal hit on 3 days (not in a row)", () => {
  const e = engine(withDays([[9, 130], [5, 30], [4, 125]]));
  assert.ok(!e.unlocked.has("fox"), "locked with 2 goal days");
  e.testAddFocus(119 * 60);
  assert.ok(!e.unlocked.has("fox"), "still locked 1 minute short today");
  e.testAddFocus(60);
  assert.ok(e.unlocked.has("fox"), "unlocked the moment today's goal is hit");
  assert.ok(e.today.celebrated, "today counts as celebrated");
});

test("Nibbles: 5-day streak", () => {
  const e = engine(withDays([[1, 120], [2, 120], [3, 120], [4, 120]]));
  assert.equal(e.streak, 4, "streak is 4 coming into today");
  assert.ok(!e.unlocked.has("mouse"), "locked at 4");
  e.testAddFocus(120 * 60);
  assert.equal(e.streak, 5, "streak is 5 after today");
  assert.ok(e.unlocked.has("mouse"), "unlocked on day 5");
});

test("a broken streak doesn't unlock", () => {
  const e = engine(withDays([[1, 120], [2, 120], [4, 120], [5, 120], [6, 120]]));  // gap 3 days ago
  assert.equal(e.lifetimeStats().bestStreak, 3, "best streak 3");
  assert.ok(!e.unlocked.has("mouse"), "Nibbles stays locked");
  assert.ok(e.unlocked.has("fox"), "but 5 goal days unlock Fenn");
});

test("unlocks are kept", () => {
  const store = memoryStore();
  const e = engine(store);
  for (let i = 0; i < 10; i++) finishFocus(e);
  e.saveToday();
  const again = engine(store);
  assert.ok(again.unlocked.has("raccoon"), "Rocco is still there after a relaunch");
  assert.equal(again.today.pomodoros, 10, "today's pomodoros are still there");
});

test("RESET takes back the unfinished pomodoro's time", () => {
  const e = engine();
  finishFocus(e);
  e.testAddFocus(25 * 60);               // a finished pomodoro's time
  e.start(); e.testTickFocus(10 * 60);   // 10 minutes into the next one
  assert.equal(e.today.focusSeconds, 35 * 60, "35 minutes before reset");
  e.reset();
  assert.equal(e.today.focusSeconds, 25 * 60, "back to 25: only the unfinished session is removed");
  assert.equal(e.week(0).find((d) => d.isToday).record.focusSeconds, 25 * 60, "STATS agrees");
  assert.equal(e.today.pomodoros, 1, "finished pomodoros stay");
  e.reset();
  assert.equal(e.today.focusSeconds, 25 * 60, "a second reset removes nothing more");
  e.start(); e.testTickFocus(3 * 60); e.skip(); e.reset();
  assert.equal(e.today.focusSeconds, 28 * 60, "a skipped session keeps its time");
});

test("RESET after the goal was met in that session", () => {
  const store = memoryStore();
  const e = engine(store);
  e.testAddFocus(110 * 60);
  e.start(); e.testTickFocus(15 * 60);
  assert.ok(e.today.celebrated, "goal met mid-session");
  e.reset();
  assert.ok(e.today.focusSeconds === 110 * 60 && !e.today.celebrated && e.streak === 0, "reset takes the goal back");
  assert.equal(engine(store).today.focusSeconds, 110 * 60, "and it's saved");
});

test("the timer really runs: a whole pomodoro on a fake clock", () => {
  let t = new Date(2026, 0, 5, 10, 0, 0);
  const sounds = [], popups = [];
  const e = new Engine({
    store: memoryStore(), now: () => t, later: () => {},
    hooks: { play: (s) => sounds.push(s), showEndPopup: () => popups.push("end") },
  });
  e.start();
  for (let i = 0; i < 25 * 60; i++) { t = new Date(t.getTime() + 1000); e.tick(); }
  assert.equal(e.today.pomodoros, 1, "one pomodoro done after 25 minutes");
  assert.equal(Math.round(e.today.focusSeconds), 25 * 60, "25 minutes of focus counted");
  assert.equal(e.phase, "shortBreak", "on to a short break");
  assert.equal(e.runState, "idle", "waits for you to start the break");
  assert.ok(sounds.includes("complete"), "the chime played");
  assert.deepEqual(popups, ["end"], "the pop-up showed once");
});

test("the drama happens at check time if the goal is missed", () => {
  let t = new Date(2026, 0, 5, 20, 59, 58);
  const shown = [];
  const e = new Engine({ store: memoryStore(), now: () => t, later: () => {}, hooks: { showDrama: () => shown.push(1) } });
  e.tick();
  assert.equal(shown.length, 0, "nothing before 21:00");
  t = new Date(2026, 0, 5, 21, 0, 1); e.tick();
  assert.equal(shown.length, 1, "drama at 21:00");
  assert.equal(e.mood, "playDead", "Oppo plays dead");
  t = new Date(2026, 0, 5, 21, 0, 2); e.tick();
  assert.equal(shown.length, 1, "only once a day");
});

test("no drama when the goal is met", () => {
  let t = new Date(2026, 0, 5, 20, 59, 58);
  const shown = [];
  const e = new Engine({ store: memoryStore(), now: () => t, later: () => {}, hooks: { showDrama: () => shown.push(1) } });
  e.testAddFocus(120 * 60);
  e.tick(); t = new Date(2026, 0, 5, 21, 0, 1); e.tick();
  assert.equal(shown.length, 0);
});

// ---------- Phone mode (Android) ----------

/** A fake clock at today 10:00 that tests move forward by hand. */
function fakeClock() {
  const t = new Date(); t.setHours(10, 0, 0, 0);
  let ms = t.getTime();
  return { now: () => new Date(ms), advance: (sec) => { ms += sec * 1000; } };
}
const phoneEngine = (store, clock, hooks = {}) => new Engine({ store, now: clock.now, later: () => {}, hooks, phone: true });

test("phone: time keeps counting with the screen off", () => {
  const clock = fakeClock(), store = memoryStore();
  const e = phoneEngine(store, clock);
  e.start();
  clock.advance(10 * 60);  // the screen was off for 10 minutes: no ticks at all
  e.tick();
  assert.equal(Math.round(e.today.focusSeconds), 600, "all 10 minutes count");
  assert.equal(Math.round(e.remaining), 15 * 60, "15 minutes left");
  const pc = new Engine({ store: memoryStore(), now: clock.now, later: () => {} });
  pc.start(); clock.advance(10 * 60); pc.tick();
  assert.ok(pc.today.focusSeconds <= 5, "a computer still caps a sleep gap at 5 seconds");
});

test("phone: an overdue session counts only up to its end, then finishes", () => {
  const clock = fakeClock(), store = memoryStore();
  let popups = 0;
  const e = phoneEngine(store, clock, { showEndPopup: () => popups++ });
  e.start();
  clock.advance(40 * 60);  // came back 15 minutes after the end
  e.tick();
  assert.equal(Math.round(e.today.focusSeconds), 25 * 60, "exactly 25 minutes, not 40");
  assert.equal(e.today.pomodoros, 1, "the pomodoro is counted");
  assert.equal(e.phase, "shortBreak", "on to the break");
  assert.equal(popups, 1, "the 'pomodoro done' screen shows");
});

test("phone: the running timer survives the app being closed", () => {
  const clock = fakeClock(), store = memoryStore();
  const a = phoneEngine(store, clock);
  a.start();
  clock.advance(5 * 60); a.tick();
  // Android kills the app; 5 minutes later it's opened again.
  clock.advance(5 * 60);
  const b = phoneEngine(store, clock);
  assert.equal(b.runState, "running", "still running");
  b.tick();
  assert.equal(Math.round(b.today.focusSeconds), 600, "the 5 minutes while closed count too");
  assert.equal(Math.round(b.remaining), 15 * 60, "15 minutes left");
  b.pause();
  const c = phoneEngine(store, clock);
  assert.equal(c.runState, "paused", "a paused timer stays paused");
  assert.equal(Math.round(c.remaining), 15 * 60, "with its time left");
  c.reset();
  assert.equal(phoneEngine(store, clock).runState, "idle", "RESET is saved too");
  assert.equal(Math.round(phoneEngine(store, clock).today.focusSeconds), 0, "and takes the session's time back");
});

test("phone: the drama still happens if the app was closed at check time", () => {
  const clock = fakeClock(), store = memoryStore();
  let dramas = 0;
  const a = phoneEngine(store, clock);
  a.set({ deadlineMinutes: 10 * 60 + 30 });  // check at 10:30
  a.tick(); a.saveToday();
  clock.advance(60 * 60);  // the app was closed from 10:00 to 11:00
  const b = phoneEngine(store, clock, { showDrama: () => dramas++ });
  b.tick();
  assert.equal(dramas, 1, "Oppo plays dead when the app opens");
  b.tick();
  assert.equal(dramas, 1, "only once");
});

test("phone: a timer from yesterday doesn't carry over", () => {
  const clock = fakeClock(), store = memoryStore();
  const a = phoneEngine(store, clock);
  a.start();
  const saved = store.peek(); saved.timer.dayKey = daysAgo(1); store.save(saved);
  const b = phoneEngine(store, clock);
  assert.equal(b.runState, "idle", "starts fresh");
});

test("languages: every text has English, Spanish and Portuguese", () => {
  assert.deepEqual(DATA.langs, LANGS);
  for (const [key, row] of Object.entries(DATA.strings)) assert.equal(row.length, 3, key);
});

test("languages: the setting, and AUTO following the system", () => {
  const e = new Engine({ store: memoryStore(), later: () => {}, strings: DATA.strings, systemLang: "pt-BR" });
  assert.equal(e.lang, "pt", "AUTO uses the system's language");
  assert.equal(e.snapshot().phaseTitle, "FOCO");
  e.set({ language: "es" });
  assert.equal(e.snapshot().phaseTitle, "ENFOQUE");
  assert.equal(e.snapshot().pals[1].species, "MAPACHE");
  assert.equal(e.snapshot().pals[3].unlockText, "LOGRÁ UNA RACHA DE 5 DÍAS");
  e.set({ language: "en" });
  assert.equal(e.caption(), "OPPO is ready when you are.");
  const other = new Engine({ store: memoryStore(), later: () => {}, strings: DATA.strings, systemLang: "de-DE" });
  assert.equal(other.lang, "en", "other system languages get English");
});

test("languages: notifications are translated", () => {
  const sent = [];
  const e = new Engine({ store: memoryStore(), later: () => {}, strings: DATA.strings, systemLang: "es-AR",
    hooks: { notify: (title, body) => sent.push([title, body]) } });
  e.start(); e.testFinishPhase();
  assert.deepEqual(sent[0], ["¡Pomodoro terminado!", "¡Bien hecho! Ahora toca descanso corto. Oppo necesita una siesta."]);
});

test("month calendar", () => {
  const now = new Date(2026, 1, 10, 12);  // Tuesday, February 10 2026
  const key = (d) => dayKey(new Date(2026, 1, d));
  const store = memoryStore({ days: {
    [key(9)]: { focusSeconds: 120 * 60, pomodoros: 5, celebrated: true, dramaShown: false },
    [key(8)]: { focusSeconds: 30 * 60, pomodoros: 1, celebrated: false, dramaShown: false },
  } });
  const e = new Engine({ store, now: () => now, later: () => {} });
  const m = e.month(0);
  assert.equal(m.days.length, 28, "February 2026 has 28 days");
  assert.equal(m.lead, 6, "it starts on a Sunday: 6 blanks from Monday");
  assert.ok(m.days[9].isToday && !m.days[9].isFuture, "the 10th is today");
  assert.ok(m.days[10].isFuture && !m.days[8].isFuture, "later days are in the future");
  assert.equal(m.days[8].record.focusSeconds, 120 * 60, "the 9th met the goal");
  assert.equal(m.days.filter((d) => d.record.focusSeconds >= e.goalSeconds).length, 1);
  const jan = e.month(-1);
  assert.equal(jan.month, 0); assert.equal(jan.days.length, 31); assert.equal(jan.lead, 3, "January 2026 starts on a Thursday");
  assert.ok(!jan.days.some((d) => d.isFuture || d.isToday));
});
