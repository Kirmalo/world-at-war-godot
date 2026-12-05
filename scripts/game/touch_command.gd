extends Node
## Touch command aids, extracted alongside the other game.gd subsystems:
##   - dp scaling, so finger thresholds are the same physical size on every phone
##   - finger picking with team priority and an overlap "fan" to choose between units
##   - squad bar: ALL + one tile per unit type (tap = select type, tap again = cycle units)
##   - floating CANCEL button whenever deploy / mortar / grenade / a command mode is armed
##   - tactical pause and slow-motion while commanding (Engine.time_scale)
## game.gd routes taps through candidates()/fan_choices() and calls build_ui() from _setup_hud.

const Unit = preload("res://scripts/unit.gd")

const KIND_ORDER := ["militia", "grenadier", "sniper", "mg_team", "medic"]
const PICK_DP          := 40.0   # finger pick radius around a unit's on-screen position
const FAN_RATIO        := 1.3    # a 2nd unit within this × the nearest distance is ambiguous
const FAN_MIN_DP       := 8.0    # floor for that test, so a dead-centre tap still disambiguates
const PREFERRED_WEIGHT := 0.7    # distance multiplier for the team the tap most likely means
const SLOW_SELECTED    := 0.4    # time scale while a freshly selected unit awaits an order
const SLOW_TARGETING   := 0.25   # time scale while picking a target (deploy, mortar, fan…)
const COMMAND_TIMEOUT  := 6.0    # real seconds of selected-but-idle before slow-mo lets go
const LONG_PRESS_SEC   := 0.5    # Android default long-press
const TILE_SIZE        := Vector2(96, 72)   # canvas units (HUD is scaled 1.5× on phones)

var game: Node3D = null
var dp_scale: float = 1.0
## True from selecting a unit until it receives an order (drives SLOW_SELECTED).
var commanding: bool = false:
	set(v):
		commanding = v
		_command_age = 0.0
var tactical_pause: bool = false

var _command_age: float = 0.0
var _cur_scale: float = 1.0
var _last_us: int = 0
var _bar: VBoxContainer = null
var _bar_sig: String = ""
var _bar_tiles: Dictionary = {}   # "ALL" / kind -> Button
var _cycle: Dictionary = {}       # kind -> index of the next unit to cycle to
var _bar_refresh: float = 0.0
var _fan: Control = null
var _groups: HBoxContainer = null   # control-group slots G1..G3 above the squad bar
const GROUP_SLOTS := 3
const GROUP_SIZE  := Vector2(60, 56)
var _cancel_btn: Button = null
var _pause_btn: Button = null
var _speed_shown: String = ""

func setup(g: Node3D) -> void:
	game = g

# ── dp ───────────────────────────────────────────────────────────────────────

func compute_dp() -> void:
	var dpi := float(DisplayServer.screen_get_dpi())
	if dpi <= 0.0: dpi = 160.0
	var win := float(DisplayServer.window_get_size().x)
	var vis: float = game.get_viewport().get_visible_rect().size.x
	# Input positions are in canvas units (stretched + content_scale_factor), not
	# physical pixels, so convert dp → physical px → canvas units.
	dp_scale = dpi / 160.0 * (vis / win if win > 0.0 else 1.0)

func dp(v: float) -> float:
	return v * dp_scale

# ── Picking ──────────────────────────────────────────────────────────────────

