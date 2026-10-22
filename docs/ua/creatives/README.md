# Ad videos

9:16, 1080×1920, 15 s, H.264 + AAC. Real gameplay (the game playing itself on a real deal), caption on a solid
accent band at the top (clear of Reels/Stories UI at the bottom), the theme's own music, 3 s end card.
Built with `tools/record-demo.sh` → `swift tools/ad-cards.swift` → `tools/make-ads.sh`. Every creative has a
record in `docs/creatives/<id>.md` (rule 2.10); its ad text is in `docs/ua/ad-copy.json` (rule 2.9).

| Creative | Caption | Theme | State |
|---|---|---|---|
| em01-big-clear-tiles | Big, clear tiles. | Calm garden | draft (22 Oct), `drafts-2026-10-22/` |
| em02-calm-pace | Mahjong at a calm pace. | Beach | draft (22 Oct), `drafts-2026-10-22/` |
| em03-new-board | A new board every morning. | Autumn (recapture in a free theme) | draft (22 Oct), `drafts-2026-10-22/` |

`retired/` holds the 19 Oct round (big-tiles, no-timer, new-board). Do not use them: their captions say "Big tiles
you can actually see" and "No timer", which rule 2.9 forbids (D27).

The plan for the $150 test is in `docs/ua/test-150.md`.
