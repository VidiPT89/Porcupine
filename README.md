<p align="center"><img src="docs/icon.png" width="160" alt="Porcupine app icon"></p>

# 🦔 Porcupine

> A sleepy porcupine, a stolen light and a hillside made for rolling. A fast, momentum-driven platformer for iPhone and iPad: run, curl up, hook a branch and never lose your flow.

[![Report Bug](https://img.shields.io/badge/Report-Bug-red)](https://github.com/VidiPT89/Porcupine/issues) [![Request Feature](https://img.shields.io/badge/Request-Feature-blue)](https://github.com/VidiPT89/Porcupine/issues)

<p align="center">
  <img src="docs/screenshots/home.png" width="400" alt="Home screen">
  <img src="docs/screenshots/level.png" width="400" alt="Pico at the start of Misty Ridge">
  <img src="docs/screenshots/map.png" width="400" alt="Adventure map">
  <img src="docs/screenshots/boss.png" width="400" alt="A showdown with one of Dr. Pega's machines">
</p>

## ✨ Features

- ✅ Momentum you can feel: slopes, curves and full loops, where going down gives speed and going up costs it
- ✅ Pico's own moves: roll, charged dash, wall grip, quill hook and quill burst
- ✅ Quills are both health and power: five on Pico's back, regrown by collecting chestnuts, with no lives and no game over
- ✅ Six worlds and eighteen handmade levels inspired by Portuguese landscapes, each world ending in a showdown
- ✅ Every world has its own trick: slippery salt and glass, cork walls to grip, rising hot air, a wave that chases you
- ✅ More than one way through every level, with three hidden sparks to find
- ✅ Flow: chain moves without stopping and the music, the colours and Pico's trail grow with you
- ✅ Time Trial against your own ghost, with four medals per level
- ✅ Trail of the Day: one seeded level per calendar day, the same on every device, with a streak of days
- ✅ Endless Run, with a storm on your heels, and a Training room
- ✅ Showdown Rush: all six showdowns in a row against the clock, opened by finishing the Adventure
- ✅ Scarves, trails and quill styles to unlock, records and achievements; cosmetics never change the physics
- ✅ Touch controls you can resize and move, left-handed and one-touch modes, game controllers and iPad keyboards
- ✅ Continue an Adventure run that was interrupted when the app closed
- ✅ A short opening presentation, then straight into the home screen
- ✅ Language in Settings: Português (PT-PT) and English, independent of the system language
- ✅ Dark mode, Light mode and System mode, in Settings; the worlds turn from day to night with them
- ✅ Colour identity taken from [ividi.dev](https://ividi.dev/): burnt orange, amber and near-black
- ✅ Synthesised music and sound (no audio files) and haptic feedback, all optional
- ✅ Accessibility options: slower game speed, invincibility and forgiving jumps, VoiceOver labels in every menu and Reduce Motion support
- ✅ Offline play, no accounts, no ads and no analytics

## 🛠️ Tech Stack

| Category     | Technology                                             |
| ------------ | ------------------------------------------------------ |
| Language     | Swift                                                  |
| UI           | SwiftUI and SpriteKit                                  |
| Architecture | Observation, with a UI-free, fixed-step game engine    |
| Physics      | Custom 2D engine at 120 steps per second               |
| Audio        | AVAudioEngine, synthesised, no audio files             |
| Haptics      | Core Haptics                                           |
| Controllers  | GameController                                         |
| Storage      | JSON and UserDefaults, on device                       |
| Project      | XcodeGen                                               |
| Min. iOS     | 17.0, iPhone and iPad                                  |

## 🚀 Quick Start

### Prerequisites

- macOS with Xcode 16+
- iOS 17+ simulator or device
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) only if you change `project.yml` (`brew install xcodegen`)

### Installation

```bash
git clone https://github.com/VidiPT89/Porcupine.git
cd Porcupine
open Porcupine.xcodeproj
```

Select the `Porcupine` scheme and run with `⌘R`. For a physical device, set your own team in `DEVELOPMENT_TEAM` in `project.yml` (then `xcodegen generate`) or under Signing & Capabilities.

To build without signing:

```bash
xcodebuild -project Porcupine.xcodeproj -scheme Porcupine \
  -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

## 📖 Usage

Rest your left thumb anywhere on the left side of the screen to run, and pull down to curl into a ball. On the right, **Jump** goes higher the longer you hold it, and **Quill** lets out a burst that knocks contraptions away. Jump into wood or cork to grip it, and jump again to kick over to the wall on the other side. Jump close to a hanging ring to catch it, and tap Jump to let go towards the next one. Standing still, hold down and tap Jump up to three times, then let go to dash. The pause menu has a **How to play** card with every move.

**Adventure** follows Pico through six worlds, from Misty Ridge to the Great Lantern, to win back the light stolen by Dr. Pega. **Time Trial** races your best ghost. **Trail of the Day** brings one new level every day. **Endless Run** lasts as long as you stay ahead of the storm. **Collection** holds everything you have unlocked, and **Records** keeps best times and achievements. **Settings** is where you choose Português (PT-PT) or English, Dark, Light or System appearance, sound, haptics, controls and accessibility options, and open the [privacy policy](PRIVACY.md): the game collects no data.

## 🧪 Testing

The engine, levels, storage and text catalogue are tested on macOS, without a simulator:

```bash
./scripts/test.sh
```

The checks cover movement, slopes and loops, the quill moves, health and flow, the showdowns, that every level can be finished and every spark reached, a full year of daily trails, ghosts, old and damaged saves, and that every user-facing string exists in both languages.

In Xcode, `⌘U` runs those same tests plus interface tests on the simulator.

## 🔒 Privacy

Porcupine collects no data, has no accounts, ads, analytics or tracking, and makes no network requests. Progress and settings stay on the device. See [PRIVACY.md](PRIVACY.md).

## 📄 License

Distributed under the MIT License. See [LICENSE](LICENSE) for details.

## 👨‍💻 Author

**David Arsénio Martins**

🌐 Website: [ividi.dev](https://ividi.dev/)
🐙 GitHub: [@VidiPT89](https://github.com/VidiPT89/)

## 🤝 Contributing

Issues and feature requests are welcome on the [issues page](https://github.com/VidiPT89/Porcupine/issues).

---

<p align="center">Developed by <a href="https://ividi.dev/">David Arsénio Martins</a></p>
<p align="center">If you like this project, consider giving it a ⭐</p>
