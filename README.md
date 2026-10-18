# Endless Mahjong: Big Tiles

Mahjong solitaire for players 55+: big legible tiles, no timer, every board solvable.
Flutter (iOS and Android, phones and tablets). The contract is `docs/AGENT-BRIEF.md`;
every call made since is in `docs/decisions.md`.

    flutter test                         unit and widget tests (generator: 1,000 boards)
    tools/release-ios.sh 0.1.0 "notes"   TestFlight build (the only test channel)
    tools/release-android.sh 1.0.0 "notes" --no-upload   signed AAB for Play
    tools/python.sh -m unittest discover -s tools -p 'test_*.py'   release-tool tests
