extends RefCounted
## Grid A* pathfinding and per-frame path following, extracted from game.gd.
## Squad-move state (_squad_speed/_squad_dest) is shared with the formation code, so it
## stays on game.gd and is reached through the `game` back-reference.

# Preload forces unit.gd to compile before this script parses its type annotations
const Unit = preload("res://scripts/unit.gd")

# Mirrors of game.gd's world constants (asserted in setup() so they can't silently drift)
const TG    := 20
const TCELL := 2.0
const HALF  := 20.0
const TILE_ROAD     := 1
const TILE_BUILDING := 2
const TILE_TREE     := 3
const TILE_WATER    := 4

var game: Node3D = null

# A* path cache — tilemap never changes post-generation so paths are permanent
var _path_cache: Dictionary = {}

func setup(g: Node3D) -> void:
	game = g
	assert(TG == g.TG and TCELL == g.TCELL and HALF == g.HALF)
	assert(TILE_ROAD == g.TILE_ROAD and TILE_BUILDING == g.TILE_BUILDING and TILE_TREE == g.TILE_TREE and TILE_WATER == g.TILE_WATER)

func is_passable(r: int, c: int) -> bool:
	if r < 0 or r >= TG or c < 0 or c >= TG: return false
	return game.tmap[r][c] != TILE_BUILDING and game.tmap[r][c] != TILE_WATER

func nearest_passable(r: int, c: int) -> Vector2i:
	if is_passable(r, c): return Vector2i(r, c)
	for rad in range(1, 6):
		for dr in range(-rad, rad+1):
			for dc in range(-rad, rad+1):
				if absi(dr) != rad and absi(dc) != rad: continue
				var nr: int = r+dr; var nc: int = c+dc
				if is_passable(nr, nc): return Vector2i(nr, nc)
	return Vector2i(clampi(r,0,TG-1), clampi(c,0,TG-1))

func _heur(r1: int, c1: int, r2: int, c2: int) -> float:
	return absf(float(r1-r2)) + absf(float(c1-c2))

func find_path(from_world: Vector3, to_world: Vector3) -> Array:
	var fpr := nearest_passable(clampi(int((from_world.z + HALF) / TCELL), 0, TG-1),
								 clampi(int((from_world.x + HALF) / TCELL), 0, TG-1))
	var fr: int = fpr.x; var fc: int = fpr.y
	var tp := nearest_passable(int((to_world.z + HALF) / TCELL), int((to_world.x + HALF) / TCELL))
	var tr: int = tp.x; var tc: int = tp.y
	if fr == tr and fc == tc: return [to_world]
	# Cache by tile-pair key — tilemap is static after generation, so paths never stale
	var cache_key := Vector2i(fr * TG + fc, tr * TG + tc)
	if _path_cache.has(cache_key):
		return (_path_cache[cache_key] as Array).duplicate()
	var sk: int = fr*TG+fc; var goal_key: int = tr*TG+tc
	var open_set: Array = [[_heur(fr,fc,tr,tc), 0.0, fr, fc]]
	var g_cost:  Dictionary = {sk: 0.0}
	var par_map: Dictionary = {}
	var closed:  Dictionary = {}
	var found: bool = false
	while not open_set.is_empty():
		var bi: int = 0
		for i in range(1, open_set.size()):
			if open_set[i][0] < open_set[bi][0]: bi = i
		var node = open_set[bi]; open_set.remove_at(bi)
		var nr: int = int(node[2]); var nc: int = int(node[3])
		var key: int = nr*TG+nc
		if closed.has(key): continue
		closed[key] = true
		if key == goal_key: found = true; break
		for off in [[1,0],[-1,0],[0,1],[0,-1],[1,1],[1,-1],[-1,1],[-1,-1]]:
			var nnr: int = nr+int(off[0]); var nnc: int = nc+int(off[1])
			if not is_passable(nnr, nnc): continue
			var nk: int = nnr*TG+nnc
			if closed.has(nk): continue
			var diagonal: bool = int(off[0]) != 0 and int(off[1]) != 0
			var step: float = 1.414 if diagonal else 1.0
			if diagonal:
				var cn1: bool = is_passable(nr + int(off[0]), nc)
				var cn2: bool = is_passable(nr, nc + int(off[1]))
				if not cn1 or not cn2:
					step *= 3.0  # heavily penalise corner-cutting past a building
			match game.tmap[nnr][nnc]:
				TILE_ROAD: step *= 0.5   # strongly prefer roads
				TILE_TREE: step *= 1.4   # slow through vegetation
			var ng: float = float(g_cost.get(key, 0.0)) + step
			if not g_cost.has(nk) or ng < float(g_cost.get(nk, INF)):
				g_cost[nk] = ng; par_map[nk] = key
				open_set.append([ng + _heur(nnr,nnc,tr,tc), ng, nnr, nnc])
	if not found:
		# Return the closest reachable tile found so far instead of a blocked position
		var best_key: int = -1; var best_dist: float = INF
		for k in closed:
			var kr: int = int(k) / TG; var kc: int = int(k) % TG
			var d := _heur(kr, kc, tr, tc)
			if d < best_dist: best_dist = d; best_key = int(k)
		if best_key >= 0:
			return [Vector3(game._tx(best_key % TG), 0.0, game._tz(best_key / TG))]
		return [to_world]
	var path_keys: Array = []
	var cur: int = goal_key
	while cur != sk and par_map.has(cur):
		path_keys.push_front(cur); cur = int(par_map[cur])
	var waypoints: Array = []
	for pk in path_keys:
		var pki: int = int(pk)
		waypoints.append(Vector3(game._tx(pki % TG), 0.0, game._tz(pki / TG)))
	# Final waypoint: use exact click pos only if that tile is passable, otherwise use snapped goal
	var fw_r := clampi(int((to_world.z + HALF) / TCELL), 0, TG-1)
	var fw_c := clampi(int((to_world.x + HALF) / TCELL), 0, TG-1)
	if is_passable(fw_r, fw_c):
		waypoints.append(Vector3(to_world.x, 0.0, to_world.z))
	else:
		waypoints.append(Vector3(game._tx(tc), 0.0, game._tz(tr)))
	# Store in cache (duplicate so callers can mutate their own copy)
	_path_cache[cache_key] = waypoints.duplicate()
	return waypoints

