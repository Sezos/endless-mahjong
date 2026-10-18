# Art direction

One page. Every asset (backgrounds, icon, store art, video, ad creatives) follows it.
Owner of approval: Badral, in the first report. Style sheet: `docs/art/style-sheet/` (garden theme).

## Feeling
Morning light in a quiet place. Calm, warm, unhurried, respectful. The board is the brightest, sharpest thing
on screen; everything behind it is soft, simple and slightly dark. Nothing flashes, sparkles or shouts.
It should feel like a well-made paper puzzle book, not a slot machine.

## Rules
1. **Tiles read first.** Backgrounds are blurred and darkened 25-35% under the board; the centre 70% of any
   background has no strong detail, faces, text or high-contrast edges.
2. **Warm white tiles, coloured edge.** Tile face `#FBF8F2` → `#F5EFE3`, an ivory slab, and the theme's accent (85%)
   as the back/edge, with a soft warm shadow. Tiles that can't be played yet are dimmer with faded art; free tiles
   sit slightly lifted. Never beige-and-gold, never ivory-and-brass, never red-and-gold.
   The board sits on a quiet **linen tray** (`#E9E2D3`, thin accent rim) that hugs the layout. No green felt: it
   reads as a card table and echoes a competitor.
3. **Tile faces.** Default: **Classic** (our own drawings of dots, bamboo, characters, winds and dragons, with a
   large corner index, at least 17 pt). Option: **Simple shapes**: six shapes (circle, square, triangle, diamond, star, flower), one to three marks,
   flat fills with a thin darker outline. No gradients inside glyphs. Glyph colours (non-text contrast
   ≥ 3:1 on the tile body, checked in tests):

   | # | Name | Hex | Paired with (same shape and count) |
   |---|---|---|---|
   | 0 | Deep blue | `#0F6CA8` | 3 Amber |
   | 1 | Vermilion | `#C24A14` | 4 Plum |
   | 2 | Jade | `#0B7A57` | 5 Charcoal |
   | 3 | Amber | `#A86A00` | 0 Deep blue |
   | 4 | Plum | `#8E4A8C` | 1 Vermilion |
   | 5 | Charcoal | `#2E3440` | 2 Jade |

   Pairs that share shape and count are split across light/dark and warm/cool so they separate for the
   common colour-vision types; colour-blind mode adds a pattern inside each mark.
4. **One accent per theme**, used for tile edges, buttons and the streak shells.

   | Theme | Accent | Background subject |
   |---|---|---|
   | Calm garden (default) | sage `#4F7F6A` | moss, stone path, soft maple shade, morning haze |
   | Beach | sea teal `#2D7D8C` | pale sand, low surf, wide sky |
   | Mountain lake | lake blue `#3B6E99` | still water, distant ridges, mist |
   | Autumn | russet `#A0522D` | warm leaves on a path, low sun |
   | Winter / holiday | pine `#2F5D50` | snow on pines, warm window glow, no characters |

5. **Type:** Atkinson Hyperlegible only. Body 20 pt, buttons 22 pt, numbers bold. Sentence case. Few words.
6. **Design system** (`lib/app/theme/design.dart`): paper `#F6F2EA`, card `#FFFFFF`, ink `#1F2328`, muted ink
   `#4A5250`. Four type steps: display 34, title 26, body 20, caption 18 (bold only for titles, buttons, numbers).
   Three button tiers: primary (solid accent, white text), secondary (white, accent text, light accent border),
   tertiary (text); radius 16 for controls, 24 for cards and sheets; two warm shadows. Game helpers are white tool
   buttons with accent icons. One card, one sheet template (bottom sheet on phones, centred dialog on iPad).
   Backgrounds: the theme photo, blurred, under a warm scrim with a darker top band for header contrast.
7. **Motion:** short and soft (150-300 ms ease-out). Matched tiles lift and fade. Win: tiles drift up and
   fade with a warm light bloom; no confetti storms, coins or fireworks.
8. **Icon:** two or three big, thick, block-like tiles with visible side depth, slightly overlapping (never
   fanned: thin fanned tiles read as playing cards), on one strong accent colour (deep sage or deep blue).
   The front tile shows one large classic face: the red 中 or the 1-of-dots. No other text or lettering.
   Readable at 60 px.
9. **People and things to avoid:** no people or cartoon mascots in backgrounds; no casino cues (gold coins,
   gems, chests, slot reels, "WIN"); no copied tile art; no imitation of any competitor's colours or layout.
10. **Store art and ads** use real gameplay captured in the app, large captions on solid accent bands, and
    the same calm palette. Captions: "Big tiles. No timer." "A new board every day." "Always solvable."

## Generation notes
- Backgrounds: generate at 4:3 and 3:4 (or square), upscale to 2732×2048 and 2048×2048, then the app blurs
  and darkens them. Prompts describe light, season and texture; never name artists or studios.
- Every generated asset is reviewed against rules 1, 2 and 9 before it enters `assets/`.
