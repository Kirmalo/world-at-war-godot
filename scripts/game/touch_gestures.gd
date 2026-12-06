extends Node
## Touch gestures layered on top of touch_command.gd:
##   - drag from a HUD button into the world: deploy cards (drag-to-deploy with a ghost),
##     MORTAR (drag-to-aim) and the grenadier's GRENADE ability (drag-to-aim).
##     A plain tap on those buttons still arms the old tap-to-target mode.
##   - long-press on the world opens a radial command menu around the finger. Slide onto
##     an option and lift to pick it, or lift in place and tap an option.
## game.gd forwards HUD presses/drags/releases (begin_press, drag, release) and world
## long-press arming (arm_long_press / cancel_long_press). Works with the mouse too.

const Unit = preload("res://scripts/unit.gd")

const DRAG_START_DP  := 22.0   # finger travel off the button before a drag takes over
const LONG_PRESS_SEC := 0.5
const RADIAL_R       := 118.0  # canvas units from the finger to each option's centre
const RADIAL_BTN     := Vector2(132, 62)
const RADIAL_PICK_DP := 30.0   # lifting this far from the press point picks the option under it
const MORTAR_COST    := 60
const MORTAR_R       := 4.5
const GRENADE_R      := 3.5
const DEPLOY_R       := 8.0

var game: Node3D = null

# ── drag source state ──
var _src: String = ""           # "deploy:<kind>", "mortar", "grenade" or ""
var _src_btn: Control = null
var _start: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _aim: Vector3 = Vector3.INF
var _aim_ok: bool = false
var _ring: MeshInstance3D = null
var _ring_mat: StandardMaterial3D = null
var _body: MeshInstance3D = null   # deploy ghost

# ── long-press / radial state ──
var _lp_pos: Vector2 = Vector2.ZERO
var _lp_armed: bool = false
var _lp_t0: int = 0
var _holding: bool = false        # the current finger opened the radial and is still down
var _radial: Control = null
var _radial_center: Vector2 = Vector2.ZERO
var _radial_btns: Array = []      # Array of Button
var _hover: Button = null

func setup(g: Node3D) -> void:
	game = g

# ── helpers ──────────────────────────────────────────────────────────────────

func _dp(v: float) -> float:
	return game._touch.dp(v) if game._touch else v

func _hit(c: Control, pos: Vector2) -> bool:
	return c != null and is_instance_valid(c) and c.is_visible_in_tree() and c.get_global_rect().has_point(pos)

## A selected grenadier that can throw now (drag-to-aim and the radial use it).
func ready_grenadier() -> Unit:
	if game.sel_unit != null and is_instance_valid(game.sel_unit) and game.sel_unit.kind == "grenadier" \
			and game.sel_unit.hp > 0 and game.sel_unit.ability_cooldown <= 0.0 and not game.sel_unit.garrisoned:
		return game.sel_unit
	for u in game.sel_units:
		var su := u as Unit
		if su and is_instance_valid(su) and su.kind == "grenadier" and su.hp > 0 \
				and su.ability_cooldown <= 0.0 and not su.garrisoned:
			return su
	return null

func busy() -> bool:
	return _dragging or radial_open()

# ── drag from a button ───────────────────────────────────────────────────────

## Called when a press lands on the HUD. Remembers which drag source (if any) it hit.
func begin_press(pos: Vector2) -> void:
	_src = ""; _src_btn = null; _dragging = false; _start = pos
	for btn in game.deploy_panel.get_children():
		if btn is Button and btn.has_meta("kind") and _hit(btn, pos):
			_src = "deploy:" + str(btn.get_meta("kind")); _src_btn = btn; return
	if _hit(game._mortar_btn, pos):
		_src = "mortar"; _src_btn = game._mortar_btn; return
	if _hit(game._ability_btn, pos) and ready_grenadier() != null:
		_src = "grenade"; _src_btn = game._ability_btn

