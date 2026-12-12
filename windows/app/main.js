// Pomo Oppo for Windows: a tray app. Oppo lives next to the clock in the taskbar.
"use strict";
const { app, BrowserWindow, Tray, Menu, nativeImage, ipcMain, screen, Notification, nativeTheme, shell, clipboard } = require("electron");
const fs = require("fs");
const path = require("path");
const { Engine } = require("./engine.js");

const APP_ID = "app.pomooppo.PomoOppo";
const LINKS = {
  support: "https://cafecito.app/flaviocastillo",
  email: "mailto:flavioxcp02@gmail.com?subject=Pomo%20Oppo",
};
const smokeDir = (process.argv.find((a) => a.startsWith("--smoke-test=")) || "").split("=").slice(1).join("=") || null;
const SMOKE = !!smokeDir;

// The smoke test uses its own empty data folder, so it never touches real progress.
if (SMOKE) app.setPath("userData", path.join(path.resolve(smokeDir), "data"));
if (!SMOKE && !app.requestSingleInstanceLock()) app.exit(0);
app.setAppUserModelId(APP_ID);  // notifications on Windows need it

// ---------- Saved data ----------

function fileStore() {
  const file = path.join(app.getPath("userData"), "pomo-oppo.json");
  return {
    file,
    load() {
      try { return JSON.parse(fs.readFileSync(file, "utf8")); } catch { return null; }
    },
    save(data) {
      try {
        fs.mkdirSync(path.dirname(file), { recursive: true });
        const tmp = file + ".tmp";
        fs.writeFileSync(tmp, JSON.stringify(data));
        fs.renameSync(tmp, file);  // never leaves a half-written file
      } catch (e) { console.error("save failed", e); }
    },
  };
}

// ---------- Art (shared with the Mac app through data.js) ----------

const OPPO = (() => {
  const src = fs.readFileSync(path.join(__dirname, "data.js"), "utf8");
  return JSON.parse(src.slice(src.indexOf("=") + 1).trim().replace(/;$/, ""));
})();

function decodeRLE(rle, n) {
  const codes = { ".": 0, p: 1, m: 2, k: 3, s: 4, h: 5, j: 6 };
  const out = new Uint8Array(n);
  let i = 0, j = 0;
  while (j < rle.length) {
    const c = codes[rle[j++]];
    let num = "";
    while (j < rle.length && rle[j] >= "0" && rle[j] <= "9") num += rle[j++];
    const run = num ? +num : 1;
    out.fill(c, i, i + run);
    i += run;
  }
  return out;
}

const SMALL_SILHOUETTE = [
  "..........##....",
  ".....####.###...",
  "...###########..",
  "..##############",
  "..############..",
  "..##.##...##.#..",
  ".#..............",
  "#...............",
  ".##.............",
];

/** The opossum silhouette as a tray icon: white on a dark taskbar, black on a light one. */
function trayIcon() {
  const { w, h, px } = OPPO.sprites.silhouette;
  const pixels = decodeRLE(px, w * h);
  const light = nativeTheme.shouldUseDarkColorsForSystemIntegratedUI ?? nativeTheme.shouldUseDarkColors;
  const v = light ? 255 : 0;
  const img = nativeImage.createEmpty();
  const small = SMALL_SILHOUETTE.join("").split("").map((c) => (c === "#" ? 1 : 0));
  for (const scale of [1, 1.25, 1.5, 2, 3]) {
    const size = Math.round(16 * scale);
    // Under 24 pixels the big silhouette gets muddy, so small sizes use a hand-drawn 16-pixel one.
    const buffer = size < 24 ? iconBitmap(small, 16, SMALL_SILHOUETTE.length, size, v) : iconBitmap(pixels, w, h, size, v);
    img.addRepresentation({ scaleFactor: scale, width: size, height: size, buffer });
  }
  return img;
}

/** The silhouette fitted into a size×size square (BGRA): whole-pixel scaling when it fits, nearest-neighbour otherwise. */
function iconBitmap(pixels, w, h, size, v) {
  const buf = Buffer.alloc(size * size * 4);
  const k = Math.floor(size / w);
  const outW = k >= 1 ? w * k : size;
  const outH = k >= 1 ? h * k : Math.max(1, Math.round((h * size) / w));
  const ox = Math.floor((size - outW) / 2), oy = Math.floor((size - outH) / 2);
  for (let y = 0; y < outH; y++) for (let x = 0; x < outW; x++) {
    const sx = Math.min(w - 1, Math.floor(((x + 0.5) * w) / outW));
    const sy = Math.min(h - 1, Math.floor(((y + 0.5) * h) / outH));
    if (!pixels[sy * w + sx]) continue;
    const o = ((oy + y) * size + (ox + x)) * 4;
    buf[o] = v; buf[o + 1] = v; buf[o + 2] = v; buf[o + 3] = 255;
  }
  return buf;
}

