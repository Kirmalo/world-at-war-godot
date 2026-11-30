extends Node
## Wave director, extracted from game.gd: wave timer/launch, endless-wave generation, spawn-edge
## selection, the "incoming" spawn-edge markers and the final-assault trigger.
## wave_num / wave_timer / _endless_mode / _final_assault stay on game.gd because the HUD,
## unit AI and endgame code read them directly.

# Preload forces unit.gd to compile before this script parses its type annotations
const Unit = preload("res://scripts/unit.gd")

# Mirrors of game.gd's world constants (asserted in setup() so they can't silently drift)
const TG    := 20
const TCELL := 2.0
const HALF  := 20.0
const HQ_X  := 16.0
const HQ_Z  := 16.0
const TILE_ROAD := 1

# Wave pacing: each enemy still alive when a wave launches pushes the NEXT wave back,
# so a defence that is behind gets breathing room instead of waves stacking up
const CARRYOVER_DELAY_PER_ENEMY := 3.0
const CARRYOVER_DELAY_MAX := 24.0
const FINAL_ASSAULT_DELAY := 20.0  # seconds after the last wave timer expires before stragglers rush the HQ
const INCOMING_WARN_SECS := 15.0   # show spawn-edge markers this long before a wave

var game: Node3D = null

var wave_cap: int = 0   # 0 = full WAVE_DEFS; set from main.campaign_wave_cap
var _wave_clear_notified: int = 0
var _incoming_markers: Array[Node3D] = []
var _markers_shown: bool = false

func setup(g: Node3D) -> void:
	game = g
	assert(TG == g.TG and TCELL == g.TCELL and HALF == g.HALF and HQ_X == g.HQ_X and HQ_Z == g.HQ_Z)
	assert(TILE_ROAD == g.TILE_ROAD)

func effective_wave_count() -> int:
	if wave_cap > 0:
		return mini(wave_cap, UnitDefs.WAVE_DEFS.size())
	return UnitDefs.WAVE_DEFS.size()

func update_wave(delta: float) -> void:
	var units: Array = game.units
	game.wave_timer -= delta
	var eff_waves := effective_wave_count()
	# Clear bonus: cap wait to 10s once the field is clear
	# In endless mode this applies every wave; in normal mode only while waves remain.
	var more_waves: bool = game._endless_mode or game.wave_num < eff_waves
	if game.wave_num > 0 and more_waves and game.wave_timer > 10.0:
		var has_enemies := false
		for u in units:
			var ue := u as Unit
			if ue != null and ue.team == "enemy" and ue.hp > 0:
				has_enemies = true; break
		if not has_enemies:
			game.wave_timer = 10.0
			if _wave_clear_notified < game.wave_num:
				_wave_clear_notified = game.wave_num
				game._flash_wave_clear(game.wave_num)
	if game.wave_timer <= 0.0 and more_waves:
		var leftover := 0
		for u in units:
			var ul := u as Unit
			if ul != null and ul.team == "enemy" and ul.hp > 0: leftover += 1
		_launch_wave()
		match (game._main().get("difficulty") as String):
			"easy": game.wave_timer = 60.0
			"hard": game.wave_timer = 40.0
			_:      game.wave_timer = 50.0
		game.wave_timer += minf(CARRYOVER_DELAY_MAX, float(leftover) * CARRYOVER_DELAY_PER_ENEMY)
	elif not game._endless_mode and game.wave_num >= eff_waves:
		# Normal/campaign: victory when last wave is cleared
		var enemies_left := units.filter(func(u): return (u as Unit) != null and (u as Unit).team == "enemy" and (u as Unit).hp > 0)
		if enemies_left.is_empty():
			game._show_endgame(true)
		elif not game._final_assault and game.wave_timer <= -FINAL_ASSAULT_DELAY:
			# Stragglers dug into bunkers would otherwise stall the last wave forever
			game._final_assault = true
			if game._autotest: print("AUTOTEST: final assault, %d enemies left" % enemies_left.size())
			game._set_status("FINAL ASSAULT — REMAINING ENEMIES ARE RUSHING THE HQ!", game.STATUS_CRITICAL)
			Sounds.play("wave_alarm", 0.0)

