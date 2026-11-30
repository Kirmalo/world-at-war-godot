extends Control

# secrets.gd is git-ignored. Copy scripts/secrets.gd.example → scripts/secrets.gd
# and fill in your Mapbox token before running. Without it, sat/map fetches are skipped.
var _mapbox_key: String = ""
func _get_mapbox_key() -> String:
	if _mapbox_key.is_empty():
		var s = load("res://scripts/secrets.gd")
		if s != null and s.get_script_constant_map().has("MAPBOX"):
			_mapbox_key = str(s.get_script_constant_map()["MAPBOX"])
		else:
			_mapbox_key = ProjectSettings.get_setting("mapbox/api_key", "")
	return _mapbox_key

const REAL_HALF := 100.0   # metres from centre to edge — 200 × 200 m battlefield
const TG        := 20

@onready var status_label : Label       = $VBox/StatusLabel
@onready var progress_bar : ProgressBar = $VBox/ProgressBar
@onready var sat_preview  : TextureRect = $VBox/SatPreview
@onready var http_sat     : HTTPRequest = $HTTPImg
@onready var http_osm     : HTTPRequest = $HTTPGemini

var _clat: float
var _clon: float
var _road_geoms: Array = []
var _bld_geoms:  Array = []

# Live feedback while Overpass is slow (first visit to a location can take a minute)
# Overpass servers, tried in order. Each gets its own timeout so one slow
# server can't eat the whole wait; the main one gets a little longer.
const OSM_ENDPOINTS := [
	{"name": "overpass-api.de",       "url": "https://overpass-api.de/api/interpreter",          "timeout": 40.0},
	{"name": "overpass.kumi.systems", "url": "https://overpass.kumi.systems/api/interpreter",    "timeout": 25.0},
	{"name": "overpass.private.coffee", "url": "https://overpass.private.coffee/api/interpreter", "timeout": 25.0},
]
# Maps fetched once by tools/fetch_maps.py for the preset cities; shipped in the APK.
const BUNDLED_DIR := "res://data/maps/"
# A user cache older than this is refreshed from the network, but still used
# if every server fails.
const CACHE_MAX_AGE_S := 30 * 24 * 3600
var _osm_wait: float = -1.0     # < 0 = not waiting; counts across all servers
var _osm_query: String = ""
var _mirror_idx: int = 0
var _stale_elements: Array = []

func _process(delta: float) -> void:
	if _osm_wait < 0.0: return
	_osm_wait += delta
	# Creep the bar from 30% toward 68% so it never looks frozen
	progress_bar.value = 30.0 + 38.0 * (1.0 - exp(-_osm_wait / 20.0))
	var server: String = OSM_ENDPOINTS[_mirror_idx].name if _mirror_idx < OSM_ENDPOINTS.size() else ""
	var hint := "\n(FIRST VISIT CAN TAKE UP TO A MINUTE)" if _osm_wait > 6.0 else ""
	_set_status("READING OPENSTREETMAP DATA... %ds\nSERVER %d/%d: %s%s"
		% [int(_osm_wait), _mirror_idx + 1, OSM_ENDPOINTS.size(), server.to_upper(), hint])

## Debug builds: `-- --osm-offline` points every server at an unreachable host,
## to test the bundled / cached / fallback paths without touching the network.
func _osm_offline() -> bool:
	return OS.is_debug_build() and "--osm-offline" in OS.get_cmdline_user_args()

func _ready() -> void:
	progress_bar.value = 0
	var main := _main()
	_clat = main.active_lat
	_clon = main.active_lon
	_ensure_cache_dir()
	http_sat.timeout = 15.0
	http_sat.request_completed.connect(_on_sat_done)
	http_osm.request_completed.connect(_on_osm_done)
	var key := _get_mapbox_key()
	if key.is_empty():
		# No satellite imagery, but the streets come from OSM, not Mapbox.
		_load_osm()
		return
	_set_status("FETCHING SATELLITE PREVIEW...")
	var url := ("https://api.mapbox.com/styles/v1/mapbox/satellite-v9/static/%.6f,%.6f,17,0/600x600?access_token=%s"
		% [_clon, _clat, key])
	http_sat.request(url)

