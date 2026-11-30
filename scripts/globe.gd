extends Control

var _mapbox_key: String = ""
func _get_mapbox_key() -> String:
	if _mapbox_key.is_empty():
		var s = load("res://scripts/secrets.gd")
		if s != null and s.get_script_constant_map().has("MAPBOX"):
			_mapbox_key = str(s.get_script_constant_map()["MAPBOX"])
		else:
			_mapbox_key = ProjectSettings.get_setting("mapbox/api_key", "")
	return _mapbox_key

const LOCATIONS := [
	{"name": "New York, NY",       "lat": 40.7128,  "lon": -74.0060},
	{"name": "Chicago, IL",        "lat": 41.8781,  "lon": -87.6298},
	{"name": "London, UK",         "lat": 51.5074,  "lon": -0.1278},
	{"name": "Tokyo, Japan",       "lat": 35.6762,  "lon": 139.6503},
	{"name": "Sydney, Australia",  "lat": -33.8688, "lon": 151.2093},
	{"name": "Paris, France",      "lat": 48.8566,  "lon": 2.3522},
	{"name": "Dubai, UAE",         "lat": 25.2048,  "lon": 55.2708},
	{"name": "Moscow, Russia",     "lat": 55.7558,  "lon": 37.6173},
	{"name": "Kyiv, Ukraine",      "lat": 50.4501,  "lon": 30.5234},
	{"name": "Berlin, Germany",    "lat": 52.5200,  "lon": 13.4050},
	{"name": "Fallujah, Iraq",     "lat": 33.3500,  "lon": 43.7833},
	{"name": "Stalingrad, Russia", "lat": 48.7080,  "lon": 44.5133},
]

var _locs: Array = []
var _last_search: String = ""
var _check_lat: float = 0.0
var _check_lon: float = 0.0
var _campaign_city_select: bool = false  # true when opened for campaign home-city pick

@onready var location_list:  ItemList = $VBox/LocationList
@onready var search_edit:    LineEdit = $VBox/SearchBox/SearchEdit
@onready var subtitle_label: Label   = $VBox/Subtitle
@onready var coords_label:   Label   = $VBox/CoordsLabel
@onready var check_label:   Label    = $VBox/CheckLabel
@onready var sat_preview:   TextureRect = $VBox/SatPreview
@onready var generate_btn:  Button   = $VBox/GenerateBtn
@onready var http:          HTTPRequest = $HTTPRequest
@onready var http_check:    HTTPRequest = $HTTPCheck

func _ready() -> void:
	_locs = LOCATIONS.duplicate(true)
	_populate_list()
	http_check.request_completed.connect(_on_check_done)
	location_list.select(0)
	_on_location_selected(0)
	search_edit.text_submitted.connect(_on_search)
	$VBox/SearchBox/SearchBtn.pressed.connect(func()->void: _on_search(search_edit.text))
	location_list.item_selected.connect(_on_location_selected)
	generate_btn.pressed.connect(func()->void: Sounds.play("click"); _on_generate())
	$VBox/QuitBtn.pressed.connect(func()->void: get_tree().quit())
	http.request_completed.connect(_on_geocode_done)
	_style_generate_btn()
	_pulse_generate_btn()
	_setup_difficulty_btns()
	_setup_time_btns()
	_setup_endless_btn()
	_setup_campaign_btn()
	_setup_scores_btn()
	_fit_short_screen()
	# If we arrived here because main.gd wants a campaign city selection,
	# update the UI to show a campaign-confirm button instead of Generate.
	if has_meta("campaign_city_select") and bool(get_meta("campaign_city_select")):
		_enter_campaign_city_select_mode()

func _style_generate_btn() -> void:
	var norm := StyleBoxFlat.new()
	norm.bg_color = Color(0.04, 0.12, 0.04, 0.95)
	norm.border_color = Color(0.20, 0.65, 0.22, 1.0)
	norm.set_border_width_all(2); norm.border_width_left = 5
	norm.set_corner_radius_all(4)
	norm.content_margin_left = 24; norm.content_margin_right = 24
	norm.content_margin_top = 16; norm.content_margin_bottom = 16
	var hov := StyleBoxFlat.new()
	hov.bg_color = Color(0.06, 0.20, 0.06, 0.98)
	hov.border_color = Color(0.30, 1.00, 0.43, 1.0)
	hov.set_border_width_all(2); hov.border_width_left = 5
	hov.set_corner_radius_all(4)
	hov.content_margin_left = 24; hov.content_margin_right = 24
	hov.content_margin_top = 16; hov.content_margin_bottom = 16
	generate_btn.add_theme_stylebox_override("normal", norm)
	generate_btn.add_theme_stylebox_override("hover",  hov)
	generate_btn.add_theme_stylebox_override("pressed", hov)
	generate_btn.add_theme_color_override("font_color",       Color(0.30, 1.00, 0.43))
	generate_btn.add_theme_color_override("font_hover_color", Color(0.50, 1.00, 0.60))
	generate_btn.focus_mode = Control.FOCUS_NONE

