# Deploy-centric mobile strategy / tower-defense control patterns

Scope note: there were 13 tool calls. Several key pages (TouchArcade interview, Prima nudge-mode article, both Fandom wikis) returned 403/402. Points from general genre knowledge that I could not verify in this session are kept in Gaps or Inferences and labelled UNVERIFIED. They must not be cited as fact.

## Deployment: card bar, gesture, placement feedback, cost

### Takeaway
The proven baseline has three parts. A small fixed hand of cards sits at the bottom of the screen. Deployment is drag-to-field or tap-card-then-tap-field. The game shows where units may legally go: zone-restricted for units, anywhere for spells. Fine-placement aids such as BTD6's Nudge Mode exist because finger placement is imprecise.

### Cited Findings
- **Clash Royale hand and elixir.** The player holds 4 cards, and playing one draws the next. Elixir regenerates 1 per 2 s up to a cap of 10, and the rate doubles after 2 minutes. — [Game Developer, "Clash Royale – Deconstructing Supercell's next billion dollar game"](https://www.gamedeveloper.com/design/clash-royale---deconstructing-supercell-s-next-billion-dollar-game)
- **Clash Royale placement zones.** Units and buildings must go in the player's playable area, while spells can be cast anywhere on the arena. The exact drop location matters to outcomes. — [Game Developer](https://www.gamedeveloper.com/design/clash-royale---deconstructing-supercell-s-next-billion-dollar-game)
- **Clash Royale multi-unit cards.** Since Season 12 (June 2020), cards with 2+ troops deploy their units 0.1 s apart. Skeleton cards are the exception and deploy instantly. — [RoyaleAPI Season 12 blog](https://royaleapi.com/blog/season12?lang=ja)
- **Clash Royale misdeploy bug.** Players reported a wrong-card glitch: quickly swapping to another card and placing it too fast placed the previously chosen card. The poster reproduced it in practice mode. — [devtrackers.gg (Reddit dev-tracker)](https://devtrackers.gg/clash-royale/p/301c6aa3-wrong-card-glitch-explained)
- **Clash Royale card-drop glitch.** A card was shown deployed and hovering on the battlefield, then returned to the hand. This caused player dissatisfaction mid-ladder. — [Sportskeeda, "5 best glitches"](https://www.sportskeeda.com/esports/5-best-glitches-clash-royale)
- **Warcraft Rumble deploy zones.** Minis are paid for with gold. In PvE they can only be deployed within the borders of towers or Meeting Stones the player holds; in PvP you can deploy anywhere on the board. — [SI.com how-to-play guide](https://www.si.com/esports/wow-rumble/how-to-play-guide)
- **Warcraft Rumble lane splitting.** A squad mini played on the line between two deploy zones splits, with some minis going down each lane. — [Method.gg advanced rulebook](https://www.method.gg/warcraft-rumble/advanced-rulebook)
- **Warcraft Rumble gold economy.** Players earn about 0.33 gold/s and start with 7 gold. Income doubles in overtime, and mines and chests give extra gold. — [Method.gg](https://www.method.gg/warcraft-rumble/advanced-rulebook)
- **Warcraft Rumble UI philosophy.** The client favors visuals over numbers and hides many mechanics. — [Method.gg](https://www.method.gg/warcraft-rumble/advanced-rulebook)
- **Warcraft Rumble pointer precision.** A Blizzard forum thread is titled "Mouse cursor hot spot is a bit too far to the left" (PC client). Only the title was indexed. — [Blizzard forums](https://us.forums.blizzard.com/en/warcraftrumble/t/mouse-cursor-hot-spot-is-a-bit-too-far-to-the-left/5144)
- **BTD6 Nudge Mode, invalid drops.** A tower dropped on an invalid spot stays visible instead of snapping back to the menu. The player then taps and holds away from the tower and drags, which moves the tower slowly, "pixel by pixel", near that spot. Nudge Mode can be disabled in settings. — [Prima Games (search snippet; page 403 on fetch)](https://primagames.com/tips/what-is-btd6-nudge-mode-answered); [bloon.games](https://bloon.games/what-is-nudge-mode-in-btd6-and-how-does-it-work)
- **Clash of Clans hero equipment.** Equipment is managed in the Blacksmith UI by dragging it from inventory onto a hero, or by tap-to-equip. Each hero has 2 equipment slots, and active equipment must be manually triggered in battle. — [Supercell, "Introducing Hero Equipment"](https://supercell.com/en/games/clashofclans/blog/news/introducing-hero-equipment); [GamingOnPhone guide](https://gamingonphone.com/guides/clash-of-clans-the-complete-guide-to-hero-equipment)
- **Clash of Clans UI revamp.** Supercell announced a full UI revamp. Its Japanese post says features such as hero equipment had piled onto an old UI that was not designed for them. — [Supercell, "We've revamped the Clash of Clans user interface"](https://supercell.com/en/games/clashofclans/blog/news/weve-revamped-the-clash-of-clans-user-interface/)

### Inferences
- In all three deploy games, a legal-zone constraint (own half, held towers or stones, HQ radius) is the main guard against misdeploys. Showing that zone during a drag is the cheapest precision aid. World at War's "deploy near HQ" maps directly onto this pattern.
- The Clash Royale wrong-card bug shows that the card selected at release must be the card deployed. Selection state needs to be atomic with the gesture.
- BTD6 shows that an invalid drop should keep the ghost and let the player adjust it, rather than silently cancelling.

### Gaps
- I could not confirm Clash Royale's settings for drag versus tap deployment or for placing on release. Searches found no official documentation. UNVERIFIED genre knowledge: CR supports both drag-to-field and tap-card-then-tap-tile. It shows a translucent ghost and a red hatched forbidden area while dragging, and it cancels when the card is dragged back onto the hand. CR also has an elixir bar with a numeric count under the hand, and cards you can't afford are greyed out. Verify these in-game.
- I found no confirmed source for a finger-offset ghost or a magnifier in any of these games.
- I found no confirmed hit-area sizes.

## Abilities and spells: aim, quick-cast, cooldown

### Takeaway
Brawl Stars has the clearest documented split: tap to auto-target ("quickfire") and drag to aim, with both available on the same button. Kingdom Rush uses arm-then-target: tap the ability, tap the field. Clash of Clans actives are single-tap buttons.

### Cited Findings
- **Brawl Stars tap versus drag.** Both the attack and the Super have two modes, per the loading-screen hint "TAP to QUICKFIRE and DRAG to AIM". A tap fires at the nearest damageable target. Dragging the joystick aims, and releasing fires. — [Brawl Stars Fandom, Loading Screen Hints](https://brawlstars.fandom.com/zh/wiki/Loading_Screen_Hints); [Pocket Tactics](https://www.pockettactics.com/brawl-stars/download)
- **Brawl Stars mode usage.** Aiming suits leading moving targets, and quickfire suits fast reactions. Guides say manual aim matters most at long range and for skill-based Supers. — [Fandom hints](https://brawlstars.fandom.com/zh/wiki/Loading_Screen_Hints); [lootbar.gg](https://lootbar.gg/blog/en/best-brawl-stars-control-settings-and-layout-guide.html) (lower-authority guide)
- **Kingdom Rush: Frontiers reinforcements.** Tap Reinforcements, then tap a spot on the field to spawn warriors there. The ability recharges over time. — [search summary of Kingdom Rush reviews / Gamezebo walkthrough](https://www.gamezebo.com/walkthroughs/kingdom-rush-frontiers-walkthrough/)
- **Kingdom Rush hero spell.** In Origins and Vengeance the hero's ultimate takes the third spell slot and has its own cooldown. — [Kingdom Rush Wiki, Hero Spell (snippet)](https://kingdomrushtd.fandom.com/wiki/Hero_Spell)
- **Kingdom Rush cancel hotkeys.** On desktop, "2" selects or cancels Reinforcements and SPACE cancels any selected spell, power or rally point. This confirms the game has an explicit armed state that can be cancelled. — [search summary, Kingdom Rush keyboard guide (ayumilove)](https://ayumilove.net/?p=5700)
- **Clash of Clans active equipment.** Active equipment must be manually activated during battle, while passive equipment is always on. — [GamingOnPhone](https://gamingonphone.com/guides/clash-of-clans-the-complete-guide-to-hero-equipment)

### Inferences
- A dual-mode ability button would fit World at War's per-unit abilities. A tap would autocast on the best target (heal the lowest-HP ally, or grenade the densest enemy cluster). A drag would aim with a radius preview. Brawl Stars is the documented precedent for this.
- Kingdom Rush's armed-spell state needs a visible cancel on touch, because phones have no SPACE key. Tapping the same button again is the usual answer (UNVERIFIED for KR mobile).

### Gaps
- I could not confirm the Warcraft Rumble leader-ability or talent activation UI.
- I could not confirm Clash Royale's spell radius preview or Clash Royale / Clash of Clans cooldown visuals. UNVERIFIED genre knowledge: radial-sweep cooldown overlays are the norm.

## Hero / unit movement

### Takeaway
Only Kingdom Rush gives direct movement control, and the sources describe it only loosely. In Clash Royale and Warcraft Rumble, units path on their own after deployment.

### Cited Findings
- Kingdom Rush hero movement is "controlled with the finger/mouse". — [search summary of Kingdom Rush reviews (Macworld)](https://www.macworld.com/article/219523/review-kingdom-rush-for-ios-brings-fantasy-and-fun-to-tower-defense-gaming.html)
- Warcraft Rumble minis keep their target until it dies or moves too far away. Stuns force them to retarget, and minis bump and push each other. — [Method.gg](https://www.method.gg/warcraft-rumble/advanced-rulebook)

### Gaps
- The exact Kingdom Rush gesture is unconfirmed. UNVERIFIED: tap the hero (or its portrait), then tap a destination, and a flag or rally marker appears. Barracks rally points use the same flow.

## Precision on small screens

### Takeaway
The only precision aid I could document is BTD6's Nudge Mode. Into the Breach mobile is praised for tight touch controls and keeps its undo and reset safety nets.

### Cited Findings
- **BTD6 Nudge Mode.** Described under Deployment above: an invalid drop stays on screen, and an off-tower drag nudges the tower slowly. — [bloon.games](https://bloon.games/what-is-nudge-mode-in-btd6-and-how-does-it-work)
- **Into the Breach mobile touch controls.** Reviewers call them tight and easy, even on a crowded board. TouchArcade found the interface adapts to touch or controller input automatically and offers interface scaling. — [DroidGamers review](https://www.droidgamers.com/reviews/into-the-breach-mobile-review/); [TouchArcade review](https://toucharcade.com/?p=295323)
- **Into the Breach undo and reset.** Moves can be undone before attacking, and there is a once-per-mission turn reset. — [DroidGamers](https://www.droidgamers.com/reviews/into-the-breach-mobile-review/)
- **Into the Breach mobile rework.** The developers (Subset) said the UI and interactions had to be reworked for touch and small screens. Netflix published the mobile version in July 2022. — [TouchArcade interview (snippet; fetch 403)](https://toucharcade.com/2022/08/08/into-the-breach-mobile-interview-subset-games-ftl-nintendo-switch-netflix-games-ipad-iphone/)

### Inferences
- In a real-time game, undo is impractical. A short "deploy on release" grace period, or refunding a unit that is cancelled before its spawn completes, would be the nearest analogue (design idea, not sourced).

### Gaps
- No finger-offset or magnifier implementations were confirmed for any of these games.
- No touch target sizes were confirmed.

## HUD, thumb reach, speed / pause / call-early, juice

### Takeaway
Most of this question went unsourced in this session.

### Cited Findings
- Clash Royale was designed mobile-first, and reaching a battle from launch takes only seconds. — [Game Developer](https://www.gamedeveloper.com/design/clash-royale---deconstructing-supercell-s-next-billion-dollar-game)
- Clash Royale's HUD shows a 3-minute match timer, a possible 1-minute overtime and crown counts. — [Game Developer](https://www.gamedeveloper.com/design/clash-royale---deconstructing-supercell-s-next-billion-dollar-game)

### Gaps
- Not confirmed: PvZ2 (tap seed packet, then tap tile), Kingdom Rush or BTD6 fast-forward and early-wave-call buttons (BTD6 has a combined Play/Fast-forward button; KR rewards calling waves early with gold and cooldown reduction), and haptics or sound behavior. All are UNVERIFIED and need sources.
- I found no GDC talk on touch controls from Supercell, Blizzard (Warcraft Rumble UX) or Ironhide. Such talks may exist on GDC Vault (paywalled or not indexed).
- I gathered no app-review or Reddit quotes on misdeploys apart from the Clash Royale glitch reports above.