## Live units near the finger, nearest first. Distances are weighted toward the team
## the tap most likely means: enemies when something is selected (engage), friendlies
## when nothing is (select).
func candidates(screen_pos: Vector2) -> Array:
	var r := dp(PICK_DP)
	var prefer_enemy: bool = not game.sel_units.is_empty()
	var out: Array = []
	for u in game.units:
		var unit := u as Unit
		if unit == null or unit.hp <= 0 or not unit.visible: continue
		var p3 := unit.global_position + Vector3(0.0, 0.4, 0.0)
		if game.camera.is_position_behind(p3): continue
		var d: float = game.camera.unproject_position(p3).distance_to(screen_pos)
		if d > r: continue
		var preferred: bool = (unit.team == "enemy") == prefer_enemy
		out.append({"unit": unit, "d": d * (PREFERRED_WEIGHT if preferred else 1.0)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.d < b.d)
	return out

## Units worth offering in a fan: everything about as close as the nearest one, one per
## (team, type). Two militia side by side are interchangeable, so they never trigger a
## fan; a sniper next to a medic, or a friendly next to an enemy, does.
func fan_choices(cands: Array) -> Array:
	if cands.size() < 2: return []
	var limit := maxf(float(cands[0].d), dp(FAN_MIN_DP)) * FAN_RATIO
	var seen: Dictionary = {}
	var out: Array = []
	for c in cands:
		if float(c.d) > limit or out.size() >= 4: break
		var u := c.unit as Unit
		var key := u.team + ":" + u.kind
		if seen.has(key): continue
		seen[key] = true
		out.append(u)
	return out if out.size() >= 2 else []

func fan_open() -> bool:
	return _fan != null and is_instance_valid(_fan)

func close_fan() -> void:
	if fan_open(): _fan.queue_free()
	_fan = null

## Small arc of unit buttons above the finger (so the finger doesn't hide them).
func open_fan(screen_pos: Vector2, choices: Array, on_pick: Callable) -> void:
	close_fan()
	var hud: CanvasLayer = game.get_node("HUD")
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(root)
	_fan = root
	var n := choices.size()
	var btn_sz := Vector2(84, 64)
	var radius := 96.0
	var vis: Vector2 = game.get_viewport().get_visible_rect().size
	for i in n:
		var u := choices[i] as Unit
		# spread over a 100° arc centred straight up
		var ang := -PI * 0.5 + (float(i) - float(n - 1) * 0.5) * deg_to_rad(100.0 / maxf(1.0, float(n - 1)))
		if n == 1: ang = -PI * 0.5
		var ctr := screen_pos + Vector2(cos(ang), sin(ang)) * radius
		ctr.x = clampf(ctr.x, btn_sz.x * 0.5 + 4.0, vis.x - btn_sz.x * 0.5 - 4.0)
		ctr.y = clampf(ctr.y, btn_sz.y * 0.5 + 64.0, vis.y - btn_sz.y * 0.5 - 4.0)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = btn_sz
		b.size = btn_sz
		b.position = ctr - btn_sz * 0.5
		var enemy := u.team == "enemy"
		b.text = ("⚔ " if enemy else "") + game._unit_abbrev(u.kind) + "\n%d%%" % int(100.0 * float(u.hp) / maxf(1.0, float(u.hp_max)))
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4) if enemy else Color(0.7, 1.0, 0.7))
		b.pressed.connect(func() -> void:
			close_fan()
			if is_instance_valid(u) and u.hp > 0: on_pick.call(u))
		root.add_child(b)
	Sounds.play("click", -14.0)

# ── HUD widgets ──────────────────────────────────────────────────────────────

func build_ui() -> void:
	compute_dp()
	var hud: CanvasLayer = game.get_node("HUD")
	# Squad bar: vertical strip on the left edge, between the status line and unit info
	var bar := VBoxContainer.new()
	bar.name = "SquadBar"
	bar.add_theme_constant_override("separation", 6)
	bar.position = Vector2(12, 104 + GROUP_SIZE.y + 8)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(bar)
	_bar = bar
	# Control groups G1..G3 above it: tap = recall (or save the selection into an
	# empty slot), long-press = save the current selection over it. Same groups as 1-3 keys.
	var gr := HBoxContainer.new()
	gr.name = "GroupSlots"
	gr.add_theme_constant_override("separation", 4)
	gr.position = Vector2(12, 104)
	gr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gr.visible = false
	hud.add_child(gr)
	_groups = gr
	for g in range(1, GROUP_SLOTS + 1): _make_group_slot(g)
	# Floating cancel, right edge mid-height (clear of the minimap and deploy cards)
	var cb := Button.new()
	cb.name = "TargetCancelBtn"
	cb.text = "✕  CANCEL"
	cb.focus_mode = Control.FOCUS_NONE
	cb.add_theme_font_size_override("font_size", 20)
	cb.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4))
	cb.custom_minimum_size = Vector2(150, 72)
	cb.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	cb.offset_left = -166; cb.offset_right = -16
	cb.offset_top = -36; cb.offset_bottom = 36
	cb.visible = false
	cb.pressed.connect(func() -> void:
		Sounds.play("click", -10.0)
		close_fan()
		if game._gest.busy():
			game._gest.close_radial(); game._gest.cancel_drag(); return
		game._cmd_cancel())
	hud.add_child(cb)
	_cancel_btn = cb
	# Tactical pause in the top bar: freezes the battle, orders can still be given
	var pb := Button.new()
	pb.name = "TacPauseBtn"
	pb.focus_mode = Control.FOCUS_NONE
	pb.add_theme_font_size_override("font_size", 16)
	pb.custom_minimum_size = Vector2(96, 48)
	pb.pressed.connect(toggle_tactical_pause)
	var top := hud.get_node("TopBar")
	top.add_child(pb)
	if game._speed_btn: top.move_child(pb, game._speed_btn.get_index())
	_pause_btn = pb
	_refresh_pause_btn()

