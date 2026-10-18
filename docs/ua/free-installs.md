# Free installs, week 1: the developer story (D25 item 2)

Drafts for Badral to post from his own accounts (ClickUp Badral task 17, `z8v9xnj2ym`). Written 19 Oct 2026.
Every claim below was checked against the app (D7, D18, D23, D24 in `docs/decisions.md`, `lib/core/ad_policy.dart`,
`lib/app/screens/game_screen.dart`, `lib/core/solver.dart`, `lib/app/widgets/tile_painter.dart`) and the store copy in
`docs/store/`. No competitor names, no "ad-free" or "no ads" (D7), no brain, memory, health or IQ claims
(`docs/research/competitors.md` §6.15), no bought or exchanged reviews (D25).

## Before posting: three facts that decide the wording

1. **The store pages are not live yet** (checked 19 Oct, 04:50 UB: both links return 404). 1.0 is waiting for review on both
   stores. Post only after you press Release on iOS and Play shows the page. The TestFlight link already works.
2. **Premium ships in 1.1, not 1.0** (D23, D24). Until 1.1 is in the stores, say Premium "arrives in the next update".
   Each draft has both versions of that sentence; use one.
3. **What the ads really are**, so the honest answer is the same everywhere: the free game shows a **small banner under the
   tiles** while you play (`game_screen.dart:257`, not during the tutorial) and a **short ad between boards**, never in the
   middle of a board (interstitials fire only at "Next board", from level 4, at least 90 s apart: `ad_policy.dart`).
   Premium ($5.99, one-time, D18) removes the banner and the between-board ads; the optional videos for extra hints stay.
   Note for the parent session: the App Store description says "shows ads between boards, never while you play"; the
   banner is on the board screen, so that sentence should be tightened before 1.1's listing.

Links (plain, no campaign tokens: r/iosgaming removes `ct=`, `at=`, `pt=` and shortened links):

| Where | Link |
|---|---|
| App Store | https://apps.apple.com/us/app/id6824193048 |
| Google Play | https://play.google.com/store/apps/details?id=dev.badral.endlessmahjong |
| TestFlight (1.1 beta, test ads) | https://testflight.apple.com/join/YQfygu87 |
| Website | https://mahjong.badral.dev (no store buttons on it yet; add them when the stores are live) |

Videos (`docs/ua/creatives`, 9:16, 15 s, captions burned in, real gameplay):

| Post | Attach | Why |
|---|---|---|
| Main Facebook post | `big-tiles.mp4` | The one thing this game does differently; the caption says it in four words |
| Short variant, senior gaming groups | `no-timer.mp4` | Shows a hint and the calm pace; "no timer" is the claim seniors ask about |
| Follow-up a week later (same groups, if the admins allow a second post) | `new-board.mp4` | The daily board is the reason to come back |
| Reddit | none in the megathread comment; `big-tiles.mp4` is fine as the video on the r/AndroidGaming post | r/iosgaming wants raw links, not media |

## 1. The developer post (Facebook groups, about 140 words)

> Hello everyone. I'm Badral, an independent developer, and I've just released a mahjong solitaire game that I made for
> older eyes, after watching people in my own family squint at tiny tiles.
>
> It's called Endless Mahjong: Big Tiles. The tiles are large, and every tile has a big number or letter in the corner, so
> you don't have to tell the suits apart by their pictures. There is no timer anywhere. Every board can be cleared as it is
> dealt, and when you ask for a hint it shows you a real pair that is open right now.
>
> It's free. A small banner sits under the tiles and a short ad plays between boards; nothing interrupts a board.
> *(1.1 live:)* If you'd rather not see ads, Premium is a one-time $5.99 that removes them and opens every theme.
> *(1.0 only:)* If you'd rather not see ads, the next update adds Premium, a one-time $5.99 that removes them.
>
> iPhone and iPad: https://apps.apple.com/us/app/id6824193048
> Android: https://play.google.com/store/apps/details?id=dev.badral.endlessmahjong
> Want the next update early on iPhone? It's a beta, so the ads are placeholders: https://testflight.apple.com/join/YQfygu87
>
> I'd love to hear what is hard to see or confusing. I read every comment.

