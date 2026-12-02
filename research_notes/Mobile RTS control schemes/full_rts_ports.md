# Touch control schemes of PC/console RTS ports to mobile

Scope note: this was a short pass (about 15 tool calls). TouchArcade review pages returned HTTP 403 and several Feral news/support URLs redirected or held no control detail, so some findings come from search-result snippets rather than full pages. Those are marked "(snippet)". Treat them as less reliable than fetched pages.

## Selecting one, many, and all units

### Takeaway
Every port uses tap-to-select for a single unit. Box or lasso selection is the weak point everywhere. Company of Heroes (CoH) hides box select behind a two-finger gesture and adds a squad panel. ROME's draw-around lasso was called "near-useless".

### Cited Findings
- CoH (iPad/iPhone, Feral): "You tap on a squad to select it and tap where you want them to move." — [Gamezebo](https://www.gamezebo.com/2020/02/19/company-of-heroes-ipad-review-a-solid-port-that-plays-great-on-ipad/)
- CoH: group selection is a two-finger double-tap and drag, which stands in for the mouse drag-box. — [Gamezebo](https://www.gamezebo.com/2020/02/19/company-of-heroes-ipad-review-a-solid-port-that-plays-great-on-ipad/)
- CoH: units can be assigned to teams (control groups), which the reviewer found useful in nearly every level. — [Gamezebo](https://www.gamezebo.com/2020/02/19/company-of-heroes-ipad-review-a-solid-port-that-plays-great-on-ipad/)
- CoH: Feral describes a Group Panel on the right of the screen, where you drag and drop units into engagements (snippet). — [PocketGamer, Feral control-details article](https://www.pocketgamer.com/company-of-heroes/feral-interactive-reveal-more-details-on-how-company-of-heroes-for-ipad-will-con)
- CoH: an App Store user said unit selection feels less intuitive than in Command & Conquer, where you drag a box to select (snippet). — [App Store listing](https://apps.apple.com/my/app/id1464645812?l=ms)
- CoH iPhone: soldiers are "miniscule", so precise tapping is demanding; the iPad offers more room. — [iPhone Life](https://iphonelife.com/content/company-heroes-game-review)
- ROME: Total War (Feral): you can select and order single units or the whole army by tapping. Multi-select means holding a finger down and drawing around units, which the reviewer called "near-useless". — [PocketGamer](https://www.pocketgamer.com/rome-total-war/rome-total-war-review-a-legion-inside-your-ipad/)
- Northgard (Playdigious): quick-select icons "don't read very well and rarely felt useful". The reviewer had trouble finding units and objectives even after scaling the UI. — [148Apps](https://www.148apps.com/reviews/northgard-review/)

### Inferences
- A one-finger drag cannot be both camera pan and box select, so ports push box select to a second gesture (CoH uses two fingers; ROME uses hold-then-draw), and players find it awkward. A persistent unit or squad panel (CoH Group Panel) plus control groups is the more dependable route to multi-select.

### Gaps
- No source confirmed a "select all" button or double-tap-to-select-type in any of these ports.
- No exact CoH team assign/recall gesture was found.

## Issuing orders: context tap, command wheel, long-press

### Takeaway
CoH defaults to context-sensitive tap-to-move/attack. It adds a long-press Command Wheel that slows time, with the classic Command Panel buttons as an alternative you switch to in Options.

### Cited Findings
- CoH: tap and hold a unit to open the Command Wheel of its available actions, and the action slows down while you choose. Dragging over some entries opens sub-options such as Engineer build choices (snippet). — [Feral news "The Command Wheel"](https://feralinteractive.com/en/news/1008); fetching this URL now returns unrelated news.
- CoH: there are two control methods, the Command Panel and the Command Wheel, and you switch between them in Options (snippet). — [Feral support FAQ](https://support.feralinteractive.com/en/mac-linux-games/companyofheroes/faqs/ios_control_methods/)
- CoH: special actions are tap-and-hold. In busy scenes the controls are "fiddly". Gathering 25 soldiers for the first bunker raid was "an absolute chore", and the reviewer lost units to mis-ordered actions that take two clicks on PC. — [Gamezebo](https://www.gamezebo.com/2020/02/19/company-of-heroes-ipad-review-a-solid-port-that-plays-great-on-ipad/)
- CoH: TouchArcade said the wheel "works very well" but didn't feel great on a big screen, and the Command Panel fit the iPad better (snippet). — [TouchArcade iPad review](https://toucharcade.com/2020/02/24/company-of-heroes-ipad-review/)
- CoH iPhone: to stop the finger covering the interface, the game shows a larger version of the selected icon (TouchArcade, snippet). An App Store user said abilities may be easier on mobile than on PC (snippet). — [TouchArcade](https://toucharcade.com/?p=271811); [App Store](https://apps.apple.com/my/app/id1464645812?l=ms)
- ROME: a two-finger tap-and-hold reportedly sets formations, per App Store users (snippet). Users also complained it is hard to line troops up in a straight line. — [App Store ROME](https://apps.apple.com/us/app/id1106831630)
- Age of Empires Mobile (TiMi, a new mobile-native game rather than a port): "tap and drag controls work just fine in battle" (snippet). A Sportskeeda preview said there is no way to group units into a formation. — [PocketGamer preview](https://www.pocketgamer.com/age-of-empires-mobile/preview); [Sportskeeda](https://sportskeeda.com/mobile-games/age-of-empires-mobile-review-a-mobile-adaptation-work-lot-heart-soul-final-trial)

### Inferences
- The pattern that works is: tap selects, tap on ground or enemy issues the context order, and long-press opens a radial menu that also slows time. Offer a button panel as an alternative, because tablet users preferred it.
- Enlarging the icon under the finger (a magnifier effect) is a cheap way to deal with the finger hiding the target.

### Gaps
- No source detailed attack-move, retreat, or garrison gestures, or how ability targeting is cancelled.

## Pause, slow-motion and time controls

### Takeaway
Active pause is the main fix in every real-time port. Reviewers say it makes touch RTS workable.

### Cited Findings
- CoH: an active pause "mitigates pretty much all of the issues", and you can queue orders for multiple units while paused (snippet). — [TouchArcade](https://toucharcade.com/2020/02/24/company-of-heroes-ipad-review/); confirmed in [Gamezebo](https://www.gamezebo.com/2020/02/19/company-of-heroes-ipad-review-a-solid-port-that-plays-great-on-ipad/)
- CoH: the Command Wheel slows the action while open (snippet). — [Feral news 1008](https://feralinteractive.com/en/news/1008)
- ROME: the pause button in the top-left is key to the touch controls. Veterans will need to pause far more than on PC. — [PocketGamer](https://www.pocketgamer.com/rome-total-war/rome-total-war-review-a-legion-inside-your-ipad/)

### Inferences
- For a small real-time tactics game, a one-tap pause with order queuing while paused, plus automatic slow-motion while a radial menu is open, is the best-validated pattern in this sample.

### Gaps
- No data found on speed-up or variable time scales in these ports.

## Camera, HUD and phones versus tablets

### Takeaway
All of these ports shipped on iPad first. The phone versions were judged playable but cramped. Specific camera gestures were rarely documented in the sources reached.

### Cited Findings
- CoH launched on iPad (Feb 2020) and on iPhone in Sept 2020, supporting iPhone 6S and later. Feral claimed "no compromises" for the small screen (snippet). — [MacRumors](https://www.macrumors.com/2020/09/10/feral-releases-company-of-heroes-on-iphone/)
- CoH iPad tutorial needed larger touch targets (TouchArcade, snippet). — [TouchArcade](https://toucharcade.com/2020/02/24/company-of-heroes-ipad-review/)
- XCOM 2 Collection (turn-based): Android Police found the UI "pretty unwieldy" on a phone and recommended tablets. TouchArcade said the touch controls are better than console controllers (snippets). — [Android Police](https://www.androidpolice.com/2021/07/13/xcom-2-collection-android/?amp); [TouchArcade](https://toucharcade.com/2020/11/09/xcom-2-collection-ios-review-ipad-pro-iphone-comparison-ps4-dlc-download-controls/)
- Northgard: PocketGamer said the controls glitch when moving across the map (snippet). The TouchArcade forum and App Store users called it designed for touch (snippet). — [PocketGamer](https://www.pocketgamer.com/northgard/review/); [Gamepressure](https://www.gamepressure.com/editorials/the-best-mobile-games-2021-editors-choice/northgard-finally-a-good-mobile-rts/z14f7)
- Northgard: the expanding map causes visual confusion, and buildings and units look alike. — [148Apps](https://www.148apps.com/reviews/northgard-review/)
- ROME: the original mouse-driven menus were kept, and they feel dated. — [PocketGamer](https://www.pocketgamer.com/rome-total-war/rome-total-war-review-a-legion-inside-your-ipad/)

### Gaps
- No source gave exact pinch, rotate or minimap behaviour for any title. Feral's control guides could not be fetched.

## Design principles from developers and research

### Cited Findings
- Lou Castle (C&C designer): a touch screen is not a mouse, and mobile sessions are shorter, so a straight port has less appeal (snippet). — [PocketGamer](https://www.pocketgamer.com/war-commander-rogue-assault/command-conquer-designer-lou-castle-on-how-hes-returning-to-rts-with-war-command)
- Hypemasters: a mobile RTS needs fewer things to monitor and sessions of 15 minutes at most (snippet). — [Medium](https://medium.com/hypemasters/mobile-rts-interface-the-story-of-how-hypemasters-rediscovered-the-genre-dc7fbaa5b05c)
- Academic iPad RTS study (Crenshaw et al.): favour single-touch input, at most two touch points, large buttons, and a way to cancel orders (snippet). — [PDF](https://www.cin.ufpe.br/~if124/frame/turmas/turma_2013_1/artigos/multi-touch/p283-crenshaw.pdf)

### Inferences
- One-finger tap for everything common, two fingers only for camera and rare actions, large buttons and an explicit cancel are what these sources agree on.

### Gaps
- No StarCraft-like or C&C-like full port was found. C&C Rivals and Iron Marines were not researched.
- Medieval II mobile, ROME Remastered mobile, and Northgard's exact gestures (selection, warband orders) are not documented here.
- No "simplified mode" or control-remapping options were found for any title.
