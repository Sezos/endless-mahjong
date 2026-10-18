# Localised store listings (D25 item 4)

Store text in German, French, Spanish and Brazilian Portuguese, written on 19 Oct 2026 **before** the app is
localised: free installs from countries with about a third of the US CPI, and the app follows only for the countries
the listings prove. The app's menus stay English for now, and every translated description says so in one sentence
(remove that sentence from a language the day the app speaks it).

**Status: machine-translated by Claude, not yet checked by a native speaker.** Treat them as drafts until Badral has
each one read by someone in the age group; the register is already the respectful one (German *Sie*, French *vous*,
Spanish *tú* and Brazilian *você*, which is what the top mahjong listings in those stores use). **Not applied to either
console yet**: Badral or the main session applies them once 1.0 is live.

## Files

Each language mirrors `en-US`, same file names, under `docs/store/app-store/<locale>/` and `docs/store/play/<locale>/`
for `de-DE`, `fr-FR`, `es-ES`, `pt-BR`:

| Store | File | Field | Limit |
|---|---|---|---|
| App Store | `name.txt`, `subtitle.txt` | App Information name and subtitle (en-US keeps these in `app-store.json`) | 30, 30 |
| App Store | `description.txt`, `keywords.txt`, `promotional_text.txt`, `whats_new.txt` | version localisation | 4000, 100, 170, 4000 |
| Play | `title.txt`, `short_description.txt`, `full_description.txt`, `release_notes.txt` | listing and release notes | 30, 80, 4000, 500 |

`review_notes.txt` exists in en-US only: App Review notes are one text per version, not per language. The Play full
description and the App Store description are the same text in every language, as in en-US.

`tools/test_store_text.py` checks every language folder: limits, the same file set, Play title = App Store name, the
in-app label "Open pairs" quoted as the player sees it, the menus-in-English sentence, the auto-renewal terms and both
policy URLs in each language, and banned wording in all five languages (no competitor names, nothing ad-free, no brain,
memory, medical, IQ or kids claims, no win/cash/prize words).

```
tools/python.sh -m unittest discover -s tools -p 'test_*.py'
```

## Claims

Every sentence maps to the English one and to the app as shipped: big tiles with three sizes, high contrast and simple
shapes; no timer anywhere; every board solvable as dealt; "Open pairs" always true; shuffle only on request; free
restart of the same board; daily and weekly board with a streak; ads only between boards; Premium (1.1) removes banners
and between-board ads, opens every theme, adds a free hint per board and, on iPhone and iPad, alternate icons; Gold as
the English text describes it. The in-app label stays in English, with the local words in brackets: „Open pairs“
(offene Paare), « Open pairs » (paires libres), "Open pairs" (parejas libres), "Open pairs" (pares livres).

## Titles and subtitles

| Locale | Title (both stores) | App Store subtitle |
|---|---|---|
| de-DE | Endless Mahjong: Große Steine | Ohne Zeitdruck. Immer lösbar. |
| fr-FR | Endless Mahjong: Grand format | Sans chrono, solution garantie |
| es-ES | Endless Mahjong: Ficha grande | Sin reloj. Siempre resoluble. |
| pt-BR | Endless Mahjong: Peças Grandes | Sem relógio. Tudo tem solução. |

"Endless Mahjong" stays in every title (it is what the ads and the website say; the installed app is called Big
Mahjong on iPhone and Big Tiles Mahjong on Android anyway). The literal French and Spanish forms do not fit:
"Endless Mahjong: Grandes tuiles" and "Endless Mahjong: Fichas grandes" are 31 characters. "Grand format" is the French
phrase for large-print editions; "ficha grande" is how large-piece dominoes and bingo sets are sold in Spain. If a
native checker prefers another 30-character form, change `name.txt` and `title.txt` together (the tests insist they match).

The subtitles keep the English pattern (the message, not search words), because the title already carries "Mahjong",
the word almost everyone searches, and the local words for "solitaire" go first in the keywords.

## What the stores showed on 19 Oct 2026

App Store search API (`itunes.apple.com/search`, the query the App Store app runs), top 25 for "mahjong" and
"mahjong solitaire" in DE, FR, ES, BR, and Google Play web search (`play.google.com/store/search?q=...&hl=<lang>&gl=<country>`)
in the built-in browser for the same four countries:

- Both stores rank the same names at the top in all four countries, and most titles are English ("Mahjong Solitaire",
  "Mahjong Titan", "Jade Mahjong"). The localised ones add a local suffix: "Solitaire Spiel", "Täglich", "Paar-Match",
  "Klassisch" in Germany; "Jeu Solitaire", "Classique", "Quotidien", "Casse-tête", "Jeu de tuiles" in France; "Juego
  solitario", "Clásico", "Une fichas", "Desafío Diario" in Spain; "Jogo Solitaire", "Solitário clássico", "Peças",
  "Desafio Diário", "jogo de paciência" in Brazil.
- The word for the tiles, counted in the top 24 App Store descriptions per country: Germany **Steine** 12, Kacheln 7,
  Spielsteine 3; France **tuiles** 18, pièces 1; Spain **fichas** 17, piezas 2; Brazil **peças** 16, pedras 1.
- "Solitaire" is used as is in all four countries (11, 15, 7 and 11 descriptions) next to the local word: Solitär 6
  (DE), solitario 13 (ES), solitário 4 and paciência 7 (BR). Keywords carry both forms.
- Other words the top listings lean on: kostenlos 11, klassisch 13, entspann- 19, offline 11, Paare 9, Rätsel 7,
  Senioren 3 (DE); gratuit 13, classique 11, relax 11, paires 8, hors ligne 7, détente 5, seniors 3 (FR); relaj- 14,
  clásico 12, rompecabezas 8, sin conexión 8, gratis 6, mayores 4, parejas 4 (ES); relax 19, offline 13, clássico 12,
  quebra-cabeça 11, pares 9, grátis 8, idosos 5 (BR). "Mahjongg" with two g appears once in Germany.
- Form of address in the top 24 descriptions: Germany du 10 / Sie 9 (Sie chosen for the audience), France vous 15 / tu 2,
  Spain tú 18 / usted 1, Brazil você 20 / tu 0.
- Nobody in the top results sells "no timer" or "big tiles" in the title; one Spanish and one Brazilian listing mention
  "sin tiempo" / "sem pressa" in the description.

Keyword fields, 100 bytes each (the test counts UTF-8 bytes, stricter than Apple's 100 characters):
de `solitär,solitaire,kostenlos,klassisch,entspannt,senioren,paare,täglich,offline,rätsel,einfach,zen`;
fr `solitaire,gratuit,classique,tuiles,paires,seniors,détente,quotidien,hors ligne,facile,zen,puzzle`;
es `solitario,solitaire,parejas,pares,gratis,clásico,mayores,relajante,diario,offline,fácil,zen,puzzle`;
pt-BR `solitário,solitaire,paciência,pares,grátis,clássico,idosos,relaxante,diário,offline,fácil,zen`.

## Applying them (after 1.0 is live, by Badral or the main session)

Google Play, texts for every language folder plus icon, feature graphic and phone screenshots (each language's own set
from `phone/<locale>/` when it exists, else the shared `phone/`):

```
tools/python.sh tools/play.py listing --store docs/store/play --images Builds/store/play
```

Play release notes in every language, when a build is uploaded or promoted (`--notes "@docs/store/play"` reads each
language's `release_notes.txt`):

```
tools/python.sh tools/play.py promote <code> --track production --status draft --version 1.0.0 --notes "@docs/store/play"
```

App Store:

```
tools/python.sh tools/asc.py store apply --dry-run
```

**Today `asc_store.py` reads and writes en-US only** (`load_listing` reads `en-US/*.txt`; `apply` patches the en-US
`appInfoLocalizations` and `appStoreVersionLocalizations` records). Sending the other four languages needs a small
extension: for each language folder, create or patch the `appInfoLocalizations` record (name, subtitle, same privacy
URL) and the `appStoreVersionLocalizations` record (description, keywords, promotionalText, whatsNew, same support and
marketing URLs), with the same dry-run and tests as the en-US path. Until that lands, the texts can be pasted in App
Store Connect: App Information → add the language → name and subtitle; the version page → add the language →
description, keywords, promotional text, What's New. Screenshots fall back to en-US when a language has none.

Apple shows the app's supported languages from the binary, so the product page will say "English" next to a German
description; that is accurate and matches the sentence in the text.