## Finger/mouse moved while pressed on the HUD. True while a drag is being handled.
func drag(pos: Vector2) -> bool:
	if _holding:
		_hover_at(pos); return true
	if _src == "": return false
	if not _dragging:
		if pos.distance_to(_start) < _dp(DRAG_START_DP) or _hit(_src_btn, pos): return false
		_dragging = true
		if _src_btn: _src_btn.modulate = Color(1.55, 1.55, 1.55)
		if _src.begins_with("deploy:"): game._set_deploy_zone(true)
		Input.vibrate_handheld(15)
		game._set_status(_drag_hint())
	_update_aim(pos)
	return true

## Finger/mouse lifted. True if a drag or the radial consumed it (no tap, no button press).
func release(pos: Vector2) -> bool:
	if _holding:
		_holding = false
		var b := _button_at(pos)
		if b != null and pos.distance_to(_radial_center) > _dp(RADIAL_PICK_DP):
			b.pressed.emit()
		elif pos.distance_to(_radial_center) > _dp(RADIAL_PICK_DP):
			close_radial()   # slid off into nothing: dismiss
		return true          # lifted in place: menu stays open for a tap
	if not _dragging:
		_src = ""; return false
	_update_aim(pos)
	var src := _src
	var aim := _aim
	var ok: bool = _aim_ok and not game._touch.point_over_hud(pos)
	_end_drag()
	if ok: _execute(src, aim)
	else: game._set_status("DRAG CANCELLED — RELEASE ON THE MAP")
	return true

func cancel_drag() -> void:
	if _dragging: _end_drag()
	_src = ""

func _end_drag() -> void:
	if _src_btn and is_instance_valid(_src_btn): _src_btn.modulate = Color(1, 1, 1)
	if _src.begins_with("deploy:"):
		if game.deploying_kind == "": game._set_deploy_zone(false)   # tap-to-deploy still armed: keep the zone
	_dragging = false; _src = ""; _src_btn = null
	if _ring: _ring.visible = false
	if _body: _body.visible = false

func _drag_hint() -> String:
	if _src == "mortar": return "MORTAR — RELEASE ON TARGET"
	if _src == "grenade": return "GRENADE — RELEASE ON TARGET"
	return "DEPLOY %s — RELEASE IN THE GREEN ZONE" % game.UNIT_DEFS[_src.substr(7)].name

func _update_aim(pos: Vector2) -> void:
	_ensure_ghost()
	var over_hud: bool = game._touch.point_over_hud(pos)
	var raw: Vector3 = game._ground_hit_raw(pos)
	if over_hud or raw == Vector3.INF or not game._on_board(raw):
		_aim = Vector3.INF; _aim_ok = false
		_ring.visible = false; _body.visible = false
		return
	_aim = Vector3(raw.x, 0.0, raw.z)
	var radius := 0.9
	var col := Color(1.0, 0.55, 0.1, 0.8)
	if _src.begins_with("deploy:"):
		var kind := _src.substr(7)
		var cost := int(game.UNIT_DEFS[kind].cost)
		_aim_ok = game.supplies >= cost and Vector2(_aim.x, _aim.z).distance_to(Vector2(game.HQ_X, game.HQ_Z)) <= DEPLOY_R \
			and absf(_aim.x) <= game.HALF - 0.5 and absf(_aim.z) <= game.HALF - 0.5
		col = Color(0.35, 1.0, 0.45, 0.8) if _aim_ok else Color(1.0, 0.3, 0.25, 0.8)
		_body.visible = true
		_body.position = Vector3(_aim.x, 0.55, _aim.z)
		(_body.get_surface_override_material(0) as StandardMaterial3D).albedo_color = Color(col.r, col.g, col.b, 0.45)
	elif _src == "mortar":
		radius = MORTAR_R
		_aim_ok = game.supplies >= MORTAR_COST
		col = Color(1.0, 0.35, 0.2, 0.8) if _aim_ok else Color(0.6, 0.6, 0.6, 0.6)
		_body.visible = false
	else:
		radius = GRENADE_R
		_aim_ok = ready_grenadier() != null
		_body.visible = false
	var tm := _ring.mesh as TorusMesh
	tm.outer_radius = radius; tm.inner_radius = radius - 0.22
	_ring_mat.albedo_color = col
	_ring.position = Vector3(_aim.x, 0.06, _aim.z)
	_ring.visible = true

