// Pomo Oppo for Android: runs the shared engine right in the page and gives ui.js the same `window.pomo`
// it gets on Windows. The native side (MainActivity.java) saves data and rings alarms while the app is closed.
"use strict";
(() => {
  const N = window.PomoNative;
  const { Engine, ANIMALS, unlockProgress } = window.module.exports;
  const params = new URLSearchParams(location.search);
  const SMOKE = params.has("smoke");

  const store = {
    load: () => { try { const s = N.load(); return s ? JSON.parse(s) : null; } catch (e) { return null; } },
    save: (d) => N.save(JSON.stringify(d)),
  };

  // ---------- Premium (Google Play) ----------
  // Free: the four pals earned by studying and the OPPO, COAL, CANDY and PLUM palettes. Premium adds CAPI,
  // POMPÓN, MOCHI and TIMBU (also earned by studying, with harder goals) and every other palette.

  const PREMIUM_PALS = ["capybara", "bunny", "dachshund", "cat"];
  const FREE_PALETTES = ["auto", "oppo", "coal", "candy", "night"];
  const readPremium = () => { try { return JSON.parse(N.premium()); } catch (e) { return {}; } };
  let prem = readPremium();
  const hasPremium = () => !!(prem.owned || prem.founder);
  const palFree = (id) => hasPremium() || !PREMIUM_PALS.includes(id);
  const paletteFree = (id) => hasPremium() || FREE_PALETTES.includes(id);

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

  /** Without premium, a premium pal or palette chosen before (or in a test) goes back to a free one. */
  function enforcePremium() {
    const s = engine.settings, back = {};
    if (!palFree(s.animal)) back.animal = "opossum";
    if (!paletteFree(s.paletteID)) back.paletteID = "auto";
    if (Object.keys(back).length) engine.set(back);
  }
  /** Without premium the engine doesn't earn CAPI, POMPÓN and MOCHI (no "new pal!" for a pal that can't be used). */
  function syncPals() {
    engine.pals = hasPremium() ? ANIMALS : ANIMALS.filter((a) => !PREMIUM_PALS.includes(a.id));
  }
  syncPals();
  enforcePremium();

  // ---------- Test build (debug APK, "Pomo Oppo TEST") ----------
  // It starts with everything: premium, every pal and developer mode. The dev bar on TIMER has the tools.
  const TEST = !!(N.isTestBuild && N.isTestBuild());
  const keyOf = (d) => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`;
  function unlockAll() {
    ANIMALS.forEach((a) => engine.unlocked.add(a.id));
    engine.saveToday();
  }
  function testTool(what) {
    const e = engine;
    switch (what) {
      case "premium": N.debugPremium(hasPremium() ? "none" : "owned"); break;  // the app hears back in premiumChanged
      case "unlockAll": unlockAll(); break;
      case "lockPals":
        e.unlocked = new Set(["opossum"]);
        e.set({ animal: "opossum" });
        e.saveToday();
        break;
      case "addDay": {  // one more studied day (goal met), just before the oldest one: pals are earned as in real use
        const keys = Object.keys(e.days).sort();
        const d = keys.length ? new Date(keys[0] + "T12:00:00") : new Date();
        d.setDate(d.getDate() - 1);
        e.days[keyOf(d)] = { focusSeconds: e.goalSeconds, pomodoros: 4, celebrated: true, dramaShown: true };
        e.saveToday();
        e.checkUnlocks(true);
        break;
      }
      case "clearDays": e.days = {}; e.saveToday(); break;
      case "endSoon":  // the session ends in 5 seconds: try the end screen, or leave the app for the alarm
        if (e.runState !== "running") e.start();
        e.endDate = new Date(Date.now() + 5000);
        e.remaining = 5;
        lastPlan = "";
        break;
      case "intro": e.set({ onboarded: false }); break;
    }
  }

  function snapshot() {
    const s = engine.snapshot();
    const has = hasPremium();
    // Premium doesn't hand pals out: it lets you earn CAPI, POMPÓN and MOCHI by studying, like the others.
    // Without it they're premium, whatever the progress.
    const life = engine.lifetimeStats();
    const shown = new Set(s.pals.map((p) => p.id));
    const forSale = ANIMALS.filter((a) => !shown.has(a.id)).map((a) => ({
      id: a.id, name: a.name, species: engine.species(a), unlocked: false,
      unlockText: engine.unlockText(a.unlock), progress: unlockProgress(a.unlock, life),
    }));
    s.pals = [...s.pals, ...forSale].map((p) => {
      const locked = !palFree(p.id);
      return { ...p, unlocked: p.unlocked && !locked, premium: locked };
    });
    s.premium = {
      has, owned: !!prem.owned, founder: !!prem.founder, available: !!prem.available, price: prem.price || "",
      pending: !!prem.pending, freePalettes: FREE_PALETTES,
    };
    return { ...s, systemDark: N.isDark(), overlay };
  }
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
      widgetLabels: { done: e.tr("w.done"), paused: e.tr("w.paused"), focus: e.phaseTitle("focus"), longBreak: e.phaseTitle("longBreak"), break: e.tr("w.break") },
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
    info: () => Promise.resolve({ version: N.version(), isDev: TEST, smoke: SMOKE }),
    action: (name, ...args) => {
      if (!ACTIONS.has(name)) return;
      // Ask for notifications the first time a timer starts, when it's clear why they're needed.
      if ((name === "start" || name === "toggle") && !askedForNotifications) { askedForNotifications = true; N.askForNotifications(); }
      if (name === "choose" && !palFree(String(args[0]))) return;  // and the engine checks the pal's goal
      if (name === "set" && args[0] && "paletteID" in args[0] && !paletteFree(args[0].paletteID)) return;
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
    share: () => Promise.resolve(N.copyLink()),
    reportBug: (subject, body) => N.reportBug(String(subject), String(body)),
    buyPremium: () => Promise.resolve(N.buyPremium()),
    // Test build only (debug APK): the developer tools on TIMER's dev bar.
    ...(TEST ? { test: (what) => { testTool(what); push(); } } : {}),
    loginItem: () => Promise.resolve(false),
    setLoginItem: () => Promise.resolve(false),
    quit: () => N.moveToBack(),
    theme: (paper, dark) => N.theme(paper, !!dark),
    onState: (f) => listeners.state.push(f),
    onPlay: (f) => listeners.play.push(f),
    onShown: (f) => listeners.shown.push(f),
  };

  // The test build's first start turns everything on (after sync and push exist: saving calls them).
  if (TEST && N.testFirstRun() && !SMOKE) {  // the automated test starts like a fresh install
    N.debugPremium("owned");
    unlockAll();
    engine.set({ devMode: true });
  }

  // ---------- The phone's life cycle (called by MainActivity) ----------

  window.__android = {
    paused: () => { background = true; pauses++; engine.saveToday(); lastPlan = ""; sync(); },
    resumed: () => { background = false; engine.tick(); lastPlan = ""; sync(); push(); },
    isBackground: () => background,
    pauseCount: () => pauses,
    themeChanged: () => push(),
    premiumChanged: () => {
      const had = hasPremium();
      prem = readPremium();
      syncPals();
      enforcePremium();
      if (!had && hasPremium()) engine.checkUnlocks(true);  // goals already reached: premium pals arrive now
      push();
    },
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
