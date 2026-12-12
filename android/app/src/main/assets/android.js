// Pomo Oppo for Android: runs the shared engine right in the page and gives ui.js the same `window.pomo`
// it gets on Windows. The native side (MainActivity.java) saves data and rings alarms while the app is closed.
"use strict";
(() => {
  const N = window.PomoNative;
  const { Engine } = window.module.exports;
  const params = new URLSearchParams(location.search);
  const SMOKE = params.has("smoke");

  const store = {
    load: () => { try { const s = N.load(); return s ? JSON.parse(s) : null; } catch (e) { return null; } },
    save: (d) => N.save(JSON.stringify(d)),
  };

  const listeners = { state: [], play: [], shown: [] };
  let overlay = null;  // "end" or "drama" while that screen is up
  const engine = new Engine({
    store,
    phone: true,
    strings: window.OPPO.strings,
    systemLang: navigator.language,
    hooks: {
      play: (sfx, loud) => listeners.play.forEach((f) => f(sfx, loud)),
      notify: () => {},  // in the app the screens say it; when it's closed, the alarms do
      showEndPopup: () => { overlay = "end"; vibrate(); },
      closeEndPopup: () => { if (overlay === "end") overlay = null; },
      showDrama: () => { overlay = "drama"; vibrate(); },
      closeDrama: () => { if (overlay === "drama") overlay = null; },
      changed: () => push(),
    },
  });
  const vibrate = () => { try { N.vibrate(180); } catch (e) {} };

  const snapshot = () => ({ ...engine.snapshot(), systemDark: N.isDark(), overlay });
  function push() {
    const s = snapshot();
    listeners.state.forEach((f) => f(s));
    sync();
  }

  // ---------- Alarms: what Android should ring while the app is in the background ----------

  const cap = (s) => s[0] + s.slice(1).toLowerCase();
  let lastPlan = "";
  // Whether the app is in the background. Android tells us (MainActivity's onPause/onResume): older WebViews
  // don't reliably update document.hidden when the app comes back.
  let background = false, pauses = 0;
  function sync() {
    const e = engine, now = Date.now();
    const name = cap(e.animal.name);
    const running = e.runState === "running" && e.endDate;
    const endAt = running ? e.endDate.getTime() : 0;
    const every = Math.max(e.settings.longBreakEvery, 1);
    const nextBreak = (e.cycleCount + 1) % every === 0 ? "longBreak" : "shortBreak";
    // The goal check only rings if the goal won't be met by then.
    const deadline = e.deadlineDate.getTime();
    const willMeetGoal = running && e.phase === "focus" && endAt <= deadline && e.today.focusSeconds + e.remaining >= e.goalSeconds;
    const deadlineAt = !e.goalReached && !e.today.dramaShown && !willMeetGoal && deadline > now ? deadline : 0;
    const plan = JSON.stringify({
      background,
      running: !!running,
      endAt,
      totalMs: Math.round(e.duration(e.phase) * 1000),  // the session's length, for the notification's progress bar
      // For the home-screen widget.
      animal: e.animal.id,
      phase: e.phase,
      paused: e.runState === "paused",
      remainingMs: running ? 0 : Math.round(e.remaining * 1000),
      todayText: `${e.tr("timer.today")} ${engine.snapshot().todayText}`,
      ongoingTitle: e.phase === "focus" ? e.tr("n.ongoingFocus", { name })
        : e.tr("n.ongoingBreak", { name, break: cap(e.phaseTitle(e.phase)) }),
      endChannel: e.phase === "focus" ? "focus_done" : "break_done",
      endTitle: e.phase === "focus" ? e.tr(nextBreak === "longBreak" ? "n.cycle" : "n.pomodoro") : e.tr("n.breakOver"),
      endBody: e.phase === "focus" ? e.tr("n.pomodoroBody", { break: e.phaseTitle(nextBreak).toLowerCase(), name })
        : e.tr("n.breakOverBody", { name }),
      deadlineAt,
      deadlineTitle: e.tr("n.drama", { name }),
      deadlineBody: e.tr("n.dramaBody", { name }),
      lang: e.lang,
      widgetLabels: { done: e.tr("w.done"), focus: e.phaseTitle("focus"), longBreak: e.phaseTitle("longBreak"), break: e.tr("w.break") },
    });
    // The countdown's own changes don't matter: only send when the plan really changes.
    const key = plan.replace(/"endAt":\d+/, `"endAt":${Math.round(endAt / 1000)}`);
    if (key === lastPlan) return;
    lastPlan = key;
    N.schedule(plan);
  }

  // ---------- What ui.js talks to (the same as preload.js on Windows) ----------

  const ACTIONS = new Set(["start", "pause", "toggle", "reset", "skip", "choose", "set", "previewDrama", "previewEndPopup",
    "dismissDrama", "dismissEndPopup"]);
  let askedForNotifications = false;
  window.pomo = {
    phone: true,
    state: () => Promise.resolve(snapshot()),
    week: (offset) => Promise.resolve(engine.week(Math.min(0, Math.round(Number(offset) || 0)))),
    month: (offset) => Promise.resolve(engine.month(Math.min(0, Math.round(Number(offset) || 0)))),
    info: () => Promise.resolve({ version: N.version(), isDev: false, smoke: SMOKE }),
    action: (name, ...args) => {
      if (!ACTIONS.has(name)) return;
      // Ask for notifications the first time a timer starts, when it's clear why they're needed.
      if ((name === "start" || name === "toggle") && !askedForNotifications) { askedForNotifications = true; N.askForNotifications(); }
      engine[name](...args);
      push();
    },
    previewMood: (mood) => {
      if (!engine.settings.devMode) return;
      engine.previewMood = ["focus", "rest", "celebrate"].includes(mood) ? mood : null;
      push();
    },
    seenPals: () => { engine.hasNewPal = false; push(); },
    onboarded: () => { engine.set({ onboarded: true }); engine.play("start"); push(); },
    resize: () => {},
    hide: () => N.moveToBack(),
    open: (which) => N.open(String(which)),
    share: (text) => { N.share(String(text)); return Promise.resolve(false); },
    loginItem: () => Promise.resolve(false),
    setLoginItem: () => Promise.resolve(false),
    quit: () => N.moveToBack(),
    theme: (paper, dark) => N.theme(paper, !!dark),
    onState: (f) => listeners.state.push(f),
    onPlay: (f) => listeners.play.push(f),
    onShown: (f) => listeners.shown.push(f),
  };

  // ---------- The phone's life cycle (called by MainActivity) ----------

  window.__android = {
    paused: () => { background = true; pauses++; engine.saveToday(); lastPlan = ""; sync(); },
    resumed: () => { background = false; engine.tick(); lastPlan = ""; sync(); push(); },
    isBackground: () => background,
    pauseCount: () => pauses,
    themeChanged: () => push(),
    back: () => {
      if (overlay === "end") { engine.dismissEndPopup(false); push(); return true; }
      return window.__back ? window.__back() : false;
    },
  };

  // The 8-bit screens are drawn for a 300-pixel-wide pop-over; on a phone they're scaled up to fill the width.
  function fit() {
    const root = document.getElementById("root");
    if (!root) return;
    const zoom = Math.max(1, Math.min(window.innerWidth / 300, 2.4));
    root.style.width = "300px";
    root.style.zoom = zoom;
    root.style.minHeight = Math.floor(window.innerHeight / zoom) + "px";
  }
  window.addEventListener("resize", fit);
  document.addEventListener("DOMContentLoaded", fit);

  setInterval(() => engine.tick(), 1000);
  if (SMOKE) {  // the automated test (android/ci/smoke.sh); debug builds only
    window.__engine = engine;
    const t = document.createElement("script");
    t.src = "android-smoke.js";
    document.body ? document.body.appendChild(t) : document.addEventListener("DOMContentLoaded", () => document.body.appendChild(t));
  }
})();