func move_with_path(u: Unit, dest: Vector3) -> void:
	u.attack_move = false
	u.garrison_pending = Vector2i(-1, -1)
	game._squad_speed.erase(u)
	game._squad_dest.erase(u)
	var wp := find_path(u.global_position, dest)
	u.path = wp; u.path_idx = 0; u.state = Unit.State.MOVING

func step_path(u: Unit, delta: float) -> void:
	var spd: float = game._squad_speed.get(u, u.speed) if game._squad_speed.has(u) else u.speed
	if u.path.is_empty() or u.path_idx >= u.path.size():
		# Squad move: walk the short distance from the shared wp to the individual formation slot
		if game._squad_dest.has(u):
			var slot: Vector3 = game._squad_dest[u]; slot.y = 0.0
			var here2 := u.global_position; here2.y = 0.0
			if here2.distance_to(slot) > 0.25:
				var d2 := (slot - here2).normalized()
				var next2 := here2 + d2 * spd * delta
				var snr := clampi(int((next2.z + HALF) / TCELL), 0, TG-1)
				var snc := clampi(int((next2.x + HALF) / TCELL), 0, TG-1)
				if is_passable(snr, snc):
					u.position = Vector3(next2.x, 0.0, next2.z)
					u.rotation.y = atan2(d2.x, d2.z)
				else:
					game._squad_speed.erase(u); game._squad_dest.erase(u)
				return
			game._squad_speed.erase(u); game._squad_dest.erase(u)
		u.state = Unit.State.HOLDING; return
	var wp: Vector3 = u.path[u.path_idx]
	wp.y = 0.0
	var here := u.global_position; here.y = 0.0
	var dist: float = here.distance_to(wp)
	if dist < 0.22:
		u.path_idx += 1
		if u.path_idx >= u.path.size(): u.state = Unit.State.HOLDING
		return
	var dir: Vector3 = (wp - here).normalized()
	u.position += dir * spd * delta
	u.position.y = 0.0
	u.rotation.y = atan2(dir.x, dir.z)
