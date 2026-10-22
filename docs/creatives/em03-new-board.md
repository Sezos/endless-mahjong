# Creative em03-new-board

Rule 2.10 record (phase-2 brief): every second of gameplay is real screen capture; a creative without this record
does not go live.

| | |
|---|---|
| Status | **Draft, not for live use.** Captions follow rule 2.9; the gameplay predates the shipped build (below) |
| Caption (top band) | "A new board every morning." |
| End card | Icon, "Endless Mahjong", "Big tiles. No countdown.", "Free to download" (`tools/ad-cards.swift`) |
| Ad text | `docs/ua/ad-copy.json` → `em03-new-board` |
| Gameplay | Level 4 board playing itself (`EM_START=demo:4`). |
| Raw capture | `Builds/ua/raw/autumn-l4.mov` (not in git; SHA-256 prefix `2b9fdc6a6060f93b`), recorded 19 Oct 2026 03:25 UB by `tools/record-demo.sh` on the iPhone simulator |
| Code at capture | the last commit before the capture was `a404f64` (19 Oct 03:19 UB); that code came before the last changes that went into 1.0.0 build 6 (submitted 19 Oct) |
| Theme and music | Autumn (**Premium**); `assets/audio/music_autumn.m4a` (Runway, Lyria; `docs/legal/licences.md`) |
| Voice | none |
| Runway in this video | none (no generated gameplay; captions and end card drawn in code) |
| Draft video | `docs/ua/creatives/drafts-2026-10-22/em03-new-board.mp4` (SHA-256 prefix `0a4b7bf8aeaed5a0`), built 22 Oct 2026 by `tools/make-ads.sh` from 2 s into the capture, 12 s + 3 s end card, 1080×1920, H.264/AAC |
| Clock on screen | none: the game shows no time during play; captures now always run with Show my times off (D27) |

## Before it goes live
- Recapture the gameplay from the **shipped 1.0.1 build** (the build Play serves when the test starts), record its
  version code, the commit and the date here, rebuild with `tools/make-ads.sh`, and replace the draft.
- **Recapture in a free theme** (garden, beach or lake): Autumn is a Premium theme, and an ad for the free game should show what a new player gets.

- Badral's yes in chat before the ad goes live (brief section 7).
