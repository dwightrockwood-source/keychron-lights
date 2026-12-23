<div align="center">

<img src="assets/icon.png" alt="Keychron Lights app icon" width="128" height="128">

# Keychron Lights

**A native macOS app for controlling your Keychron V1 Max keyboard lighting — effects, colors, favorites, and Music Sync that pulses to whatever your Mac is playing.**

[![macOS 14.2+](https://img.shields.io/badge/macOS-14.2%2B-000000?logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-arm64-555555?logo=apple&logoColor=white)](#installation)
[![Swift 5](https://img.shields.io/badge/Swift-5-F05138?logo=swift&logoColor=white)](https://swift.org)
[![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-0A84FF)](https://developer.apple.com/xcode/swiftui/)
[![QMK / VIA](https://img.shields.io/badge/Protocol-QMK%20%2F%20VIA%20HID-7C3AED)](PROTOCOL.md)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Latest Release](https://img.shields.io/github/v/release/dwightrockwood-source/keychron-lights?label=release&color=brightgreen)](https://github.com/dwightrockwood-source/keychron-lights/releases/latest)
[![GitHub Stars](https://img.shields.io/github/stars/dwightrockwood-source/keychron-lights?style=social)](https://github.com/dwightrockwood-source/keychron-lights/stargazers)

### [⬇️ Download Keychron Lights v1.0 (.dmg)](https://github.com/dwightrockwood-source/keychron-lights/releases/download/v1.0/Keychron-Lights.dmg)

<img src="assets/preview.png" alt="Keychron Lights window with the live glow preview, Music Sync styles, the effects grid, color wheel, brightness and speed sliders, and saved favorites" width="100%">

</div>

---

## Why Keychron Lights?

Changing your keyboard's lights shouldn't mean opening a browser tab and clicking through a web configurator. Keychron Lights is a small, good-looking Mac app that talks straight to your **Keychron V1 Max** and changes its lighting the moment you click.

- 🪶 **100% native** — written in Swift & SwiftUI, no Electron, no browser, tiny footprint
- ⚡ **Instant** — every change goes to the keyboard right away and is saved on it a few seconds later
- 🎵 **Music Sync** — your lights pulse, flow, or jump colors to the beat of any app's sound
- 🔒 **Private by design** — no accounts, no telemetry, no internet access; Music Sync only listens and never records
- 🛡️ **Safe commands only** — it only reads and sets lighting values. It never sends firmware, bootloader, factory-reset, or keymap commands
- 🆓 **Free & open source** — MIT licensed

## ✨ Feature Highlights

| | Feature | What it does |
|---|---|---|
| ✨ | **All 24 Lighting Effects** | Pick any of the V1 Max's built-in effects — Solid Color, Breathing, Rainbow Wave, Pinwheel, Raindrops, Typing Heatmap, Digital Rain, Reactive, Splash, and more — from a grid of tiles, each with a mini preview of its look. |
| 🎨 | **Color Wheel** | Drag around a color wheel to choose hue and saturation, type an exact **hex code**, use the macOS color picker, or tap one of 9 quick swatches. |
| 🔆 | **Brightness & Speed** | Smooth sliders with live percentages. Effects that don't use speed or your color are handled automatically. |
| 💡 | **Live Glow Preview** | A glowing keyboard-style light bar at the top shows your current effect, color, and brightness, with a big power button to turn the lights off and back on (⌘L). |
| ⭐ | **Favorites** | Save looks you like (effect + color + brightness + speed) in the sidebar and switch between them with one click. Right-click a favorite to rename, update, or delete it. Comes with Ocean, Rainbow, and Sunset to start. |
| 🎵 | **Music Sync** | Makes the keyboard dance to whatever your Mac is playing — Apple Music, Spotify, YouTube, games. Three styles: **Pulse** (your color glows with the beat), **Rainbow Flow** (colors drift and kick on the bass), and **Beat Jump** (a new color on every beat). Includes a live level meter (⇧⌘M). |
| 🔌 | **Clear Connection Status** | A status pill tells you exactly what's going on: connected by cable, keyboard not found, on 2.4 GHz or Bluetooth (needs the cable), or a permission is missing — with a button to fix it. |
| 🔄 | **Reads the Keyboard** | When it connects, the app reads what the keyboard is actually set to and shows that, so it never overwrites your lights by surprise. |

## 📦 Installation

### Option 1 — Download (easiest)

1. Download **[Keychron Lights v1.0 (.dmg)](https://github.com/dwightrockwood-source/keychron-lights/releases/download/v1.0/Keychron-Lights.dmg)**.
2. Open the DMG and drag **Keychron Lights** into **Applications**.
3. Plug your keyboard in with its **USB-C cable** and open Keychron Lights.

> **First launch note:** Keychron Lights is ad-hoc signed (not signed with an Apple Developer ID). If macOS says it can't verify the app, **right-click Keychron Lights → Open**, then click **Open** again. You only need to do this once.

### Option 2 — Build from source

Requires macOS 14.2+ on Apple Silicon and the Xcode Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/dwightrockwood-source/keychron-lights.git
cd keychron-lights && ./build.sh
```

`build.sh` compiles the Swift sources, generates the app icon, and ad-hoc signs the bundle. The app is created at `build/Keychron Lights.app`. Run `./make_dmg.sh` to package a drag-to-install DMG.

## 🔌 Connection: USB Cable Required

Keychron Lights changes the lights over the **USB-C cable**. On current V1 Max firmware, lighting commands are not passed through the **Keychron Link 2.4 GHz receiver** or over **Bluetooth**, so:

1. Plug the keyboard into your Mac with its USB-C cable.
2. Flip the switch on the back of the keyboard to **Cable**.
3. Pick your look. Your colors are saved on the keyboard, so they **stay after you switch back** to 2.4 GHz or Bluetooth.

The app keeps checking the Keychron Link and will use it automatically if a future keyboard firmware starts accepting lighting commands wirelessly. See [PROTOCOL.md](PROTOCOL.md) for the technical details.

## 🛡️ Permissions & Privacy

- **Input Monitoring** — macOS may ask for this so the app can talk to the keyboard's settings interface. The app only opens that settings interface, never the typing interface, so it cannot see what you type.
- **System Audio Recording** — only needed for Music Sync. It uses a macOS Core Audio process tap that copies the sound your Mac is playing; it never pauses or changes your music, never uses the microphone, and never records or saves anything.
- **Everything stays on your Mac.** No analytics, no tracking, no accounts, no network access. Favorites and your last look are stored locally in `~/Library/Application Support/Keychron Lights/`.

## 🧪 Built-in Checks

```bash
"build/Keychron Lights.app/Contents/MacOS/Keychron Lights" --selftest   # read lights, change color, read back, restore
"build/Keychron Lights.app/Contents/MacOS/Keychron Lights" --tapprobe   # check that Music Sync can hear system audio
```

`--selftest` puts your lighting back exactly how it was and never saves anything to the keyboard.

## 🗂️ Project Layout

```
keychron-lights/
├── src/
│   ├── App.swift           App entry, window, Lights menu shortcuts
│   ├── Views.swift         Sidebar, glow preview, effects grid, color wheel, Music Sync panel
│   ├── Model.swift         App state, favorites, Music Sync control, local storage
│   ├── Effects.swift       The V1 Max's 24 lighting effects
│   ├── KeychronHID.swift   QMK/VIA raw-HID connection, safe lighting commands only
│   ├── MusicSync.swift     Core Audio system-audio tap and beat-driven lighting engine
│   └── SelfTest.swift      --selftest and --tapprobe checks
├── assets/                 Icon and preview images
├── PROTOCOL.md             How the app talks to the V1 Max
├── make_icon.swift         Draws the app icon
├── build.sh
└── make_dmg.sh
```

## 🤝 Contributing

Bug reports, ideas, and pull requests are welcome — especially reports from other Keychron QMK/VIA keyboards! See [CONTRIBUTING.md](CONTRIBUTING.md). If Keychron Lights is useful to you, a ⭐ helps other people find it.

Keychron Lights is an independent project and is not affiliated with or endorsed by Keychron.

## 📄 License

[MIT](LICENSE) © 2026 Dwight Rockwood
