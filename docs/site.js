// Pomo Oppo website. Draws Oppo with the app's own frames, palettes and pixel font (data.js).
(() => {
  "use strict";
  const D = window.OPPO;
  const REPO = "flavioxcp02-ux/pomo-oppo";

  // ---------- Text ----------
  const STR = {
    es: {
      skip: "Ir al contenido",
      "hero.title": "TU COMPAÑERO DE ESTUDIO 8-BIT",
      "hero.text": "Pomo Oppo es un temporizador pomodoro para tu Mac, tu PC con Windows o tu Android. Oppo, una zarigüeya pixel art, vive junto a tu reloj y trabaja a tu lado mientras estudiás o trabajás… y si no llegás a tu meta del día, algo terrible le pasa. (Tranqui: siempre está bien.)",
      "demo.start": "EMPEZAR", "demo.resume": "CONTINUAR", "demo.pause": "PAUSAR",
      "demo.note": "Tocá EMPEZAR y Oppo se pone a trabajar con vos.",
      "hero.cta": "DESCARGAR GRATIS PARA",
      "hero.meta": "Gratis · macOS 13+ · Windows 10 y 11 · Android 11+ · En español, inglés y portugués",
      "play.ask": "¿Querés Pomo Oppo en Google Play? Avisame y sé de los primeros en probarla →",
      "play.subject": "Quiero Pomo Oppo en Google Play",
      "play.body": "¡Hola! Quiero Pomo Oppo en Google Play y me ofrezco para probarla antes.\n\nMi Gmail (el de mi Play Store): \nUso: Mac / Windows / Android / todavía no la probé\nLo que más me gusta o lo que cambiaría: \n",
      "how.title": "CÓMO FUNCIONA",
      "how.1.t": "TRABAJA A TU LADO",
      "how.1.p": "Iniciá un pomodoro y Oppo se pone a teclear en su compu retro. Vos, concentrate.",
      "how.2.t": "TE AVISA Y DESCANSA",
      "how.2.p": "Al terminar suena una campanita y aparece un aviso flotante que no te roba el teclado. En el descanso, Oppo duerme una siestita.",
      "how.3.t": "CELEBRA TUS METAS",
      "how.3.p": "Elegí tu meta diaria. Cuando la cumplís, Oppo hace una fiesta y tu racha crece. Todo queda en tus estadísticas: un gráfico de la semana y un calendario del mes que pinta los días cumplidos.",
      "drama.title": "EL DRAMA",
      "drama.p": "Si a la hora de revisión no llegaste a tu meta, Oppo queda patas para arriba. Pero es una zarigüeya: sabe hacerse el muerto.",
      "drama.btn": "¿Y SI NO CUMPLO MI META?", "drama.again": "OTRA VEZ",
      "t.playDead": "No llegaste a tu meta… Oppo no lo soportó.",
      "r.playDead": "¡Mentira! Se estaba haciendo el muerto. 😉",
      "pals.title": "AMIGOS DESBLOQUEABLES",
      "pals.p": "Sé constante y se suman nuevos compañeros de estudio.",
      "u.opossum": "TU PRIMER AMIGO", "u.raccoon": "COMPLETÁ 10 POMODOROS",
      "u.fox": "CUMPLÍ TU META 3 DÍAS", "u.mouse": "LOGRÁ UNA RACHA DE 5 DÍAS",
      "pal.title": "12 PALETAS",
      "pal.p": "Tocá una para pintar esta página. En la app también está AUTO, que sigue el modo claro u oscuro de tu compu.",
      "pal.samsung": "En Samsung Internet las paletas oscuras pintan toda la página, y las claras solo los dibujos de Oppo: el modo oscuro del navegador invierte los colores claros. En la app se ven todas completas.",
      "inst.title": "INSTALAR",
      "inst.1": "Descargá <b>PomoOppo.zip</b> y descomprimilo.",
      "inst.2": "Arrastrá <b>Pomo Oppo.app</b> a tu carpeta <b>Aplicaciones</b>.",
      "inst.3": "La primera vez, macOS te va a avisar porque la app es gratis y no está firmada con una cuenta paga de Apple. Abrí <b>Ajustes del Sistema → Privacidad y seguridad</b> y tocá <b>Abrir igualmente</b>. Es una sola vez.",
      "inst.4": "Buscá a Oppo en la barra de menú. ¡Listo!",
      "win.1": "Descargá <b>PomoOppo-Setup.exe</b> y abrilo. Se instala solo, sin pedir permisos de administrador.",
      "win.2": "Windows puede mostrar <b>“Windows protegió su PC”</b>, porque la app es gratis y no está firmada con un certificado pago. Tocá <b>Más información → Ejecutar de todas formas</b>. Es una sola vez.",
      "and.1": "Descargá <b>PomoOppo.apk</b> desde tu celular y abrilo.",
      "and.2": "Android te va a pedir permiso para <b>instalar apps de esta fuente</b> (la app es gratis y no está en Google Play). Activalo, volvé e instalá. Es una sola vez.",
      "and.3": "Abrí Pomo Oppo. Podés salir de la app cuando quieras: Oppo sigue contando y te avisa con una notificación. Mantené apretada la pantalla de inicio → <b>Widgets</b> para tener a Oppo ahí. ¡Listo!",
      "win.3": "Oppo aparece junto al reloj, en la barra de tareas. Si no lo ves, abrí la flechita <b>^</b> de íconos ocultos (podés arrastrarlo a la barra). ¡Listo!",
      "inst.src": "¿Preferís compilarla vos? El código está en <a href=\"https://github.com/" + REPO + "\">GitHub</a>.",
      "foot.made": "Hecho por diversión por Flavio Castillo Pereira.",
      "foot.support": "Apoyá a Oppo en Cafecito ☕", "foot.code": "Código abierto (MIT) en GitHub",
      "foot.privacy": "Sin cuentas, sin internet, sin rastreo: tus datos quedan en tu compu.",
      "a.focus": "Oppo tecleando en su computadora retro", "a.rest": "Oppo durmiendo una siesta junto a su taza",
      "a.celebrate": "Oppo celebrando con gorrito de fiesta", "a.idle": "Oppo esperando, parpadea y mueve la cola",
      "a.drama": "Escena del drama de Oppo", "a.pal": "{name} esperando",
      palettes: "Paletas",
    },
    en: {
      skip: "Skip to content",
      "hero.title": "YOUR 8-BIT STUDY BUDDY",
      "hero.text": "Pomo Oppo is a Pomodoro timer for your Mac, Windows PC or Android phone. Oppo, a pixel-art opossum, lives next to your clock and works right next to you while you study or work… and if you miss your daily goal, something terrible happens to it. (Relax: it's always fine.)",
      "demo.start": "START", "demo.resume": "RESUME", "demo.pause": "PAUSE",
      "demo.note": "Press START and Oppo gets to work with you.",
      "hero.cta": "DOWNLOAD FREE FOR",
      "hero.meta": "Free · macOS 13+ · Windows 10 & 11 · Android 11+ · In English, Spanish and Portuguese",
      "play.ask": "Want Pomo Oppo on Google Play? Let me know and be one of the first testers →",
      "play.subject": "I want Pomo Oppo on Google Play",
      "play.body": "Hi! I want Pomo Oppo on Google Play and I'd like to test it early.\n\nMy Gmail (the one on my Play Store): \nI use: Mac / Windows / Android / haven't tried it yet\nWhat I like most or would change: \n",
      "how.title": "HOW IT WORKS",
      "how.1.t": "WORKS NEXT TO YOU",
      "how.1.p": "Start a pomodoro and Oppo starts typing at its retro computer. You just focus.",
      "how.2.t": "TELLS YOU, THEN NAPS",
      "how.2.p": "When time's up you hear a chime and a floating pop-up appears, without stealing your keyboard. On breaks, Oppo takes a nap.",
      "how.3.t": "CELEBRATES YOUR GOALS",
      "how.3.p": "Pick a daily goal. Hit it and Oppo throws a party while your streak grows. It all adds up in your stats: a weekly chart and a monthly calendar that fills in the days you made it.",
      "drama.title": "THE DRAMA",
      "drama.p": "Miss your goal by check time and Oppo ends up belly-up. But it's an opossum: it knows how to play dead.",
      "drama.btn": "WHAT IF I MISS MY GOAL?", "drama.again": "AGAIN",
      "t.playDead": "You missed today's goal… Oppo couldn't handle it.",
      "r.playDead": "Just kidding! Opossums play dead when stressed. 😉",
      "pals.title": "UNLOCKABLE PALS",
      "pals.p": "Keep it up and new study buddies join you.",
      "u.opossum": "YOUR FIRST PAL", "u.raccoon": "FINISH 10 POMODOROS",
      "u.fox": "HIT YOUR GOAL ON 3 DAYS", "u.mouse": "REACH A 5 DAY STREAK",
      "pal.title": "12 PALETTES",
      "pal.p": "Tap one to paint this page. The app also has AUTO, which follows your computer's light or dark mode.",
      "pal.samsung": "In Samsung Internet the dark palettes paint the whole page and the light ones only Oppo's drawings: the browser's dark mode inverts light colors. In the app they all show in full.",
      "inst.title": "INSTALL",
      "inst.1": "Download <b>PomoOppo.zip</b> and unzip it.",
      "inst.2": "Drag <b>Pomo Oppo.app</b> into your <b>Applications</b> folder.",
      "inst.3": "The first time, macOS will warn you, because the app is free and isn't signed with a paid Apple developer account. Open <b>System Settings → Privacy & Security</b> and click <b>Open Anyway</b>. Only once.",
      "inst.4": "Look for Oppo in your menu bar. Done!",
      "win.1": "Download <b>PomoOppo-Setup.exe</b> and open it. It installs by itself, no administrator rights needed.",
      "win.2": "Windows may show <b>“Windows protected your PC”</b>, because the app is free and isn't signed with a paid certificate. Click <b>More info → Run anyway</b>. Only once.",
      "and.1": "Download <b>PomoOppo.apk</b> on your phone and open it.",
      "and.2": "Android will ask you to allow <b>installing apps from this source</b> (the app is free and isn't on Google Play). Turn it on, go back and install. Only once.",
      "and.3": "Open Pomo Oppo. You can leave the app anytime: Oppo keeps counting and pings you with a notification. Long-press your home screen → <b>Widgets</b> to keep Oppo there. Done!",
      "win.3": "Oppo shows up next to the clock, in the taskbar. Can't see it? Open the hidden icons <b>^</b> arrow (you can drag it onto the taskbar). Done!",
      "inst.src": "Rather build it yourself? The code is on <a href=\"https://github.com/" + REPO + "\">GitHub</a>.",
      "foot.made": "Made for fun by Flavio Castillo Pereira.",
      "foot.support": "Support Oppo on Cafecito ☕", "foot.code": "Open source (MIT) on GitHub",
      "foot.privacy": "No accounts, no network, no tracking: your data stays on your computer.",
      "a.focus": "Oppo typing at a retro computer", "a.rest": "Oppo napping next to its mug",
      "a.celebrate": "Oppo celebrating in a party hat", "a.idle": "Oppo waiting, blinking and swishing its tail",
      "a.drama": "Oppo's drama scene", "a.pal": "{name} waiting",
      palettes: "Palettes",
    },
    pt: {
      skip: "Pular para o conteúdo",
      "hero.title": "SEU PARCEIRO DE ESTUDO 8-BIT",
      "hero.text": "Pomo Oppo é um timer pomodoro para o seu Mac, PC com Windows ou Android. O Oppo, um gambá em pixel art, mora ao lado do seu relógio e trabalha do seu lado enquanto você estuda ou trabalha… e se você não cumprir a meta do dia, algo terrível acontece com ele. (Calma: ele sempre fica bem.)",
      "demo.start": "INICIAR", "demo.resume": "CONTINUAR", "demo.pause": "PAUSAR",
      "demo.note": "Toque em INICIAR e o Oppo começa a trabalhar com você.",
      "hero.cta": "BAIXAR GRÁTIS PARA",
      "hero.meta": "Grátis · macOS 13+ · Windows 10 e 11 · Android 11+ · Em português, inglês e espanhol",
      "play.ask": "Quer o Pomo Oppo no Google Play? Me avise e seja um dos primeiros a testar →",
      "play.subject": "Quero o Pomo Oppo no Google Play",
      "play.body": "Oi! Quero o Pomo Oppo no Google Play e topo testar antes.\n\nMeu Gmail (o da minha Play Store): \nUso: Mac / Windows / Android / ainda não testei\nO que mais gosto ou o que mudaria: \n",
      "how.title": "COMO FUNCIONA",
      "how.1.t": "TRABALHA DO SEU LADO",
      "how.1.p": "Inicie um pomodoro e o Oppo começa a digitar no computador retrô dele. Você só precisa focar.",
      "how.2.t": "AVISA E DESCANSA",
      "how.2.p": "No fim, toca um sininho e aparece um aviso flutuante que não rouba o seu teclado. Na pausa, o Oppo tira uma soneca.",
      "how.3.t": "COMEMORA SUAS METAS",
      "how.3.p": "Escolha uma meta diária. Quando você cumpre, o Oppo faz uma festa e sua sequência cresce. Tudo fica nas suas estatísticas: um gráfico da semana e um calendário do mês que pinta os dias cumpridos.",
      "drama.title": "O DRAMA",
      "drama.p": "Se no horário limite você não tiver cumprido a meta, o Oppo fica de barriga para cima. Mas ele é um gambá: sabe se fingir de morto.",
      "drama.btn": "E SE EU NÃO CUMPRIR A META?", "drama.again": "DE NOVO",
      "t.playDead": "Você não cumpriu a meta de hoje… O Oppo não aguentou.",
      "r.playDead": "Mentira! Ele estava se fingindo de morto. 😉",
      "pals.title": "AMIGOS DESBLOQUEÁVEIS",
      "pals.p": "Seja constante e novos parceiros de estudo aparecem.",
      "u.opossum": "SEU PRIMEIRO AMIGO", "u.raccoon": "COMPLETE 10 POMODOROS",
      "u.fox": "CUMPRA SUA META EM 3 DIAS", "u.mouse": "FAÇA UMA SEQUÊNCIA DE 5 DIAS",
      "pal.title": "12 PALETAS",
      "pal.p": "Toque em uma para pintar esta página. No app também tem AUTO, que segue o modo claro ou escuro do seu computador.",
      "pal.samsung": "No Samsung Internet as paletas escuras pintam a página inteira, e as claras só os desenhos do Oppo: o modo escuro do navegador inverte as cores claras. No app todas aparecem completas.",
      "inst.title": "INSTALAR",
      "inst.1": "Baixe o <b>PomoOppo.zip</b> e descompacte.",
      "inst.2": "Arraste o <b>Pomo Oppo.app</b> para a pasta <b>Aplicativos</b>.",
      "inst.3": "Na primeira vez, o macOS vai avisar porque o app é grátis e não é assinado com uma conta paga da Apple. Abra <b>Ajustes do Sistema → Privacidade e Segurança</b> e clique em <b>Abrir Mesmo Assim</b>. É só uma vez.",
      "inst.4": "Procure o Oppo na barra de menus. Pronto!",
      "win.1": "Baixe o <b>PomoOppo-Setup.exe</b> e abra. Ele se instala sozinho, sem pedir permissão de administrador.",
      "win.2": "O Windows pode mostrar <b>“O Windows protegeu o computador”</b>, porque o app é grátis e não é assinado com um certificado pago. Clique em <b>Mais informações → Executar assim mesmo</b>. É só uma vez.",
      "and.1": "Baixe o <b>PomoOppo.apk</b> no celular e abra.",
      "and.2": "O Android vai pedir permissão para <b>instalar apps desta fonte</b> (o app é grátis e não está no Google Play). Ative, volte e instale. É só uma vez.",
      "and.3": "Abra o Pomo Oppo. Você pode sair do app quando quiser: o Oppo continua contando e te avisa com uma notificação. Toque e segure a tela inicial → <b>Widgets</b> para deixar o Oppo lá. Pronto!",
      "win.3": "O Oppo aparece ao lado do relógio, na barra de tarefas. Não está vendo? Abra a setinha <b>^</b> de ícones ocultos (dá para arrastar ele para a barra). Pronto!",
      "inst.src": "Prefere compilar você mesmo? O código está no <a href=\"https://github.com/" + REPO + "\">GitHub</a>.",
      "foot.made": "Feito por diversão por Flavio Castillo Pereira.",
      "foot.support": "Apoie o Oppo no Cafecito ☕", "foot.code": "Código aberto (MIT) no GitHub",
      "foot.privacy": "Sem contas, sem internet, sem rastreamento: seus dados ficam no seu computador.",
      "a.focus": "Oppo digitando no computador retrô", "a.rest": "Oppo tirando uma soneca ao lado da caneca",
      "a.celebrate": "Oppo comemorando com chapéu de festa", "a.idle": "Oppo esperando, pisca e balança o rabo",
      "a.drama": "Cena do drama do Oppo", "a.pal": "{name} esperando",
      palettes: "Paletas",
    },
  };
  // The first of the visitor's languages that the page speaks (Spanish, English or Portuguese).
  const preferred = (navigator.languages || [navigator.language || ""]).map((l) => (l || "").slice(0, 2).toLowerCase()).find((l) => STR[l]);
  let lang = localStorage.getItem("lang") || preferred || "en";
  if (!STR[lang]) lang = "en";
  const t = (k) => (STR[lang][k] ?? STR.en[k] ?? k);
  const NEXT_LANG = { es: "en", en: "pt", pt: "es" };  // the button shows the next language

  // ---------- Pixel font (5x7, accents drawn above) ----------
  const GLYPHS = {};
  for (const [ch, rows] of Object.entries(D.glyphs)) GLYPHS[ch] = rows.split("|");

  function normalize(s) {
    return s.replace(/…/g, "...").replace(/[—–]/g, "-").replace(/[’‘]/g, "'").toUpperCase()
      .split("").filter((c) => GLYPHS[c] || c === " ").join("");
  }

  function wrap(text, max) {
    const lines = [];
    let line = "";
    for (const word of text.split(" ")) {
      if (!line) line = word;
      else if ((line + " " + word).length <= max) line += " " + word;
      else { lines.push(line); line = word; }
    }
    if (line) lines.push(line);
    return lines;
  }

  /** An SVG path drawing `lines` of pixel text; each glyph pixel is one 1x1 square. */
  function pixelPath(lines) {
    const ROW = 13; // 3 rows for accents + 7 for the letter + 3 gap
    let d = "", top = Infinity, bottom = -Infinity;
    lines.forEach((line, li) => {
      const width = line.length * 6 - 1;
      const maxW = Math.max(...lines.map((l) => l.length * 6 - 1));
      let x = Math.floor((maxW - width) / 2);
      const y = 3 + li * ROW;
      for (const ch of line) {
        const g = GLYPHS[ch];
        if (g) {
          const accent = g.length - 7;
          g.forEach((row, gy) => {
            const py = y + gy - accent - (gy < accent ? 1 : 0);
            for (let gx = 0; gx < row.length; gx++) if (row[gx] === "#") {
              d += `M${x + gx} ${py}h1v1h-1z`;
              top = Math.min(top, py); bottom = Math.max(bottom, py);
            }
          });
        }
        x += 6;
      }
    });
    // Crop to the letters actually drawn, so a label without accents isn't pushed down by their empty space
    // (and sits centered in its button).
    if (top > bottom) { top = 0; bottom = 0; }
    return { d, w: Math.max(1, ...lines.map((l) => l.length * 6 - 1)), y: top, h: bottom - top + 1 };
  }

  function renderPx(el) {
    const raw = el.dataset.k ? t(el.dataset.k) : el.dataset.px;
    const small = window.innerWidth < 640;
    const scale = +(small && el.dataset.mscale ? el.dataset.mscale : el.dataset.scale || 2);
    // Wrap against the surrounding section or card (not the button, which shrinks to fit its label).
    const box = el.closest(".card, section, header, footer") || document.body;
    const room = Math.max(60, box.clientWidth - 48);
    const maxChars = Math.max(4, Math.floor((room / scale + 1) / 6));
    const lines = wrap(normalize(raw), maxChars);
    const { d, w, y, h } = pixelPath(lines);
    el.innerHTML = `<svg aria-hidden="true" width="${w * scale}" height="${h * scale}" viewBox="0 ${y} ${w} ${h}" shape-rendering="crispEdges"><path fill="currentColor" d="${d}"/></svg><span class="vh">${raw}</span>`;
  }
  const renderAllPx = () => document.querySelectorAll(".px").forEach(renderPx);

  // ---------- Palettes ----------
  const PAL = Object.fromEntries(D.palettes.map((p) => [p.id, p]));
  // Samsung Internet's dark mode recolors light pages (and ignores color-scheme in many versions), so there the
  // page itself always wears COAL; a light palette picked below recolors only Oppo's drawings, which it leaves alone.
  const SAMSUNG = /SamsungBrowser/i.test(navigator.userAgent);
  // Only a palette the visitor picked is remembered (older versions saved whatever was showing, as "palette").
  let palette = PAL[localStorage.getItem("palettePick")] ||
    (SAMSUNG || matchMedia("(prefers-color-scheme: dark)").matches ? PAL.coal : PAL.oppo);
  let page = palette;  // the palette of the page around the drawings

  const lum = (hex) => {
    const c = [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16) / 255)
      .map((v) => (v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4));
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
  };
  const contrast = (a, b) => { const x = lum(a), y = lum(b); return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05); };

  function applyPalette(chosen, picked = false) {
    palette = chosen;
    if (picked) localStorage.setItem("palettePick", chosen.id);
    const p = (page = SAMSUNG && !chosen.dark ? PAL.coal : chosen);
    const s = document.documentElement.style;
    s.setProperty("--p", p.p); s.setProperty("--m", p.m); s.setProperty("--k", p.k);
    s.setProperty("--sub", contrast(p.m, p.p) >= 4.5 ? p.m : p.k);
    const label = p.dark ? p.p : p.k; // same rule as the app's primary button
    const ok = contrast(label, p.m) >= 4.5;
    s.setProperty("--btn", ok ? p.m : p.k);
    s.setProperty("--on-btn", ok ? label : p.p);
    document.querySelector('meta[name="theme-color"]').content = p.p;
    // Tell the browser which colors these are, so its own dark mode (Samsung Internet's) leaves them alone.
    const scheme = p.dark ? "only dark" : "only light";
    document.querySelector('meta[name="color-scheme"]').content = scheme;
    document.documentElement.style.colorScheme = scheme;
    document.querySelectorAll(".swatch").forEach((b) => b.setAttribute("aria-checked", b.dataset.id === chosen.id));
    colorCache.clear();
    drawLogo();
    scenes.forEach(drawScene);
  }

  // ---------- Scenes ----------
  const CODES = { ".": 0, p: 1, m: 2, k: 3, s: 4, h: 5, j: 6, n: 7 };
  const decoded = new Map();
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
  function frames(name) {
    if (!decoded.has(name)) {
      const s = D.scenes[name];
      decoded.set(name, { w: s.w, h: s.h, frames: s.frames.map((f) => decode(f, s.w * s.h)) });
    }
    return decoded.get(name);
  }
  const colorCache = new Map();
  function rgbOf(code) {
    if (!colorCache.has(code)) {
      const hex = palette["_pmkshjn"[code]];
      colorCache.set(code, hex ? [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16)) : null);
    }
    return colorCache.get(code);
  }

  /** Which pixels of a frame are background: paper reachable from the frame's edge (cached per frame). */
  function backdrop(f, n) {
    f.around = f.around || [];
    if (f.around[n]) return f.around[n];
    const px = f.frames[n], w = f.w, h = f.h, out = new Uint8Array(w * h), stack = [];
    const paper = (i) => px[i] <= 1;
    const push = (x, y) => { const i = y * w + x; if (!out[i] && paper(i)) { out[i] = 1; stack.push(i); } };
    for (let x = 0; x < w; x++) { push(x, 0); push(x, h - 1); }
    for (let y = 0; y < h; y++) { push(0, y); push(w - 1, y); }
    while (stack.length) {
      const i = stack.pop(), x = i % w, y = (i - x) / w;
      if (x > 0) push(x - 1, y); if (x < w - 1) push(x + 1, y);
      if (y > 0) push(x, y - 1); if (y < h - 1) push(x, y + 1);
    }
    return (f.around[n] = out);
  }

  const scenes = [];
  function addScene(canvas, name) {
    const s = { canvas, name, frame: 0, visible: true };
    canvas.dataset.scene = name;
    scenes.push(s);
    io.observe(canvas);
    drawScene(s);
    return s;
  }
  function drawScene(s) {
    const key = s.name + (palette.dark ? "-dark" : "");
    const f = frames(D.scenes[key] ? key : s.name);
    const c = s.canvas;
    c.dataset.scene = s.name;
    if (c.width !== f.w) { c.width = f.w; c.height = f.h; }
    const ctx = c.getContext("2d");
    const img = ctx.createImageData(f.w, f.h);
    const px = f.frames[s.frame % f.frames.length];
    // The page's background shows through around the art instead of the palette's paper color: if a browser
    // recolors the page anyway, Oppo doesn't end up in a cream box. (Paper inside the art, like Oppo's face, stays.)
    // On a page of another palette (Samsung Internet showing a light one) the drawing keeps its own paper.
    const around = page === palette ? backdrop(f, s.frame % f.frames.length) : new Uint8Array(px.length);
    const bg = rgbOf(1);
    for (let i = 0; i < px.length; i++) {
      if (around[i]) continue;  // stays transparent
      const rgb = rgbOf(px[i]) || bg;
      img.data[i * 4] = rgb[0]; img.data[i * 4 + 1] = rgb[1]; img.data[i * 4 + 2] = rgb[2]; img.data[i * 4 + 3] = 255;
    }
    ctx.putImageData(img, 0, 0);
    const label = s.name.startsWith("pal-") ? t("a.pal").replace("{name}", D.pals.find((p) => "pal-" + p.id === s.name).name)
      : t("a." + s.name) !== "a." + s.name ? t("a." + s.name) : t("a.drama");
    c.setAttribute("aria-label", label);
  }
  const io = new IntersectionObserver((entries) => {
    for (const e of entries) { const s = scenes.find((x) => x.canvas === e.target); if (s) s.visible = e.isIntersecting; }
  });
  const reduceMotion = matchMedia("(prefers-reduced-motion: reduce)").matches;
  setInterval(() => {
    if (reduceMotion) return;
    for (const s of scenes) if (s.visible) { s.frame++; drawScene(s); }
  }, 200); // 5 frames a second, like the app

  function drawLogo() {
    const c = document.getElementById("logo");
    const { w, h, px } = D.silhouette;
    c.width = w; c.height = h;
    const ctx = c.getContext("2d");
    const data = decode(px, w * h);
    ctx.clearRect(0, 0, w, h);
    ctx.fillStyle = page.k;
    for (let i = 0; i < data.length; i++) if (data[i]) ctx.fillRect(i % w, Math.floor(i / w), 1, 1);
  }

  // ---------- Page pieces ----------
  /**
   * Draws the page's lines and frames (header and footer lines, cards, outlined buttons, the chosen palette) as
   * inline SVG instead of CSS borders: browser dark modes (Samsung Internet's) dim borders but leave SVG alone.
   */
  function addFrames(root = document) {
    const NS = "http://www.w3.org/2000/svg";
    const make = (el, kind) => {
      if (el.querySelector(":scope > svg.frame")) return;
      const svg = document.createElementNS(NS, "svg");
      svg.setAttribute("class", "frame " + kind);
      svg.setAttribute("aria-hidden", "true");
      const r = document.createElementNS(NS, "rect");
      r.setAttribute("width", "100%"); r.setAttribute("height", "100%");
      svg.appendChild(r);
      el.appendChild(svg);
    };
    root.querySelectorAll(".card, #downloads .btn, .swatch").forEach((el) => make(el, "box"));
    root.querySelectorAll(".bar, footer").forEach((el) => make(el, el.tagName === "FOOTER" ? "top" : "bottom"));
  }
  function buildPals() {
    const root = document.getElementById("pals");
    root.innerHTML = "";
    for (const p of D.pals) {
      const card = document.createElement("article");
      card.className = "card";
      card.innerHTML = `<canvas class="pixel scene" role="img"></canvas>
        <h3><span class="px" data-px="${p.name}" data-scale="2"></span></h3>
        <p class="req" data-t="u.${p.id}"></p>`;
      root.append(card);
      addScene(card.querySelector("canvas"), p.id === "opossum" ? "idle" : "pal-" + p.id);
    }
    addFrames();
  }

  function buildSwatches() {
    const root = document.getElementById("swatches");
    for (const p of D.palettes) {
      const b = document.createElement("button");
      b.type = "button"; b.className = "swatch"; b.dataset.id = p.id;
      b.setAttribute("role", "radio");
      b.innerHTML = `<span class="chips" style="background:${p.k}"><i style="background:${p.k}"></i><i style="background:${p.m}"></i><i style="background:${p.p}"></i></span>
        <span class="px" data-px="${p.name}" data-scale="2"></span>`;
      b.addEventListener("click", () => applyPalette(p, true));
      root.append(b);
    }
    addFrames();
  }

  // The hero's demo timer.
  let demoLeft = 25 * 60, demoRunning = false, demoTimer = null;  // Oppo waits until the visitor presses START
  function demoTick() {
    if (demoRunning && demoLeft > 0) demoLeft--;
    const el = document.getElementById("demo-time");
    el.dataset.px = `${String(Math.floor(demoLeft / 60)).padStart(2, "0")}:${String(demoLeft % 60).padStart(2, "0")}`;
    renderPx(el);
    if (demoLeft === 0) { demoRunning = false; hero.name = "rest"; updateDemoButton(); }
  }
  function updateDemoButton() {
    const label = document.querySelector("#demo-start .px");
    label.dataset.k = demoRunning ? "demo.pause" : demoLeft > 0 && demoLeft < 25 * 60 ? "demo.resume" : "demo.start";
    renderPx(label);
  }

  // The drama demo: tragedy, then the reveal.
  const DRAMAS = ["playDead"];
  let dramaIndex = 0, dramaTimeout = null;
  function playDrama() {
    const kind = DRAMAS[dramaIndex++ % DRAMAS.length];
    clearTimeout(dramaTimeout);
    drama.name = kind; drama.frame = 0; drawScene(drama);
    const line = document.getElementById("drama-line");
    line.textContent = t("t." + kind);
    dramaTimeout = setTimeout(() => {
      drama.name = kind + "-reveal"; drama.frame = 0; drawScene(drama);
      line.textContent = t("r." + kind);
      const label = document.querySelector("#drama-btn .px");
      label.dataset.k = "drama.again"; renderPx(label);
    }, 3200);
  }

  function applyLang() {
    document.documentElement.lang = lang;
    document.querySelectorAll("[data-t]").forEach((el) => { el.innerHTML = t(el.dataset.t); });
    const play = document.getElementById("play-ask");
    if (play) play.href = "mailto:pomooppooficial@gmail.com?subject=" + encodeURIComponent(t("play.subject")) + "&body=" + encodeURIComponent(t("play.body"));
    document.querySelector("#lang .px").dataset.px = NEXT_LANG[lang].toUpperCase();
    document.getElementById("swatches").setAttribute("aria-label", t("palettes"));
    renderAllPx();
    scenes.forEach(drawScene);
  }

  // ---------- Start ----------
  const hero = addScene(document.getElementById("hero-scene"), "idle");
  const drama = addScene(document.getElementById("drama-scene"), "idle");
  document.querySelectorAll("canvas.scene[data-scene]").forEach((c) => {
    if (c !== hero.canvas && c !== drama.canvas) addScene(c, c.dataset.scene);
  });
  buildPals();
  buildSwatches();
  addFrames();
  if (SAMSUNG) document.querySelector(".samsung-note").hidden = false;
  applyPalette(palette);
  applyLang();

  demoTick();  // shows 25:00 right away
  demoTimer = setInterval(demoTick, 1000);
  document.getElementById("demo-start").addEventListener("click", () => {
    if (demoLeft === 0) demoLeft = 25 * 60;
    demoRunning = !demoRunning;
    hero.name = demoRunning ? "focus" : "idle";
    hero.frame = 0;
    drawScene(hero);
    updateDemoButton();
  });
  updateDemoButton();
  document.getElementById("drama-btn").addEventListener("click", playDrama);
  document.getElementById("lang").addEventListener("click", () => {
    lang = NEXT_LANG[lang];
    localStorage.setItem("lang", lang);
    applyLang();
    updateDemoButton();
  });

  let resizeTimer;
  addEventListener("resize", () => { clearTimeout(resizeTimer); resizeTimer = setTimeout(renderAllPx, 150); });

  // The visitor's own system goes first: its download button is filled in, the other one outlined.
  const ua = navigator.userAgent;
  const mine = /Android/i.test(ua) ? "android" : /Windows/i.test(ua) ? "win" : "mac";
  for (const box of [document.getElementById("downloads"), document.querySelector(".installs")]) {
    if (!box) continue;
    const first = box.querySelector(`[data-os="${mine}"]`);
    if (first) box.prepend(first);
  }
  document.querySelectorAll("#downloads .btn").forEach((b) => b.classList.toggle("other", b.dataset.os !== mine));

  // Show the latest version next to the download button.
  fetch(`https://api.github.com/repos/${REPO}/releases/latest`)
    .then((r) => (r.ok ? r.json() : null))
    .then((r) => { if (r && r.tag_name) document.getElementById("version").textContent = "· " + r.tag_name; })
    .catch(() => {});
})();