func _ensure_ghost() -> void:
	if _ring != null: return
	var tm := TorusMesh.new()
	tm.rings = 4; tm.ring_segments = 32
	_ring = MeshInstance3D.new(); _ring.mesh = tm
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.no_depth_test = true
	_ring.set_surface_override_material(0, _ring_mat)
	_ring.visible = false
	game.add_child(_ring)
	var cm := CapsuleMesh.new()
	cm.radius = 0.28; cm.height = 1.1
	_body = MeshInstance3D.new(); _body.mesh = cm
	var bm := StandardMaterial3D.new()
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_body.set_surface_override_material(0, bm)
	_body.visible = false
	game.add_child(_body)

func _execute(src: String, aim: Vector3) -> void:
	if src.begins_with("deploy:"):
		game._do_deploy(src.substr(7), aim.x, aim.z)
	elif src == "mortar":
		game._mortar_mode = false
		game._fire_mortar(aim)
	elif src == "grenade":
		var g := ready_grenadier()
		if g != null:
			if game.cur_mode == "grenade": game.cur_mode = "none"
			game._touch.commanding = false
			game._fire_grenade(g, aim)

# ── long-press radial ────────────────────────────────────────────────────────

func arm_long_press(pos: Vector2) -> void:
	_lp_armed = true; _lp_pos = pos; _lp_t0 = Time.get_ticks_msec()

func cancel_long_press() -> void:
	_lp_armed = false

## The current finger opened the radial and is still down (game.gd must not pan or tap).
func holding() -> bool:
	return _holding

func radial_open() -> bool:
	return _radial != null and is_instance_valid(_radial)

func over_radial(pos: Vector2) -> bool:
	if not radial_open(): return false
	for b in _radial_btns:
		if _hit(b, pos): return true
	return false

func close_radial() -> void:
	if radial_open(): _radial.queue_free()
	_radial = null; _radial_btns.clear(); _hover = null; _holding = false

func _process(_delta: float) -> void:
	if game == null or not _lp_armed: return
	if not game.game_active or game.game_paused:
		_lp_armed = false; return
	if Time.get_ticks_msec() - _lp_t0 >= int(LONG_PRESS_SEC * 1000.0):
		_lp_armed = false
		if open_radial_at(_lp_pos): _holding = true