func toggle_tactical_pause() -> void:
	tactical_pause = not tactical_pause
	Sounds.play("click", -8.0)
	_refresh_pause_btn()
	if tactical_pause:
		game._set_status("TACTICAL PAUSE — GIVE ORDERS, THEN TAP ▶ GO")
	else:
		game._set_status("RESUMED")

func _refresh_pause_btn() -> void:
	if _pause_btn == null: return
	_pause_btn.text = "▶ GO" if tactical_pause else "⏸ FREEZE"
	_pause_btn.add_theme_color_override("font_color",
		Color(1.0, 0.85, 0.3) if tactical_pause else Color(0.75, 0.85, 0.75))

## True when a screen point is over a HUD control, so the world must not also act on it.
func point_over_hud(pos: Vector2) -> bool:
	var hud: Node = game.get_node_or_null("HUD")
	if hud == null: return false
	var roots: Array = [hud.get_node_or_null("TopBar"), hud.get_node_or_null("DeployPanel"),
		hud.get_node_or_null("UnitInfo"), _cancel_btn]
	if game._fog and game._fog._mm_panel: roots.append(game._fog._mm_panel)
	for r in roots:
		var c := r as Control
		if c != null and c.is_visible_in_tree() and c.get_global_rect().has_point(pos): return true
	if _bar:
		for t in _bar.get_children():
			if (t as Control).is_visible_in_tree() and (t as Control).get_global_rect().has_point(pos): return true
	if fan_open():
		for b in _fan.get_children():
			if (b as Control).get_global_rect().has_point(pos): return true
	if _groups:
		for t in _groups.get_children():
			if (t as Control).is_visible_in_tree() and (t as Control).get_global_rect().has_point(pos): return true
	if game._gest and game._gest.over_radial(pos): return true
	return false

func targeting() -> bool:
	return game.deploying_kind != "" or game._mortar_mode or game.cur_mode != "none" or fan_open() \
		or (game._gest != null and game._gest.busy())

# ── Squad bar ────────────────────────────────────────────────────────────────

func _player_units(kind: String = "") -> Array:
	var out: Array = []
	for u in game.units:
		var unit := u as Unit
		if unit and unit.team == "player" and unit.hp > 0 and (kind == "" or unit.kind == kind):
			out.append(unit)
	return out

func _refresh_bar() -> void:
	if _bar == null: return
	var counts: Dictionary = {}
	for u in _player_units(): counts[(u as Unit).kind] = int(counts.get((u as Unit).kind, 0)) + 1
	var kinds: Array = []
	for k in KIND_ORDER:
		if counts.has(k): kinds.append(k)
	var sig := ",".join(kinds)
	if sig != _bar_sig:
		_bar_sig = sig
		for c in _bar.get_children(): c.queue_free()
		_bar_tiles.clear()
		if not kinds.is_empty():
			_bar_tiles["ALL"] = _make_tile("ALL")
			for k in kinds: _bar_tiles[k] = _make_tile(k)
	_refresh_groups(not kinds.is_empty())
	if _bar_tiles.is_empty(): return
	var total := 0
	for k in counts: total += int(counts[k])
	_set_tile(_bar_tiles["ALL"], "ALL\n%d" % total, _all_selected(_player_units()), false)
	for k in kinds:
		var us := _player_units(k)
		var hurt := false
		for u in us:
			if float((u as Unit).hp) < float((u as Unit).hp_max) * 0.35: hurt = true
		_set_tile(_bar_tiles[k], "%s ×%d" % [game._unit_abbrev(k), us.size()], _all_selected(us) or _any_single_of(k), hurt)

