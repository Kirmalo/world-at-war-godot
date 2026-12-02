# Stop picking units; command squads instead

The best touch strategy games do not try to make a finger act like a mouse cursor. They shrink how often the player has to hit a small 3D unit. Selection goes through **portraits or squad buttons and next-squad cycling** rather than box-select. Orders are **one context tap**, with a long-press radial menu for everything else. **Time slows or pauses while the player commands**. Camera gestures stay off the single finger used for commanding. The evidence is consistent. Bad North, whose touch controls reviewers called "fast and fluid", slows time "to a crawl" whenever a squad is selected. Company of Heroes' active pause "mitigates pretty much all of the issues" of a dense RTS on touch. ROME's lasso multi-select was called "near-useless". Iron Marines won "superb touch controls" praise but was "clunky... on smaller phone screens".

World at War's current scheme already has the right bones: a context-sensitive smart tap, finger-locked pan, and a screen-space pick radius. Its weaknesses are the ones the genre has already solved:
- Selection lives only in the 3D world.
- Tapping a second friendly unit adds it to the selection instead of switching to it.
- The pick radius is fixed in pixels, not density-independent units.
- Nothing slows time while the player commands.

The fix is a squad bar plus slow-motion command input plus a disambiguating picker, in that order. Coverage caveats: several notes relied on search snippets after TouchArcade and wiki pages returned 403 errors. No source gives hard numbers for formations, select-all buttons, path previews, or cancel gestures. Recommendations in those areas are marked as inference.

## Every praised game keeps selection out of the 3D scene