func _find_road_near(wx: float, wz: float, max_r: int = 5) -> Vector3:
	var tmap: Array = game.tmap
	var col0 := clampi(int((wx + HALF) / TCELL), 0, TG - 1)
	var row0 := clampi(int((wz + HALF) / TCELL), 0, TG - 1)
	for radius in range(0, max_r + 1):
		for dr in range(-radius, radius + 1):
			for dc in range(-radius, radius + 1):
				if radius > 0 and abs(dr) != radius and abs(dc) != radius: continue
				var r := row0 + dr; var c := col0 + dc
				if r < 0 or r >= TG or c < 0 or c >= TG: continue
				if tmap[r][c] == TILE_ROAD:
					return Vector3(game._tx(c), 0.0, game._tz(r))
	return Vector3(wx, 0.0, wz)

func _gen_endless_wave(w: int) -> Array:
	# Generates an escalating wave for wave index w (0-based) beyond WAVE_DEFS.
	# overflow=0 → 5 units / 30% elite; each overflow adds 2 units and +7% elites.
	var rng: RandomNumberGenerator = game._rng
	var overflow := w - UnitDefs.WAVE_DEFS.size()
	var count    := 5 + overflow * 2
	var elite    := minf(0.80, 0.30 + overflow * 0.07)
	var kinds    := ["e_mg", "e_gren", "e_sniper"]
	if overflow >= 1: kinds.append("e_heavy")
	var result: Array = []
	for _i in count:
		result.append(kinds[rng.randi() % kinds.size()] if rng.randf() < elite else "soldier")
	return result

## How many spawn edges wave number `wn` (1-based) attacks from.
func _edge_count_for(wn: int) -> int:
	return mini(1 + (wn - 1) / 2, 4)

## Representative on-board point for each spawn edge (matches _wave_spawn_pos).
func _edge_marker_pos(edge: int) -> Vector3:
	match edge:
		0: return Vector3(-HQ_X, 0.0, -HQ_Z)
		1: return Vector3(0.0, 0.0, -HALF + 2.0)
		2: return Vector3(-HALF + 2.0, 0.0, 0.0)
		_: return Vector3(HALF - 2.0, 0.0, 0.0)

func build_incoming_markers() -> void:
	for edge in 4:
		var root := Node3D.new()
		root.position = _edge_marker_pos(edge)
		root.visible = false
		# Downward-pointing red arrow hovering over the spawn edge (a Label3D here never
		# rendered under the fog overlay; a mesh with the same material path as the ring does)
		var arrow_m := PrismMesh.new()
		arrow_m.size = Vector3(3.0, 3.0, 0.35)
		# Billboarding discards node rotation/negative scale, so bake the flip into the mesh
		var flipped := ArrayMesh.new()
		var arrs := arrow_m.get_mesh_arrays()
		var verts: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
		for vi in verts.size():
			verts[vi].y = -verts[vi].y
		arrs[Mesh.ARRAY_VERTEX] = verts
		flipped.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrs)
		var arrow_mat := StandardMaterial3D.new()
		arrow_mat.albedo_color = Color(1.0, 0.22, 0.15, 0.95)
		arrow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		arrow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		arrow_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED   # full billboard: no foreshortening from the top-down camera
		arrow_mat.disable_fog = true
		arrow_mat.no_depth_test = true
		arrow_mat.render_priority = 127
		arrow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED   # flipped vertices reverse the winding
		var arrow := MeshInstance3D.new(); arrow.mesh = flipped
		arrow.set_surface_override_material(0, arrow_mat)
		arrow.position = Vector3(0.0, 3.2, 0.0)
		arrow.name = "Arrow"
		root.add_child(arrow)
		var ring_m := TorusMesh.new()
		ring_m.inner_radius = 2.2; ring_m.outer_radius = 2.6; ring_m.ring_segments = 32
		var ring_mat := StandardMaterial3D.new()
		ring_mat.albedo_color = Color(1.0, 0.22, 0.15, 0.7)
		ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring_mat.disable_fog = true
		ring_mat.no_depth_test = true
		ring_mat.render_priority = 127
		var ring := MeshInstance3D.new(); ring.mesh = ring_m
		ring.set_surface_override_material(0, ring_mat)
		ring.position.y = 0.6   # just above the fog-of-war plane (y=0.5)
		root.add_child(ring)
		game.add_child(root)
		_incoming_markers.append(root)