# ── Cache helpers ─────────────────────────────────────────────────

func _cache_key() -> String:
	return "%.4f_%.4f" % [_clat, _clon]

func _cache_dir() -> String:
	return "user://map_cache/"

func _ensure_cache_dir() -> void:
	DirAccess.make_dir_recursive_absolute(_cache_dir())

func _osm_cache_path() -> String:
	return _cache_dir() + _cache_key() + ".json"

func _sat_cache_path() -> String:
	return _cache_dir() + _cache_key() + ".sat"

# ── Satellite preview ─────────────────────────────────────────────

func _on_sat_done(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if result == OK and code == 200:
		var img := Image.new()
		if img.load_jpg_from_buffer(body) == OK:
			sat_preview.texture = ImageTexture.create_from_image(img)
	progress_bar.value = 30

	_load_osm()

# ── OSM sources: bundled → user cache → network (with mirrors) ────

func _load_osm() -> void:
	progress_bar.value = maxf(progress_bar.value, 30.0)
	# 1. Shipped with the game (preset cities)
	var bundled := _read_elements(BUNDLED_DIR + _cache_key() + ".json")
	if not bundled.is_empty():
		_set_status("LOADING BUNDLED MAP DATA...")
		_process_osm(bundled, "BUNDLED")
		return
	# 2. User cache. A corrupt or empty file counts as missing and is removed.
	var osm_path := _osm_cache_path()
	if FileAccess.file_exists(osm_path):
		var cached := _read_elements(osm_path)
		if cached.is_empty():
			DirAccess.remove_absolute(osm_path)
		else:
			var age := Time.get_unix_time_from_system() - FileAccess.get_modified_time(osm_path)
			if age < CACHE_MAX_AGE_S:
				_set_status("LOADING MAP DATA FROM CACHE...")
				_process_osm(cached, "CACHED")
				return
			_stale_elements = cached   # refresh, but keep as a safety net
	# 3. Network
	_set_status("READING OPENSTREETMAP DATA...")
	_fetch_osm()

## Returns the "elements" array of a saved Overpass response, or [] if the
## file is missing, unreadable, not JSON, or has no elements.
func _read_elements(path: String) -> Array:
	if not FileAccess.file_exists(path): return []
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null: return []
	var text := f.get_as_text()
	f.close()
	return _parse_elements(text)

func _parse_elements(text: String) -> Array:
	var json := JSON.new()
	if text.is_empty() or json.parse(text) != OK: return []
	var data = json.get_data()
	if typeof(data) != TYPE_DICTIONARY: return []
	var els = data.get("elements", [])
	return els if typeof(els) == TYPE_ARRAY else []

func _fetch_osm() -> void:
	var cos_lat := cos(deg_to_rad(_clat))
	var dlat    := REAL_HALF / 111000.0
	var dlon    := REAL_HALF / (111000.0 * maxf(cos_lat, 0.0001))
	var s       := _clat - dlat;  var n := _clat + dlat
	var w       := _clon - dlon;  var e := _clon + dlon
	var bb      := "%.6f,%.6f,%.6f,%.6f" % [s, w, n, e]
	var q := (
		"[out:json][timeout:25];("
		+ "way[building](%s);" % bb
		+ "way[highway](%s);" % bb
		+ "way[natural=water](%s);" % bb
		+ "way[waterway](%s);" % bb
		+ "way[landuse=park](%s);" % bb
		+ "way[landuse=forest](%s);" % bb
		+ "way[natural=wood](%s);" % bb
		+ "way[leisure=park](%s);" % bb
		+ ");out geom;")
	_osm_query = q
	_osm_wait = 0.0
	_mirror_idx = 0
	_try_mirror()

func _try_mirror() -> void:
	var ep: Dictionary = OSM_ENDPOINTS[_mirror_idx]
	var base: String = "https://osm-offline.invalid/api/interpreter" if _osm_offline() else ep.url
	http_osm.cancel_request()
	http_osm.timeout = ep.timeout
	# POST, as Overpass recommends: busy servers reject long GET queries with 502.
	var err := http_osm.request(base, PackedStringArray([
			"Content-Type: application/x-www-form-urlencoded",
			"User-Agent: WorldAtWar/1.0 (Godot)"]),
		HTTPClient.METHOD_POST, "data=" + _osm_query.uri_encode())
	if err != OK:
		_on_osm_done(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())

func _on_osm_done(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	var server: String = OSM_ENDPOINTS[_mirror_idx].name
	var why := ""
	var elements: Array = []
	if result == HTTPRequest.RESULT_TIMEOUT:
		why = "TIMED OUT"
	elif result != OK or code != 200:
		why = "UNAVAILABLE (RESULT %d, CODE %d)" % [result, code]
	else:
		var body_str := body.get_string_from_utf8()
		elements = _parse_elements(body_str)
		if elements.is_empty():
			# Overpass reports load/timeout problems as a 200 with a "remark"
			# and no elements; a truly empty spot has no remark.
			if body_str.contains("\"remark\"") or not body_str.contains("\"elements\""):
				why = "BAD RESPONSE"
			else:
				_osm_wait = -1.0
				_fallback("NO OSM DATA FOR THIS LOCATION")
				return
	if why != "":
		print("GENERATION: overpass %s %s" % [server, why])
		_mirror_idx += 1
		if _mirror_idx < OSM_ENDPOINTS.size():
			_try_mirror.call_deferred()
			return
		_osm_wait = -1.0
		if not _stale_elements.is_empty():
			_process_osm(_stale_elements, "OFFLINE — OLDER CACHE")
			return
		_fallback("OPENSTREETMAP SERVERS UNREACHABLE")
		return
	_osm_wait = -1.0
	# Only a good, non-empty response is worth caching.
	var f := FileAccess.open(_osm_cache_path(), FileAccess.WRITE)
	if f:
		f.store_string(body.get_string_from_utf8())
		f.close()
	_process_osm(elements, "" if _mirror_idx == 0 else "VIA " + server.to_upper())

# ── OSM processing (shared between network and cache paths) ───────

## `source` is "" for a fresh download, else a tag like "BUNDLED" / "CACHED".
func _process_osm(elements: Array, source: String) -> void:
	progress_bar.value = 70
	_set_status("PLACING BUILDINGS AND ROADS...")
	print("GENERATION: osm source=", source if source != "" else "NETWORK", " ways=", elements.size())
	if elements.is_empty():
		_fallback("NO OSM DATA FOR THIS LOCATION — PROCEDURAL MAP")
		return
	var grid := _rasterize(elements)
	var hits := 0
	for row in grid:
		for cell in row:
			if cell != "GRASS": hits += 1
	if hits < 4:
		_fallback("SPARSE OSM DATA — PROCEDURAL MAP")
		return
	var road_n := 0; var bld_n := 0
	for row in grid:
		for cell in row:
			if cell == "ROAD":     road_n += 1
			elif cell == "BUILDING": bld_n += 1
	if road_n == 0 and bld_n == 0:
		_fallback("EMPTY OSM GRID — PROCEDURAL MAP")
		return
	_main().ai_tile_grid  = grid
	_main().using_ai_map  = true
	_main().osm_roads     = _road_geoms
	_main().osm_buildings = _bld_geoms
	var src := " (%s)" % source if source != "" else ""
	_set_status("MAPPED%s: %d BUILDINGS · %d ROAD TILES — FETCHING GROUND TEXTURE..." % [src, bld_n, road_n])
	progress_bar.value = 85

	# Check satellite ground texture cache
	var sat_path := _sat_cache_path()
	if FileAccess.file_exists(sat_path):
		_set_status("LOADING SATELLITE FROM CACHE...")
		var sf := FileAccess.open(sat_path, FileAccess.READ)
		_main().sat_image_data = sf.get_buffer(sf.get_length())
		sf.close()
		progress_bar.value = 100
		_set_status("MAP READY — LAUNCHING" + src)
		_launch()
	else:
		_fetch_sat_ground()

# ── Rasterisation ─────────────────────────────────────────────────
# Pass order matters: later passes overwrite earlier ones.
# green space < water < buildings < roads

func _rasterize(elements: Array) -> Array:
	_road_geoms.clear()
	_bld_geoms.clear()
	var grid: Array = []
	for _r in TG:
		var row: Array = []; for _c in TG: row.append("GRASS")
		grid.append(row)

	# 1. Green space
	for el in elements:
		if el.get("type") != "way": continue
		var tags: Dictionary = el.get("tags", {})
		var luse: String = tags.get("landuse", "")
		var nat:  String = tags.get("natural", "")
		var lei:  String = tags.get("leisure", "")
		if nat == "wood" or lei == "park" or luse in ["forest","park","grass","meadow","recreation_ground","village_green"]:
			_fill_poly(grid, _geom_to_cells(el.get("geometry", [])), "TREE")

	# 2. Water
	for el in elements:
		if el.get("type") != "way": continue
		var tags: Dictionary = el.get("tags", {})
		if tags.get("natural","") == "water" or tags.has("waterway"):
			_fill_poly(grid, _geom_to_cells(el.get("geometry", [])), "WATER")

	# 3. Buildings (fill polygon + collect footprint for 3D extrusion)
	for el in elements:
		if el.get("type") != "way": continue
		var tags: Dictionary = el.get("tags", {})
		if tags.has("building"):
			var geom: Array = el.get("geometry", [])
			_fill_poly(grid, _geom_to_cells(geom), "BUILDING")
			if geom.size() >= 3:
				var h_str: String = str(tags.get("height", "0")).split(" ")[0]
				_bld_geoms.append({
					"geom":   geom,
					"levels": int(float(str(tags.get("building:levels", "0")))),
					"height": float(h_str) if h_str.is_valid_float() else 0.0,
					"type":   str(tags.get("building", "yes"))
				})

	# 4. Roads (polyline with width, drawn last so they cut through buildings)
	for el in elements:
		if el.get("type") != "way": continue
		var tags: Dictionary = el.get("tags", {})
		var hw: String = tags.get("highway", "")
		if hw == "" or hw in ["footway","path","cycleway","steps","track","bridleway"]:
			continue
		var w := 2 if hw in ["motorway","trunk","primary","secondary","pedestrian"] else 1
		var geom: Array = el.get("geometry", [])
		if geom.size() >= 2:
			_road_geoms.append({"geom": geom, "width": w})
		var cells := _geom_to_cells(geom)
		for i in range(cells.size() - 1):
			_draw_line(grid, cells[i].x, cells[i].y, cells[i+1].x, cells[i+1].y, "ROAD", w)

	return grid

func _geom_to_cells(geom: Array) -> Array:
	var cells: Array = []
	var cos_lat := cos(deg_to_rad(_clat))
	for pt in geom:
		var lat: float = float(pt.get("lat", 0.0))
		var lon: float = float(pt.get("lon", 0.0))
		var dy  := (lat - _clat) * 111000.0
		var dx  := (lon - _clon) * 111000.0 * cos_lat
		var nc  := (dx / REAL_HALF + 1.0) * 0.5
		var nr  := (-dy / REAL_HALF + 1.0) * 0.5
		var col := clampi(int(nc * TG), 0, TG - 1)
		var row := clampi(int(nr * TG), 0, TG - 1)
		cells.append(Vector2i(col, row))
	return cells

func _fill_poly(grid: Array, verts: Array, label: String) -> void:
	if verts.size() < 3: return
	var min_r := TG; var max_r := 0; var min_c := TG; var max_c := 0
	for v in verts:
		min_r = mini(min_r, v.y); max_r = maxi(max_r, v.y)
		min_c = mini(min_c, v.x); max_c = maxi(max_c, v.x)
	for r in range(clampi(min_r, 0, TG - 1), clampi(max_r + 1, 0, TG)):
		for c in range(clampi(min_c, 0, TG - 1), clampi(max_c + 1, 0, TG)):
			if _pip(c, r, verts):
				grid[r][c] = label

func _pip(px: int, py: int, poly: Array) -> bool:
	var inside := false; var n := poly.size(); var j := n - 1
	for i in n:
		var xi := float(poly[i].x); var yi := float(poly[i].y)
		var xj := float(poly[j].x); var yj := float(poly[j].y)
		if (yi > float(py)) != (yj > float(py)):
			if float(px) < (xj - xi) * (float(py) - yi) / (yj - yi) + xi:
				inside = !inside
		j = i
	return inside

func _draw_line(grid: Array, c0: int, r0: int, c1: int, r1: int, label: String, width: int) -> void:
	var dc: int = abs(c1 - c0); var dr: int = abs(r1 - r0)
	var sc: int = 1 if c1 > c0 else (-1 if c1 < c0 else 0)
	var sr: int = 1 if r1 > r0 else (-1 if r1 < r0 else 0)
	if sc == 0 and sr == 0:
		_mark(grid, r0, c0, label, width); return
	var err: int = dc - dr
	while true:
		_mark(grid, r0, c0, label, width)
		if c0 == c1 and r0 == r1: break
		var e2: int = 2 * err
		if e2 >= -dr: err -= dr; c0 += sc
		if e2 <= dc:  err += dc; r0 += sr

func _mark(grid: Array, r: int, c: int, label: String, half_w: int) -> void:
	for dr in range(-half_w / 2, half_w / 2 + 1):
		for dc in range(-half_w / 2, half_w / 2 + 1):
			var rr := r + dr; var cc := c + dc
			if rr >= 0 and rr < TG and cc >= 0 and cc < TG:
				grid[rr][cc] = label

# ── Satellite ground texture ──────────────────────────────────────

func _fetch_sat_ground() -> void:
	if _get_mapbox_key().is_empty():
		progress_bar.value = 100
		_set_status("MAP READY — LAUNCHING (NO SATELLITE KEY)")
		_launch()
		return
	var cos_lat := cos(deg_to_rad(_clat))
	var dlat    := REAL_HALF / 111000.0
	var dlon    := REAL_HALF / (111000.0 * maxf(cos_lat, 0.0001))
	var s := _clat - dlat;  var n := _clat + dlat
	var w := _clon - dlon;  var e := _clon + dlon
	var url := ("https://api.mapbox.com/styles/v1/mapbox/satellite-v9/static/[%.6f,%.6f,%.6f,%.6f]/1024x1024?access_token=%s"
		% [w, s, e, n, _get_mapbox_key()])
	var req := HTTPRequest.new()
	add_child(req)
	req.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		if result == OK and code == 200:
			_main().sat_image_data = body
			# Save satellite to cache for next visit
			var sf := FileAccess.open(_sat_cache_path(), FileAccess.WRITE)
			if sf:
				sf.store_buffer(body)
				sf.close()
		req.queue_free()
		progress_bar.value = 100
		_set_status("MAP READY — LAUNCHING")
		_launch()
	)
	req.request(url)

# ── Helpers ───────────────────────────────────────────────────────

func _fallback(msg: String) -> void:
	_main().ai_tile_grid = []
	_main().using_ai_map = false
	# Never fall back silently: say plainly that this is not the real city,
	# and hold the note long enough to read.
	_set_status(msg + "\nREAL STREETS UNAVAILABLE — USING A GENERATED CITY")
	print("GENERATION: fallback — ", msg)
	progress_bar.value = 100
	_launch(2.5)

func _launch(delay: float = 0.8) -> void:
	await get_tree().create_timer(delay).timeout
	_main().show_game()

func _set_status(msg: String) -> void:
	status_label.text = msg

func _main() -> Node:
	return get_tree().root.get_node("Main")