func _all_selected(us: Array) -> bool:
	if us.is_empty() or game.sel_units.size() != us.size(): return false
	for u in us:
		if not game.sel_units.has(u): return false
	return true

func _any_single_of(kind: String) -> bool:
	return game.sel_units.size() == 1 and is_instance_valid(game.sel_units[0]) and (game.sel_units[0] as Unit).kind == kind

func _make_tile(key: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = TILE_SIZE
	b.add_theme_font_size_override("font_size", 17)
	var held := [false]
	b.button_down.connect(func() -> void:
		held[0] = false
		var t := get_tree().create_timer(LONG_PRESS_SEC, true, false, true)
		t.timeout.connect(func() -> void:
			if is_instance_valid(b) and b.is_pressed():
				held[0] = true
				_tile_long_press(key)))
	b.pressed.connect(func() -> void:
		if not held[0]: _tile_tap(key))
	_bar.add_child(b)
	return b

func _set_tile(b: Button, text: String, selected: bool, hurt: bool) -> void:
	if not is_instance_valid(b): return
	b.text = text
	b.modulate = Color(1.35, 1.45, 1.2) if selected else Color(1, 1, 1)
	b.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35) if hurt else Color(0.8, 1.0, 0.8))

## Tap: ALL selects every unit. A type tile selects all of that type; tapping it again
## steps through those units one at a time and centres the camera on each.
func _tile_tap(key: String) -> void:
	close_fan()
	if key == "ALL":
		game._select_many(_player_units())
		return
	var us := _player_units(key)
	if us.is_empty(): return
	if _all_selected(us) and us.size() > 1 or _any_single_of(key):
		var idx: int = int(_cycle.get(key, 0)) % us.size()
		if _any_single_of(key) and us[idx] == game.sel_units[0]:
			idx = (idx + 1) % us.size()
		_cycle[key] = idx + 1
		var u := us[idx] as Unit
		game._select_unit(u)
		game._cam.target = Vector3(u.global_position.x, 0.0, u.global_position.z)
	else:
		game._select_many(us)

## Long-press: add that type to the current selection (mixed squads).
func _tile_long_press(key: String) -> void:
	var add := _player_units() if key == "ALL" else _player_units(key)
	var merged: Array = game.sel_units.duplicate()
	for u in add:
		if not merged.has(u): merged.append(u)
	game._select_many(merged)
	Input.vibrate_handheld(25)

# ── Control groups ───────────────────────────────────────────────────────────

func _make_group_slot(g: int) -> void:
	var b := Button.new()
	b.name = "G%d" % g
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = GROUP_SIZE
	b.add_theme_font_size_override("font_size", 15)
	var held := [false]
	b.button_down.connect(func() -> void:
		held[0] = false
		var t := get_tree().create_timer(LONG_PRESS_SEC, true, false, true)
		t.timeout.connect(func() -> void:
			if is_instance_valid(b) and b.is_pressed():
				held[0] = true
				group_long_press(g)))
	b.pressed.connect(func() -> void:
		if not held[0]: group_tap(g))
	_groups.add_child(b)

func _group_alive(g: int) -> Array:
	var out: Array = []
	for m in game._ctrl_groups.get(g, []):
		if is_instance_valid(m) and (m as Unit).hp > 0: out.append(m)
	return out

