extends Node
## Dev-only UI/campaign check. Run: godot --path . -- --uitest
## Debug builds only (wired from main.gd). Backs up and restores the player's
## campaign.json and scores.json, prints UITEST: lines, saves screenshots to
## user://uitest_*.png, then quits.

const CAMPAIGN_PATH := "user://campaign.json"
const SCORES_PATH   := "user://scores.json"

var _main: Node
var _backups: Dictionary = {}
var _fails := 0

func run(main: Node) -> void:
	_main = main
	_backup(CAMPAIGN_PATH); _backup(SCORES_PATH)
	_test_star_roundtrip()
	_test_adjacency_symmetric()
	await _shot_brief_loss()
	await _shot_high_scores()
	_restore(CAMPAIGN_PATH); _restore(SCORES_PATH)
	print("UITEST: DONE fails=%d" % _fails)
	get_tree().quit()

func _check(ok: bool, what: String) -> void:
	print("UITEST: %s %s" % ["PASS" if ok else "FAIL", what])
	if not ok: _fails += 1

# ── Logic checks ─────────────────────────────────────────────────

func _test_star_roundtrip() -> void:
	var c := Campaign
	var saved_stars: Dictionary = c.world_stars.duplicate()
	c.world_stars = {3: 2, 7: 3}
	c._save_state()
	c.world_stars = {}
	c._load_state()
	_check(c.get_city_stars(3) == 2 and c.get_city_stars(7) == 3,
		"stars survive save/load (got %d,%d)" % [c.get_city_stars(3), c.get_city_stars(7)])
	c.world_stars = saved_stars

func _test_adjacency_symmetric() -> void:
	var bad: Array = []
	for a in CampaignData.WORLD_ADJACENCY:
		for b in CampaignData.WORLD_ADJACENCY[a]:
			if not (a in CampaignData.WORLD_ADJACENCY.get(int(b), [])):
				bad.append("%d->%d" % [a, b])
	_check(bad.is_empty(), "city links are two-way %s" % str(bad))

# ── Screenshots ──────────────────────────────────────────────────

func _shot_brief_loss() -> void:
	var node: Control = _main.campaign_brief_scene.instantiate()
	var retried := [false]
	node.setup_post("MISSION 02  —  GHOST TOWN", "DEBRIEF",
		[{"speaker": "hq", "text": "We lost the district. But the cell is intact."}],
		false, func()->void: pass, func()->void: retried[0] = true)
	_main.add_child(node)
	await _frames(40)
	_check(node._retry_btn.visible, "retry button shown on loss debrief")
	node._retry_btn.pressed.emit()
	_check(retried[0], "retry button calls the retry callback")
	_save_shot("uitest_brief_loss.png")
	node.queue_free()
	await _frames(2)

func _shot_high_scores() -> void:
	var f := FileAccess.open(SCORES_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({
		"40.7128_-74.0060": {"name": "New York, NY", "best_score": 1840, "best_waves": 5, "kills": 36, "victories": 2},
		"51.5074_-0.1278":  {"best_score": 920, "best_waves": 3, "kills": 18, "victories": 0},
	}))
	f.close()
	var g: Control = _main.globe_scene.instantiate()
	_main.add_child(g)
	await _frames(20)
	g._show_high_scores()
	await _frames(20)
	_save_shot("uitest_high_scores.png")
	g.queue_free()
	await _frames(2)

func _frames(n: int) -> void:
	for _i in n: await get_tree().process_frame

func _save_shot(file_name: String) -> void:
	var img := get_viewport().get_texture().get_image()
	var path := "user://" + file_name
	img.save_png(path)
	print("UITEST: SHOT %s" % ProjectSettings.globalize_path(path))

# ── Backup ───────────────────────────────────────────────────────

func _backup(path: String) -> void:
	_backups[path] = FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else null

func _restore(path: String) -> void:
	var v = _backups.get(path)
	if v == null:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	else:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(str(v)); f.close()