func _pulse_generate_btn() -> void:
	var tw := create_tween().set_loops()
	tw.tween_property(generate_btn, "modulate", Color(1.18, 1.18, 1.18), 0.9).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(generate_btn, "modulate", Color(1.00, 1.00, 1.00), 0.9).set_ease(Tween.EASE_IN_OUT)

func _load_scores() -> Dictionary:
	if not FileAccess.file_exists("user://scores.json"): return {}
	var f := FileAccess.open("user://scores.json", FileAccess.READ)
	if f == null: return {}
	var j := JSON.new()
	var result := j.parse(f.get_as_text())
	f.close()
	if result != OK: return {}
	var d = j.get_data()
	return d if d is Dictionary else {}

func _populate_list() -> void:
	location_list.clear()
	var scores := _load_scores()
	for loc in _locs:
		var key := "%.4f_%.4f" % [float(loc.lat), float(loc.lon)]
		var sc: Dictionary = scores.get(key, {})
		var label := str(loc.name)
		if not sc.is_empty():
			var best_waves: int = int(sc.get("best_waves", 0))
			var kills: int      = int(sc.get("kills", 0))
			var wins: int       = int(sc.get("victories", 0))
			var star := "★" if wins > 0 else "◆"
			var best_pts: int   = int(sc.get("best_score", 0))
			label += "  %s W%d | %d KIA" % [star, best_waves, kills]
			if best_pts > 0: label += " | %d PTS" % best_pts
		location_list.add_item(label)

func _on_location_selected(idx: int) -> void:
	if idx >= _locs.size(): return
	var loc: Dictionary = _locs[idx]
	var main := _main()
	main.active_lat  = float(loc.lat)
	main.active_lon  = float(loc.lon)
	main.active_name = str(loc.name)
	subtitle_label.text = "BATTLEFIELD: %s" % str(loc.name).to_upper()
	subtitle_label.add_theme_color_override("font_color", Color(0.30, 1.00, 0.43))
	coords_label.text = "LAT %.4f  LON %.4f" % [loc.lat, loc.lon]
	_load_sat_preview(float(loc.lat), float(loc.lon))
	_check_osm(float(loc.lat), float(loc.lon))

func _load_sat_preview(lat: float, lon: float) -> void:
	var url := "https://api.mapbox.com/styles/v1/mapbox/satellite-v9/static/%.6f,%.6f,15,0/400x200?access_token=%s" % [lon, lat, _get_mapbox_key()]
	var img_req := HTTPRequest.new()
	add_child(img_req)
	img_req.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		if result == OK and code == 200:
			var img := Image.new()
			if img.load_jpg_from_buffer(body) == OK:
				sat_preview.texture = ImageTexture.create_from_image(img)
		img_req.queue_free()
	)
	img_req.request(url)

# ── OSM validation ────────────────────────────────────────────

func _check_osm(lat: float, lon: float) -> void:
	_check_lat = lat
	_check_lon = lon
	http_check.cancel_request()
	# Shipped with the game, or generated here before: no need to ask Overpass
	if FileAccess.file_exists("res://data/maps/%.4f_%.4f.json" % [lat, lon]):
		check_label.add_theme_color_override("font_color", Color(0.30, 1.00, 0.43))
		check_label.text = "MAP DATA BUNDLED — READY"
		generate_btn.disabled = false
		return
	if FileAccess.file_exists("user://map_cache/%.4f_%.4f.json" % [lat, lon]):
		check_label.add_theme_color_override("font_color", Color(0.30, 1.00, 0.43))
		check_label.text = "MAP DATA CACHED — READY"
		generate_btn.disabled = false
		return
	# Keep the button usable while checking: generation has its own fallback,
	# and a slow Overpass used to lock the screen for 10+ seconds.
	generate_btn.disabled = false
	check_label.add_theme_color_override("font_color", Color(0.65, 0.65, 0.35))
	check_label.text = "CHECKING LOCATION DATA..."
	http_check.timeout = 8.0
	var cos_lat := cos(deg_to_rad(lat))
	var dlat    := 100.0 / 111000.0
	var dlon    := 100.0 / (111000.0 * maxf(cos_lat, 0.0001))
	var bb      := "%.6f,%.6f,%.6f,%.6f" % [lat - dlat, lon - dlon, lat + dlat, lon + dlon]
	var q       := "[out:json][timeout:10];(way[building](%s);way[highway](%s););out count;" % [bb, bb]
	http_check.request("https://overpass-api.de/api/interpreter?data=" + q.uri_encode())