// ---------- Windows ----------

let tray = null, popover = null, endWin = null, dramaWin = null;
let lastBlurHide = 0;
const POPOVER_W = 296, END_W = 270, DRAMA_W = 360;

function makeWindow(view, width, extra = {}) {
  const win = new BrowserWindow({
    width, height: 400, show: false, frame: false, resizable: false, maximizable: false, minimizable: false,
    fullscreenable: false, skipTaskbar: true, alwaysOnTop: true, backgroundColor: "#f6f4d2", title: "Pomo Oppo",
    icon: path.join(__dirname, "assets", "icon.png"),
    webPreferences: { preload: path.join(__dirname, "preload.js"), backgroundThrottling: false, contextIsolation: true, sandbox: true },
    ...extra,
  });
  win.removeMenu();
  win.loadFile(path.join(__dirname, "index.html"), { query: { view } });
  win.webContents.setWindowOpenHandler(() => ({ action: "deny" }));
  win.webContents.on("will-navigate", (e) => e.preventDefault());
  return win;
}

function placePopover() {
  const b = tray && !tray.isDestroyed() ? tray.getBounds() : null;
  const point = b && b.width ? { x: b.x + b.width / 2, y: b.y + b.height / 2 } : screen.getCursorScreenPoint();
  const wa = screen.getDisplayNearestPoint(point).workArea;
  const [w, h] = popover.getSize();
  let x = Math.round(point.x - w / 2);
  x = Math.min(Math.max(x, wa.x + 8), wa.x + wa.width - w - 8);
  const taskbarAtTop = b && b.y < wa.y + wa.height / 2;
  const y = taskbarAtTop ? wa.y + 8 : wa.y + wa.height - h - 8;
  popover.setPosition(x, Math.max(wa.y, y));
}

function showPopover() {
  placePopover();
  popover.show();
  popover.focus();
  popover.webContents.send("shown");
}
function togglePopover() {
  if (popover.isVisible()) popover.hide();
  else if (Date.now() - lastBlurHide > 300) showPopover();  // the click that closed it shouldn't reopen it
}

function showEndPopup() {
  if (!endWin || endWin.isDestroyed()) endWin = makeWindow("end", END_W);
  const wa = screen.getPrimaryDisplay().workArea;
  const show = () => {
    const [w, h] = endWin.getSize();
    endWin.setPosition(wa.x + wa.width - w - 16, wa.y + 12);
    endWin.setAlwaysOnTop(true, "screen-saver");
    endWin.setVisibleOnAllWorkspaces(true);
    endWin.showInactive();  // floats above everything without taking the keyboard away from you
  };
  if (endWin.webContents.isLoading()) endWin.webContents.once("did-finish-load", () => setTimeout(show, 50)); else show();
}
function closeEndPopup() { if (endWin && !endWin.isDestroyed()) endWin.hide(); }

function showDrama() {
  if (!dramaWin || dramaWin.isDestroyed()) dramaWin = makeWindow("drama", DRAMA_W);
  const show = () => { dramaWin.center(); dramaWin.show(); dramaWin.focus(); };
  if (dramaWin.webContents.isLoading()) dramaWin.webContents.once("did-finish-load", () => setTimeout(show, 50)); else show();
}
function closeDrama() { if (dramaWin && !dramaWin.isDestroyed()) dramaWin.hide(); }

// ---------- Engine ----------

let engine = null;
let lastNotification = null;

function broadcast() {
  if (!engine) return;
  const state = { ...engine.snapshot(), systemDark: nativeTheme.shouldUseDarkColors };
  for (const w of [popover, endWin, dramaWin]) if (w && !w.isDestroyed()) w.webContents.send("state", state);
  if (tray && !tray.isDestroyed()) {
    tray.setToolTip(engine.runState === "idle" ? "Pomo Oppo" : `Pomo Oppo - ${state.phaseTitle} ${state.remainingText}${engine.runState === "paused" ? " (paused)" : ""}`);
  }
}

function buildEngine() {
  engine = new Engine({
    store: fileStore(),
    strings: OPPO.strings,
    systemLang: app.getPreferredSystemLanguages()[0] || app.getLocale(),
    hooks: {
      play: (sfx, loud) => popover && !popover.isDestroyed() && popover.webContents.send("play", sfx, loud),
      notify: (title, body) => {
        if (SMOKE || !Notification.isSupported()) return;
        lastNotification = new Notification({ title, body, silent: true, icon: path.join(__dirname, "assets", "icon.png") });
        lastNotification.on("click", showPopover);
        lastNotification.show();
      },
      showEndPopup, closeEndPopup, showDrama, closeDrama,
      changed: broadcast,
    },
  });
}

