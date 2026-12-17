// Pomo Oppo for Windows: every window's interface (the tray pop-over, the "session done" pop-up, the drama).
// It draws with the Mac app's own pixel font, sprites, animations and palettes (data.js).
"use strict";
(() => {
  const D = window.OPPO;
  const api = window.pomo;
  const view = new URLSearchParams(location.search).get("view") || "popover";
  // On a phone everything is one screen: the "session done" and drama screens take its place while they're up.
  const PHONE = !!api.phone;
  if (PHONE) document.documentElement.classList.add("phone");
  // Old WebViews (Chrome < 84, e.g. an un-updated Android 11) lay out flexbox without `gap`: use margins there.
  (() => {
    const f = document.createElement("div");
    f.style.cssText = "display:flex;flex-direction:column;row-gap:1px;position:absolute;visibility:hidden";
    f.appendChild(document.createElement("div")); f.appendChild(document.createElement("div"));
    document.documentElement.appendChild(f);
    if (f.scrollHeight !== 1) document.documentElement.classList.add("nogap");
    f.remove();
  })();
  const root = document.getElementById("root");
  root.className = view;

  let S = null;            // the engine's latest state
  let info = { version: "", isDev: false, smoke: false };
  let tab = "timer";
  let statsOffset = 0, week = null;
  let statsMonth = false, monthOffset = 0, month = null;  // STATS: the week chart or the month calendar
  let draft = null;        // SETUP's unsaved settings
  let showDev = false;
  let loginOn = false;
  let premiumNotYet = false, notYetTimer = null;  // Android: GET PREMIUM was tapped before Google Play had the product
  let peek = null;         // Android: a premium palette being previewed in SETUP (not chosen: it isn't owned)

  // ---------- Pixels ----------

  const CODES = { ".": 0, p: 1, m: 2, k: 3, s: 4, h: 5, j: 6, n: 7 };
  const TONE_KEYS = ["", "p", "m", "k", "s", "h", "j", "n"];
  function decode(rle, n) {
    const out = new Uint8Array(n);
    let i = 0, j = 0;
    while (j < rle.length) {
      const c = CODES[rle[j++]];
      let num = "";
      while (j < rle.length && rle[j] >= "0" && rle[j] <= "9") num += rle[j++];
      const run = num ? +num : 1;
      out.fill(c, i, i + run);
      i += run;
    }
    return out;
  }
  const spriteCache = new Map();
  function sprite(s) {
    if (!spriteCache.has(s)) spriteCache.set(s, { w: s.w, h: s.h, px: decode(s.px, s.w * s.h) });
    return spriteCache.get(s);
  }
  const buf = (w, h) => ({ w, h, px: new Uint8Array(w * h) });
  function fill(b, x, y, w, h, c) {
    for (let yy = y; yy < y + h; yy++) for (let xx = x; xx < x + w; xx++)
      if (xx >= 0 && yy >= 0 && xx < b.w && yy < b.h) b.px[yy * b.w + xx] = c;
  }
  function blit(b, s, x, y, as = 0) {
    for (let yy = 0; yy < s.h; yy++) for (let xx = 0; xx < s.w; xx++) {
      const c = s.px[yy * s.w + xx];
      if (c) fill(b, x + xx, y + yy, 1, 1, as || c);
    }
  }

  /** A pixel buffer as SVG: one path per tone, filled with the palette's colors. */
  function svg(b, scale, { tone = null, cls = "", label = null } = {}) {
    const paths = {};
    for (let y = 0; y < b.h; y++) {
      let x = 0;
      while (x < b.w) {
        const c = b.px[y * b.w + x];
        if (!c) { x++; continue; }
        let run = 1;
        while (x + run < b.w && b.px[y * b.w + x + run] === c) run++;
        const key = tone || TONE_KEYS[c];
        paths[key] = (paths[key] || "") + `M${x} ${y}h${run}v1h-${run}z`;
        x += run;
      }
    }
    const fills = { p: "var(--p)", m: "var(--m)", k: "var(--k)", s: "var(--s)", h: "var(--h)", j: "var(--j)", n: "var(--n)", text: "currentColor" };
    const body = Object.entries(paths).map(([k, d]) => `<path fill="${fills[k]}" d="${d}"/>`).join("");
    const aria = label ? `role="img" aria-label="${esc(label)}"` : `aria-hidden="true"`;
    return `<svg class="px ${cls}" ${aria} width="${b.w * scale}" height="${b.h * scale}" viewBox="0 0 ${b.w} ${b.h}" shape-rendering="crispEdges">${body}</svg>`;
  }
  const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]);

  // ---------- Languages (the texts table comes from the Mac app, through data.js) ----------

  const lang = () => (S && D.langs.includes(S.lang) ? S.lang : "en");
  /** A text in the current language, with its {placeholders} filled in. */
  function t(key, vars = {}) {
    const row = D.strings[key];
    let s = row ? row[D.langs.indexOf(lang())] : key;
    for (const [k, v] of Object.entries(vars)) s = s.split(`{${k}}`).join(String(v));
    return s;
  }

  // ---------- The pixel font (5x7, accents drawn above, as in PixelFont.swift) ----------

  const GLYPHS = {};
  for (const [ch, rows] of Object.entries(D.glyphs)) GLYPHS[ch] = rows.split("|").map((r) => [...r].map((c) => c === "#"));
  const normalize = (s) => String(s).replace(/…/g, "...").replace(/[—–]/g, "-").replace(/[’‘]/g, "'").replace(/[\u201C\u201D]/g, '"').toUpperCase()
    .split("").filter((c) => GLYPHS[c] || c === " " || c === "\n").join("");
  function wrap(text, maxChars) {
    const lines = [];
    for (const para of normalize(text).split("\n")) {
      let line = "";
      for (const word of para.split(" ").filter(Boolean)) {
        const cand = line ? line + " " + word : word;
        if (cand.length <= maxChars || !line) line = cand; else { lines.push(line); line = word; }
      }
      lines.push(line);
    }
    return lines;
  }
  const hasAccent = (line) => [...line].some((c) => GLYPHS[c] && GLYPHS[c].length > 7);
  /** Accents sit in the gap above a letter. `top`: rows on top of the first line that only hold accents. */
  function textBuf(lines, align) {
    const maxLen = Math.max(0, ...lines.map((l) => l.length));
    const top = hasAccent(lines[0] || "") ? 3 : 0;
    const pitch = 10 + (lines.slice(1).some(hasAccent) ? 3 : 0);  // so a later line's accents never touch the line above
    const b = buf(Math.max(1, maxLen * 6 - 1), Math.max(1, top + (lines.length - 1) * pitch + 7));
    b.top = top;
    lines.forEach((line, li) => {
      const lw = line.length * 6 - 1;
      let x = align === "leading" ? 0 : align === "center" ? Math.floor((b.w - lw) / 2) : b.w - lw;
      const y = top + li * pitch;
      for (const ch of line) {
        const g = GLYPHS[ch];
        if (g) {
          const accent = g.length - 7;
          g.forEach((row, gy) => {
            const py = y + gy - accent - (gy < accent ? 1 : 0);
            row.forEach((on, gx) => { if (on) fill(b, x + gx, py, 1, 1, 3); });
          });
        }
        x += 6;
      }
    });
    return b;
  }
  /** Pixel text. `width` (in CSS pixels) wraps it; `tone` is "ink" or "mid" (mid falls back to ink when hard to read). */
  function T(text, { scale = 2, width = null, align = "center", tone = null } = {}) {
    const maxChars = width ? Math.max(1, Math.floor((width / scale + 1) / 6)) : 10000;
    const b = textBuf(wrap(text, maxChars), align);
    const cls = tone ? `t-${tone}` : "";
    // The accent rows go above the text's box, so words with and without accents line up.
    const art = svg(b, scale, { tone: "text", cls });
    const lifted = b.top ? art.replace("<svg ", `<svg style="margin-top:-${b.top * scale}px" `) : art;
    return lifted + `<span class="vh">${esc(text)}</span>`;
  }

  // ---------- Palettes ----------

  const lum = (hex) => {
    const c = [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16) / 255).map((v) => (v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4));
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
  };
  const contrast = (a, b) => { const x = lum(a), y = lum(b); return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05); };
  let palette = D.palettes[0];
  function resolvePalette() {
    const id = peek || S.settings.paletteID;
    return D.palettes.find((p) => p.id === id) || D.palettes.find((p) => p.id === (S.systemDark ? "coal" : "oppo"));
  }
  function applyPalette() {
    const p = resolvePalette();
    if (p === palette && document.documentElement.style.getPropertyValue("--p")) return;
    palette = p;
    const st = document.documentElement.style;
    for (const k of ["p", "m", "k", "s", "h", "j", "n"]) st.setProperty("--" + k, p[k]);
    st.setProperty("--sub", contrast(p.m, p.p) >= 4.5 ? p.m : p.k);
    const label = p.dark ? p.p : p.k;  // the primary button, as in the Mac app
    const ok = contrast(label, p.m) >= 4.5;
    st.setProperty("--btn", ok ? p.m : p.k);
    st.setProperty("--on-btn", ok ? label : p.p);
    colorCache.clear();
    if (api.theme) api.theme(p.p, p.dark);
  }

  // ---------- Scenes (canvases animated at 5 frames a second, like the app) ----------

  const decoded = new Map();
  function frames(key) {
    if (!decoded.has(key)) {
      const s = D.scenes[key];
      decoded.set(key, s ? { w: s.w, h: s.h, frames: s.frames.map((f) => decode(f, s.w * s.h)) } : null);
    }
    return decoded.get(key);
  }
  const colorCache = new Map();
  function rgb(code) {
    if (!colorCache.has(code)) {
      const hex = palette[TONE_KEYS[code]];
      colorCache.set(code, hex ? [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16)) : null);
    }
    return colorCache.get(code);
  }
  function drawScenes() {
    const frame = Math.floor(Date.now() / 200);
    for (const c of document.querySelectorAll("canvas.scene")) {
      const key = c.dataset.scene + (palette.dark ? "-dark" : "");
      const f = frames(key) || frames(c.dataset.scene);
      if (!f) continue;
      if (c.width !== f.w) { c.width = f.w; c.height = f.h; }
      const scale = +c.dataset.scale;
      c.style.width = f.w * scale + "px"; c.style.height = f.h * scale + "px";
      const ctx = c.getContext("2d");
      const img = ctx.createImageData(f.w, f.h);
      const px = f.frames[frame % f.frames.length];
      const bg = rgb(1);
      for (let i = 0; i < px.length; i++) {
        const v = rgb(px[i]) || bg;
        img.data[i * 4] = v[0]; img.data[i * 4 + 1] = v[1]; img.data[i * 4 + 2] = v[2]; img.data[i * 4 + 3] = 255;
      }
      ctx.putImageData(img, 0, 0);
    }
  }
  const scene = (mood, animal, scale, label) =>
    `<canvas class="scene" role="img" aria-label="${esc(label || t("art", { name: S.animalName }))}" data-scene="${animal}-${mood}" data-scale="${scale}"></canvas>`;

  // ---------- Pieces ----------

  const link = (act, inner, { dim = false, arg = "", label = "", disabled = false } = {}) =>
    `<button class="link${dim ? " dim" : ""}" data-act="${act}" data-arg="${esc(arg)}"${label ? ` aria-label="${esc(label)}"` : ""}${disabled ? " disabled" : ""}>${inner}</button>`;
  const primary = (act, inner, { arg = "", disabled = false, style = "" } = {}) =>
    `<button class="primary" data-act="${act}" data-arg="${esc(arg)}"${disabled ? " disabled" : ""}${style ? ` style="${style}"` : ""}>${inner}</button>`;
  const formatMinutes = (sec) => { const m = Math.floor(sec / 60); return m >= 60 ? `${Math.floor(m / 60)}H ${String(m % 60).padStart(2, "0")}M` : `${m}M`; };
  const hhmm = (min) => `${String(Math.floor(min / 60)).padStart(2, "0")}:${String(min % 60).padStart(2, "0")}`;

  // ---------- Views ----------

  function popoverView() {
    if (!S.settings.onboarded) return PHONE ? `<section class="pane tab-welcome">${welcomeView()}</section>` : welcomeView();
    const tabs = ["timer", "stats", "pals", "setup"].map((id) => {
      const label = t("tab." + id) + (id === "pals" && S.hasNewPal ? "*" : "");
      return `<button class="link${tab === id ? " on" : " dim"}" data-act="tab" data-arg="${id}" aria-pressed="${tab === id}">
        <span class="col gap4">${T(label, { scale: 1.5 })}<span class="underline${tab === id ? " on" : ""}"></span></span></button>`;
    }).join("");
    const body = { timer: timerTab, stats: statsTab, pals: palsTab, setup: setupTab }[tab]();
    // On a phone the tab's content gets the rest of the screen, spread over its height (see ui.css).
    return PHONE ? `<nav class="tabs">${tabs}</nav><section class="pane tab-${tab}">${body}</section>` : `<nav class="tabs">${tabs}</nav>${body}`;
  }

  function timerTab() {
    const every = Math.max(S.settings.longBreakEvery, 1);
    const dots = Array.from({ length: every }, (_, i) =>
      svg(sprite(i < S.cycleCount % every ? D.sprites.dotFull : D.sprites.dotEmpty), 1.5)).join("");
    const action = t(S.runState === "running" ? "timer.pause" : S.runState === "paused" ? "timer.resume" : "timer.start");
    const actionScale = action.length > 7 ? 1.5 : 2;  // CONTINUAR only fits the button at the smaller size
    return `
      ${scene(S.mood, S.animal, 4)}
      ${S.settings.devMode ? devBar() : ""}
      <div class="caption wide">${T(S.caption, { scale: 1.5, width: 256 })}</div>
      ${S.drama && S.drama.revealed ? primary("dismissDrama", T(t("timer.phew"))) : ""}
      <div class="col gap8">
        ${T(S.phaseTitle, { scale: 1.5, tone: "mid" })}
        <div role="timer" aria-label="${esc(t("timer.remaining", { time: S.remainingText }))}">${T(S.remainingText, { scale: 6 })}</div>
        <div class="row center gap5">${dots}</div>
      </div>
      <div class="row center gap6">
        ${link("reset", T(t("timer.reset"), { scale: 1.5 }), { dim: true })}
        ${primary("toggle", `<span style="width:84px;height:14px;display:flex;justify-content:center;align-items:center">${T(action, { scale: actionScale })}</span>`)}
        ${link("skip", T(t("timer.skip"), { scale: 1.5 }), { dim: true })}
      </div>
      <div class="col gap6">
        <div class="row between">${T(t("timer.today"), { scale: 1.5 })}${T(S.todayText, { scale: 1.5 })}</div>
        <div class="progress" role="progressbar" aria-valuenow="${Math.round(S.goalProgress * 100)}" aria-valuemin="0" aria-valuemax="100">
          <div class="track"></div><div class="fill" style="width:${Math.floor((256 * S.goalProgress) / 2) * 2}px"></div></div>
        <div class="row between">${T(t("timer.streak", { n: S.streak }), { scale: 1.5, tone: "mid" })}${T(S.goalReached ? t("timer.goalMet") : t("timer.check", { time: S.deadlineText }), { scale: 1.5, tone: "mid" })}</div>
      </div>`;
  }

  function devBar() {
    const moods = [["IDLE", ""], ["FOCUS", "focus"], ["REST", "rest"], ["PARTY", "celebrate"]];
    return `<div class="col gap2">
      <div class="row between">${link("cyclePal", T("<", { scale: 1.5 }), { dim: true, arg: "-1", label: "Previous pal" })}
        ${T(`DEV: ${S.animalName}`, { scale: 1.5, tone: "mid" })}
        ${link("cyclePal", T(">", { scale: 1.5 }), { dim: true, arg: "1", label: "Next pal" })}</div>
      <div class="row between">${moods.map(([l, m]) => link("previewMood", T(l, { scale: 1 }), { dim: (S.previewMood || "") !== m, arg: m })).join("")}
        ${link("previewDrama", T("DRAMA", { scale: 1 }), { dim: true })}${link("previewEndPopup", T("DONE", { scale: 1 }), { dim: true })}</div>
      ${api.test ? testBar() : ""}
    </div>`;
  }

  /** Android test build only: tools for trying everything on a phone. */
  function testBar() {
    const b = (arg, label) => link("test", T(label, { scale: 1 }), { dim: true, arg });
    const prem = S.premium && S.premium.has;
    return `<div class="row between">${b("premium", prem ? "PREMIUM:ON" : "PREMIUM:OFF")}${b("unlockAll", "ALL PALS")}${b("lockPals", "LOCK PALS")}</div>
      <div class="row between">${b("addDay", "+1 DAY")}${b("clearDays", "NO DAYS")}${b("endSoon", "END IN 5S")}${b("intro", "INTRO")}</div>`;
  }

  function statsChart(days, goal) {
    const b = buf(140, 60);
    const base = 47, area = 38;
    const maxV = Math.max(goal * 1.25, ...days.map((d) => d.record.focusSeconds), 3600);
    const h = (v) => Math.round((v / maxV) * area);
    const goalY = base - h(goal);
    for (let x = 0; x < 140; x += 4) fill(b, x, goalY, 2, 1, 2);
    fill(b, 0, base, 140, 1, 3);
    const letters = [...t("stats.days")];
    days.forEach((day, i) => {
      const x = 5 + i * 20;
      const bh = h(day.record.focusSeconds);
      const met = day.record.focusSeconds >= goal && goal > 0;
      if (bh > 0) fill(b, x, base - bh, 10, bh, met ? 3 : 2);
      if (met) blit(b, sprite(D.sprites.star), x + 2, base - bh - 7);
      blit(b, textBuf([letters[i]], "leading"), x + 3, base + 4, day.isToday ? 3 : 2);
      if (day.isToday) fill(b, x + 3, base + 12, 5, 1, 3);
    });
    return b;
  }

  /** The month's calendar, as in the Mac app: a square per day, filled on the days with at least one pomodoro. */
  function calendarChart(m) {
    const cell = 16, cellH = 14, gap = 2, top = 11;
    const rows = Math.ceil((m.lead + m.days.length) / 7);
    const b = buf(7 * cell + 6 * gap, top + rows * (cellH + gap));
    [...t("stats.days")].forEach((l, i) => blit(b, textBuf([l], "leading"), i * (cell + gap) + 6, 0, 2));
    m.days.forEach((day, i) => {
      const slot = m.lead + i, x = (slot % 7) * (cell + gap), y = top + Math.floor(slot / 7) * (cellH + gap);
      const done = day.record.pomodoros >= 1;
      let number = 2;
      if (done) { fill(b, x, y, cell, cellH, 3); number = 1; }
      else if (day.isFuture) number = 2;
      else { fill(b, x, y, cell, 1, 2); fill(b, x, y + cellH - 1, cell, 1, 2); fill(b, x, y, 1, cellH, 2); fill(b, x + cell - 1, y, 1, cellH, 2); }
      if (day.isToday) { if (!done) number = 3; fill(b, x, y + cellH + 1, cell, 1, 3); }
      const n = textBuf([String(i + 1)], "leading");
      blit(b, n, x + Math.floor((cell - n.w + 1) / 2), y + 4, number);
    });
    return b;
  }

  const statsRow = (l, r, dim = false) => `<div class="row between">${T(l, { scale: 1.5, tone: dim ? "mid" : null })}${T(r, { scale: 1.5, tone: dim ? "mid" : null })}</div>`;
  function statsNav(title, act, offset, prev, next) {
    return `<div class="row between">
        ${link(act, T("<", { scale: 1.5 }), { dim: true, arg: "-1", label: prev })}
        ${T(title, { scale: 1.5 })}
        <span style="visibility:${offset >= 0 ? "hidden" : "visible"}">${link(act, T(">", { scale: 1.5 }), { dim: true, arg: "1", label: next, disabled: offset >= 0 })}</span>
      </div>`;
  }

  function statsTab() {
    const modes = [["week", false], ["month", true]].map(([id, m]) => {
      const on = statsMonth === m;
      return `<button class="link${on ? " on" : " dim"}" style="margin:0 12px" data-act="statsMode" data-arg="${id}" aria-pressed="${on}">
        <span class="col gap4">${T(t("stats." + id), { scale: 1.5 })}<span class="underline${on ? " on" : ""}"></span></span></button>`;
    }).join("");
    const head = `<div class="row center">${modes}</div>`;  // margins, not gap: old Android WebViews ignore gap
    const view = statsMonth ? monthView() : weekView();
    // Phone: the toggle and the chart stay put at the top and the numbers sit at the bottom,
    // so switching between WEEK and MONTH doesn't make the screen jump.
    if (PHONE) return `<div class="col gap14 statsTop">${head}${view.top}</div><div class="col statsBottom">${view.bottom}</div>`;
    return head + view.top + view.bottom;
  }

  function weekView() {
    if (!week) { loadWeek(); return { top: `<div style="height:300px"></div>`, bottom: "" }; }
    const days = week;
    const total = days.reduce((a, d) => a + d.record.focusSeconds, 0);
    const pomos = days.reduce((a, d) => a + d.record.pomodoros, 0);
    const met = days.filter((d) => d.record.focusSeconds >= S.goalSeconds).length;
    const elapsed = statsOffset < 0 ? 7 : (days.findIndex((d) => d.isToday) + 1 || 7);
    const locale = { en: "en-US", es: "es-ES", pt: "pt-BR" }[lang()];
    const fmt = (iso) => new Date(iso).toLocaleDateString(locale, lang() === "en" ? { month: "short", day: "numeric" } : { day: "numeric", month: "short" }).replace(/\./g, "").replace(/ de /g, " ");
    return { top: `
      ${statsNav(statsOffset === 0 ? t("stats.thisWeek") : `${fmt(days[0].date)} - ${fmt(days[6].date)}`, "week", statsOffset, t("stats.prevWeek"), t("stats.nextWeek"))}
      ${svg(statsChart(days, S.goalSeconds), 1.8, { label: t("stats.chart") })}`, bottom: `
      <div class="col gap10">
        ${statsRow(t("stats.total"), formatMinutes(total))}
        ${statsRow(t("stats.avg"), formatMinutes(total / Math.max(elapsed, 1)))}
        ${statsRow(t("stats.goals"), `${met}/7`)}
        ${statsRow(t("stats.pomodoros"), `${pomos}`)}
        <div style="height:4px"></div>
        ${statsRow(t("stats.allTime"), formatMinutes(S.lifetime.focusSeconds), true)}
        ${statsRow(t("stats.best"), `${S.lifetime.bestStreak}`, true)}
      </div>` };
  }

  function monthView() {
    if (!month) { loadMonth(); return { top: `<div style="height:300px"></div>`, bottom: "" }; }
    const locale = { en: "en-US", es: "es-ES", pt: "pt-BR" }[lang()];
    const name = new Date(month.year, month.month, 1).toLocaleDateString(locale, { month: "long" });
    const past = month.days.filter((d) => !d.isFuture);
    const done = past.filter((d) => d.record.pomodoros >= 1).length;
    const met = past.filter((d) => S.goalSeconds > 0 && d.record.focusSeconds >= S.goalSeconds).length;
    const total = past.reduce((a, d) => a + d.record.focusSeconds, 0);
    const pomos = past.reduce((a, d) => a + d.record.pomodoros, 0);
    return { top: `
      ${statsNav(`${name} ${month.year}`, "month", monthOffset, t("stats.prevMonth"), t("stats.nextMonth"))}
      ${svg(calendarChart(month), 2, { label: t("stats.calendar", { n: done }) })}
      <div class="col" style="padding:2px 0">
        ${T(t("stats.legend"), { scale: 1, width: 256 })}
        <div class="col gap5" style="margin-top:12px">
          ${T(t("stats.quote"), { scale: 1, width: 236, tone: "mid" })}
          ${T(t("stats.quoteBy"), { scale: 1, tone: "mid" })}
        </div>
      </div>`, bottom: `
      <div class="col gap10">
        ${statsRow(t("stats.daysDone"), `${done}/${past.length}`)}
        ${statsRow(t("stats.goals"), `${met}`)}
        ${statsRow(t("stats.total"), formatMinutes(total))}
        ${statsRow(t("stats.pomodoros"), `${pomos}`)}
      </div>` };
  }

  function palsTab() {
    const P = S.premium;  // Android only
    const cards = S.pals.map((a) => {
      const open = a.unlocked || S.settings.devMode;
      const forSale = !open && P && a.premium;  // a premium pal: tapping it offers premium
      const selected = S.animal === a.id;
      const key = `${a.id}-${open ? "open" : "closed"}${palette.dark ? "-dark" : ""}`;
      const portrait = svg(sprite(D.portraits[key]), 2.5, { tone: open ? null : "m" });
      const label = open ? t("pal.label", { name: a.name, species: a.species }) : forSale ? t("prem.locked") : t("pal.locked", { rule: a.unlockText });
      return `<button class="link card" data-act="${forSale ? "buyPremium" : "choose"}" data-arg="${a.id}"${open || forSale ? "" : " disabled"}
          aria-label="${esc(label)}">
        <span class="portrait">${portrait}</span>
        ${T(open ? a.name : "???", { scale: 1.5, tone: open ? null : "mid" })}
        <span class="underline${selected ? " on" : ""}"></span>
        ${open ? "" : forSale ? T(t("prem.tag"), { scale: 1.5, tone: "mid" }) : T(`${a.unlockText} ${a.progress.done}/${a.progress.needed}`, { scale: 1.5, width: 116, tone: "mid" })}
      </button>`;
    }).join("");
    return `<div class="grid">${cards}</div>${premiumOffer()}`;
  }

  /** Android: what premium is and the button that buys it (nothing once it's owned). */
  function premiumOffer() {
    const P = S.premium;
    if (!P || P.has) return "";
    const action = P.pending ? T(t("prem.pending"), { scale: 1.5, tone: "mid" })
      : !P.available ? T(t("prem.unavailable"), { scale: 1, width: 256, tone: "mid" })
      : primary("buyPremium", `<span class="getPremium">${svg(sprite(D.sprites.crown), 1.5, { tone: "text" })}<span>${
        T(t("prem.get") + (P.price ? "\n" + P.price : ""), { scale: 1.5 })}</span></span>`)
        + (premiumNotYet && !P.price ? T(t("prem.notYet"), { scale: 1, width: 256, tone: "mid" }) : "");
    return `<div class="col gap8 premiumOffer">${T(t("prem.what"), { scale: 1, width: 256, tone: "mid" })}${action}</div>`;
  }
  const paletteLocked = (id) => !!(S.premium && !S.premium.has && !S.premium.freePalettes.includes(id));

  const STEPPERS = [  // [text key, setting, min, max, step, format]
    ["set.focus", "focusMinutes", 5, 120, 5, (v) => `${v}M`],
    ["set.short", "shortBreakMinutes", 5, 60, 5, (v) => `${v}M`],
    ["set.long", "longBreakMinutes", 5, 90, 5, (v) => `${v}M`],
    ["set.every", "longBreakEvery", 2, 12, 1, (v) => `${v}`],
    ["set.goal", "dailyGoalMinutes", 15, 960, 15, (v) => formatMinutes(v * 60)],
    ["set.check", "deadlineMinutes", 0, 24 * 60 - 15, 15, hhmm],
  ];
  const DRAFT_KEYS = ["focusMinutes", "shortBreakMinutes", "longBreakMinutes", "longBreakEvery", "dailyGoalMinutes", "deadlineMinutes", "autoStartNext", "soundsOn", "endPopup"];
  // Launch at login isn't an engine setting: the system keeps it. It waits for APPLY like the rest.
  const hasChanges = () => draft && (DRAFT_KEYS.some((k) => draft[k] !== S.settings[k]) || (!PHONE && draft.login !== loginOn));
  const check = (label, on, act, arg = "") =>
    `<button class="link check" data-act="${act}" data-arg="${arg}" role="checkbox" aria-checked="${on}">${svg(sprite(on ? D.sprites.checkOn : D.sprites.checkOff), 2)}${T(label, { scale: 1.5 })}</button>`;

  function setupTab() {
    if (!draft) draft = { ...Object.fromEntries(DRAFT_KEYS.map((k) => [k, S.settings[k]])), login: loginOn };
    const steppers = STEPPERS.map(([labelKey, key, , , , format]) => {
      const label = t(labelKey);
      return `
      <div class="row">${T(label, { scale: 1.5 })}<span class="spacer"></span>
        ${link("step", T("<", { scale: 1.5 }), { dim: true, arg: `${key}:-1`, label: t("set.decrease", { label }) })}
        <span class="stepValue">${T(format(draft[key]), { scale: 1.5 })}</span>
        ${link("step", T(">", { scale: 1.5 }), { dim: true, arg: `${key}:1`, label: t("set.increase", { label }) })}
      </div>`;
    }).join("");
    const ids = ["auto", ...D.palettes.map((p) => p.id)];
    const cur = D.palettes.find((p) => p.id === (peek || S.settings.paletteID));
    const swatches = (cur ? [cur] : [D.palettes[0], D.palettes[1]]).map((t) =>
      `<span class="swatch" style="background:${t.k}"><i style="background:${t.k}"></i><i style="background:${t.m}"></i><i style="background:${t.p}"></i></span>`).join("");
    const changed = hasChanges();
    return `<div class="col gap6">
      ${steppers}
      ${languageRow()}
      <div class="col gap6" style="margin-bottom:6px">
        <div class="row">${T(t("set.palette"), { scale: 1.5 })}<span class="spacer"></span>
          ${link("palette", T("<", { scale: 1.5 }), { dim: true, arg: "-1", label: t("set.prev", { label: t("set.palette").toLowerCase() }) })}
          <span class="paletteName">${T(cur ? cur.name + (peek ? " *" : "") : t("set.auto"), { scale: 1.5 })}</span>
          ${link("palette", T(">", { scale: 1.5 }), { dim: true, arg: "1", label: t("set.next", { label: t("set.palette").toLowerCase() }) })}</div>
        <div class="row gap4"><span class="spacer"></span>${swatches}</div>
        ${peek ? premiumOffer() : ""}
      </div>
      ${check(t("set.autoStart"), draft.autoStartNext, "draftToggle", "autoStartNext")}
      ${check(t("set.sounds"), draft.soundsOn, "draftToggle", "soundsOn")}
      ${check(t("set.popup"), draft.endPopup, "draftToggle", "endPopup")}
      ${PHONE ? "" : check(t("set.login"), draft.login, "draftToggle", "login")}
      <div class="row" style="padding:6px 0"><span class="spacer"></span>${primary("apply", T(t("set.apply"), { scale: 1.5 }), { disabled: !changed })}</div>
      ${showDev || S.settings.devMode || info.isDev ? check(t("set.dev"), S.settings.devMode, "devMode") : ""}
      ${S.settings.devMode ? `<div class="wide">${T(t("set.devHint"), { scale: 1, width: 256, align: "leading", tone: "mid" })}</div>` : ""}
      <div class="col gap10" style="padding-top:8px">
      ${S.premium && S.premium.has ? `<div class="row">${T(t(S.premium.owned ? "prem.owned" : "prem.founder"), { scale: 1.5, tone: "mid" })}<span class="spacer"></span></div>` : ""}
      <div class="row">
        <span title="${esc(t("set.shareHelp"))}">${link("share", T(shareCopied ? t("set.copied") : t("set.share"), { scale: 1.5 }), { dim: true })}</span>
        <span class="spacer"></span>
      </div>
      ${api.reportBug ? `<div class="row">
        <span title="${esc(t("set.reportHelp"))}">${link("report", T(t("set.report"), { scale: 1.5 }), { dim: true })}</span>
        <span class="spacer"></span>
      </div>` : ""}
      ${PHONE ? "" : `<div class="row">
        <span title="${esc(t("set.supportHelp"))}">${link("open", T(t("set.support"), { scale: 1.5 }), { dim: true, arg: "support" })}</span>
        <span class="spacer"></span>
        ${link("quit", T(t("set.quit"), { scale: 1.5 }), { dim: true })}
      </div>`}
      </div>
      <div class="col gap4" style="padding-top:10px">
        ${T(t("sig.line", { version: `V${info.version}`, author: "FLAVIO CASTILLO" }), { scale: 1, tone: "mid" })}
        <button class="link" style="padding:0" data-act="open" data-arg="email" title="${esc(t("sig.write", { author: "Flavio Castillo" }))}" aria-label="${esc(t("sig.write", { author: "Flavio Castillo" }))}">${T("POMOOPPOOFICIAL@GMAIL.COM", { scale: 1, tone: "mid" })}</button>
      </div>
    </div>`;
  }

  /** "LANGUAGE  < NAME >": AUTO follows the system. Changes the texts right away. */
  function languageRow() {
    const cur = S.settings.language;
    const name = D.langs.includes(cur) ? D.langNames[cur] : t("set.auto");
    const label = t("set.language").toLowerCase();
    return `<div class="row">${T(t("set.language"), { scale: 1.5 })}<span class="spacer"></span>
      ${link("language", T("<", { scale: 1.5 }), { dim: true, arg: "-1", label: t("set.prev", { label }) })}
      <span class="paletteName">${T(name, { scale: 1.5 })}</span>
      ${link("language", T(">", { scale: 1.5 }), { dim: true, arg: "1", label: t("set.next", { label }) })}</div>`;
  }

  function welcomeView() {
    const step = (n, text) => `<div class="row gap8" style="align-items:flex-start">${T(n, { scale: 1.5, tone: "mid" })}${T(text, { scale: 1.5, width: 236, align: "leading" })}</div>`;
    return `
      ${scene("idle", "opossum", 4, t("art", { name: "Oppo" }))}
      ${T(t("wel.hi"))}
      <div class="col gap10" style="align-items:flex-start">
        ${step("1", t("wel.1"))}
        ${step("2", t("wel.2"))}
        ${step("3", t("wel.3"))}
        ${step("*", t("wel.4"))}
        ${step("+", t(PHONE ? "wel.phone" : "wel.tray"))}
      </div>
      <div class="wide">${languageRow()}</div>
      <div style="padding-top:4px">${primary("onboard", T(t("wel.go")))}</div>`;
  }

  function endView() {
    const focusDone = S.justFinished !== "breakOver" && S.justFinished === "focus";
    const title = t(focusDone ? (S.phase === "longBreak" ? "end.cycle" : "end.pomodoro") : "end.breakOver");
    const sub = focusDone ? t("end.focusSub", { len: S.nextBreakLen, break: S.nextBreakTitle }) : t("end.breakSub", { name: S.animalName });
    const next = S.runState === "running"
      ? primary("dismissEndPopup", T(t("end.ok"), { scale: 1.5 }), { arg: "false" })
      : primary("dismissEndPopup", T(t(focusDone ? "end.startBreak" : "end.startFocus"), { scale: 1.5 }), { arg: "true" });
    return `
      ${scene(focusDone ? "rest" : "focus", S.animal, PHONE ? 4 : 3)}
      ${T(title)}
      ${T(sub, { scale: 1.5, width: 230, tone: "mid" })}
      <div class="row center gap16" style="padding-top:2px">${link("dismissEndPopup", T(t("end.later"), { scale: 1.5 }), { dim: true, arg: "false" })}${next}</div>`;
  }

  function dramaView() {
    const mood = S.drama ? (S.drama.revealed ? "playDead-reveal" : "playDead") : "idle";
    const revealed = S.drama && S.drama.revealed;
    return `
      ${scene(mood, S.animal, PHONE ? 4 : 5)}
      <div class="dramaCaption">${T(S.caption, { width: PHONE ? 260 : 300 })}</div>
      <div style="visibility:${revealed ? "visible" : "hidden"}">${primary("dismissDrama", T(t("timer.phew")), { disabled: !revealed })}</div>`;
  }

  // ---------- Rendering (only what changed is touched, so clicks are never lost) ----------

  function morph(from, to) {
    if (from.nodeType !== to.nodeType || from.nodeName !== to.nodeName) { from.replaceWith(to); return; }
    if (from.nodeType === 3) { if (from.nodeValue !== to.nodeValue) from.nodeValue = to.nodeValue; return; }
    if (from.nodeType !== 1) return;
    for (const a of [...from.attributes]) if (!to.hasAttribute(a.name) && !(from.tagName === "CANVAS" && (a.name === "width" || a.name === "height" || a.name === "style"))) from.removeAttribute(a.name);
    for (const a of [...to.attributes]) if (from.getAttribute(a.name) !== a.value) from.setAttribute(a.name, a.value);
    if (from.tagName === "CANVAS") return;
    const fc = [...from.childNodes], tc = [...to.childNodes];
    tc.forEach((n, i) => (i < fc.length ? morph(fc[i], n) : from.appendChild(n)));
    for (let i = tc.length; i < fc.length; i++) fc[i].remove();
  }

  let lastHeight = 0;
  function render() {
    if (!S) return;
    applyPalette();
    const v = PHONE && S.overlay && S.settings.onboarded ? S.overlay : view;
    if (root.className !== v) { root.className = v; root.innerHTML = ""; }
    const html = v === "end" ? endView() : v === "drama" ? dramaView() : popoverView();
    const next = document.createElement("main");
    next.innerHTML = html;
    if (root.childNodes.length === 0) root.innerHTML = html;
    else {
      const fc = [...root.childNodes], tc = [...next.childNodes];
      tc.forEach((n, i) => (i < fc.length ? morph(fc[i], n) : root.appendChild(n)));
      for (let i = tc.length; i < fc.length; i++) fc[i].remove();
    }
    drawScenes();
    const h = Math.ceil(root.getBoundingClientRect().height);
    if (h !== lastHeight) { lastHeight = h; api.resize(h); }
  }

  async function loadWeek() {
    week = await api.week(statsOffset);
    render();
  }
  async function loadMonth() {
    month = await api.month(monthOffset);
    render();
  }

  function statsMode(showMonth) { statsMonth = showMonth; }
  let shareCopied = false;

  /** APPLY: the timer settings go to the engine, launch at login to the system. */
  async function applyDraft() {
    const { login, ...settings } = draft;
    api.action("set", settings);
    if (!PHONE && login !== loginOn) loginOn = await api.setLoginItem(login);
    draft = null;
  }

  // ---------- Sounds ----------

  const audio = {};
  function play(sfx, loud = false) {
    if (S && !S.settings.soundsOn) return;
    const a = (audio[sfx] = audio[sfx] || new Audio(`assets/sounds/${sfx}.wav`)).cloneNode();
    a.volume = loud ? 1 : sfx === "click" ? 0.15 : 0.35;
    a.play().then(() => { window.__lastSound = sfx; }).catch(() => {});
  }
  if (view === "popover") api.onPlay(play);

  // ---------- Input ----------

  root.addEventListener("mousedown", (e) => { const b = e.target.closest("button.link"); if (b && !b.disabled) play("click"); });
  root.addEventListener("click", async (e) => {
    const b = e.target.closest("button[data-act]");
    if (!b || b.disabled) return;
    const act = b.dataset.act, arg = b.dataset.arg;
    switch (act) {
      case "tab":
        if (arg === "setup" && e.shiftKey) showDev = true;  // hold Shift to reveal developer mode
        if (arg !== "setup") draft = null;
        peek = null;
        if (arg === "stats") { statsOffset = 0; week = null; monthOffset = 0; month = null; }
        if (arg === "pals") api.seenPals();
        if (arg === "setup") loginOn = await api.loginItem();
        tab = arg; break;
      case "week": statsOffset = Math.min(0, statsOffset + +arg); week = null; break;
      case "month": monthOffset = Math.min(0, monthOffset + +arg); month = null; break;
      case "statsMode": statsMode(arg === "month"); break;
      case "language": {
        const ids = ["auto", ...D.langs];
        const i = Math.max(0, ids.indexOf(S.settings.language));
        api.action("set", { language: ids[(i + +arg + ids.length) % ids.length] });
        break;
      }
      case "step": {
        const [key, dir] = arg.split(":");
        const [, , min, max, stepBy] = STEPPERS.find((s) => s[1] === key);
        draft[key] = Math.min(max, Math.max(min, draft[key] + stepBy * +dir));
        break;
      }
      case "draftToggle": draft[arg] = !draft[arg]; break;
      case "apply": await applyDraft(); break;
      case "palette": {
        const ids = ["auto", ...D.palettes.map((p) => p.id)];
        const i = Math.max(0, ids.indexOf(peek || S.settings.paletteID));
        const next = ids[(i + +arg + ids.length) % ids.length];
        // Android without premium: a premium palette is only shown (with the offer), not chosen.
        if (paletteLocked(next)) peek = next;
        else { peek = null; api.action("set", { paletteID: next }); }
        break;
      }
      case "buyPremium":
        if (!api.buyPremium) break;
        api.buyPremium().then((opened) => {  // false: Google Play hasn't told us the price, so there's nothing to buy yet
          if (opened) return;
          premiumNotYet = true; render();
          clearTimeout(notYetTimer);
          notYetTimer = setTimeout(() => { premiumNotYet = false; render(); }, 5000);
        });
        break;
      case "test": if (api.test) api.test(arg); break;
      case "report": if (api.reportBug) api.reportBug(t("report.subject"), t("report.body")); break;
      case "devMode": api.action("set", { devMode: !S.settings.devMode }); break;
      case "cyclePal": {
        const ids = S.pals.map((p) => p.id);
        api.action("choose", ids[(ids.indexOf(S.animal) + +arg + ids.length) % ids.length]);
        break;
      }
      case "previewMood": api.previewMood(arg); break;
      case "choose": api.action("choose", arg); break;
      case "dismissEndPopup": api.action("dismissEndPopup", arg === "true"); break;
      case "open": api.open(arg); break;
      case "share":
        if (await api.share()) {  // the link is copied
          shareCopied = true;
          setTimeout(() => { shareCopied = false; render(); }, 2000);
        }
        break;
      case "quit": api.quit(); break;
      case "onboard": api.onboarded(); break;
      default: api.action(act); break;  // toggle, reset, skip, dismissDrama, previewDrama, previewEndPopup
    }
    render();
  });
  document.addEventListener("keydown", (e) => {
    if (e.key === "Escape") { if (view !== "drama") api.hide(); return; }
    if (view !== "popover" || !S || !S.settings.onboarded) return;
    if (e.key === " " && tab === "timer" && !(e.target instanceof HTMLButtonElement)) { e.preventDefault(); api.action("toggle"); }
    if (e.key === "Enter" && tab === "setup" && hasChanges() && !(e.target instanceof HTMLButtonElement)) applyDraft().then(render);
  });

  // ---------- Start ----------

  api.onState((s) => {
    const settingsChanged = S && JSON.stringify(S.settings) !== JSON.stringify(s.settings);
    S = s;
    if (settingsChanged && tab === "setup" && draft && !hasChanges()) draft = null;  // after APPLY, start fresh
    if (tab === "stats" && settingsChanged) { week = null; month = null; }
    // Android: bought premium while previewing a palette? It becomes the chosen one.
    if (peek && S.premium && S.premium.has) { const id = peek; peek = null; api.action("set", { paletteID: id }); }
    render();
  });
  api.onShown(() => { tab = "timer"; draft = null; peek = null; render(); });
  Promise.all([api.info(), api.state()]).then(([i, s]) => { info = i; S = s; render(); });
  setInterval(drawScenes, 200);

  /** Android's Back button: other tabs go back to TIMER; on TIMER it leaves the app (returns false). */
  window.__back = () => {
    if (!S || !S.settings.onboarded || S.overlay) return false;
    if (tab !== "timer") { tab = "timer"; draft = null; peek = null; render(); return true; }
    return false;
  };

  // Used by the automated smoke test (tests/smoke).
  window.__smoke = {
    setTab: (name, opts = {}) => { tab = name; draft = null; peek = null; week = null; month = null; statsMonth = !!opts.month; render(); return true; },
    summary: () => ({ view, tab, text: root.innerText.replace(/\s+/g, " ").trim().slice(0, 400), canvases: document.querySelectorAll("canvas.scene").length, height: lastHeight }),
    playTest: () => new Audio("assets/sounds/complete.wav").play().then(() => "played").catch((e) => "no audio device: " + e.message),
  };
})();
