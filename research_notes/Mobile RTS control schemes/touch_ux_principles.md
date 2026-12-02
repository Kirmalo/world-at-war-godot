# Touch UX Principles for Mobile RTS / 3D Tactics (landscape phone, Godot 4.6)

Scope note: these notes come from a short research pass of about 10 tool calls. Some numbers below were verified against primary sources (Android ViewConfiguration source, Parhi et al. summary). Others come from well-known guideline pages or from secondary sources, and each one is marked as such. Anything I could not verify is listed under Gaps.

## Touch target size guidance

### Takeaway
Treat about 9-10 mm (roughly 48 dp, or 44 pt on iOS) as the minimum effective hit area for anything the player must tap reliably, and about 11-12 mm near screen edges and corners. Error rates flatten above about 9.6 mm (Parhi) and about 7.7 mm (one replication). Small 3D units must therefore get a screen-space hit area of at least about 48 dp no matter how small they render.

### Cited Findings
- Parhi, Karlson & Bederson (MobileHCI 2006), one-handed thumb use: error rates did not differ significantly for target sizes of 9.6 mm or more, and speed kept improving as targets grew. They recommend 9.2 mm for discrete tasks and 9.6 mm for serial tasks. — [MSR page](https://www.microsoft.com/en-us/research/?p=155150); [DOI](https://dx.doi.org/10.1145/1152215.1152260)
- NN/g reads this as a minimum of about 1 cm x 1 cm for fast, accurate selection. — [NN/g Touch Target Size](https://www.nngroup.com/articles/touch-target-size/)
- A replication (Sergeeva, Univ. Bremen) found errors stayed nearly flat above 7.7 mm, averaging below 3.33%. Its serial-task threshold was 7.7 mm, which differs from the original 9.6 mm. — [Issuu replication](https://issuu.com/denytodorova5/docs/target_size_study-anna_sergeeva-den)
- Hoober: touch accuracy ranges from about 7 mm at screen centre to about 12 mm at the corners. — [UXmatters 2017](https://www.uxmatters.com/mt/archives/2017/07/design-for-fingers-touch-and-people-part-3.php); [UXmatters 2013](https://uxmatters.com/mt/archives/2013/11/design-for-fingers-and-thumbs-instead-of-touch.php)
- Smashing's summary of Hoober's numbers: 11 mm (31 pt / 42 px) at the top of the screen, 12 mm (34 pt / 46 px) at the bottom, and possibly as low as 7 mm in the centre. Another secondary source gives 7 mm centre / 9 mm edges / 12 mm corners, so the secondary sources disagree on the edge value. — [Smashing cheatsheet](https://www.smashingmagazine.com/2023/04/accessible-tap-target-sizes-rage-taps-clicks); [IxDF](https://ixdf.org/literature/article/how-to-use-tappability-affordances)
- Platform guidance: Apple HIG sets a minimum hit target of 44x44 pt, and Material sets a minimum touch target of 48x48 dp (about 9 mm), with at least 8 dp between targets. These figures come from the guideline docs and were not re-fetched in this pass. — [Apple HIG](https://developer.apple.com/design/human-interface-guidelines/accessibility); [Material](https://m3.material.io/foundations/designing/structure)
- Fitts' law applied to touch, and fingertip contact size: commonly cited MIT Touch Lab figures are about 8-10 mm for the fingertip and about 10-14 mm for the finger pad (Dandekar et al. 2003, via secondary summary). — [Smashing: Fitts' Law in the Touch Era](https://smashingmagazine.com/2022/02/fitts-law-touch-era/)

### Inferences
- A unit at typical gameplay zoom may be only 15-30 px tall, about 2-4 mm on a roughly 400 dpi phone. Picking must happen in screen space with a minimum radius of about 24 dp (48 dp diameter) around each unit's projected position. Raycasting only against the model mesh will fail.
- Landscape play is two-thumbed with the thumbs near the side edges. HUD buttons there should be 12 mm or more (about 56-64 dp). Command buttons should sit within thumb reach on the left and right thirds, and nothing critical should go in the top centre.
- Convert dp to pixels in Godot with `DisplayServer.screen_get_dpi()`: px = dp * dpi / 160. Do not hard-code pixels.

### Gaps
- I found no study giving error rates for tapping moving or overlapping 3D game objects specifically. The numbers above come from static 2D targets.
- I did not re-verify the exact MIT Touch Lab paper or the Karlson thumb-zone heatmaps (which reachable regions favour which thumb) in this pass.

## Fat-finger mitigation techniques

### Takeaway
The proven approaches are: enlarge the effective target with invisible or dynamic hit areas (bubble cursor style, nearest target), show the occluded area only when it is needed (Shift), and commit on lift-off rather than touch-down. Pie and marking menus add speed for commands. For a dense RTS map, the best combination is nearest-unit snapping inside a radius, with a Shift-style magnifier or a disambiguation fan when two or more units fall inside the radius.

### Cited Findings
- Bubble cursor (Grossman & Balakrishnan, CHI 2005): the activation area resizes dynamically so exactly one target is always captured. It beat both the point cursor and object pointing, and Fitts' law predicts its performance, with effective width set by the Voronoi cell. — [Paper PDF](https://www.dgp.toronto.edu/papers/tgrossman_CHI2005.pdf); [DOI](https://dx.doi.org/10.1145/1054972.1055012)
- The bubble cursor degrades on small, dense targets. The Bubble Lens (Mott & Wobbrock) adds kinematically triggered magnification to fix this. — [MSR Bubble Lens](https://www.microsoft.com/en-us/research/?p=675051)
- Shift (Vogel & Baudisch, CHI 2007, Best Paper): on touch, Shift shows a callout copy of the occluded area in a non-occluded spot, with a pointer the user adjusts before lifting off. Shift activates only when needed: over large targets no callout appears, and the callout delay is longer for larger targets. Error rates were much lower than unaided touch, and Shift was faster than an Offset Cursor for larger targets, because Offset Cursor makes users aim below the target. — [Paper PDF](https://projects.csail.mit.edu/hci-reading/papers/chi2007-vogel.pdf); [HCI museum](https://hci-museum.lisn.upsaclay.fr/shift)
- Lift-off (take-off) selection is the selection model behind Offset Cursor and Shift: the target is chosen when the finger lifts, so the user can correct while touching. This is described in the Shift paper. — [Shift PDF](https://projects.csail.mit.edu/hci-reading/papers/chi2007-vogel.pdf)
- Karlson's thumb work (ThumbSpace and related) addresses reaching distant targets one-handed. — [Karlson CHI 2008 PDF](https://www.microsoft.com/en-us/research/wp-content/uploads/2008/01/p1399-karlson.pdf)

### Inferences
- Recommended pick algorithm: project each selectable unit's position (chest height) to the screen. Pick the nearest unit within R = max(24 dp, unit screen radius + 12 dp). If a second unit is within about 1.3 times the nearest unit's distance, it is ambiguous, so open a disambiguation fan or Shift callout showing portraits and icons spaced 48 dp or more apart, and commit on lift. This is a bubble cursor capped by R so that taps on empty ground still count as move orders.
- Give priority to friendly units when no unit is selected. When friendlies are selected, give priority to enemies and ground. This context bias reduces ambiguity.
- Zoom-to-select: a double-tap or pinch on a cluster is a cheap fallback, but it costs a camera move, so a fan menu is likely faster.

### Gaps
- I did not extract the exact error and time numbers from the Shift and bubble cursor papers. The PDFs are linked above.
- I found no controlled study of disambiguation pop-ups in games.

## Gesture vocabulary and thresholds

### Takeaway
Use the Android platform defaults so the game feels native. Touch slop is 8 dp before a touch counts as a drag. Double-tap needs a second down within 300 ms (minimum 40 ms) and within 100 dp. Long-press fires at 500 ms by default. Resolve gestures with an explicit state machine keyed by finger index: one finger is tap, drag or long-press; two fingers are pan, pinch or twist.

### Cited Findings
- AOSP ViewConfiguration defaults: TOUCH_SLOP = 8 dp, PAGING_TOUCH_SLOP = 16 dp, DOUBLE_TAP_TIMEOUT = 300 ms, DOUBLE_TAP_MIN_TIME = 40 ms, TAP_TIMEOUT = 100 ms, DEFAULT_LONG_PRESS_TIMEOUT = 500 ms (the user can change it in Settings.Secure), DOUBLE_TAP_SLOP = 100 dp, MINIMUM_FLING_VELOCITY = 50 dp/s. Device config resources can override these. — [ViewConfiguration.java (android-25)](https://chromium.googlesource.com/android_tools/+/HEAD/sdk/sources/android-25/android/view/ViewConfiguration.java); [Android ref](https://developer.android.com/reference/android/view/ViewConfiguration.html)
- The current public docs do not state numeric defaults and recommend querying getLongPressTimeout() and similar at runtime. The commonly quoted 400 ms long-press figure is not the AOSP default in the source checked. — [Android ref](https://developer.android.com/reference/android/view/ViewConfiguration.html)

### Inferences
- Suggested state machine:
  - DOWN(finger 0) starts PENDING and records the time and position.
  - Moving more than 8-10 dp switches to one-finger drag. Whether that drag pans the camera or draws a box depends on mode: if the drag starts on a selected unit, it is a slingshot command; otherwise it pans.
  - Holding past 400-500 ms within slop enters LONG_PRESS. Fire a haptic tick, then either open a radial menu (on a unit) or start box select (on empty ground).
  - UP within slop and under about 300 ms is a TAP. If a second tap follows within 300 ms and 100 dp, it is a DOUBLE_TAP. Delaying single taps to wait for a possible double tap adds 300 ms of latency, so execute the single tap immediately and make the double tap a superset (for example, a double tap also selects all units of that type).
  - A second finger arriving during PENDING or DRAG cancels the one-finger gesture and enters TWO_FINGER. Within it, classify by the change in distance (pinch), the change in angle (twist, with about a 10-15 degree deadzone before rotating), or the change in centroid (pan).
- One-finger pan versus drag-select is the central conflict. The most common resolution in mobile RTS games is one-finger drag = pan and box select behind a long-press or a HUD toggle. This is an inference from common practice and was not sourced in this pass.

### Gaps
- iOS UIKit numeric thresholds were not checked. The game targets Android, so this matters less.
- I found no sourced GDC talk on mobile RTS gesture sets in this pass.

## Command models

### Takeaway
Pie and marking menus are measurably faster and more accurate than linear menus: about 15% faster with fewer errors (Callahan 1988), and expert marks about 3.5x faster than using the menu. That makes a long-press radial menu on a unit well supported. Noun-then-verb (select the unit, then tap the target) with a context-sensitive tap stays the main loop.

### Cited Findings
- Callahan et al. (1988), first pie versus linear comparison: pie menus were about 15% faster and had fewer errors. One secondary summary says 42% more accurate. This comes from secondary sources only. — [Wikipedia: Pie menu](https://www.wikipedia.org/wiki/Pie_menu); [UMD record](https://sites.umiacs.umd.edu/node/16962)
- Kurtenbach & Buxton, marking menus: an expert stroke was about 3.5x faster than popping up the menu, the menus can be used eyes-free, and performance declines beyond about 8-12 items. — [Berkeley summary](https://people.eecs.berkeley.edu/~fox/summaries/ui/marking_menus.html); [Autodesk "limits of expert"](https://research.autodesk.com/app/uploads/2023/03/the-limits-of-expert.pdf_recyw5wL6ekPqcE4Q.pdf); [Buxton](https://billbuxton.com/MMUserLearn.html)

### Inferences
- Keep 4-8 radial slots, at fixed compass directions so they become muscle memory, for: Move, Attack-move, Hold, Ability, Garrison, Retreat. Each slot should be 48 dp or more, with the ring radius at about 70-90 dp so the finger does not hide the slots. Flick past the ring to select without waiting for it to draw (marking-menu behaviour).
- Slingshot command: drag from a selected unit to a destination, show the path preview live, and issue the order on lift. Dragging onto an enemy issues attack, and dragging onto a building issues garrison. This merges selection and command into one gesture.
- Queuing: hold a HUD "queue" modifier, or append when the tap lands on the last waypoint marker.

### Gaps
- I found no published speed data for slingshot or drag commands in games.

## Squad abstraction and automation

### Takeaway
I found no sourced evidence in this pass. Everything here is inference.

### Cited Findings
- None found in this pass.

### Inferences
- Command fireteams (3-5 units as one selectable entity with a single 48 dp+ hit area) rather than individuals. This multiplies the effective target size and cuts the number of taps needed.
- Default to auto-cover, auto-target and auto-heal, with abilities firing on a button press. Players usually accept automation of micro (targeting, cover) but want control over positioning and timing.

### Gaps
- I found no player-acceptance data for automation.

## Tactical pause / slow motion

### Takeaway
I found no sourced evidence in this pass.

### Cited Findings
- None found in this pass.

### Inferences
- Offer slow-motion (`Engine.time_scale` of about 0.25-0.5) while a radial menu or box select is open, and a full pause that still accepts orders. Both reduce the time-pressure cost of precise touch. Make them toggleable for accessibility and scoring.

### Gaps
- I found no studies of pause or slow motion as an accessibility aid.

## Camera design for touch 3D tactics

### Takeaway
I found no sourced evidence specific to touch 3D camera design. These are inferences only.

### Cited Findings
- None found in this pass.

### Inferences
- Snap rotation in 45 or 90 degree steps (via a two-finger twist past a threshold, or buttons) keeps the map readable. Free rotation is better as an option than as the default.
- Tie tilt to zoom: steeper pitch (about 60-70 degrees) when zoomed out, shallower (about 40-50 degrees) when zoomed in.
- Minimap tap-to-jump, jump-to-squad portrait buttons, and a double-tap on a portrait to centre on that squad are all cheap to add.

### Gaps
- I found no sourced GDC or Game Developer article on this topic.

## Feedback

### Takeaway
I found no sourced evidence beyond the general notes below.

### Cited Findings
- Godot provides `Input.vibrate_handheld(duration_ms, amplitude)`. The amplitude parameter was added in Godot 4.3+. On Android it needs the VIBRATE permission enabled in the export preset. This is from Godot docs knowledge and was not re-fetched. — [Godot Input docs](https://docs.godotengine.org/en/stable/classes/class_input.html)

### Inferences
- Suggested haptic patterns:
  - Selection: about 10-15 ms tick.
  - Order confirmed: about 20 ms.
  - Long-press threshold reached: about 25 ms.
  - Invalid action: double pulse.
- Every order should also show a ground marker that fades out over about 0.5-1 s, plus a short voice bark or blip.

### Gaps
- I found no evidence-based haptic durations specific to games.

## Godot 4 implementation

### Takeaway
Handle `InputEventScreenTouch` and `InputEventScreenDrag` directly and track fingers by `event.index`. Turn off emulate_mouse_from_touch for gameplay input, or ignore the emulated mouse events, to avoid handling every input twice. GDTIM provides ready-made tap, drag, pinch and twist gestures for Godot 4.

### Cited Findings
- InputEventScreenTouch and InputEventScreenDrag carry an `index` per finger, and multiple drags can be active at once. — [ScreenTouch docs](https://docs.godotengine.org/en/4.2/classes/class_inputeventscreentouch.html); [ScreenDrag docs](https://docs.godotengine.org/en/4.2/classes/class_inputeventscreendrag.html)
- ScreenDrag `relative` is scaled by the content scale factor. The docs recommend `screen_relative` (unscaled) for aiming and camera control. — [ScreenDrag docs](https://docs.godotengine.org/en/4.3/classes/class_inputeventscreendrag.html)
- Mouse emulation reportedly causes bugs when combined with multitouch. This is a community anecdote. — [Godot forum](https://forum.godotengine.org/t/how-do-you-handle-both-touchscreen-and-mouse-inputs/81358)
- GDTIM (Godot Touch Input Manager, MIT licence) is installed by autoloading InputManager.gd. It emits single tap, single drag, pinch, twist and raw gesture events. It has a Godot 4 build (asset 1873). Control nodes consume input unless their mouse_filter is set to Ignore, and its mouse-to-touch emulation must not conflict with the project's own emulation settings. — [GitHub](https://www.GitHub.com/Federico-Ciuffardi/GodotTouchInputManager); [Asset 1873](https://godotengine.org/asset-library/asset/1873)

### Inferences
- Picking: loop over units and use `camera.unproject_position(unit.global_position + Vector3.UP * h)`, skipping any where `camera.is_position_behind(...)`. Take the minimum screen distance, and only fall back to a physics raycast for ground or buildings. This is cheaper and more forgiving than enlarged collision shapes. If you do use raycasts, add a separate larger SphereShape3D on a dedicated "pick" collision layer.
- Use `_unhandled_input` for world gestures so HUD Controls take priority. Set the project setting `input_devices/pointing/emulate_mouse_from_touch` to false once all UI works on touch, or filter `InputEventMouse` events whose `device == InputEvent.DEVICE_ID_EMULATION`.

### Gaps
- I did not verify the exact behaviour of DEVICE_ID_EMULATION or the version in which the vibrate_handheld amplitude parameter was added.
