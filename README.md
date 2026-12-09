<div align="center">

<img src="docs/screenshots/header.jpg" alt="Mahjong tiles on a stone ledge in a misty garden" width="100%">

# Endless Mahjong: Big Tiles

Calm mahjong solitaire for players 55+.
Big, easy-to-read tiles, no countdown, and **every board can be cleared as it's dealt**.

[![App Store](https://img.shields.io/badge/App_Store-0D96F6?logo=app-store&logoColor=white)](https://apps.apple.com/app/id6824193048)
[![Google Play](https://img.shields.io/badge/Google_Play-414141?logo=google-play&logoColor=white)](https://play.google.com/store/apps/details?id=dev.badral.endlessmahjong)
[![Website](https://img.shields.io/badge/mahjong.badral.dev-5B7F62)](https://mahjong.badral.dev/)
![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)

<img src="docs/screenshots/home-streak.jpg" width="150" alt="Home screen with daily streak">
<img src="docs/screenshots/level-2.jpg" width="150" alt="A level with the open-pairs counter">
<img src="docs/screenshots/level-3.jpg" width="150" alt="A larger layout">
<img src="docs/screenshots/themes.jpg" width="150" alt="Theme picker">
<img src="docs/screenshots/win.jpg" width="150" alt="Board cleared">

</div>

## Why it's different

Most mahjong solitaire apps deal tiles at random, so some boards can't be won, and they add timers and pop-ups. This one is built for older players who want a calm game they can actually finish:

- **Every board is solvable.** The generator deals in reverse: it takes pairs of tiles that are free at the same time off a full layout, records the order, then assigns faces to each pair. Replaying that order clears the board, so a win always exists. Shuffle re-deals the remaining tiles the same way. Tests deal 1,000 boards and check every one.
- **An honest "Open pairs" counter.** It always shows how many matches you can make right now.
- **Hints that point at real moves.** A bounded depth-first solver ranks the open pairs. It runs off the UI thread with a time limit, and it never changes the board.
- **Big tiles, no timer.** The layout scales to the screen and tile size you choose, from phone to iPad.
- **Fair by design.** Nothing about you, your country or your purchases changes the boards you get. Ads appear only between boards, never during play.

Also: a daily board and streak, photo themes (garden, lake, beach, autumn, winter), accessibility tile sets (simple shapes, high contrast, colour-blind patterns), a home-screen widget, gentle reminders and undo.

**Legibility is never sold.** Every accessibility tile set is free. What's for sale is cosmetic: a one-time Premium removes ads and unlocks extra themes, tile sets and app icons, and none of it touches the board, hints or odds.

## How it's built

| | |
|---|---|
| App | Flutter for iOS and Android, phones and tablets |
| Game engine | Plain Dart in [`lib/core/`](lib/core): layouts, reverse-deal generator, solver, seeded RNG, daily boards, progression. Deterministic: the same inputs always give the same board |
| Services | AdMob, in-app purchase, Firebase Analytics and Crashlytics, Remote Config, local notifications, home widget |
| Tests | ~180 unit and widget tests, plus Python tests for the release tools |
| Release | Scripts in [`tools/`](tools) build and upload signed TestFlight and Play releases |

The project was built with AI coding agents working to a written brief. [`docs/AGENT-BRIEF.md`](docs/AGENT-BRIEF.md) is the contract they followed, and every decision since is logged in [`docs/decisions.md`](docs/decisions.md).

## Run it

```bash
flutter pub get
flutter test        # includes the 1,000-board solvability test
flutter run
```

Release tools:

```bash
tools/release-ios.sh 0.1.0 "notes"                  # TestFlight build
tools/release-android.sh 1.0.0 "notes" --no-upload  # signed AAB for Play
tools/python.sh -m unittest discover -s tools -p 'test_*.py'
```

## License

All rights reserved. The code is here to read and learn from; please don't republish the game.
