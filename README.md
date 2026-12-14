# Pomo Oppo 🍅🐾

A free, tiny 8-bit Pomodoro timer for your Mac's menu bar, your Windows taskbar or your Android phone, with a pixel-art opossum named **Oppo** who works right next to you.

Set a daily focus goal. If you haven't reached it by your check time, something *terrible* happens to Oppo… and then it turns out Oppo is fine. Opossums play dead, after all.

**[⬇ Download the latest version](https://github.com/flavioxcp02-ux/pomo-oppo/releases/latest)** · free · macOS 13+ (Apple Silicon & Intel) · Windows 10 & 11 · Android 11+ · **[Website](https://flavioxcp02-ux.github.io/pomo-oppo/)**

<p>
  <img src="docs/screenshots/ui-light-timer.png" width="250" alt="Timer in the light OPPO palette">
  <img src="docs/screenshots/ui-dark-timer.png" width="250" alt="Timer in the dark COAL palette">
  <img src="docs/screenshots/ui-stone-timer.png" width="250" alt="Timer in the grayscale STONE palette">
</p>

## Features

- **Lives in the menu bar.** No Dock icon, no windows in your way. Click the opossum to open it; press Space to start or pause.
- **Pomodoro timer.** Focus, short breaks and long breaks, all adjustable.
- **Hard to miss.** When a session ends you get a loud chime and a little pop-up in the corner that floats above every app (without stealing your keyboard). The chime repeats twice if you don't react. Turn the pop-up off with POP-UP WHEN DONE in SETUP.
- **Oppo works with you.** Types at a retro computer while you focus, naps with a cup of tea on breaks, and throws a party when you hit your goal.
- **The drama.** Miss your daily goal by check time and Oppo ends up belly-up, legs in the air. Then the reveal: opossums play dead, Oppo is fine!
- **Stats.** A weekly bar chart with your goal line, totals, daily average and best streak, plus a **monthly calendar** that fills in every day you hit your goal.
- **English, Spanish and Portuguese.** AUTO follows your system's language; change it in SETUP → LANGUAGE.
- **Unlockable pals.** Progress shows in PALS (e.g. 7/10): Rocco the Raccoon (10 pomodoros), Fenn the Fox (goal hit on 3 days) and Nibbles the Mouse (5-day streak).
- **Fully 8-bit.** A hand-made pixel font, chiptune sound effects and strict 3-color palettes: OPPO, COAL, MINT, LAVENDER, CANDY, MATCHA, POCKET, STONE, OCEAN, COCOA, SUNSET and PLUM. AUTO follows your light or dark mode (OPPO by day, COAL at night).
- **Private.** No accounts, no network, no tracking. Your history stays on your Mac.

<p>
  <img src="docs/screenshots/light-focus-f28.png" width="250" alt="Oppo typing at a retro computer">
  <img src="docs/screenshots/dark-rest.png" width="250" alt="Oppo napping on a break">
  <img src="docs/screenshots/light-celebrate.png" width="250" alt="Oppo celebrating a reached goal">
</p>
<p>
  <img src="docs/screenshots/light-playDead-tragedy.png" width="250" alt="Oppo playing dead">
  <img src="docs/screenshots/light-playDead-reveal.png" width="250" alt="Oppo winking: it was fine all along">
  <img src="docs/screenshots/ui-dark-pals.png" width="250" alt="Pals: Oppo, Rocco, Fenn and Nibbles">
</p>

## Install

### Mac

Requires macOS 13 Ventura or later. Works on Apple Silicon and Intel Macs.

1. Download `PomoOppo-<version>.zip` from the [Releases](../../releases) page and unzip it.
2. Drag **Pomo Oppo.app** into your **Applications** folder.
3. Open it. macOS will warn you, because Pomo Oppo is a free app that isn't signed with a paid Apple developer account. To allow it, once:
   - Open **System Settings → Privacy & Security**, scroll down, and click **Open Anyway** next to the message about Pomo Oppo. Confirm with your password.
   - Or, in Terminal: `xattr -dr com.apple.quarantine "/Applications/Pomo Oppo.app"`
4. Look for the opossum in your menu bar. In **SETUP** you can turn on **LAUNCH AT LOGIN**.

### Windows

Works on Windows 10 and 11 (64-bit).

1. Download [`PomoOppo-Setup.exe`](https://github.com/flavioxcp02-ux/pomo-oppo/releases/latest/download/PomoOppo-Setup.exe) and open it. It installs for your user only, no administrator rights needed, and adds Start Menu and desktop shortcuts.
2. Windows SmartScreen may say **"Windows protected your PC"**, because Pomo Oppo is free and isn't signed with a paid certificate. Click **More info → Run anyway**. Only once.
3. Oppo lives next to the clock, in the taskbar. If you don't see it, open the hidden icons **^** arrow; you can drag Oppo onto the taskbar so it's always visible. Click it to open; right-click for a quick menu.

To uninstall, use **Settings → Apps → Pomo Oppo**. Your progress stays in `%APPDATA%\Pomo Oppo\pomo-oppo.json`.

### Android

Works on Android 11 and later.

1. On your phone, download [`PomoOppo.apk`](https://github.com/flavioxcp02-ux/pomo-oppo/releases/latest/download/PomoOppo.apk) and open it.
2. Android asks you to allow installing apps from your browser (Pomo Oppo is free and isn't on Google Play). Allow it, go back and tap **Install**. Only once.
3. Leave the app whenever you like: Oppo keeps counting, and Android rings **"Pomodoro done!"** even with the screen off. For a widget, long-press your home screen → **Widgets → Pomo Oppo**.

### Build it yourself (Mac)

If you'd rather not trust a downloaded app, build it from source. Apps you build yourself open without any warning.

```sh
xcode-select --install          # once, if you don't have the command line tools
git clone https://github.com/flavioxcp02-ux/pomo-oppo.git
cd pomo-oppo
./build.sh --install            # builds and copies it to /Applications
```

### Build it yourself (Windows)

The Windows app is an [Electron](https://www.electronjs.org/) port in `windows/`. It uses the same art, sounds and rules as the Mac app. You need [Node.js](https://nodejs.org/).

```sh
cd windows
npm ci
npm test        # the engine tests (same scenarios as the Mac self-test)
npm start       # run it
npm run dist    # build dist/PomoOppo-Setup-<version>.exe
```

### Build it yourself (Android)

The Android app in `android/` is a small Java shell (no libraries) around the very same engine, screens and art as the Windows app: Gradle copies them in from `windows/app`. You need the Android SDK and Gradle.

```sh
cd android
gradle assembleDebug     # app/build/outputs/apk/debug/app-debug.apk
```

## Tips

- **Settings** in SETUP take effect when you press **APPLY** (or Return). PALETTE, LAUNCH AT LOGIN and DEVELOPER MODE change right away.
- **Daily goal and check time** are in SETUP. The drama only happens at check time, and only if the goal isn't met.
- **RESET** restarts the current session. During a focus session it also takes that session's minutes back out of TODAY and STATS; finished pomodoros are never touched.
- **Developer mode:** hold **Option (⌥)** on Mac, or **Shift** on Windows, while opening SETUP to reveal it. It unlocks every pal for previewing (your real progress is untouched) and adds a bar on TIMER to play each animation.

## For developers

- `./build.sh` builds a universal `build/Pomo Oppo.app`; `./build.sh --zip` also makes the release archive.
- All the art is code: sprites are text in `Sources/PomoOppo/Sprites.swift` (one character = one pixel), scenes are put together in `Scene.swift`.
- `swift build && .build/debug/PomoOppo --selftest` simulates days of progress in throwaway storage and checks every unlock, streak and skip rule.
- `.build/debug/PomoOppo --snapshot <folder>` renders every scene and screen to PNGs, handy when drawing.
- `.build/debug/PomoOppo --sounds <folder>` writes every sound effect as a .wav file.
- The website lives in `docs/` (GitHub Pages). After changing the art, refresh its data with `.build/debug/PomoOppo --site-data docs/data.js`. When you change `style.css`, `data.js` or `site.js`, change the `?v=` in `docs/index.html` too, so browsers fetch the new files.
- `.build/debug/PomoOppo --promo <file.mp4> [cut]` renders a vertical promo video (1080x1920) for TikTok, Reels and Shorts. Cuts: `drama` (default), `productive`, `pov`, `reasons`, `ai` and `ad` (30 seconds, with readable text instead of pixel text); the shots are in `Promo.swift`.
- **Windows:** `windows/app/engine.js` is a line-by-line port of `TimerEngine.swift` (tested by `windows/test/`), and `ui.js` draws the same screens. Its art and sounds are exported from the Swift code: `.build/debug/PomoOppo --app-data windows/app/data.js` and `--sounds windows/app/assets/sounds`. `Pomo Oppo.exe --smoke-test=<folder>` drives the real app end to end and saves screenshots; the **Windows app** GitHub Action builds the installer, installs it on a real Windows machine, runs that test, and attaches the installer to each release.
- **Android:** `android/app/src/main/assets/android.js` runs the shared engine in the page in "phone mode" (time counts with the screen off; the running timer is saved) and hands the countdown to Android's alarms when you leave the app (`Alarms.java`). The **Android app** GitHub Action builds the APK and runs the app end to end on an emulator, including a real notification rung with the app in the background and the home-screen widget.
- Code map: `TimerEngine.swift` (timer, goals, unlocks), `Views.swift` + `PixelControls.swift` (UI), `PixelFont.swift` (the font), `Chiptune.swift` (sounds, synthesized as square waves), `Animals.swift` (pals), `Links.swift` (author contact and the support link).

## How this was made

I built Pomo Oppo just for fun, because I really wanted a cute app to keep me company during my study sessions.

To be upfront: I vibe-coded it. The ideas, the feedback and the endless "make it cuter" requests were mine, but the code and the pixel art were written by [Claude Code](https://claude.com/claude-code), Anthropic's AI coding assistant, over a few conversations.

Made by **Flavio Castillo**. Questions, ideas or work inquiries: [pomooppooficial@gmail.com](mailto:pomooppooficial@gmail.com).

## Support Oppo

Pomo Oppo is free and always will be. If it helps you study and you'd like to say thanks, you can [buy me a cafecito ☕](https://cafecito.app/flaviocastillo). There's also a small **SUPPORT OPPO ♥** link at the bottom of SETUP.

## License

[MIT License](LICENSE): feel free to use, study and remix it.

Pomo Oppo isn't affiliated with the Pomodoro Technique® or its owners.