func _refresh_groups(shown: bool) -> void:
	if _groups == null: return
	_groups.visible = shown
	if not shown: return
	for g in range(1, GROUP_SLOTS + 1):
		var b := _groups.get_node_or_null("G%d" % g) as Button
		if b == null: continue
		var n := _group_alive(g).size()
		b.text = "G%d\n%d" % [g, n] if n > 0 else "G%d\n+" % g
		b.add_theme_color_override("font_color", Color(0.8, 1.0, 0.8) if n > 0 else Color(0.55, 0.62, 0.55))
		var sel: bool = n > 0 and _all_selected(_group_alive(g))
		b.modulate = Color(1.35, 1.45, 1.2) if sel else Color(1, 1, 1)

## Tap: recall a saved group; an empty slot saves the current selection.
func group_tap(g: int) -> void:
	close_fan()
	if not _group_alive(g).is_empty():
		game._recall_group(g)
	elif not game.sel_units.is_empty():
		game._assign_group(g)
		game._set_status("GROUP %d SAVED — TAP G%d TO RECALL, HOLD TO REPLACE" % [g, g])
	else:
		game._set_status("SELECT UNITS, THEN TAP G%d TO SAVE THEM AS A GROUP" % g)
	_refresh_bar()

## Long-press: save the current selection over the slot (empty selection clears it).
func group_long_press(g: int) -> void:
	if game.sel_units.is_empty():
		game._ctrl_groups.erase(g)
		game._set_status("GROUP %d CLEARED" % g)
	else:
		game._assign_group(g)
		game._set_status("GROUP %d SAVED — %d UNIT(S)" % [g, game.sel_units.size()])
	Input.vibrate_handheld(25)
	_refresh_bar()

# ── Per-frame: time scale, cancel visibility, bar refresh ───────────────────

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var real_dt := clampf(float(now - _last_us) / 1000000.0, 0.0, 0.1) if _last_us > 0 else 0.016
	_last_us = now
	if game == null: return
	if not game.game_active or game.game_paused:
		_cur_scale = Engine.time_scale
		if _cancel_btn: _cancel_btn.visible = false
		return
	if _cancel_btn: _cancel_btn.visible = targeting()
	_bar_refresh -= real_dt
	if _bar_refresh <= 0.0:
		_bar_refresh = 0.25
		_refresh_bar()
	if commanding:
		_command_age += real_dt
		if _command_age > COMMAND_TIMEOUT or game.sel_units.is_empty(): commanding = false
	if game._autotest: return   # the bot runs at its own fixed time scale
	var factor := _slow_factor()
	var tgt: float = game._game_speed * factor
	_cur_scale = tgt if tactical_pause else move_toward(_cur_scale, tgt, real_dt * 6.0)
	Engine.time_scale = _cur_scale
	_refresh_speed_label(factor)

func _slow_factor() -> float:
	if tactical_pause: return 0.0
	if not (Settings.slowmo_command and game._is_touch_device): return 1.0
	if targeting(): return SLOW_TARGETING
	if commanding and not game.sel_units.is_empty(): return SLOW_SELECTED
	return 1.0

func _refresh_speed_label(factor: float) -> void:
	var b: Button = game._speed_btn
	if b == null: return
	var want := "" if factor >= 1.0 or factor <= 0.0 else "◔ SLOW"
	if want == _speed_shown: return
	_speed_shown = want
	if want == "":
		game._refresh_speed_btn()
	else:
		b.text = want
		b.add_theme_color_override("font_color", Color(0.55, 0.8, 1.0))

# ── Dev self-test (`godot --path . -- --touchtest`, debug builds) ────────────

var _tt_fails := 0

func _tt(ok: bool, what: String) -> void:
	print("TOUCHTEST: %s %s" % ["PASS" if ok else "FAIL", what])
	if not ok: _tt_fails += 1

func _frames(n: int) -> void:
	for _i in n: await get_tree().process_frame