const ACTIONS = new Set(["start", "pause", "toggle", "reset", "skip", "choose", "set", "previewDrama", "previewEndPopup",
  "dismissDrama", "dismissEndPopup"]);

ipcMain.handle("state", () => ({ ...engine.snapshot(), systemDark: nativeTheme.shouldUseDarkColors }));
ipcMain.handle("week", (_e, offset) => engine.week(Math.min(0, Math.round(Number(offset) || 0))));
ipcMain.handle("month", (_e, offset) => engine.month(Math.min(0, Math.round(Number(offset) || 0))));
ipcMain.on("action", (_e, name, ...args) => { if (ACTIONS.has(name)) engine[name](...args); });
ipcMain.on("preview-mood", (_e, mood) => {
  if (!engine.settings.devMode) return;
  engine.previewMood = ["focus", "rest", "celebrate"].includes(mood) ? mood : null;
  broadcast();
});
ipcMain.on("seen-pals", () => { engine.hasNewPal = false; broadcast(); });
ipcMain.on("onboarded", () => { engine.set({ onboarded: true }); engine.play("start"); });
ipcMain.on("resize", (e, height) => {
  const win = BrowserWindow.fromWebContents(e.sender);
  if (!win) return;
  const h = Math.max(120, Math.min(900, Math.ceil(Number(height) || 0)));
  const [w, cur] = win.getContentSize();
  if (cur === h) return;
  win.setContentSize(w, h);
  if (win === popover && popover.isVisible()) placePopover();
  if (win === endWin && endWin.isVisible()) {
    const wa = screen.getPrimaryDisplay().workArea;
    endWin.setPosition(wa.x + wa.width - endWin.getSize()[0] - 16, wa.y + 12);
  }
  if (win === dramaWin && dramaWin.isVisible()) dramaWin.center();
});
ipcMain.on("hide", (e) => { const w = BrowserWindow.fromWebContents(e.sender); if (w) w.hide(); });
ipcMain.on("open", (_e, which) => { if (LINKS[which]) shell.openExternal(LINKS[which]); });
// SHARE: Windows has no share menu for desktop apps, so the message and the link go to the clipboard.
const SHARE_URL = "https://flavioxcp02-ux.github.io/pomo-oppo/?ref=app-share";
ipcMain.handle("share", (_e, text) => { clipboard.writeText(`${String(text)} ${SHARE_URL}`); return true; });
ipcMain.handle("login-item", () => app.getLoginItemSettings().openAtLogin);
ipcMain.handle("set-login-item", (_e, on) => {
  app.setLoginItemSettings({ openAtLogin: !!on });
  return app.getLoginItemSettings().openAtLogin;
});
ipcMain.handle("info", () => ({ version: app.getVersion(), isDev: !app.isPackaged, smoke: SMOKE }));
ipcMain.on("quit", () => { engine.saveToday(); app.quit(); });

// ---------- Start ----------

app.on("second-instance", () => popover && showPopover());
app.on("window-all-closed", (e) => e.preventDefault());  // a tray app keeps running with no windows
app.on("before-quit", () => engine && engine.saveToday());

app.whenReady().then(() => {
  buildEngine();
  popover = makeWindow("popover", POPOVER_W);
  popover.on("blur", () => {
    if (SMOKE || !popover.isVisible()) return;
    popover.hide();
    lastBlurHide = Date.now();
  });

  tray = new Tray(trayIcon());
  tray.setToolTip("Pomo Oppo");
  tray.on("click", togglePopover);
  tray.on("right-click", () => {
    tray.popUpContextMenu(Menu.buildFromTemplate([
      { label: engine.tr("tray.open"), click: showPopover },
      { label: engine.tr(engine.runState === "running" ? "tray.pause" : "tray.start"), click: () => engine.toggle() },
      { type: "separator" },
      { label: engine.tr("tray.quit"), click: () => { engine.saveToday(); app.quit(); } },
    ]));
  });
  nativeTheme.on("updated", () => { tray.setImage(trayIcon()); broadcast(); });

  setInterval(() => engine.tick(), 1000);

  if (SMOKE) { require("./smoke.js").run({ dir: smokeDir, engine, popover, getEnd: () => endWin, getDrama: () => dramaWin, tray, trayImage: trayIcon(), showPopover, store: fileStore() }); return; }
  // The first time, open the welcome screen so people find Oppo.
  popover.webContents.once("did-finish-load", () => { if (!engine.settings.onboarded) setTimeout(showPopover, 400); });
});
