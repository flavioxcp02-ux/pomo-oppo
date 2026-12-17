// The automated end-to-end test, run on an Android emulator by android/ci/smoke.sh (debug builds only).
// Each "SMOKE SHOT <name>" line tells the script to take a screenshot; "SMOKE BACKGROUND" to press Home.
"use strict";
(async () => {
  const N = window.PomoNative, e = window.__engine;
  const results = [];
  const log = (m) => N.log("SMOKE " + m);
  const check = (ok, what, detail = "") => { results.push(!!ok); log(`CHECK ${ok ? "ok" : "FAIL"} ${what}${ok ? "" : " :: " + detail}`); };
  const wait = (ms) => new Promise((r) => setTimeout(r, ms));
  const text = () => document.getElementById("root").innerText.replace(/\s+/g, " ").trim();
  const shot = async (name) => { await wait(900); log("SHOT " + name); await wait(1600); };

  try {
    e.set({ language: "en" });  // the checks read English texts, whatever the phone's language
    window.__android.resumed();
    await wait(1500);
    check(text().includes("I'M OPPO"), "first launch shows the welcome screen", text().slice(0, 200));
    await shot("01-welcome");
    document.querySelector('[data-act="onboard"]').click();
    await wait(600);
    check(e.settings.onboarded, "LET'S GO! finishes the welcome");

    for (const [tab, word] of [["stats", "THIS WEEK"], ["pals", "OPPO"], ["setup", "APPLY"], ["timer", "START"]]) {
      document.querySelector(`[data-act="tab"][data-arg="${tab}"]`).click();
      await wait(700);
      check(text().includes(word), `${tab.toUpperCase()} tab renders`, text().slice(0, 200));
      await shot(`0${["timer", "stats", "pals", "setup"].indexOf(tab) + 2}-${tab}`);
    }
    check(!/LAUNCH AT LOGIN|QUIT/.test(text()), "no desktop-only options on the phone");
    check(document.documentElement.scrollWidth <= window.innerWidth + 1, "nothing sticks out sideways",
      `${document.documentElement.scrollWidth} > ${window.innerWidth}`);

    // A real tap on START: the clock runs.
    document.querySelector('[data-act="toggle"]').click();
    await wait(3300);
    check(e.runState === "running", "START starts the timer");
    check(e.remaining <= 25 * 60 - 2, "the countdown moves", e.remaining);
    check(e.today.focusSeconds >= 2, "focus time counts for TODAY", e.today.focusSeconds);
    check(text().toUpperCase().includes("HARD AT WORK"), "Oppo works while the timer runs");
    await shot("06-timer-running");
    // Paused: the button offers to go on, not to start. In Spanish it's the longest word it ever holds.
    document.querySelector('[data-act="toggle"]').click();
    const language = e.settings.language;
    e.set({ language: "es" });
    await wait(400);
    check(e.runState === "paused" && text().includes("CONTINUAR") && !text().toUpperCase().includes("EMPEZAR"), "a paused timer offers CONTINUAR", text());
    await shot("06b-timer-paused-es");
    e.set({ language });
    document.querySelector('[data-act="toggle"]').click();
    await wait(400);
    check(e.runState === "running", "and goes on when tapped");
    window.__android.paused(); window.__android.resumed();  // send the widget a fresh plan
    const w1 = N.widgetSnapshot("12-widget-running");
    check(w1 === "ok", "the home-screen widget draws while a session runs", w1);

    // Back on another tab returns to TIMER.
    document.querySelector('[data-act="tab"][data-arg="stats"]').click();
    await wait(300);
    check(window.__android.back() === true && text().includes("PAUSE"), "Back returns to TIMER");

    // Leave the app with 45 seconds to go: Android must ring by itself. A 1-minute session, so the
    // notification's progress bar is visibly part-way (and moves on while we wait).
    e.settings.focusMinutes = 1;
    e.endDate = new Date(Date.now() + 45000);
    e.remaining = 45;
    e.saveToday();
    const before = e.today.pomodoros, pauses = window.__android.pauseCount();
    log("BACKGROUND");
    // Page timers sleep while the app is in the background; wait until it has been away and come back.
    while (window.__android.pauseCount() === pauses || window.__android.isBackground()) await wait(200);
    await wait(1500);
    e.settings.focusMinutes = 25;
    check(e.today.pomodoros === before + 1, "the pomodoro finished while the app was in the background", `${before} -> ${e.today.pomodoros}`);
    check(text().includes("POMODORO DONE"), "back in the app, the 'pomodoro done' screen shows", text().slice(0, 200));
    check(e.today.focusSeconds >= 24, "the time in the background counted", e.today.focusSeconds);
    await shot("08-done-screen");
    const w2 = N.widgetSnapshot("13-widget-idle");
    check(w2 === "ok", "the widget draws when the timer is stopped", w2);
    document.querySelector('[data-act="dismissEndPopup"][data-arg="false"]').click();
    await wait(500);
    check(text().includes("TIMER"), "LATER goes back to the tabs");

    // The drama, as one screen.
    e.previewDrama();
    await wait(1200);
    check(text().toUpperCase().includes("MISSED"), "the drama screen shows", text().slice(0, 200));
    await shot("09-drama");
    await wait(6000);
    check(e.drama && e.drama.revealed && text().includes("PHEW"), "then the reveal");
    await shot("10-drama-reveal");
    document.querySelector('[data-act="dismissDrama"]').click();
    await wait(500);

    e.set({ paletteID: "night" });  // PLUM is free
    await wait(600);
    await shot("11-plum");
    e.set({ paletteID: "auto" });

    // Languages and the month calendar.
    e.set({ language: "es" });
    window.__android.resumed();
    document.querySelector('[data-act="tab"][data-arg="stats"]').click();
    await wait(700);
    const where = () => {
      const top = (el) => el ? Math.round(el.getBoundingClientRect().top) : -1;
      return { toggle: top(document.querySelector('[data-act="statsMode"]')), nav: top(document.querySelector(".statsTop .row.between")) };
    };
    const inWeek = where();
    document.querySelector('[data-act="statsMode"][data-arg="month"]').click();
    await wait(900);
    const inMonth = where();
    check(inWeek.toggle >= 0 && inWeek.toggle === inMonth.toggle && inWeek.nav === inMonth.nav,
      "WEEK/MONTH and the arrows stay in place when switching", JSON.stringify({ inWeek, inMonth }));
    await shot("14b-week-vs-month");
    check(text().toUpperCase().includes("AL COMPLETAR UN POMODORO EN EL D") && text().includes("ROBERT COLLIER") && text().includes("DATOS"), "STATS shows the month calendar, in Spanish", text().slice(0, 200));
    check(document.documentElement.scrollWidth <= window.innerWidth + 1, "the calendar fits the screen",
      `${document.documentElement.scrollWidth} > ${window.innerWidth}`);
    await shot("14-month-es");
    e.set({ language: "pt" });
    window.__android.resumed();
    document.querySelector('[data-act="tab"][data-arg="timer"]').click();
    await wait(900);
    check(text().includes("INICIAR") && text().includes("HOJE"), "and the app speaks Portuguese", text().slice(0, 200));
    await shot("15-timer-pt");
    e.set({ language: "en" });
    window.__android.resumed();
    document.querySelector('[data-act="tab"][data-arg="setup"]').click();
    await wait(600);
    check(!!document.querySelector('[data-act="share"]') && text().includes("SHARE POMO OPPO"), "SETUP has SHARE POMO OPPO",
      text().slice(0, 300));
    check(N.copyLink() === true, "and it copies the link");
    document.querySelector('[data-act="tab"][data-arg="timer"]').click();
    await wait(400);

    // Premium: a fresh install isn't a founder. The 4 classic pals are free (earned by studying);
    // CAPI, POMPÓN, MOCHI and TIMBU need premium. OPPO, COAL, CANDY and PLUM are the free palettes.
    check(!JSON.parse(N.premium()).founder, "a new install is not a founder");
    document.querySelector('[data-act="tab"][data-arg="pals"]').click();
    await wait(700);
    check(document.querySelectorAll(".card").length === 8, "PALS shows 8 pals on Android", document.querySelectorAll(".card").length);
    check(!!document.querySelector('[data-act="buyPremium"][data-arg="capybara"]') && !!document.querySelector('[data-act="buyPremium"][data-arg="bunny"]')
      && !!document.querySelector('[data-act="buyPremium"][data-arg="dachshund"]')
      && !!document.querySelector('[data-act="buyPremium"][data-arg="cat"]')
      && !document.querySelector('[data-act="buyPremium"][data-arg="raccoon"]'), "only CAPI, POMPÓN, MOCHI and TIMBU are premium");
    check(/UNLOCK ALL|GOOGLE PLAY ISN'T AVAILABLE|\.\.\./.test(text()), "PALS offers premium", text().slice(0, 400));
    check(document.documentElement.scrollWidth <= window.innerWidth + 1, "8 pals fit the screen");
    e.unlocked.add("capybara");
    window.pomo.action("choose", "capybara");
    await wait(300);
    check(e.settings.animal === "opossum", "CAPI can't be chosen without premium", e.settings.animal);
    await shot("16-premium-pals");
    check(!!window.pomo.test, "the test build has the developer tools");
    N.debugPremium("owned");
    await wait(800);
    check(!text().includes("PREMIUM:") && text().includes("HIT YOUR GOAL ON 10 DAYS") && text().includes("REACH A 10 DAY STREAK") && text().includes("STUDY ON 30 DAYS"), "with premium, POMPÓN, MOCHI and TIMBU show their goals", text().slice(0, 400));
    window.pomo.action("choose", "capybara");
    await wait(500);
    check(e.settings.animal === "capybara", "with premium, an earned CAPI can be chosen", e.settings.animal);
    await shot("17-premium-owned");
    N.debugPremium("none");
    await wait(800);
    check(e.settings.animal === "opossum", "without premium again, it goes back to Oppo", e.settings.animal);
    e.unlocked.delete("capybara");
    document.querySelector('[data-act="tab"][data-arg="setup"]').click();
    await wait(600);
    check(text().includes("REPORT A BUG") && !text().includes("SUPPORT OPPO"), "SETUP has REPORT A BUG and no Cafecito link", text().slice(-300));
    document.querySelector('[data-act="tab"][data-arg="timer"]').click();
    await wait(400);

    const saved = JSON.parse(N.load() || "{}");
    check(saved.days && Object.values(saved.days).some((d) => d.pomodoros >= 1), "progress is saved");
  } catch (err) {
    check(false, "no errors", err && err.stack);
  }
  log(`DONE ${results.every(Boolean) ? "PASSED" : "FAILED"} ${results.filter(Boolean).length}/${results.length}`);
})();