## Quick-cast, control groups, drag-to-deploy/aim and the radial menu.
func _test_should_haves() -> void:
	var gest = game._gest
	game.supplies = 2000
	# Quick-cast: two militia selected → one press barricades with both
	var mil := _player_units("militia")
	game._select_many(mil)
	_tt(game._quickcast_label() == "BARRICADE ×2", "quick-cast label '%s'" % game._quickcast_label())
	game._use_ability()
	_tt((mil[0] as Unit).ability_cooldown > 0.0 and (mil[1] as Unit).ability_cooldown > 0.0, "quick-cast fires for every selected militia")
	# Control groups: tap an empty slot saves, tap again recalls, long-press replaces
	_refresh_bar()
	_tt(_groups.visible and _groups.get_child_count() == GROUP_SLOTS, "group slots shown")
	group_tap(1)
	game._deselect()
	group_tap(1)
	_tt(game.sel_units.size() == 2, "group slot recalls the saved militia")
	var med: Unit = _player_units("medic")[0]
	game._select_unit(med)
	group_long_press(1)
	game._deselect()
	group_tap(1)
	_tt(game.sel_units.size() == 1 and game.sel_units[0] == med, "long-press replaces the group")
	_tt(point_over_hud((_groups.get_child(0) as Control).get_global_rect().get_center()), "group slots are HUD")
	game._deselect()
	# Camera over the HQ so the deploy zone is on screen
	game._cam.target = Vector3(game.HQ_X - 3.0, 0.0, game.HQ_Z - 3.0)
	await _frames(40)
	var ground: Vector2 = game.camera.unproject_position(Vector3(game.HQ_X - 3.0, 0.0, game.HQ_Z - 3.0))
	_tt(not point_over_hud(ground), "deploy target is on the map")
	# Drag-to-deploy from the militia card
	var card: Control = null
	for b in game.deploy_panel.get_children():
		if b is Button and b.has_meta("kind") and str(b.get_meta("kind")) == "militia": card = b
	var n0 := _player_units().size()
	var sup0: int = game.supplies
	gest.begin_press(card.get_global_rect().get_center())
	gest.drag(card.get_global_rect().get_center() + Vector2(0, -60))
	gest.drag(ground)
	_tt(gest.busy() and gest._ring.visible and gest._aim_ok, "deploy drag shows a valid ghost")
	_tt(gest.release(ground) and _player_units().size() == n0 + 1 and game.supplies == sup0 - 75, "drag-to-deploy places a militia")
	_tt(game.deploying_kind == "" and not gest.busy(), "deploy drag leaves no mode armed")
	# Released over the HUD: cancelled, nothing spent
	sup0 = game.supplies
	gest.begin_press(card.get_global_rect().get_center())
	gest.drag(ground)
	var hud_pt := (_bar_tiles["ALL"] as Control).get_global_rect().get_center()
	gest.drag(hud_pt)
	_tt(gest.release(hud_pt) and game.supplies == sup0, "drag released on the HUD cancels")
	# Drag-to-aim mortar
	sup0 = game.supplies
	var mc: Vector2 = game._mortar_btn.get_global_rect().get_center()
	gest.begin_press(mc)
	gest.drag(mc + Vector2(0, 80))
	gest.drag(ground)
	_tt(gest.release(ground) and game.supplies == sup0 - 60 and not game._mortar_mode, "drag-to-aim mortar fires")
	# Drag-to-aim grenade from the ability button
	var gren: Unit = _player_units("grenadier")[0]
	game._select_unit(gren)
	await _frames(5)
	var ac: Vector2 = game._ability_btn.get_global_rect().get_center()
	gest.begin_press(ac)
	gest.drag(ac + Vector2(0, -80))
	gest.drag(ground)
	_tt(gest.release(ground) and gren.ability_cooldown > 0.0 and game.cur_mode == "none", "drag-to-aim grenade throws")
	# Radial tests run frozen (tactical pause) so units stay under their screen points
	toggle_tactical_pause()
	await _frames(3)
	# Radial: long-press on empty ground with a selection
	for off in [Vector2(0, 0), Vector2(-90, 0), Vector2(0, -90), Vector2(-90, -90), Vector2(90, -90), Vector2(-180, 0)]:
		if candidates(ground + off).is_empty() and not point_over_hud(ground + off):
			ground = ground + off; break
	_tt(candidates(ground).is_empty(), "found empty ground for the radial")
	game._select_many(_player_units("militia"))
	_tt(gest.open_radial_at(ground) and gest.radial_open(), "long-press on ground opens the radial")
	var labels: Array = []
	for b in gest._radial_btns: labels.append((b as Button).text)
	_tt("ADVANCE" in labels and "MOVE ONLY" in labels and "MORTAR" in labels, "ground radial options %s" % str(labels))
	_tt(point_over_hud((gest._radial_btns[0] as Control).get_global_rect().get_center()), "radial buttons are HUD")
	(gest._radial_btns[labels.find("ADVANCE")] as Button).pressed.emit()
	var all_am := true
	for u in game.sel_units:
		if not (u as Unit).attack_move: all_am = false
	_tt(not gest.radial_open() and all_am, "radial ADVANCE attack-moves the selection")
	# Radial on a friendly, opened by the real long-press timer, picked by sliding
	await _frames(5)
	var mp: Vector2 = game.camera.unproject_position(med.global_position + Vector3(0.0, 0.4, 0.0))
	game._deselect()
	gest.arm_long_press(mp)
	await get_tree().create_timer(0.7, true, false, true).timeout
	_tt(gest.holding() and game.sel_units.size() == 1 and game.sel_units[0] == med, "holding a friendly selects it and opens the radial")
	labels.clear()
	for b in gest._radial_btns: labels.append((b as Button).text)
	_tt("HOLD" in labels and "RETREAT" in labels, "unit radial options %s" % str(labels))
	var hold_btn := gest._radial_btns[labels.find("HOLD")] as Control
	var hp := hold_btn.get_global_rect().get_center()
	gest.drag(hp)
	_tt(gest.release(hp) and not gest.radial_open() and med.state == Unit.State.HOLDING, "slide-and-lift picks HOLD")
	# Lifting in place keeps the menu for a tap; a world tap closes it
	gest.arm_long_press(mp)
	await get_tree().create_timer(0.7, true, false, true).timeout
	gest.release(mp)
	_tt(gest.radial_open(), "lifting in place keeps the radial open")
	game._handle_tap(ground)
	_tt(not gest.radial_open(), "a world tap closes the radial")
	toggle_tactical_pause()