On phones, the 3D unit itself is a poor touch target. Research on finger input puts the reliable minimum at about **9.6 mm for serial taps (9.2 mm discrete)** ([Parhi et al. 2006](https://dx.doi.org/10.1145/1152215.1152260)). Nielsen Norman Group recommends **about 1 cm** ([NN/g](https://www.nngroup.com/articles/touch-target-size/)). A replication found accuracy flat above **7.7 mm** ([Sergeeva](https://issuu.com/denytodorova5/docs/target_size_study-anna_sergeeva-den)). Hoober measured needs rising from **7 mm at screen centre to 12 mm in the corners** ([UXmatters](https://www.uxmatters.com/mt/archives/2017/07/design-for-fingers-touch-and-people-part-3.php)). Platform guidance lands at **48 dp on Material and 44 pt on Apple** ([Material 3](https://m3.material.io/foundations/designing/structure), [Apple HIG](https://developer.apple.com/design/human-interface-guidelines/accessibility)). A militia figure on a zoomed-out city map is a few millimetres tall, so it is well under all of these.

Mobile-native games avoid the problem rather than fight it. Iron Marines' PC bindings show the underlying model: Select Hero, **Select Next Squad (Tab)**, Stop Squads, and **Group Squads 1–5**, with no select-all binding ([MagicGameWorld](https://www.magicgameworld.com/iron-marines-pc-keyboard-controls-key-bindings/)). Bad North does the same with next/previous squad and Select Squad 1/2/3 ([MagicGameWorld](https://www.magicgameworld.com/?p=108332)). The full RTS ports show what happens when mouse idioms are carried over:
- Company of Heroes kept tap-to-select and tap-to-move. It replaced the drag box with a **two-finger double-tap-and-drag** ([Gamezebo](https://www.gamezebo.com/2020/02/19/company-of-heroes-ipad-review-a-solid-port-that-plays-great-on-ipad/)).
- ROME's hold-then-lasso was judged "near-useless" ([Pocket Gamer](https://www.pocketgamer.com/rome-total-war/rome-total-war-review-a-legion-inside-your-ipad/)).
- Northgard's quick-select icons "rarely felt useful" because they did not read well ([148Apps](https://www.148apps.com/reviews/northgard-review/)).

Rusted Warfare shows that gestures can conflict: it spent pinch on selection, and a reviewer wanted pinch for zoom ([TouchArcade forum](https://toucharcade.com/community/threads/412773)). The lesson is not simply "use portraits". Portraits must be large, legible and few. A squad bar of five-to-eight 56 dp tiles fits that. A grid of tiny icons does not.

Where world-space picking must stay, the HCI literature offers tested fixes. The **bubble cursor** snaps to the nearest target ([Grossman & Balakrishnan, CHI 2005](https://www.dgp.toronto.edu/papers/tgrossman_CHI2005.pdf)). **Shift** shows an offset callout of what sits under the finger ([Vogel & Baudisch, CHI 2007](https://projects.csail.mit.edu/hci-reading/papers/chi2007-vogel.pdf)). **Lift-off selection** commits on release, so the player can correct mid-touch (same paper). World at War's `_unit_at_screen` is already a crude bubble cursor: nearest live unit within 70 px. But it has three gaps:
- It never asks when two units are near-equidistant.
- It ignores team bias.
- Its radius is in raw pixels, so it changes physical size from phone to phone.

## One context tap plus a radial menu beats command buttons

The genre has settled on two layers. The first is a **context tap**: tap ground to move, tap an enemy to attack. Company of Heroes made this the default. It put a **long-press Command Wheel that slows time** on top, with a button-panel alternative in Options ([Feral support](https://support.feralinteractive.com/en/mac-linux-games/companyofheroes/faqs/ios_control_methods/)). TouchArcade found the wheel "works very well" but the panel fit the iPad better ([TouchArcade](https://toucharcade.com/2020/02/24/company-of-heroes-ipad-review/)). The research behind radial menus is solid:
- Pie menus are about **15% faster** than linear menus ([Wikipedia summary of Callahan et al.](https://www.wikipedia.org/wiki/Pie_menu)).
- Expert marking-menu use is several times faster again. It degrades beyond roughly 8–12 items ([Berkeley summary](https://people.eecs.berkeley.edu/~fox/summaries/ui/marking_menus.html), [Autodesk](https://research.autodesk.com/app/uploads/2023/03/the-limits-of-expert.pdf_recyw5wL6ekPqcE4Q.pdf)).

Complaints cluster around orders that need many steps or that leave units passive. Gathering 25 soldiers for Company of Heroes' first bunker raid was "an absolute chore" ([Gamezebo](https://www.gamezebo.com/2020/02/19/company-of-heroes-ipad-review-a-solid-port-that-plays-great-on-ipad/)). Iron Marines Invasion's group movement was "convoluted", and units "don't seem interested in attacking while moving" ([Attack of the Fanboy](https://attackofthefanboy.com/reviews/iron-marines-invasion-review/)). The design response is to make **attack-move the default meaning of a ground tap** in a defense game, and to keep pure "move ignoring enemies" in the radial menu. That is inference, but it follows directly from the complaint.

C&C Rivals snaps orders to hex cells ([Pocket Gamer](https://www.pocketgamer.com/command-conquer-rivals/review)). Bad North has no waypoints at all ([Kotaku](https://kotaku.com/bad-north-strips-rts-gaming-to-the-bone-1828483149)). Both show that coarse, snapped destinations are accepted on phones. World at War already half-does this: a tap within 2.8 of a capture point becomes a garrison order, and so does a tap on a building tile. Extending the snap to cover objects is the natural next step.

Abilities follow the same dual pattern. Brawl Stars teaches "tap to quickfire, drag to aim": a tap fires at the nearest target, and a drag aims and fires on release ([Pocket Tactics](https://www.pockettactics.com/brawl-stars/download)). Kingdom Rush uses arm-then-target. The player taps the spell, then taps the field. On desktop, the hotkey or Space cancels the armed spell ([Gamezebo walkthrough](https://www.gamezebo.com/walkthroughs/kingdom-rush-frontiers-walkthrough/), [ayumilove](https://ayumilove.net/?p=5700)). Crenshaw et al. list **a way to cancel orders** among core touch-RTS requirements, alongside at most two touch points and large buttons ([Crenshaw et al.](https://www.cin.ufpe.br/~if124/frame/turmas/turma_2013_1/artigos/multi-touch/p283-crenshaw.pdf)).

## Slowing time is the most borrowed fix, and it is cheap

Two praised games point to the same fix: when the player is commanding, the clock gets out of the way.
- Bad North's time "does slow to a crawl" when you select a squad. Gamezebo credits this for its comfort on touch ([Gamezebo](https://www.gamezebo.com/reviews/bad-north-jotunn-edition-mobile-review-the-strategy-roguelite-finds-a-comfortable-home-on-the-touchscreen/)), and Stuff called the controls "fast and fluid" ([Stuff](https://www.stuff.tv/app-reviews/bad-north-jotunn-edition/review)).
- Company of Heroes' active pause, with orders queued for several units while paused, "mitigates pretty much all of the issues" ([TouchArcade](https://toucharcade.com/2020/02/24/company-of-heroes-ipad-review/)).
- ROME's top-left pause button is "key to the touch controls" ([Pocket Gamer](https://www.pocketgamer.com/rome-total-war/rome-total-war-review-a-legion-inside-your-ipad/)).

Design voices agree. Lou Castle says "a touch screen is not a mouse" ([Pocket Gamer](https://www.pocketgamer.com/war-commander-rogue-assault/command-conquer-designer-lou-castle-on-how-hes-returning-to-rts-with-war-command)). Hypemasters argues for fewer things to monitor in short sessions ([Medium](https://medium.com/hypemasters/mobile-rts-interface-the-story-of-how-hypemasters-rediscovered-the-genre-dc7fbaa5b05c)). World at War already drives `Engine.time_scale` for its 2x speed toggle and freezes it on pause, so slow-on-select costs only a few lines.

## Deployment and HUD lessons come from the card games

Deploy-centric games converge on a **small fixed hand at the bottom with visible legal zones**. Clash Royale lets units go only into the player's own area, while spells go anywhere ([Game Developer](https://www.gamedeveloper.com/design/clash-royale---deconstructing-supercell-s-next-billion-dollar-game)). Warcraft Rumble's PvE deploys only inside held towers or Meeting Stones ([SI](https://www.si.com/esports/wow-rumble/how-to-play-guide)). That maps neatly onto World at War's HQ-and-capture-point zones.

The failures are instructive. Clash Royale's **wrong-card glitch** placed the previous card after a fast swap ([Devtrackers](https://devtrackers.gg/clash-royale/p/301c6aa3-wrong-card-glitch-explained)). The fix is to make card selection and placement one atomic gesture. Bloons TD6's **Nudge Mode** keeps an invalid drop visible and lets the player nudge it "pixel by pixel" ([bloon.games](https://bloon.games/what-is-nudge-mode-in-btd6-and-how-does-it-work)). It is a graceful answer to mis-drops near walls. Supercell later rebuilt Clash of Clans' UI because features had piled onto an old layout ([Supercell](https://supercell.com/en/games/clashofclans/blog/news/weve-revamped-the-clash-of-clans-user-interface/)). That is a warning against bolting a squad bar, radial menu and deploy hand onto the current HUD without a layout pass.

Phone-versus-tablet evidence is blunt. The XCOM 2 Collection UI on phones was "pretty unwieldy", and reviewers recommended tablets ([Android Police](https://www.androidpolice.com/2021/07/13/xcom-2-collection-android/?amp)). Even Company of Heroes' tutorial needed larger targets ([TouchArcade](https://toucharcade.com/2020/02/24/company-of-heroes-ipad-review/)).

Thumb reach makes the screen edges and centre-bottom costly for one-handed holds ([Karlson et al.](https://www.microsoft.com/en-us/research/wp-content/uploads/2008/01/p1399-karlson.pdf)). In landscape, two thumbs rest at the lower-left and lower-right. The layout follows from that, though this is inference:
- Deploy hand bottom-left.
- Squad bar along the bottom-centre or left edge.
- Ability and command buttons bottom-right.

Camera practice is thinly sourced. Bad North supports rotate and zoom ([MagicGameWorld](https://www.magicgameworld.com/?p=108332)). Iron Marines pans only, with no rotation ([MagicGameWorld](https://www.magicgameworld.com/iron-marines-pc-keyboard-controls-key-bindings/)). The sources agree only on principle: one finger for taps and pan, two fingers for zoom and rotate. World at War already follows that.

## Recommendations for World at War

These are grounded in the current code (`scripts/game.gd`):
- `TAP_SLOP_PX := 28.0`.
- `TOUCH_PICK_PX := 70.0` nearest-unit pick in `_unit_at_screen` (projects `global_position + 0.4y`, skips behind-camera).
- Finger-locked pan via `_pan_anchor`.
- `TWIST_DEADZONE := 0.30` rad (about 17°).
- Mouse-emulated touches filtered by `DEVICE_ID_EMULATION`.
- `_handle_tap`, whose smart tap toggles a tapped friendly into the selection, engages a tapped enemy, garrisons near capture points or buildings, and otherwise moves.

Android defaults for reference: **touch slop 8 dp, double-tap timeout 300 ms within 100 dp, long-press 500 ms** ([ViewConfiguration source](https://chromium.googlesource.com/android_tools/+/HEAD/sdk/sources/android-25/android/view/ViewConfiguration.java), [Android docs](https://developer.android.com/reference/android/view/ViewConfiguration.html)). The notes disagree on long-press (400 vs 500 ms), so use 500 ms by default. **[I]** marks inference not directly supported by a source.

**Convert dp to pixels once at startup.** Every threshold below is in dp: `px = dp * DisplayServer.screen_get_dpi() / 160.0`. Make this conversion a helper called `_dp()`. **[I]** Today's 28 px slop is about 10 dp on a 440 dpi phone, but about 19 dp on a 240 dpi tablet.

### Must-have

| # | Change | Gesture → result | Numbers | Godot implementation note |
|---|---|---|---|---|
| M1 | **Squad bar** (portrait strip) | Tap a tile to select that unit only. Double-tap a tile to select it and centre the camera. Long-press a tile to add or remove it from the selection. Tap the "ALL" tile to select all combat units. | 56 dp tiles, 8 dp gap, at most 10 visible plus scroll. Double-tap 300 ms. Long-press 500 ms. HP bar and ability-cooldown ring on each tile. | `HBoxContainer` of `TextureButton`s rebuilt on unit spawn and death signals. Controls consume input before `_unhandled_input`. **[I]** for the ALL tile: no source covers select-all buttons. Iron Marines itself lacks one. |
| M2 | **Tap a friendly to replace the selection** | A world tap on a friendly selects only that unit. Add-to-selection moves to long-press or the squad bar. | — | In `_handle_tap`, the `tapped.team == "player"` branch calls `_select_unit` rather than `_toggle_unit_select`. **[I]** Mirrors the Company of Heroes and Iron Marines tap-to-select model. |
| M3 | **dp-scaled, team-biased pick with disambiguation** | Tap near units to select the nearest one. If a second candidate is within 1.3× the nearest distance, show a 2–4 item fan of portraits and select on lift. With friendlies selected, enemies get priority (attack). With nothing selected, friendlies get priority. | Radius R = max(24 dp, projected unit radius + 12 dp), capped at about 40 dp. Fan items 48 dp+ apart. | Keep `unproject_position` and `is_position_behind`. Compute the radius from `_dp()`. Weight distance by team (for example ×0.7 for the preferred team). The fan is a transient `Control` at the touch point. **[I]**, drawn from bubble-cursor and Shift research. |
| M4 | **Slow-motion while commanding** | While a unit is selected, the game runs at 0.4× speed. The radial menu or targeting runs at 0.25×. A Pause button allows full stop while orders still queue. | `Engine.time_scale` 0.4 / 0.25. Tween back to 1.0 over 0.15 s. Settings toggle. | Reuse the existing `_game_speed` path. Multiply rather than overwrite, so the 2× toggle still composes. Make sure the existing pause code still restores `time_scale`. Sourced from Bad North and Company of Heroes; the exact factors are **[I]**. |
| M5 | **Ground tap = attack-move by default** | With units selected, a ground tap attack-moves. Pure move goes in the radial menu. Tapping an enemy focuses fire. A tap near cover, a capture point or a building snaps to that slot or garrison. | Cover snap radius 2.0 world units. Show the snapped spot as a ghost marker for 0.6 s. | Route the `_issue_move_group` fallback to `_issue_attack_move`. Extend the existing 2.8-radius capture-point snap with a cover search. **[I]** Follows the Iron Marines "don't attack while moving" complaint and C&C Rivals hex-snapping. |
| M6 | **Visible cancel for every armed mode** | Deploy, grenade, mortar and ability targeting show a 56 dp ✕ button. Tapping the armed button again also cancels. | — | Today, cancel happens only when the tap misses the ground. Add an explicit `Button`. Crenshaw et al. list a way to cancel orders as a requirement. Re-tap cancel is **[I]**. |

### Should-have

| # | Change | Gesture → result | Numbers | Godot implementation note |
|---|---|---|---|---|
| S1 | **Long-press radial command menu** | Long-press a selected unit, or press and hold anywhere with units selected, to open a ring. Slide to a slot and lift to issue the command. Lifting in the centre dead zone cancels. | 6 fixed compass slots: Move (N), Attack-move (NE), Hold (E), Ability (S), Garrison/Retreat-to-HQ (W), Medic heal/Stimpack (NW). 48 dp+ slots. Ring radius 80 dp. Dead zone 24 dp. Opens at 500 ms. Slows time to 0.25×. | A long-press timer runs in `_input` while `_drag_moved` is false. Movement past the slop before 500 ms is still a pan. The radial is a `Control` drawn with `draw_arc`, with the slot chosen by `atan2` on lift. Sourced from the Company of Heroes Command Wheel and pie-menu research; the slot layout is **[I]**. |
| S2 | **Ability button: tap = quickcast, drag = aim** | Tap the ability button to cast on the best auto-target. Drag from the button into the world to aim, with a radius preview. Lift to fire. Dragging back onto the button cancels. | Drag threshold 8 dp (Android slop). Preview at the real blast radius. | Brawl Stars pattern. Replaces the desktop-only Space path, and `in_grenade` already excludes touch devices. |
| S3 | **Slingshot order from a selected unit** | Press on a selected unit and drag to see a live path line. Lift on ground to attack-move, on an enemy to attack, or on a building to garrison. | Begins once the drag passes the slop (8 dp). Otherwise the touch is a pan. | In the drag branch, when the touch-down `_unit_at_screen` returned a selected unit, skip `_pan_anchor`. Draw the path with an `ImmediateMesh` from the pathfinder. **[I]** Iron Marines uses drag-from-unit, but reviewers found it fiddly for groups, so offer it alongside tap orders. |
| S4 | **Control groups on touch** | Long-press a squad-bar group slot to assign the current selection. Tap the slot to recall it. Double-tap the slot to recall and centre the camera. | 3–5 slots, the same as Iron Marines' 1–5. | Map these to the existing Ctrl+1–9 group arrays. Company of Heroes reviewers found groups useful "in nearly every level". |
| S5 | **Atomic deploy drag with ghost** | Drag a card from the hand into the world to place it. The ghost turns red outside the zone. An invalid drop keeps the ghost, nudgeable by drag, until confirmed or cancelled. Tap-card-then-tap-field stays available. | Ghost lifted 40 dp above the finger so it is not hidden. Zone shading shown for the whole drag. | `_get_drag_data` on deploy buttons. Track `deploying_kind` per gesture so a swap mid-drag cannot place the wrong unit (Clash Royale glitch). BTD6 Nudge Mode. The finger offset is **[I]**. |
| S6 | **Lower the twist deadzone; add snap-to-45°** | Two-finger twist rotates once it passes the deadzone. On release, the camera eases to the nearest 45° if it is within 10°. A double-tap with two fingers resets the yaw to north. | Deadzone 0.30 → 0.20 rad (about 11°, within the 10–15° range in the notes). Snap tween 0.2 s. | Change `TWIST_DEADZONE` and add a tween in `camera_controller.gd`. **[I]** No source for the snap. |

### Nice-to-have

| # | Change | Gesture → result | Numbers | Godot implementation note |
|---|---|---|---|---|
| N1 | **Two-finger box select** | Two-finger double-tap, then drag, draws a selection box. | Second tap within 300 ms and 100 dp. | Company of Heroes pattern. Low priority because ROME's lasso was poorly received. |
| N2 | **Haptics** | Light pulse on select, firmer pulse on an order, double pulse on an invalid action. | 12 / 20 / 2×15 ms. | `Input.vibrate_handheld(ms)` with the VIBRATE permission in the Android export ([Godot docs](https://docs.godotengine.org/en/stable/classes/class_input.html)). Durations are **[I]**. |
| N3 | **Zoom-linked tilt** | Pitch is about 65° when zoomed out and about 45° when zoomed in. | Linear with zoom. | Camera controller. **[I]** |
| N4 | **Minimap tap-to-jump** | Tapping the minimap centres the camera there. Dragging across it scrubs the camera. | — | Extend `fog_minimap.gd`. **[I]** Northgard's map confusion argues for clearer icons. |
| N5 | **Command feedback marker** | Ground ring at the order point: green for move, red for attack-move, blue for garrison. | Fades over 0.6 s. | Pool of `MeshInstance3D` decals. **[I]** |

Two more points apply across all the tables. First, the HUD's flat 1.5× phone scale should become a dp-derived scale, so every button meets 48 dp. Buttons at the edges and corners should reach 56–64 dp, as Hoober's corner data suggests. Second, the existing `DEVICE_ID_EMULATION` filter is correct. Any new HUD `Control` should handle touch through `gui_input` so it consumes input before `_unhandled_input` ([Godot InputEventScreenTouch](https://docs.godotengine.org/en/4.2/classes/class_inputeventscreentouch.html)).

## Conclusion

World at War's main pain point is precision selection, and its real cause is that the game asks for precision at all. The highest-leverage move is to change the gesture's question. At the moment it asks the player to hit the exact unit. Instead it should ask which squad, and which coarse order. The squad bar, replace-on-tap and attack-move-by-default together remove most of the small-target hits from a typical wave. Slow motion then removes the time pressure that turns near-misses into lost units. Fancier tools such as radial menus, slingshots and box select earn their place only after those foundations exist. Phone-scale tactical games that skipped those foundations were the ones reviewers called clunky.

The biggest open uncertainty is tuning. The slow-motion factors, the 1.3× disambiguation ratio and the radial layout have no published game data behind them. Pin them down with the `--autotest`/`--uitest` harness plus a few on-device playtests, not by assumption.
