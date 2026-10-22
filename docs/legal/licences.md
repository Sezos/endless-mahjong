# Third-party assets and licences (phase-2 brief 3D)

Written 22 Oct 2026. One row per asset that ships in the app, the store listings or the ads. Everything else
(code, layouts, tile glyphs drawn in code, the "Big numbers" and "Simple shapes" styles, all text) is our own work.

| Asset | Where | Source | Licence / terms | Date |
|---|---|---|---|---|
| Atkinson Hyperlegible (Regular, Bold) | `assets/fonts/` | Braille Institute | SIL Open Font License 1.1 (`assets/fonts/OFL-Atkinson.txt`) | 18 Oct 2026 |
| ClassicTiles-CJK (16-glyph subset of Noto Serif TC) | `assets/fonts/ClassicTiles-CJK.ttf` | Google Noto | SIL Open Font License 1.1 (`assets/fonts/OFL-NotoSerifTC.txt`) | 18 Oct 2026 |
| Material icons | Flutter `Icons.*` | Google | Apache License 2.0 (ships with Flutter) | — |
| Five theme backgrounds | `assets/themes/*/` | Runway, image model, tasks in `art/README.md` | Runway Terms of Use (below) | 18 Oct 2026 |
| Felt and grain textures | `assets/textures/` | Runway (D17) | Runway Terms of Use | 18 Oct 2026 |
| App icon and the three alternate icons | `art/source/icon/`, `assets/icons/` | Runway, task dae79c4b (D22); alternates recoloured from it | Runway Terms of Use | 18-19 Oct 2026 |
| Five music loops | `assets/audio/music_*.m4a` | Runway music (Lyria) | Runway Terms of Use; carries Google's SynthID watermark | 18 Oct 2026 |
| Five sound effects | `assets/audio/sfx_*.m4a` | Runway sound effects | Runway Terms of Use | 18 Oct 2026 |
| Store art (header, search results) | `art/store/`, `art/source/appstore/` | Runway | Runway Terms of Use | 18-19 Oct 2026 |
| Ad videos | `docs/ua/creatives/` | Our own screen captures of the shipped build (`tools/record-demo.sh`), our captions, theme music above | ours + Runway Terms of Use for the music | 19 Oct 2026 |

No asset came from a stock library, another game or a named artist's style; no prompt used an artist or studio name.

## Runway's terms, summarised

Sources:
- **Terms of Use:** https://runway.com/terms-of-use, "Last updated September 15, 2026", read 22 Oct 2026. The old `runwayml.com` address redirects there.
- **Usage Policy:** https://runway.com/safety/usage-policy, last updated 6 Mar 2026.
- **Help article "Usage rights":** https://help.runwayml.com/hc/en-us/articles/18927776141715-Usage-rights, edited 2 Sep 2026.

The page as fetched on 22 Oct 2026 (HTML, 740 KB) had SHA-256 prefix `d19c622882bb4e37`. A readable dated copy goes in `docs/legal/runway-terms-2026-09-15.pdf` (browser → Print → Save as PDF; on the Badral list, so the archive is Badral's own copy of the counterparty's terms).

- **Ownership of outputs.** Terms §4.4 says Runway claims no ownership of inputs or outputs. Two caveats:
  - Outputs may not be unique to us (§10.1(a)).
  - Custom Avatars are the one exception (§4.1). We use none.
- **Commercial use.** Allowed. §4.4 sets no plan condition on commercial use.
  - The Free plan watermarks videos and limits the models. Music, voice and sound effects need the Standard plan or higher, and the Pro plan covers them.
  - Outputs must not be used to build a competing AI product (§5(viii)).
- **Training default.** §4.4 gives Runway a perpetual licence to train on our inputs and outputs. Training is on by default, and there is no opt-out below Enterprise.
  - So no prompt or upload contains anything private: no unreleased art from other projects, and no personal photos.
- **Lyria music.** No clause in the Terms mentions Lyria, Google or music. Lyria tracks therefore fall under §4.4 like any other output: Runway claims no ownership, commercial use is allowed, and no attribution is needed.
  - Google's SynthID watermark marks every Lyria track as AI-made.

**Voices and likeness.** The Usage Policy forbids using another person's likeness or voice without consent, and forbids imitating a living artist's style. Custom voice clones need the voice owner's recorded consent. Our ads use stock or synthetic voices only, never one resembling a real person (rule 2.10).

## Copyright position

The US Copyright Office protects AI output only where a human determined the expressive elements; prompts alone do not count. Registrations must disclose and exclude AI material.
- **Sources:**
  - Copyright and AI report, Part 2, 29 Jan 2025: https://www.copyright.gov/ai/Copyright-and-Artificial-Intelligence-Part-2-Copyrightability-Report.pdf
  - Registration guidance, 88 Fed. Reg. 16190
  - The Supreme Court declined *Thaler v. Perlmutter* on 2 Mar 2026.
- **What this means for us:** purely AI-generated backgrounds, icon art and music can't be registered. The protectable assets are:
  - the name "Endless Mahjong: Big Tiles";
  - the logo as a composed mark;
  - the store and in-app text;
  - our code and layouts.
