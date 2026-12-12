# Pomo Oppo en itch.io

Todo lo necesario para publicar Pomo Oppo en itch.io con **"paga lo que quieras"** (gratis, con la opción de dejar una donación).

## Archivos de esta carpeta

| Archivo | Para qué |
|---|---|
| `cover-light.png` / `cover-dark.png` | Portada (630×500, el tamaño que pide itch). Elegí una. |
| `screenshots/` | Capturas para la galería de la página (1 a 6, en ese orden). |

Para volver a generar las portadas: `.build/debug/PomoOppo --itch-art itch`.

## Paso a paso

1. Creá una cuenta en **itch.io** (es gratis). En el registro, marcá que querés **subir proyectos** ("I'm interested in distributing content on itch.io").
2. Arriba a la derecha: tu nombre → **Upload new project**.
3. Completá los campos así:

| Campo | Qué poner |
|---|---|
| Title | `Pomo Oppo` |
| Project URL | `pomo-oppo` |
| Short description or tagline | `A cute 8-bit Pomodoro timer: a pixel-art opossum studies with you.` |
| Classification | **Tools** |
| Kind of project | **Downloadable** |
| Release status | **Released** |
| Pricing | **$0 or donate** (esto es el "paga lo que quieras") |
| Suggested donation | `$2.00` |

4. **Uploads**: bajá los tres archivos de la última versión en GitHub y subilos uno por uno. En cada uno marcá su sistema:

| Archivo | Marcar |
|---|---|
| `PomoOppo.zip` | macOS |
| `PomoOppo-Setup.exe` | Windows |
| `PomoOppo.apk` | Android |

   Se bajan de: `https://github.com/flavioxcp02-ux/pomo-oppo/releases/latest`

5. **Description**: pegá el texto de abajo ("Descripción para la página").
6. **Genre**: dejalo vacío o elegí *Educational*. **Tags**: `pomodoro, productivity, study, timer, focus, pixel-art, 8-bit, retro, cute, opossum`.
7. **App store links / Links**: agregá la página web `https://flavioxcp02-ux.github.io/pomo-oppo/` y el código `https://github.com/flavioxcp02-ux/pomo-oppo`.
8. **Cover image**: `cover-light.png`. **Screenshots**: las 6 de `screenshots/`.
9. En **Visibility & access** elegí **Draft**, guardá y revisá la página con **View page**. Cuando te guste, cambiala a **Public**.
10. **Para cobrar las donaciones**: en tu cuenta → **Settings → Payment settings** cargá una cuenta de **PayPal** o **Payoneer**, que es donde itch te paga. Revisá ahí qué opción acepta pagos en Argentina.

Cuando la página esté publicada, pasame el enlace y lo agrego a la web, al README y al botón de apoyo de la app.

---

## Descripción para la página (copiar y pegar)

**Oppo is a pixel-art opossum who studies with you.**

Pomo Oppo is a free Pomodoro timer for **Mac, Windows and Android**. Oppo lives next to your clock and types away at a tiny retro computer while you focus. When the session ends you hear a chime and Oppo takes a nap.

Set a daily goal. Hit it and Oppo throws a party. Miss it by check time and... Oppo ends up belly-up. (Don't worry: opossums play dead when stressed. Oppo is fine!)

**Features**

- Pomodoro timer with focus, short and long breaks
- A daily goal, a streak, and a weekly chart plus a **monthly calendar** that fills in the days you made it
- **4 pals to unlock**: Oppo, Rocco the raccoon, Fenn the fox and Nibbles the mouse
- 12 palettes, each with only 3 colors, and chiptune sound effects
- In **English, Spanish and Portuguese**
- Android: a live notification and a home-screen widget
- No accounts, no internet, no tracking: your data stays on your device

**Pay what you want.** Pomo Oppo is and will stay free. If it helps you study, a small donation keeps Oppo fed. ♥

*Made for fun by Flavio Castillo Pereira. Open source (MIT) on GitHub.*

**First launch**

- **Mac:** unzip, drag *Pomo Oppo.app* to Applications. The first time, open *System Settings → Privacy & Security* and click *Open Anyway* (the app isn't signed with a paid Apple account).
- **Windows:** if you see "Windows protected your PC", click *More info → Run anyway*.
- **Android:** allow installing apps from this source when asked.

---

**En español:** Oppo es una zarigüeya pixel art que estudia con vos. Pomo Oppo es un temporizador pomodoro gratis para Mac, Windows y Android, con meta diaria, rachas, calendario del mes, 4 amigos para desbloquear y 12 paletas. Si no llegás a tu meta... Oppo se hace el muerto. Paga lo que quieras: es gratis y siempre lo va a ser.

**Em português:** Oppo é um gambá em pixel art que estuda com você. Pomo Oppo é um timer pomodoro grátis para Mac, Windows e Android, com meta diária, sequências, calendário do mês, 4 amigos para desbloquear e 12 paletas. Se você não cumprir a meta... o Oppo se finge de morto. Pague quanto quiser: é grátis e sempre vai ser.
