extends SceneTree
## Dev check of the map loading paths, without the menus.
##   godot --path . -s res://tools/gen_test.gd -- --lat=51.5074 --lon=-0.1278 [--osm-offline] [--clear-cache]
## Prints GENTEST: lines (source, real map or fallback) and quits when the game scene starts.

var _main: Node
var _t := 0.0

func _initialize() -> void:
	var lat := 51.5074
	var lon := -0.1278
	var clear := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lat="): lat = float(a.substr(6))
		elif a.begins_with("--lon="): lon = float(a.substr(6))
		elif a == "--clear-cache": clear = true
	if clear:
		DirAccess.remove_absolute("user://map_cache/%.4f_%.4f.json" % [lat, lon])
	_main = load("res://scenes/main.tscn").instantiate()
	_main.name = "Main"
	root.add_child.call_deferred(_main)
	await process_frame
	await process_frame
	_main.active_lat = lat
	_main.active_lon = lon
	_main.show_generation()

func _process(delta: float) -> bool:
	_t += delta
	if _main == null or not _main.is_inside_tree(): return false
	for c in _main.get_children():
		if c.scene_file_path.ends_with("game.tscn"):
			print("GENTEST: done real_map=%s ways_roads=%d buildings=%d cached_file=%s t=%.1fs" % [
				_main.using_ai_map, _main.osm_roads.size(), _main.osm_buildings.size(),
				FileAccess.file_exists("user://map_cache/%.4f_%.4f.json" % [_main.active_lat, _main.active_lon]), _t])
			return true
	if _t > 150.0:
		print("GENTEST: timeout")
		return true
	return false
