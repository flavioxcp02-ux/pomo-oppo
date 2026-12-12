// `Pomo Oppo.exe --smoke-test=<dir>`: drives the real app end to end, saves a screenshot of every screen
// and writes report.json. Used by the Windows build on GitHub Actions to prove the app actually works.
"use strict";
const { app, nativeImage, clipboard } = require("electron");
const fs = require("fs");
const path = require("path");

exports.run = async ({ dir, engine, popover, getEnd, getDrama, tray, trayImage, showPopover, store }) => {
  const report = { platform: process.platform, arch: process.arch, electron: process.versions.electron, checks: [] };
  const check = (ok, what, detail = "") => { report.checks.push({ ok: !!ok, what, detail: String(detail).slice(0, 300) }); };
  const wait = (ms) => new Promise((r) => setTimeout(r, ms));
  const js = (win, code) => win.webContents.executeJavaScript(code);
  fs.mkdirSync(dir, { recursive: true });
  const shot = async (win, name) => {
    const img = await win.webContents.capturePage();
    fs.writeFileSync(path.join(dir, name + ".png"), img.toPNG());
    return img.getSize();
  };
  const loaded = (win) => (win.webContents.isLoading() ? new Promise((r) => win.webContents.once("did-finish-load", r)) : Promise.resolve());

  try {
    await loaded(popover);
    await wait(500);
    check(tray && !tray.isDestroyed(), "tray icon is in the taskbar");
    check(trayImage && !trayImage.isEmpty() && trayImage.getSize().width === 16, "tray icon has the opossum silhouette", JSON.stringify(trayImage && trayImage.getSize()));
    for (const f of [1, 1.5, 2]) {
      const png = trayImage.toPNG({ scaleFactor: f });
      fs.writeFileSync(path.join(dir, `00-tray-icon-${f}x.png`), png);
      const size = nativeImage.createFromBuffer(png).getSize();
      check(size.width === Math.round(16 * f), `tray icon is crisp at ${f * 100}% scaling`, JSON.stringify(size));
    }

    engine.set({ language: "en" });  // the checks below read English texts, whatever the system's language
    showPopover();
    await wait(900);
    check(popover.isVisible(), "clicking Oppo opens the pop-over");
    await shot(popover, "01-welcome");
    let s = await js(popover, "window.__smoke.summary()");
    check(s.text.includes("I'M OPPO"), "first launch shows the welcome screen", s.text);

    engine.set({ onboarded: true });
    await wait(500);
    const tabs = { timer: "START", stats: "THIS WEEK", pals: "OPPO", setup: "APPLY" };
    let n = 2;
    for (const [t, word] of Object.entries(tabs)) {
      await js(popover, `window.__smoke.setTab(${JSON.stringify(t)})`);
      await wait(800);
      const size = await shot(popover, `0${n++}-${t}`);
      s = await js(popover, "window.__smoke.summary()");
      check(s.text.includes(word), `${t.toUpperCase()} tab renders`, `${size.width}x${size.height}: ${s.text}`);
    }
    await js(popover, "window.__smoke.setTab('timer')");
    check((await js(popover, "window.__smoke.summary()")).canvases === 1, "Oppo is drawn on the TIMER tab");

    // The real clock: start a pomodoro and let it run.
    const before = engine.remaining;
    engine.start();
    await wait(3300);
    check(engine.runState === "running", "START starts the timer");
    check(engine.remaining <= before - 2, "the countdown moves in real time", `${before} -> ${engine.remaining}`);
    check(engine.today.focusSeconds >= 2, "focus time is counted for TODAY", engine.today.focusSeconds);
    await shot(popover, "06-timer-running");
    s = await js(popover, "window.__smoke.summary()");
    check(s.text.includes("PAUSE") && s.text.toUpperCase().includes("HARD AT WORK"), "Oppo works while the timer runs", s.text);
    engine.pause();
    check(engine.runState === "paused", "PAUSE pauses it");
    engine.start();

    // The session ends: chime, pop-up on top of everything.
    engine.completePhase(true);
    await wait(1500);
    const end = getEnd();
    check(end && end.isVisible(), "the 'pomodoro done' pop-up appears");
    check(end && end.isAlwaysOnTop(), "the pop-up floats above other windows");
    check(engine.today.pomodoros === 1, "the pomodoro is counted", engine.today.pomodoros);
    check(engine.phase === "shortBreak", "next comes a short break", engine.phase);
    if (end) { await shot(end, "07-end-popup"); s = await js(end, "window.__smoke.summary()"); check(s.text.includes("POMODORO DONE"), "the pop-up says POMODORO DONE", s.text); }
    engine.dismissEndPopup(false);
    await wait(300);
    check(!end || !end.isVisible(), "LATER closes the pop-up");

    // The drama.
    engine.previewDrama();
    await wait(1500);
    const drama = getDrama();
    check(drama && drama.isVisible(), "the drama window appears");
    if (drama) await shot(drama, "08-drama");
    await wait(6200);
    check(engine.drama && engine.drama.revealed, "then the reveal: Oppo was playing dead");
    if (drama) { await shot(drama, "09-drama-reveal"); s = await js(drama, "window.__smoke.summary()"); check(s.text.includes("PHEW"), "PHEW. OKAY! shows after the reveal", s.text); }
    engine.dismissDrama();

    // Palettes and pals.
    engine.set({ paletteID: "night" });
    await wait(600);
    await shot(popover, "10-plum-palette");
    engine.set({ devMode: true });
    await js(popover, "window.__smoke.setTab('pals')");
    await wait(800);
    await shot(popover, "11-pals-dev");
    engine.set({ devMode: false, paletteID: "auto" });

    // Languages and the month calendar.
    await js(popover, "window.__smoke.setTab('stats', { month: true })");
    await wait(800);
    await shot(popover, "12-stats-month");
    s = await js(popover, "window.__smoke.summary()");
    check(s.text.toUpperCase().includes("WHEN YOU FINISH A POMODORO THAT DAY") && s.text.includes("ROBERT COLLIER"), "STATS shows the month calendar", s.text);
    engine.set({ language: "es" });
    await js(popover, "window.__smoke.setTab('timer')");
    await wait(800);
    await shot(popover, "13-timer-es");
    s = await js(popover, "window.__smoke.summary()");
    check(s.text.includes("EMPEZAR") && s.text.includes("HOY"), "the app speaks Spanish", s.text);
    engine.set({ language: "pt" });
    await js(popover, "window.__smoke.setTab('setup')");
    await wait(800);
    await shot(popover, "14-setup-pt");
    s = await js(popover, "window.__smoke.summary()");
    check(s.text.includes("APLICAR") && s.text.includes("PORTUGUÊS"), "and Portuguese", s.text);
    await js(popover, "window.__smoke.setTab('stats', { month: true })");
    await wait(800);
    await shot(popover, "15-stats-month-pt");
    engine.set({ language: "en" });

    // SHARE copies the message and the link.
    clipboard.writeText("");
    await js(popover, "window.__smoke.setTab('setup')");
    await wait(600);
    await js(popover, "document.querySelector('[data-act=\"share\"]').click()");
    await wait(600);
    await shot(popover, "16-share-copied");
    s = await js(popover, "window.__smoke.summary()");
    const copied = String(await clipboard.readText());
    check(copied.includes("Pomo Oppo") && copied.includes("pomo-oppo/?ref=app-share"), "SHARE copies the message and the link", copied);
    check(s.text.includes("LINK COPIED!"), "and says LINK COPIED!", s.text.slice(0, 300));

    // Saved data survives.
    engine.saveToday();
    const saved = store.load();
    check(saved && saved.days && Object.values(saved.days).some((d) => d.pomodoros === 1), "progress is saved to disk", store.file);

    // Sound and start-up.
    report.audio = await js(popover, "window.__smoke.playTest()");
    if (process.platform === "win32" && app.isPackaged) {
      app.setLoginItemSettings({ openAtLogin: true });
      check(app.getLoginItemSettings().openAtLogin, "LAUNCH AT LOGIN can be turned on");
      app.setLoginItemSettings({ openAtLogin: false });
      check(!app.getLoginItemSettings().openAtLogin, "and off again");
    }
  } catch (e) {
    check(false, "no errors", e && e.stack);
  }
  report.ok = report.checks.every((c) => c.ok);
  fs.writeFileSync(path.join(dir, "report.json"), JSON.stringify(report, null, 2));
  for (const c of report.checks) console.log(`${c.ok ? "ok  " : "FAIL"} ${c.what}${c.ok ? "" : "  " + c.detail}`);
  console.log(report.ok ? "SMOKE TEST PASSED" : "SMOKE TEST FAILED");
  app.exit(report.ok ? 0 : 1);
};
