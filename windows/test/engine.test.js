// The same scenarios as the Mac app's `--selftest`, run against the Windows engine.
// Run with: npm test
"use strict";
const test = require("node:test");
const assert = require("node:assert/strict");
const { Engine, dayKey } = require("../app/engine.js");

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
