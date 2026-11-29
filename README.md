# Solitaire for Savannah

A native iOS Klondike solitaire app built with SwiftUI, made as a birthday gift.

## Features

- Full Klondike rules (Draw-1 / Draw-3)
- Drag-and-drop card movement + tap-to-auto-move
- Undo (full history)
- Auto-complete when all cards are face-up
- Score, timer, and move counter
- Persistent high scores (top 20)
- Lifetime stats (games played, win %, streaks)
- XP system with leveling and cosmetic unlocks
- Achievements
- Haptic feedback on card interactions
- Win celebration
- Dark-themed felt table UI

## Building

Open `ios/Solitaire.xcodeproj` in Xcode, select a simulator or device, and press Run.

No CocoaPods, no Node.js, no package manager step required — it's a plain Swift project.

## Getting it on an iPhone

### TestFlight (recommended)

1. In Xcode select **Any iOS Device**, then **Product → Archive**.
2. In the Organizer, **Distribute App → App Store Connect** and complete signing/upload.
3. In App Store Connect, enable **TestFlight** and add the recipient as a tester.

### Direct install (USB)

1. Connect the iPhone via USB, enable **Developer Mode** (Settings → Privacy & Security → Developer Mode).
2. In Xcode, select the phone as the build target, sign with your Apple Developer account, and hit Run.

## Project structure

```
ios/Solitaire/
  AppDelegate.swift        SwiftUI @main entry point
  SolitaireRootView.swift   Tab-based root (Play / Profile / Settings)
  GameSession.swift         Observable game state
  Engine/                   Game logic (models, deck, rules, scoring, XP, achievements, cosmetics)
  Persistence/              UserDefaults-backed storage (stats, settings, progress)
  UI/                       SwiftUI views (game board, cards, stats, profile, high scores, etc.)
  Images.xcassets/          App icon, card face images, splash assets
```

## Support

Questions or problems? Open an issue on this repository.

## Privacy

Solitaire for Savannah does not collect, store, or share any personal data. There are no accounts, no analytics, and no network access. All game progress stays on your device.

Full policy: [PRIVACY.md](PRIVACY.md)