func self_test() -> void:
	await _frames(30)
	game._is_touch_device = true
	_tt(dp_scale > 0.0, "dp scale %.2f" % dp_scale)
	_refresh_bar()
	_tt(_bar_tiles.has("ALL") and _bar_tiles.has("militia") and _bar_tiles.has("mg_team") and _bar_tiles.has("medic"),
		"squad bar tiles %s" % str(_bar_tiles.keys()))
	var mil := _player_units("militia")
	_tile_tap("militia")
	_tt(game.sel_units.size() == mil.size() and commanding, "type tile selects all militia (%d)" % game.sel_units.size())
	_tile_tap("militia")
	_tt(game.sel_units.size() == 1 and (game.sel_units[0] as Unit).kind == "militia", "second tap cycles to one militia")
	var first: Unit = game.sel_units[0]
	_tile_tap("militia")
	_tt(game.sel_units.size() == 1 and game.sel_units[0] != first, "third tap cycles to the next militia")
	_tile_tap("ALL")
	_tt(game.sel_units.size() == _player_units().size(), "ALL tile selects every unit")
	_tile_long_press("ALL")
	_tt(game.sel_units.size() == _player_units().size(), "long-press add keeps the set unique")
	# Slow-mo after a fresh selection
	await _frames(40)
	_tt(absf(Engine.time_scale - SLOW_SELECTED) < 0.05, "slow-mo while commanding (scale %.2f)" % Engine.time_scale)
	# Ground tap = attack-move, ends slow-mo
	var wp := Vector3(game.HQ_X - 6.0, 0.0, game.HQ_Z - 6.0)
	game._apply_tap(null, wp)
	var all_am := true
	for u in game.sel_units:
		if not (u as Unit).attack_move: all_am = false
	_tt(all_am and not commanding, "ground tap attack-moves the selection")
	await _frames(60)
	_tt(Engine.time_scale > 0.9, "speed restored after the order (scale %.2f)" % Engine.time_scale)
	# Tap a friendly while others are selected → selection switches to it
	var med: Unit = _player_units("medic")[0]
	game._apply_tap(med, Vector3.ZERO)
	_tt(game.sel_units.size() == 1 and game.sel_units[0] == med, "tapping a friendly replaces the selection")
	game._apply_tap(med, Vector3.ZERO)
	_tt(game.sel_units.is_empty(), "tapping the lone selected unit deselects it")
	# Picking: a unit's own screen position finds it
	await _frames(5)
	var p: Vector2 = game.camera.unproject_position(med.global_position + Vector3(0.0, 0.4, 0.0))
	var c := candidates(p)
	_tt(not c.is_empty() and c[0].unit == med, "finger pick finds the unit under it")
	# Fan: a militia and a medic both within reach → 2 choices; two militia → none
	var m0: Unit = mil[0]
	_tt(fan_choices([{"unit": m0, "d": 10.0}, {"unit": med, "d": 12.0}]).size() == 2, "fan offered for different unit types")
	_tt(fan_choices([{"unit": mil[0], "d": 10.0}, {"unit": mil[1], "d": 11.0}]).is_empty(), "no fan for two of the same type")
	_tt(fan_choices([{"unit": m0, "d": 10.0}, {"unit": med, "d": 40.0}]).is_empty(), "no fan when one unit is clearly nearer")
	open_fan(p, [m0, med], func(u: Unit) -> void: game._select_unit(u))
	await _frames(3)
	var fb := _fan.get_child(1) as Button
	_tt(point_over_hud(fb.get_global_rect().get_center()), "fan buttons count as HUD")
	fb.pressed.emit()
	_tt(not fan_open() and game.sel_units.size() == 1 and game.sel_units[0] == med, "fan pick selects that unit")
	# HUD hit-test
	await _frames(10)
	var tile := _bar_tiles["ALL"] as Control
	_tt(point_over_hud(tile.get_global_rect().get_center()), "squad bar is HUD")
	var vis: Vector2 = game.get_viewport().get_visible_rect().size
	_tt(not point_over_hud(vis * Vector2(0.55, 0.45)), "mid-screen is world")
	# Armed modes show CANCEL, and it disarms
	game._start_deploy("militia")
	await _frames(20)
	_tt(_cancel_btn.visible, "cancel shown while deploying")
	_tt(absf(Engine.time_scale - SLOW_TARGETING) < 0.05, "targeting slow-mo (scale %.2f)" % Engine.time_scale)
	if DisplayServer.get_name() != "headless":
		game._select_unit(med)
		open_fan(p, [m0, med], func(_u: Unit) -> void: pass)
		await _frames(30)
		var img := game.get_viewport().get_texture().get_image()
		img.save_png("user://touchtest_hud.png")
		print("TOUCHTEST: SHOT %s" % ProjectSettings.globalize_path("user://touchtest_hud.png"))
		close_fan()
		game._start_deploy("militia")
		game._start_deploy("militia")   # re-arm after the fan detour
	_cancel_btn.pressed.emit()
	await _frames(5)
	_tt(game.deploying_kind == "" and not _cancel_btn.visible, "cancel disarms deploy")
	# Tactical pause
	toggle_tactical_pause()
	await _frames(3)
	_tt(Engine.time_scale == 0.0, "tactical pause freezes time")
	toggle_tactical_pause()
	await _frames(60)
	_tt(Engine.time_scale > 0.9, "resume restores speed (scale %.2f)" % Engine.time_scale)
	# Cover snap
	var snapped := false
	for r in game.TG:
		for cc in game.TG:
			if game._tile_is_cover(r, cc):
				var cp := Vector3(game._tx(cc), 0.0, game._tz(r))
				var off := cp + Vector3(1.6, 0.0, 0.0)
				var s: Vector3 = game._snap_to_cover(off)
				snapped = game._tile_is_cover(clampi(int((s.z + game.HALF) / game.TCELL), 0, game.TG - 1),
					clampi(int((s.x + game.HALF) / game.TCELL), 0, game.TG - 1))
				break
		if snapped: break
	_tt(snapped, "ground taps near cover snap onto a cover tile")
	await _test_should_haves()
	print("TOUCHTEST: DONE fails=%d" % _tt_fails)
	Engine.time_scale = 1.0
	get_tree().quit()