func _on_check_done(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	var main := _main()
	# Discard if user already moved to a different location
	if absf(main.active_lat - _check_lat) > 0.00001 or absf(main.active_lon - _check_lon) > 0.00001:
		return
	if result != OK or code != 200:
		# Network issue — allow anyway; generation.gd has its own fallback
		check_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.4))
		check_label.text = "LOCATION CHECK UNAVAILABLE"
		generate_btn.disabled = false
		return
	var json := JSON.new()
	if json.parse(body.get_string_from_utf8()) != OK:
		generate_btn.disabled = false
		return
	var data: Dictionary = json.get_data()
	var total := 0
	for el in data.get("elements", []):
		if el.get("type") == "count":
			total = int(str(el.get("tags", {}).get("total", "0")))
	if total == 0:
		check_label.add_theme_color_override("font_color", Color(1.0, 0.30, 0.18))
		check_label.text = "NO MAP DATA — IN OCEAN OR WILDERNESS"
		generate_btn.disabled = true
	elif total < 5:
		check_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.18))
		check_label.text = "VERY SPARSE — RURAL AREA (%d FEATURES)" % total
		generate_btn.disabled = false
	else:
		check_label.add_theme_color_override("font_color", Color(0.30, 1.00, 0.43))
		check_label.text = "%d MAP FEATURES FOUND" % total
		generate_btn.disabled = false

# ── Search ────────────────────────────────────────────────────

func _on_search(query: String) -> void:
	if query.is_empty(): return
	_last_search = query
	search_edit.editable = false
	var url := "https://api.mapbox.com/geocoding/v5/mapbox.places/%s.json?access_token=%s&limit=1" % [query.uri_encode(), _get_mapbox_key()]
	http.request(url)