## Builds the option list for a long-press at pos and shows it. False if nothing to offer.
func open_radial_at(pos: Vector2) -> bool:
	if game._touch.fan_open(): game._touch.close_fan()
	var wp: Vector3 = game._ground_hit(pos)
	var cands: Array = game._touch.candidates(pos)
	var friend: Unit = null
	var foe: Unit = null
	for c in cands:
		var u := c.unit as Unit
		if u.team == "player" and friend == null: friend = u
		elif u.team == "enemy" and foe == null: foe = u
	var opts: Array = []   # [label, Callable, Color]
	var f_ability := func() -> void: game._use_ability()
	var f_hold := func() -> void: game._cmd_hold()
	var f_retreat := func() -> void: game._cmd_retreat()
	var f_engage := func() -> void: game._engage_selected()
	var f_advance := func() -> void:
		var dest: Vector3 = game._snap_to_cover(wp)
		game._issue_attack_move(dest)
		game._spawn_order_marker(dest, dest != wp)
	var f_move := func() -> void:
		game._issue_move_group(wp)
		game._spawn_order_marker(wp, false)
	var f_grenade := func() -> void:
		var g := ready_grenadier()
		if g:
			game._touch.commanding = false
			game._fire_grenade(g, wp)
	var f_mortar := func() -> void: game._fire_mortar(wp)
	var f_all := func() -> void: game._select_many(game._touch._player_units())
	if friend != null and (foe == null or game.sel_units.is_empty() or game.sel_units.has(friend)):
		if not game.sel_units.has(friend): game._select_unit(friend)
		var kind := friend.kind
		var f_kind := func() -> void: game._select_many(game._touch._player_units(kind))
		var ab: String = game._quickcast_label()
		if ab != "": opts.append([ab, f_ability, Color(0.4, 1.0, 0.5)])
		opts.append(["HOLD", f_hold, Color(0.8, 0.9, 1.0)])
		opts.append(["RETREAT", f_retreat, Color(1.0, 0.8, 0.2)])
		opts.append(["ALL %s" % game._unit_abbrev(kind), f_kind, Color(0.7, 1.0, 0.7)])
	elif not game.sel_units.is_empty() and wp != Vector3.ZERO:
		if foe != null: opts.append(["ENGAGE", f_engage, Color(1.0, 0.45, 0.4)])
		opts.append(["ADVANCE", f_advance, Color(0.7, 1.0, 0.7)])
		opts.append(["MOVE ONLY", f_move, Color(0.8, 0.9, 1.0)])
		if ready_grenadier() != null: opts.append(["GRENADE", f_grenade, Color(1.0, 0.6, 0.2)])
		if game.supplies >= MORTAR_COST: opts.append(["MORTAR", f_mortar, Color(1.0, 0.45, 0.25)])
	elif wp != Vector3.ZERO:
		if game.supplies >= MORTAR_COST: opts.append(["MORTAR", f_mortar, Color(1.0, 0.45, 0.25)])
		if not game._touch._player_units().is_empty(): opts.append(["SELECT ALL", f_all, Color(0.7, 1.0, 0.7)])
	if opts.is_empty(): return false
	_build_radial(pos, opts)
	return true

func _build_radial(pos: Vector2, opts: Array) -> void:
	close_radial()
	var hud: CanvasLayer = game.get_node("HUD")
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(root)
	_radial = root
	_radial_center = pos
	var vis: Vector2 = game.get_viewport().get_visible_rect().size
	# Centre marker under the finger
	var dot := Panel.new()
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.size = Vector2(22, 22); dot.position = pos - Vector2(11, 11)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.55); sb.set_corner_radius_all(11)
	dot.add_theme_stylebox_override("panel", sb)
	root.add_child(dot)
	var n := opts.size()
	for i in n:
		# Evenly round the finger, first option straight up
		var ang := -PI * 0.5 + TAU * float(i) / float(n)
		var ctr := pos + Vector2(cos(ang), sin(ang)) * RADIAL_R
		ctr.x = clampf(ctr.x, RADIAL_BTN.x * 0.5 + 4.0, vis.x - RADIAL_BTN.x * 0.5 - 4.0)
		ctr.y = clampf(ctr.y, RADIAL_BTN.y * 0.5 + 60.0, vis.y - RADIAL_BTN.y * 0.5 - 4.0)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = RADIAL_BTN
		b.size = RADIAL_BTN
		b.position = ctr - RADIAL_BTN * 0.5
		b.text = str(opts[i][0])
		b.add_theme_font_size_override("font_size", 18)
		b.add_theme_color_override("font_color", opts[i][2] as Color)
		var cb: Callable = opts[i][1]
		b.pressed.connect(func() -> void:
			close_radial()
			Sounds.play("click", -10.0)
			cb.call())
		root.add_child(b)
		_radial_btns.append(b)
	Input.vibrate_handheld(30)
	Sounds.play("click", -14.0)

func _button_at(pos: Vector2) -> Button:
	for b in _radial_btns:
		if _hit(b, pos): return b
	return null

func _hover_at(pos: Vector2) -> void:
	var b := _button_at(pos) if pos.distance_to(_radial_center) > _dp(RADIAL_PICK_DP) else null
	if b == _hover: return
	if _hover and is_instance_valid(_hover): _hover.modulate = Color(1, 1, 1)
	_hover = b
	if _hover:
		_hover.modulate = Color(1.6, 1.6, 1.3)
		Input.vibrate_handheld(10)