Attach `big-tiles.mp4`. Keep the "Premium" line that matches the store state and delete the other.

## 2. Short variant (about 60 words) and the ads reply

For groups with a length limit or a "one paragraph" habit:

> I made a mahjong solitaire game for older eyes: big tiles with a number in the corner, no timer, every board solvable,
> and hints that show a real open pair. It's free, with a small banner under the tiles and a short ad between boards; a
> one-time Premium removes them. iPhone/iPad: https://apps.apple.com/us/app/id6824193048 Android:
> https://play.google.com/store/apps/details?id=dev.badral.endlessmahjong Questions welcome.

Attach `no-timer.mp4`. (If 1.1 is not out yet: "a one-time Premium, coming in the next update, removes them".)

One-line reply to "does it have ads?":

> Yes. The free game shows a small banner under the tiles and a short ad between boards, never in the middle of a board.
> Premium is a one-time $5.99 that removes both; the optional videos for extra hints stay.

(1.0 only: "...never in the middle of a board. The next update adds Premium, a one-time $5.99 that removes both.")

## 3. Facebook groups (checked 19 Oct 2026, logged out, in the built-in browser)

Searches run: "mahjong solitaire", "mahjong games", "games for seniors", "retired gamers", "senior gamers", "older gamers",
"gamers over 50", "mahjong lovers", "mahjong addicts", "solitaire lovers", "puzzle games" (Facebook search needs a login,
so these went through DuckDuckGo and Bing with `site:facebook.com/groups`, then each group's About page). Member counts and
activity are what the About page showed that day. "Rule" quotes the group's own rule text.

| # | Group | Size, type, activity | Rule on developer posts | What to do |
|---|---|---|---|---|
| 1 | **The Mahj Lounge** https://www.facebook.com/groups/1514161333186568 | 44.6K, public, 113 posts/month, created Dec 2025 | Rule 1: "All posts of sales in nature: products, tournaments, open play, mahjong lessons, podcasts, **apps**, and cruises MUST be approved before posting. Admin reserves the right to allow or not allow any such posts." | **Ask the admin (Jamie) first**, with the short variant and the video. Best fit on the list: it names apps and has a path to yes. |
| 2 | **Gamers Over 50 🎮** https://www.facebook.com/groups/1870313599812399 | 5.7K, public, 198 posts/month, admin Lawrence | Rule 3: spam and irrelevant links not allowed; "commercials for your business or side hustle ... will be removed". Rule 7: "The only way to promote products for sale is to be approved by Administrator. Said promotion will only run 2 weeks." | **Ask the admin first.** The game is free, but say plainly that you made it and that it has ads and a paid Premium. |
| 3 | **Over 50 Gamers** https://www.facebook.com/groups/231409842532340 | 16.8K, private, 413 posts/month | Rule 5: links to your own TikTok, streams or YouTube "are permitted, providing they are not for personal gain". Rule 6: "No selling of any kind! No promotional selling of any merchandise or link's to merchandise/selling pages." | **Ask the admins first**; a free game by its own developer sits between rules 5 and 6. Join, read a week, then ask. |
| 4 | **Mostly Mahjong - Chinese, Japanese, Asian - Games, Arts, Literature** https://www.facebook.com/groups/1081558865250181 | 2.8K, private, 30 posts/month, created 2016 | Rule 2: "Mostly Mahjong is for discussion only, no sales. ... Sales posts ... will be deleted." Rule 5: you must agree to the rules to be approved. No rule on free apps. | **Ask the admins** when you join; present it as a discussion ("I built a solitaire version for older eyes, would you try it?"), never as a sale. |
| 5 | **Mahjong Games** https://www.facebook.com/groups/mahjonggames | 10.2K, public, 1 post/month, admin Roman, created 2018 | No rules posted on the About page. The feed is American-mahjong retreats and events. | **Message the admin first.** Low activity, so low value; one post at most. |
| 6 | **Indie Games Showcase** https://www.facebook.com/groups/indiegamesshowcase | 23.2K, public, 337 posts/month, admin Fabio, mods Tsuyoi and Ben | About text: "If you're an indie developer, you can share your game in this group". No further rules on the About page. | **Developer posts allowed.** Audience is other developers, not seniors, so expect feedback more than installs. Use the main post. |
| 7 | **Mahjong Community** https://www.facebook.com/groups/mahjongcommunity | 118K, public, 334 posts/month, admins Dara + 2, mods Melinda and Barbara | Rule 2: "No promotions or spam, selling, links, or photos. ... Self-promotion, spam and irrelevant links aren't allowed." Rule 5: no affiliate links. | **Do not post.** You may answer, without a link, if a member asks for a solitaire app (members do ask: several "solo Mahj" and "which app" threads this year). |
| 8 | **Mah Jongg, That's It!** https://www.facebook.com/groups/MahJonggThatsIt | 302.1K, public, 2,898 posts/month, 8 admins | Rule 3: "Do not promote your products or services. Do not advertise any business you have a financial or personal interest in. All promos and market research must go through an admin." Rule 2: no links to products or services for sale. | **Do not post.** If you want to try, it goes through an admin by DM, and the honest ask is market research ("would you test a big-tile solitaire?"), not a launch post. |

Checked and set aside:

- **Activity Creativity for Seniors! (Ideas for Directors)** (37.1K, public) and **Activities for Seniors Resource Hub**
  (17.8K, private): both carry "No promotions or spam. Self-promotion, spam and irrelevant links aren't allowed." Not for us.
- **Senior Gamers** (652, public): same "No promotions or spam" rule.
- **DreamGo Games Community for Seniors** (1.3K) and **Bam Dot Crack | Mobile Mahjong Community** (411): run by other game
  studios; Bam Dot Crack's rule 3 is "No Spam or Self-Promo". Posting in another studio's group is poor form anyway.
- **Mahjong Solitaire Free classic** (83 members, no posts in a month), **Solitaire Lovers** (94), **Solitaire card** (21),
  **Over 60 Gamers** (102), **Gamers over 50** (private, 1 member): too small or inactive to be worth a post.
- **The Older Gamers (Official)**: PC and Discord community, not this audience.

No "mahjong solitaire" group of real size was found; the mahjong groups are American (NMJL) table players, which is still
the right age group, and they do ask for solitaire apps. Facebook's own group search (logged in) may show groups the search
engines do not index; worth five minutes from your own account before posting.

## 4. Reddit: the rules as they read today, and one draft each

### r/iosgaming (about 264K members)

Source: the sidebar rules (archived copy of 2 Aug 2026), the 17 Oct 2026 AutoModerator megathread read from the subreddit's
feed today, and the subreddit wiki (archived 2025). reddit.com itself is blocked from this machine's tools, so re-read the
pinned Saturday thread before you post.

- Rule 3 of the sidebar still says "Dev Self-Promotion Is Temporarily Paused ... Developer Saturdays is suspended while new
  self-promotion guidelines are being finalized." In practice, since at least October, AutoModerator posts
  "[Megathread] Developer Saturday Showcase" every Saturday (the 17 Oct one is
  https://www.reddit.com/r/iosgaming/comments/1x80jhs/) and **developer promotion is allowed only as a comment inside that
  megathread**, never as a standalone post.
- The megathread rules (17 Oct 2026): runs Saturday 12:00 AM to 11:59 PM **ET**. Your comment must be a **top-level comment
  starting with `[DEV]`** (brackets included, for AutoModerator). It must include an **App Store or TestFlight link as a raw
  URL**; Play Store links are not allowed; only officially released iOS games. You may add a website or social link.
  **Only games newly released, or with a major update, in that month** may be promoted (so the first Saturday after 1.0
  goes live, in the same month). You **must disclose whether AI was used**, and how, or write "No AI was used."
  One top-level comment per Saturday. AutoModerator removals for low karma, new account or low CQS are not overridden.
- Sidebar rules that bite: 7 "No affiliate, referral, or monetized URLs" (no `at=`, `ct=`, `src=`), 8 "No URL shorteners"
  (no appsto.re), 4 self-promotion only for iOS game apps. The wiki adds: no CAPITAL LETTERS (not even FREE), no symbols or
  emoji, and Reddit's 10% rule ("10% or less of your posting ... should link to your own content"). The wiki's older
  "[Dev] title + Developer flair, twice a month" guidance predates the megathread; follow the megathread.
- Flair: none to pick, it is a comment. The megathread carries the "Developer Saturday (Megathread)" flair.

Draft (a top-level comment in the Saturday megathread, the first Saturday after the App Store page is live):

> [DEV] Endless Mahjong: Big Tiles, a mahjong solitaire made for older eyes (released October 2026)
>
> I made this after watching people in my family squint at tiny tiles. Every tile is large and carries a big corner
> index, there are three tile sizes, a high-contrast option and a simple-shapes tile style. No timer anywhere. Every board
> is generated so it can be cleared as dealt, the open-pairs counter is always true, and a hint points at a real open pair.
> Daily board with a streak, a bigger weekly board, offline play, iPhone and iPad.
>
> Free with a banner under the board and a short interstitial between boards from level 4, never mid-board. Premium is a
> one-time $5.99 that removes both and opens every theme. (1.0 only: "...never mid-board. Premium, a one-time $5.99
> that removes both, is in the next update.")
>
> AI disclosure: AI was used. The code was written with an AI coding assistant (Claude Code) under my direction, the theme
> backgrounds, textures, music and the app icon were generated with Runway, and the tile faces are vector drawings in code.
>
> https://apps.apple.com/us/app/id6824193048
> TestFlight for the next update: https://testflight.apple.com/join/YQfygu87
> https://mahjong.badral.dev

Before posting, confirm the AI-disclosure sentence is complete (any ChatGPT-made theme images count too) and that your
account clears AutoModerator's karma and age checks; if it is removed for that, there is no appeal.

### r/AndroidGaming (about 430K members)

Source: the sidebar rules as archived on 9 Oct 2026 (quoted below), the flair list, and [DEV] posts in the feed on 16-18 Oct
2026 that follow them.

- Rule 7, verbatim: "Self-Promo Posts Must Start With [DEV] and Follow Self-Promo Guidelines. Self-promotion is allowed
  for active r/AndroidGaming members only. DEVs wishing to promote their games must have an account that is at least a
  month old with 50 community karma and be consistently active in the subreddit in a non-promotional manner. Self-promo
  content is limited to one post every 30 days and must not exceed 10% of a user's overall Reddit activity. If you are
  promoting or discussing your own game, you must include [DEV] at the beginning of the post title for transparency."
- Rule 4: "Official Game Titles and Google Play Store Links Are Required. ... This requirement also applies to [DEV]
  posts." Removal reason "Rule 4B: Missing Play Store Link" exists, so the Play link goes in the post body (or as the link
  itself).
- Flair: **DEV 🧑‍💻**. Any day; no weekly window. One post per 30 days.
- The 50 "community karma" means karma earned in r/AndroidGaming. If your account is new there, spend two or three weeks
  answering [REQUEST] threads honestly first (people ask for calm puzzle games every week) and post after that.

Draft (text post, flair DEV, Play link in the body; the 15 s `big-tiles.mp4` can be the post's video):

> Title: [DEV] I made a mahjong solitaire for older eyes: big tiles with a corner number, no timer, every board solvable
>
> Endless Mahjong: Big Tiles
> https://play.google.com/store/apps/details?id=dev.badral.endlessmahjong
>
> I built this after watching people in my family squint at tiny tiles in other mahjong games. Every tile is large and has
> a big number or letter in the corner, so the suits don't need to be told apart by their pictures. Three tile sizes, high
> contrast, and a simple-shapes style that never relies on colour alone. No timer anywhere. Every board is generated so it
> can be cleared as dealt, the open-pairs counter is always true, and a hint points at a real open pair. A daily board with a
> streak, a bigger weekly board, and it plays offline.
>
> Ads, honestly: a small banner under the tiles and a short ad between boards from level 4, never in the middle of a board.
> Premium is a one-time $5.99 that removes both and opens every theme; the optional videos for extra hints stay.
> (1.0 only: "...never in the middle of a board. Premium, a one-time $5.99 that removes both, is in the next update.")
>
> The code was written with an AI coding assistant under my direction; the backgrounds, music and icon were generated with
> Runway; the tile faces are vector drawings. Happy to answer anything, and I'd like to know what is still hard to read.

## 5. Grove Duel: the "More games" line (Plants War repo, Badral edits it)

Grove Duel's settings card has two public-page buttons, Privacy policy and Help & support, wired through
`LegalLinks.PrivacyPolicyUrl` / `LegalLinks.SupportUrl` (`Assets/PlantsWar/Presentation/LegalLinks.cs`,
`BattleHud.cs` lines 1907-1914, `BattleController.cs` lines 145-147 and 506-507). Both open pages on
`groveduel.badral.dev`, published from `site/` by `tools/publish-site.sh`.

**The one-line change, no app update needed** (every player reaches it from Help & support in the game): in
`site/support.html`, after the "Report a problem" paragraph (line 45), add

```html
<h2>More games</h2><p><a href="https://mahjong.badral.dev">Endless Mahjong: Big Tiles</a>: calm mahjong solitaire with big tiles and no timer, free on the App Store and Google Play.</p>
```

and, for the Mongolian half after line 81:

```html
<h2>Бусад тоглоом</h2><p><a href="https://mahjong.badral.dev">Endless Mahjong: Big Tiles</a>: том шоотой, цаг хязгааргүй тайван мажонг солитер. App Store, Google Play дээр үнэгүй.</p>
```

Then `tools/publish-site.sh`. Prerequisite: `mahjong.badral.dev` needs its App Store and Google Play buttons once the
stores are live (today it only links to its own pages).

**The in-app button for the next Grove Duel build** (five lines, same pattern as Support):

```csharp
// LegalLinks.cs
public const string MoreGamesUrl = "https://mahjong.badral.dev";
// Strings.cs, English block (after settings.support) and Mongolian block
["settings.more_games"] = "More games",
["settings.more_games"] = "Бусад тоглоом",
// BattleHud.cs, next to SupportPressed
public event Action MoreGamesPressed;
// BattleHud.cs, after the Support button (a third 300×60 button on the public-pages row)
Button more = ActionButton("MoreGames", card, Loc.T("settings.more_games"), new Vector2(0.5f, 0f), new Vector2(330f, 128f), new Vector2(300f, 60f), () => { ResetInput(); MoreGamesPressed?.Invoke(); }); more.GetComponent<Image>().color = Olive; Localize(more, "settings.more_games", 22);
// BattleController.cs, beside the Support wiring (subscribe at 147, unsubscribe at 1549) and the handlers at 507
Hud.MoreGamesPressed += OpenMoreGames;   /* and -= in the teardown */   private void OpenMoreGames() => OpenUrl(LegalLinks.MoreGamesUrl);
```

If the row is too wide for the card at 330 px, the simplest alternative is to point the existing Help & support page at
the line above and skip the button. Grove Duel's store text says "Free, no ads, no purchases"; the link text above says
nothing that contradicts it, and it does not promise anything about Endless Mahjong beyond what is true.

## Real players (D25: ratings come only from people who play)

Ask five to ten people in the age group to install and play for a week. They rate only if they want to, through the
in-app prompt after their third win (D24) or the store page. No instructions on what to write, no reminders, no returns of
favour. Reply in ClickUp task 17 with the post links so installs can be read by day against them.