func _on_geocode_done(_result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	search_edit.editable = true
	if code != 200: return
	var json := JSON.new()
	if json.parse(body.get_string_from_utf8()) != OK: return
	var data: Dictionary = json.get_data()
	var features: Array = data.get("features", [])
	if features.is_empty(): return
	var feat: Dictionary = features[0]
	var center: Array = feat.get("center", [0.0, 0.0])
	var new_loc := {
		"name": feat.get("place_name", _last_search),
		"lat":  float(center[1]),
		"lon":  float(center[0])
	}
	_locs.append(new_loc)
	_populate_list()
	var idx := _locs.size() - 1
	location_list.select(idx)
	_on_location_selected(idx)
	search_edit.clear()

func _setup_difficulty_btns() -> void:
	var diffs := ["easy", "normal", "hard"]
	var btns  := [$VBox/DiffRow/EasyBtn, $VBox/DiffRow/NormalBtn, $VBox/DiffRow/HardBtn]
	var mn    := _main()
	for i in diffs.size():
		var d: String = diffs[i]
		var b: Button = btns[i] as Button
		b.pressed.connect(func()->void:
			Sounds.play("click", -8.0)
			mn.difficulty = d
			_refresh_diff_btns(btns, diffs, d)
		)
	_refresh_diff_btns(btns, diffs, mn.difficulty)

func _refresh_diff_btns(btns: Array, diffs: Array, active: String) -> void:
	for i in btns.size():
		var b := btns[i] as Button
		b.modulate = Color(1.4, 1.4, 1.4) if diffs[i] == active else Color(0.6, 0.6, 0.6)

func _setup_time_btns() -> void:
	var times := ["day", "dusk", "night"]
	var btns  := [$VBox/TimeRow/DayBtn, $VBox/TimeRow/DuskBtn, $VBox/TimeRow/NightBtn]
	var mn    := _main()
	for i in times.size():
		var t: String = times[i]
		var b: Button = btns[i] as Button
		b.pressed.connect(func()->void:
			Sounds.play("click", -8.0)
			mn.time_of_day = t
			_refresh_time_btns(btns, times, t)
		)
	_refresh_time_btns(btns, times, mn.time_of_day)

func _refresh_time_btns(btns: Array, times: Array, active: String) -> void:
	for i in btns.size():
		var b := btns[i] as Button
		b.modulate = Color(1.4, 1.4, 1.4) if times[i] == active else Color(0.6, 0.6, 0.6)

func _setup_endless_btn() -> void:
	var mn := _main()
	var row := HBoxContainer.new()
	row.name = "EndlessRow"
	row.add_theme_constant_override("separation", 12)

	var lbl := Label.new()
	lbl.text = "MODE:"
	lbl.add_theme_font_size_override("font_size", 17)
	lbl.add_theme_color_override("font_color", Color(0.55, 0.75, 0.55))
	lbl.custom_minimum_size = Vector2(100, 0)
	lbl.vertical_alignment  = VERTICAL_ALIGNMENT_CENTER
	row.add_child(lbl)

	var btn := Button.new()
	btn.name = "EndlessBtn"
	btn.text = "∞  ENDLESS"
	btn.add_theme_font_size_override("font_size", 17)
	btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(func()->void:
		Sounds.play("click", -8.0)
		mn.endless_mode = not bool(mn.get("endless_mode"))
		_refresh_endless_btn(btn, bool(mn.get("endless_mode")))
	)
	row.add_child(btn)

	# Insert into VBox directly before GenerateBtn
	var vbox := $VBox as VBoxContainer
	vbox.add_child(row)
	vbox.move_child(row, generate_btn.get_index())

	_refresh_endless_btn(btn, bool(mn.get("endless_mode")))

func _refresh_endless_btn(btn: Button, active: bool) -> void:
	btn.modulate = Color(1.8, 1.2, 0.4) if active else Color(0.6, 0.6, 0.6)

func _on_generate() -> void:
	if _campaign_city_select:
		_on_confirm_campaign_city()
	else:
		_main().show_generation()

## Landscape phones with enlarged UI have ~900 px of height; the menu needs ~1050.
## Shrink the two tall widgets and the spacing so GENERATE stays on screen.
func _fit_short_screen() -> void:
	if get_viewport_rect().size.y >= 1050.0: return
	($VBox as VBoxContainer).add_theme_constant_override("separation", 6)
	location_list.custom_minimum_size.y = 150
	sat_preview.custom_minimum_size.y   = 70

# ── HIGH SCORES ───────────────────────────────────────────────────────────────

func _setup_scores_btn() -> void:
	var btn := Button.new()
	btn.name = "ScoresBtn"
	btn.text = "★  HIGH SCORES"
	btn.custom_minimum_size = Vector2(0, 40)
	btn.add_theme_font_size_override("font_size", 18)
	btn.add_theme_color_override("font_color", Color(0.85, 0.85, 0.55))
	btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(func()->void: Sounds.play("click"); _show_high_scores())
	var vbox := $VBox as VBoxContainer
	vbox.add_child(btn)
	vbox.move_child(btn, $VBox/QuitBtn.get_index())   # just above EXIT GAME

## Name for a scores.json key: stored name, else a matching preset, else the raw key.
func _score_display_name(key: String, sc: Dictionary) -> String:
	var n := str(sc.get("name", ""))
	if not n.is_empty(): return n
	for loc in _locs:
		if "%.4f_%.4f" % [float(loc.lat), float(loc.lon)] == key: return str(loc.name)
	return key

func _show_high_scores() -> void:
	var scores := _load_scores()
	var rows: Array = []
	for key in scores:
		var sc = scores[key]
		if not sc is Dictionary: continue
		rows.append({
			"name":  _score_display_name(str(key), sc),
			"score": int(sc.get("best_score", 0)),
			"waves": int(sc.get("best_waves", 0)),
			"kills": int(sc.get("kills", 0)),
			"wins":  int(sc.get("victories", 0)),
		})
	rows.sort_custom(func(a, b): return int(a.score) > int(b.score) if a.score != b.score else int(a.waves) > int(b.waves))

	var overlay := ColorRect.new()
	overlay.color = Color(0.02, 0.04, 0.03, 0.985)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(720, 0)
	box.offset_left = -360; box.offset_right = 360
	box.offset_top = -300;  box.offset_bottom = 300
	box.add_theme_constant_override("separation", 10)
	overlay.add_child(box)

	var title := Label.new()
	title.text = "HIGH SCORES"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(0.30, 1.0, 0.43))
	box.add_child(title)

	if rows.is_empty():
		var empty := Label.new()
		empty.text = "No battles recorded yet.\nPick a city and hold the line."
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_font_size_override("font_size", 20)
		empty.add_theme_color_override("font_color", Color(0.55, 0.68, 0.55))
		box.add_child(empty)
	else:
		var grid := GridContainer.new()
		grid.columns = 5
		grid.add_theme_constant_override("h_separation", 40)
		grid.add_theme_constant_override("v_separation", 8)
		box.add_child(grid)
		var add_cell := func(text: String, col: Color, right: bool, expand: bool) -> void:
			var l := Label.new()
			l.text = text
			l.add_theme_font_size_override("font_size", 20)
			l.add_theme_color_override("font_color", col)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
			if expand: l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(l)
		var head := Color(0.30, 1.0, 0.43)
		for h in [["#", false, false], ["BATTLEFIELD", false, true], ["SCORE", true, false], ["BEST WAVE", true, false], ["WINS", true, false]]:
			add_cell.call(str(h[0]), head, bool(h[1]), bool(h[2]))
		for i in mini(rows.size(), 15):
			var r: Dictionary = rows[i]
			var col := Color(1.0, 0.84, 0.37) if i == 0 else (Color(0.91, 0.91, 0.91) if i < 3 else Color(0.66, 0.72, 0.66))
			add_cell.call(str(i + 1), col, false, false)
			add_cell.call(str(r.name), col, false, true)
			add_cell.call(str(int(r.score)), col, true, false)
			add_cell.call(str(int(r.waves)), col, true, false)
			add_cell.call(str(int(r.wins)), col, true, false)

	var close := Button.new()
	close.text = "CLOSE"
	close.custom_minimum_size = Vector2(0, 48)
	close.add_theme_font_size_override("font_size", 20)
	close.pressed.connect(func()->void: Sounds.play("click"); overlay.queue_free())
	box.add_child(close)

