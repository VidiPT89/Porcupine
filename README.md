# 🦔 Porcupine

> A young porcupine, a valley full of golden rings, and a doctor who wants the light for his machines. A native platform game for iPhone and iPad: run, curl into a ball of quills, and bring the valley back.

[![Report Bug](https://img.shields.io/badge/Report-Bug-red)](https://github.com/VidiPT89/Porcupine/issues) [![Request Feature](https://img.shields.io/badge/Request-Feature-blue)](https://github.com/VidiPT89/Porcupine/issues)

## ✨ Features

- ✅ Pico, an original porcupine, runs, jumps, curls and charges a quill dash across handmade side-scrolling acts
- ✅ Golden rings: a hit scatters them, and a hit with none costs a life; 100 rings give a life back
- ✅ Four zones, two acts each, and a boss at the end of every zone, up to Dr. Ferrão and his machine
- ✅ Checkpoints, springs, loops, moving platforms and a stretch underwater, with a clear way through every act
- ✅ One to three stars for each act, from the rings, the time and the lives left
- ✅ Time Attack on any act already finished, against the best time on the device
- ✅ Challenge of the Day: one seeded run per calendar day, the same on every device
- ✅ Coats and trails to unlock with stars; they are cosmetic and never change the run
- ✅ A short opening presentation, then straight into the game
- ✅ Language in Settings: Português (PT-PT) and English, independent of the system language
- ✅ Dark mode, Light mode and System mode, in Settings
- ✅ Colour identity taken from [ividi.dev](https://ividi.dev/): burnt orange, amber and near-black
- ✅ Synthesised music and sound (no audio files) and haptic feedback, each optional
- ✅ VoiceOver labels, Reduce Motion support, and layouts for iPhone and iPad
- ✅ Offline play, no accounts, no ads and no analytics

## 🛠️ Tech Stack

| Category     | Technology                                           |
| ------------ | ---------------------------------------------------- |
| Language     | Swift                                                |
| UI           | SwiftUI                                              |
| Game scene   | SpriteKit                                            |
| Architecture | Observation, with a UI-free, fixed-step rules engine |
| Physics      | Custom engine at 120 steps per second                |
| Audio        | AVAudioEngine, synthesised, no audio files           |
| Haptics      | Core Haptics                                         |
| Storage      | UserDefaults, on device                              |
| Project      | XcodeGen                                             |
| Min. iOS     | 17.0, iPhone and iPad                                |

## 🚀 Quick Start

**Requirements:** Xcode 15 or later, iOS 17 or later.

1. Clone the repository:

   ```bash
   git clone https://github.com/VidiPT89/Porcupine.git
   cd Porcupine
   ```

2. Open the project:

   ```bash
   open Porcupine.xcodeproj
   ```

3. Select the `Porcupine` scheme and run with `⌘R`.

For a physical device, set your own team in `DEVELOPMENT_TEAM` in `project.yml` (then `xcodegen generate`) or under Signing & Capabilities.

To build without signing:

```bash
xcodebuild -project Porcupine.xcodeproj -scheme Porcupine \
  -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

## 📖 Usage

From home, tap **Play** to continue the valley, or open the **Valley Map** and pick an act you have already opened. On the left of the screen, move. On the right, jump: a short tap is a low hop, a held press is a high jump. Crouch, hold jump to charge, and release for a quill dash. In the air, jump again for a quill strike.

Rings are your guard. A hit scatters them, and you have a moment to gather them back. A hit with no rings costs a life and returns you to the last checkpoint. Reach the valley gate to finish the act and earn up to three stars.

**Time Attack** races an act you have already finished. **Challenge of the Day** is one seeded run for the calendar day. **Collection** shows every coat and trail you have opened. **Records** keeps stars, best times and the daily streak on the device. **Settings** is where you choose Português (PT-PT) or English, and Dark, Light or System appearance, plus music, sound, haptics and the side of the controls.

## 🧪 Testing

The engine, rules, bosses, storage and text catalogue are tested on macOS, without a simulator:

```bash
./scripts/test.sh
```

The checks cover running, jumping, the quill dash, rings, lives, checkpoints, stars, each boss, the daily challenge for a given date, old saves, and that every user-facing string exists in both languages.

In Xcode, `⌘U` runs those same tests plus interface tests on the simulator: the opening presentation, starting, pausing and leaving a run, switching language and appearance, and the iPad layout.

## 🔒 Privacy

Porcupine collects no personal data. Progress stays on the device. See [PRIVACY.md](PRIVACY.md).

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