func update_incoming_markers() -> void:
	if _incoming_markers.is_empty(): return
	var more: bool = game._endless_mode or game.wave_num < effective_wave_count()
	var show: bool = game.game_active and more and game.wave_timer <= INCOMING_WARN_SECS
	var next_edges := _edge_count_for(game.wave_num + 1)
	if game._autotest and show != _markers_shown:
		print("AUTOTEST: incoming markers %s (next wave %d, %d edge(s))" % ["ON" if show else "OFF", game.wave_num + 1, next_edges])
	_markers_shown = show
	var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.008)
	for edge in _incoming_markers.size():
		var m := _incoming_markers[edge]
		m.visible = show and edge < next_edges
		if m.visible:
			var arrow := m.get_node("Arrow") as MeshInstance3D
			arrow.position.y = 3.2 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
			arrow.scale = Vector3.ONE * pulse

func _launch_wave() -> void:
	var rng: RandomNumberGenerator = game._rng
	var wave_defs: Array = UnitDefs.WAVE_DEFS
	var w: int = game.wave_num  # capture before increment for generation + scaling
	var base_kinds: Array
	if game._endless_mode and w >= wave_defs.size():
		base_kinds = _gen_endless_wave(w)
	else:
		base_kinds = wave_defs[w].duplicate()
	game.wave_num += 1
	var wave_num: int = game.wave_num
	# Wave variance: randomly add or remove one soldier (skip for generated endless waves)
	var diff := game._main().get("difficulty") as String
	if not (game._endless_mode and w >= wave_defs.size()):
		var variance: int = rng.randi_range(-1, 1)
		if diff == "easy":   variance -= 1
		elif diff == "hard": variance += 1
		if variance > 0:
			base_kinds.append("soldier")
		elif variance < 0 and base_kinds.size() > 2:
			base_kinds.remove_at(rng.randi() % base_kinds.size())
	Sounds.play("wave_alarm", 0.0)
	game._set_status("ENEMY ADVANCE — WAVE %d INCOMING!" % wave_num, game.STATUS_CRITICAL)
	game._flash_wave_banner(wave_num)
	if game._autotest: print("AUTOTEST: wave %d launched (%d units, kinds=%s)" % [wave_num, base_kinds.size(), str(base_kinds)])
	# Later waves attack from more edges: wave 1-2 = 1, 3-4 = 2, 5+ = 4
	var edge_count: int = _edge_count_for(wave_num)
	# Endless: +10% HP per overflow wave beyond the 5 base waves
	var endless_scale := 1.0
	if game._endless_mode and w >= wave_defs.size():
		endless_scale = 1.0 + float(w - wave_defs.size()) * 0.10
	for i in base_kinds.size():
		var edge_idx: int = i % edge_count
		var sp := _wave_spawn_pos(edge_idx)
		var u: Unit = game.spawn_unit(str(base_kinds[i]), "enemy", sp.x, sp.z)
		if u != null:
			u.spawn_edge = edge_idx
			# Difficulty + endless HP scaling
			var hp_scale := endless_scale
			if diff == "easy":   hp_scale *= 0.75
			elif diff == "hard": hp_scale *= 1.25
			if hp_scale != 1.0:
				u.hp = maxi(1, int(float(u.hp) * hp_scale))
				u.hp_max = u.hp
			game._unit_flanks[u] = rng.randf_range(-0.55, 0.55)

func _wave_spawn_pos(edge: int) -> Vector3:
	var rng: RandomNumberGenerator = game._rng
	var j: float = (rng.randf() - 0.5) * 14.0
	match edge:
		0: return _find_road_near(-HQ_X + (rng.randf()-0.5)*8.0, -HQ_Z + (rng.randf()-0.5)*8.0)  # NW corner
		1: return _find_road_near(j, -HALF + 1.0 + rng.randf()*3.0)                               # North edge
		2: return _find_road_near(-HALF + 1.0 + rng.randf()*3.0, j)                               # West edge
		_: return _find_road_near(HALF  - 1.0 - rng.randf()*3.0, j)                               # East edge
