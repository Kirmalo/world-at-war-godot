# Mobile-native real-time squad and tactics games: touch control schemes

Scope note: this pass used about 15 tool calls. Several primary sources (TouchArcade article pages) returned HTTP 403, and no source was found for Stormshade, Art of War 3's exact controls, Warhammer 40K Lost Crusade, Ancient Planet, Radiant Defense or Iron Blade. Coverage is strongest for Iron Marines, Bad North, C&C Rivals, Kingdom Rush and Rusted Warfare. Anything not tied to a source is under Inferences or Gaps.

## Selecting a squad or hero (tap unit, portrait/card, select all, cycle; mis-tap avoidance)

### Takeaway
Mobile-native games select by tapping the unit directly and add a dedicated hero button or icon. Iron Marines also offers "select next squad" and control groups. Proximity is the main mis-tap problem: reviewers complain when units stand close together.

### Cited Findings
- Iron Marines: "to select units, you tap them". The interface "works almost exactly as you'd expect" (TouchArcade first impressions, as summarized by search; the page itself returned 403) — [TouchArcade](https://toucharcade.com/2017/09/13/iron-marines-first-impressions-pretty-close-to-a-mobile-version-of-starcraft/)
- Iron Marines: "simple touch controls to move single squads or all your squads with a single tap" — [GamesLikeFinder](https://gameslikefinder.com/review/iron-marines/)
- Iron Marines PC bindings show the selection model under the touch UI: Select Hero (Space), Recall/Deploy Hero (Q), Select Next Squad (Tab), Stop Squads (S), Group Squads 1-5 (Ctrl+1..5), Toggle Quick Cast (M), Quick Menu Actions 1-6. No select-all binding is listed — [MagicGameWorld](https://www.magicgameworld.com/iron-marines-pc-keyboard-controls-key-bindings/)
- Iron Marines: "a few niggles, especially when your units are stood close to each other and you're trying to move them around" (described as rare) — [Pocket Gamer](https://www.pocketgamer.com/iron-marines/review/)
- Kingdom Rush heroes: tap the hero directly and then tap the destination, *or* tap the hero's HUD icon and then the destination — [Kingdom Rush Fandom](https://kingdomrushtd.fandom.com/wiki/Category:Heroes)
- Bad North PC/pad: Next/Previous squad (Q/E), Select Squad 1/2/3 (number keys); pad uses LB/RB to cycle squads and the D-pad to choose a squad ability or item — [MagicGameWorld](https://www.magicgameworld.com/?p=108332). Touch is listed as "One Tap Targeted" — [Family Gaming Database](https://www.familygamingdatabase.com/accessibility/Bad+North)
- C&C Rivals: "You can tap on them to select them, then tap to send them somewhere else" — [Pocket Gamer](https://www.pocketgamer.com/command-conquer-rivals/review)
- Mindustry (mobile): tapping a unit *possesses* it (direct control), unlike RTS selection. v7 added an "RTS-like unit control system" — [community controls guide](https://game-platform-web-5a2.pages.dev/en/mindustry/guides/controls)
- Rusted Warfare: pinch is used for multi-unit selection. One Play Store reviewer would prefer "pinch to be zoom rather than multi-unit selection". Another says "controls on phones are hard to get down especially for rts" — [grand-screen reviews aggregate](https://grand-screen.com/games/rusted-warfare-rts-strategy/reviews/); "pinch to select" also noted on [TouchArcade forum](https://toucharcade.com/community/threads/412773)

### Inferences
- The proven pattern for a small unit count is: tap a unit, plus a persistent HUD shortcut for the hero or each squad (portrait or icon), plus a "next squad" cycle. With 5 unit types near an HQ, World at War could have a portrait strip with one button per deployed unit, which avoids 3D hit-testing entirely.
- Units standing close together is the main failure case, so a proximity tie-break (nearest to the tap, or cycling on repeated taps) or an enlarged invisible hit radius is warranted. No source documents the hit-area sizes these games use.
- Using pinch for selection conflicts with pinch-to-zoom, and Rusted Warfare players dislike it. Keep pinch for the camera.

### Gaps
- No source confirms whether Iron Marines touch has portrait buttons per squad or only the hero icon. It is not confirmed whether it has select-all as a HUD button. GamesLikeFinder implies an "all squads" tap.
- No documented hit-box enlargement or snapping values for any title.

## Issuing orders (tap ground, tap enemy, drag, feedback)

### Takeaway
Orders are tap-select then tap-destination (C&C Rivals, Kingdom Rush, Bad North), or drag-from-unit (Iron Marines Invasion). Attacks are mostly implicit and contextual: units auto-engage at the destination.

### Cited Findings
- Iron Marines Invasion: single units move by "dragging your finger from one unit to its desired position". Group movement is "a convoluted experience" in which you select an empty area and hope "they're all in range". Units "don't seem interested in attacking while moving" — [Common Sense Media](https://www.commonsensemedia.org/app-reviews/iron-marines-invasion)
- Iron Marines Invasion: "units are not as responsive as one would like" (search summary) — [Attack of the Fanboy](https://attackofthefanboy.com/reviews/iron-marines-invasion-review/)
- C&C Rivals: the whole game "boils down to clicking on hexes". Touch allows "rapidly selecting and issuing orders around the map" — [Digital Trends](https://digitaltrends.com/game-reviews/command-conquer-rivals-review). Units can be moved after being played — [Pocket Gamer](https://www.pocketgamer.com/command-conquer-rivals/review)
- Bad North: you order a squad to occupy a space on the island. You can't set waypoints. Squads retreat into houses to heal — [Kotaku](https://kotaku.com/bad-north-strips-rts-gaming-to-the-bone-1828483149). A new strategy takes "just a couple of taps" — [Gamezebo](https://www.gamezebo.com/reviews/bad-north-jotunn-edition-mobile-review-the-strategy-roguelite-finds-a-comfortable-home-on-the-touchscreen/)
- Rush Wars: units act on their own once the battle starts. The player drops cards and airdrops onto the field, with no unit steering — [Pocket Gamer guide](https://www.pocketgamer.com/rush-wars/rush-wars-cheats-tips-beginner-strategies-to-win). The game was cancelled in soft launch — [Pocket Gamer](https://www.pocketgamer.com/rush-wars/)

### Inferences
- C&C Rivals' hex grid and Bad North's discrete tiles show that snapping destinations to a small set of valid spots (cover, capture points, buildings) removes precision demands. World at War could snap tap-destinations to nearby cover or capture-point slots.
- Attack-move should be the default behavior. Reviewers criticized units not firing while moving.

### Gaps
- No sourced description of path lines, ghost markers or confirmation ticks in any of these games.

## Multi-unit command and formations

### Takeaway
Small squad counts are moved one at a time. Group moves exist (Iron Marines control groups and an "all squads" tap) but are the most criticized part of the scheme. No game found uses formations.

### Cited Findings
- Iron Marines: Group Squads 1-5 bindings — [MagicGameWorld](https://www.magicgameworld.com/iron-marines-pc-keyboard-controls-key-bindings/). Invasion's group move was called "convoluted" — [Common Sense Media](https://www.commonsensemedia.org/app-reviews/iron-marines-invasion)
- Bad North: at most a handful of squads (number keys 1-3 on PC), each commanded individually — [MagicGameWorld](https://www.magicgameworld.com/?p=108332)
- Rusted Warfare: multi-touch, unit groups and rally points; pinch box-select — [TouchArcade forum](https://toucharcade.com/community/threads/412773)

### Inferences
- With 5 unit types, issuing commands one squad at a time plus an explicit "all to me / all to point" button is safer than free drag-box selection.

### Gaps
- No formation systems documented.

## Abilities (placement, cooldowns, targeting, cancel)

### Takeaway
Ability buttons are a tap-button-then-tap-field flow (Kingdom Rush), with a "Quick Cast" toggle in Iron Marines. Bad North squads each have one ability chosen per squad.

### Cited Findings
- Kingdom Rush Frontiers: tap the ability first, then tap the field (search summary) — [Gamezebo walkthrough](https://www.gamezebo.com/walkthroughs/kingdom-rush-frontiers-walkthrough/)
- Iron Marines: Hero Power 1/2, global Powers 1-3, Dropgun, and a "Toggle Quick Cast" option. Quick cast presumably fires abilities without a separate confirm step — [MagicGameWorld](https://www.magicgameworld.com/iron-marines-pc-keyboard-controls-key-bindings/)
- War Legends hero abilities and auras, with touch controls praised as "excellent" — [Pocket Gamer](https://www.pocketgamer.com/war-legends/hands-on/)

### Inferences
- An optional quick-cast mode (cast immediately at the selected unit or nearest target) versus tap-tap targeting is a proven Ironhide option worth copying.

### Gaps
- No sourced cooldown display or cancel gesture details for any title.

## Camera

### Takeaway
Mobile squad games use constrained cameras. Bad North uses a small island with rotate and zoom. Iron Marines and Kingdom Rush use a fixed-angle panned camera. None of them combine free orbit with commanding.

### Cited Findings
- Bad North camera: Rotate Left/Right, Up/Down, Zoom In/Out — [MagicGameWorld](https://www.magicgameworld.com/?p=108332)
- Iron Marines: camera pan only (arrow keys); no rotate binding — [MagicGameWorld](https://www.magicgameworld.com/iron-marines-pc-keyboard-controls-key-bindings/)

### Inferences
- Separating gestures: one finger is for tap commands and pan, two fingers are for zoom and rotate. Consider limiting or snapping orbit (for example to 90-degree steps) so tap targets stay predictable.

### Gaps
- No source on auto-follow or on how touch gesture conflicts were resolved.

## HUD layout in landscape

### Takeaway
Little is documented. C&C Rivals highlights the units you are strong against when you play a card, and its card-style deploy bar is its main HUD.

### Cited Findings
- C&C Rivals: "any unit you're strong against will be highlighted" when playing a unit — [Pocket Gamer](https://www.pocketgamer.com/command-conquer-rivals/review)

### Gaps
- No sourced thumb-zone or button-size data.

## Pause and slow motion

### Takeaway
Bad North is the key precedent. Selecting a squad slows time "to a crawl", which reviewers credit for making real-time touch command comfortable.

### Cited Findings
- Bad North: time "does slow to a crawl whenever you select a unit" — [Gamezebo](https://www.gamezebo.com/reviews/bad-north-jotunn-edition-mobile-review-the-strategy-roguelite-finds-a-comfortable-home-on-the-touchscreen/). Kotaku says the game pauses while you issue commands, and found touch (Switch) faster than mouse — [Kotaku](https://kotaku.com/bad-north-strips-rts-gaming-to-the-bone-1828483149). PC has Slow Motion on Space — [MagicGameWorld](https://www.magicgameworld.com/?p=108332)

### Inferences
- Slow motion on selection is the single highest-value borrowing for World at War's precision problem.

## Onboarding

### Takeaway
Iron Marines Invasion's controls frustrate early on and improve with practice. No tutorial specifics were sourced.

### Cited Findings
- "more than enough to frustrate players in the earlier stages" — [Common Sense Media](https://www.commonsensemedia.org/app-reviews/iron-marines-invasion)

### Gaps
- Tutorial structure for all titles.

## Reviewer verdicts (controls)

### Takeaway
Simple tap-select/tap-move schemes are praised. Group moves, crowded units and drag-to-move draw complaints.

### Cited Findings
- Iron Marines: "superb touch controls" (Pocket Gamer, via search summary) — [Pocket Gamer](https://www.pocketgamer.com/iron-marines/review/); "clunky at times, especially on smaller phone screens" — [TapTap](https://m.taptap.io/post/5379579); Metacritic user: "clunky at best" (PC version) — [Metacritic](https://legacy.prod.metacritic.com/game/pc/iron-marines/user-reviews)
- Bad North mobile: "fast and fluid on touchscreen" — [Stuff](https://www.stuff.tv/app-reviews/bad-north-jotunn-edition/review); fits mobile "as comfortable as an old pair of pyjamas" — [Gamezebo](https://www.gamezebo.com/reviews/bad-north-jotunn-edition-mobile-review-the-strategy-roguelite-finds-a-comfortable-home-on-the-touchscreen/)
- C&C Rivals: "a pretty good touchscreen RTS" — [PC Gamer](https://pcgamer.com/eas-command-and-conquer-rivals-mobile-game-isnt-that-bad-actually)
- Star Discord: "clunky controls" — [Pocket Gamer](https://www.pocketgamer.com/star-discord/review); Battleplans: lets you "move your units around with ease" — [Gamezebo](https://www.gamezebo.com/reviews/battleplans-review-real-time-strategists/)

### Gaps
- Stormshade (no reviews found under that name), Art of War 3 control details (AoW2 used held number buttons for quick-select groups per [Pocket Gamer](https://www.pocketgamer.com/art-of-war-2-global-confederation/review/)), Warhammer 40K Lost Crusade, Tacticus, Ancient Planet, Radiant Defense and Polytopia were not covered. There were no Reddit threads or GDC talks with control specifics, and the Bad North gamefeel interview is video only ([Game Developer](https://www.gamedeveloper.com/design/-i-bad-north-s-i-richard-meredith-talks-about-making-good-gamefeel-)).