# ── CAMPAIGN BUTTON + CITY-SELECT MODE ────────────────────────────────────────

func _setup_campaign_btn() -> void:
	var btn := $VBox/CampaignBtn as Button
	if btn == null: return
	# Style similar to generate_btn but with a different accent
	var norm := StyleBoxFlat.new()
	norm.bg_color = Color(0.10, 0.06, 0.02, 0.95)
	norm.border_color = Color(0.85, 0.60, 0.18, 1.0)
	norm.set_border_width_all(2); norm.border_width_left = 5
	norm.set_corner_radius_all(4)
	norm.content_margin_left = 24; norm.content_margin_right = 24
	norm.content_margin_top = 10; norm.content_margin_bottom = 10
	var hov := norm.duplicate() as StyleBoxFlat
	hov.bg_color     = Color(0.16, 0.10, 0.03, 0.98)
	hov.border_color = Color(1.00, 0.80, 0.25, 1.0)
	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover",  hov)
	btn.add_theme_stylebox_override("pressed", hov)
	btn.add_theme_color_override("font_color",       Color(0.90, 0.70, 0.22))
	btn.add_theme_color_override("font_hover_color", Color(1.00, 0.85, 0.35))
	btn.focus_mode = Control.FOCUS_NONE
	_update_campaign_btn_label(btn)
	btn.pressed.connect(func()->void: Sounds.play("click"); _main().show_campaign_start())

func _update_campaign_btn_label(btn: Button) -> void:
	if Campaign.prologue_done:
		btn.text = "🌍  WORLD THEATER"
	elif Campaign.in_campaign:
		var idx: int = Campaign.current_mission
		btn.text = "⚔  RESUME CAMPAIGN  (MISSION %d/5)" % (idx + 1)
	else:
		btn.text = "⚔  CAMPAIGN MODE"

## Called when globe was opened specifically for campaign home-city selection.
func _enter_campaign_city_select_mode() -> void:
	_campaign_city_select = true
	# Relabel the generate button — pressed signal already routes through _on_generate()
	# which now checks _campaign_city_select and calls _on_confirm_campaign_city().
	generate_btn.text = "⚔  BEGIN CAMPAIGN HERE"
	generate_btn.add_theme_color_override("font_color",       Color(0.90, 0.68, 0.20))
	generate_btn.add_theme_color_override("font_hover_color", Color(1.00, 0.82, 0.30))
	subtitle_label.text = "CHOOSE YOUR HOME CITY — THIS WILL BE YOUR FIRST BATTLE"
	subtitle_label.add_theme_color_override("font_color", Color(0.90, 0.70, 0.22))
	# Hide the campaign button so only the confirm button is shown
	var campaign_btn := $VBox/CampaignBtn as Button
	if campaign_btn:
		campaign_btn.visible = false

func _on_confirm_campaign_city() -> void:
	var mn := _main()
	# Find the canonical LOCATIONS index by matching lat/lon
	var city_idx := 0
	for i in LOCATIONS.size():
		var loc: Dictionary = LOCATIONS[i]
		if absf(float(loc.lat) - mn.active_lat) < 0.001 and \
		   absf(float(loc.lon) - mn.active_lon) < 0.001:
			city_idx = i
			break
	mn.campaign_begin_with_city(city_idx, mn.active_name, mn.active_lat, mn.active_lon)

func _main() -> Node:
	return get_tree().root.get_node("Main")
