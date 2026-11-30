extends Node
## Fog of war + minimap, extracted from game.gd. Reaches shared state (units, tmap,
## capture_points, cam_target, cam_zoom) through the `game` back-reference.

# Preload forces unit.gd to compile before this script parses its type annotations
const Unit = preload("res://scripts/unit.gd")
const _SHADER_FOG := preload("res://shaders/fog.gdshader")

# Mirrors of game.gd's world constants (asserted in setup() so they can't silently drift)
const TG    := 20
const TCELL := 2.0
const HALF  := 20.0
const HQ_X  := 16.0
const HQ_Z  := 16.0
const TILE_ROAD     := 1
const TILE_BUILDING := 2
const TILE_TREE     := 3
const TILE_WATER    := 4
const TILE_PARK     := 5

const VISION_R      := 5   # default vision radius in tmap tiles
const VISION_R_SNIP := 9   # sniper vision
const MM_SIZE   := 180.0
const MM_MARGIN := 14.0

var game: Node3D = null

# Fog of war
var fog:      Array          = []
var _fog_mesh: MeshInstance3D = null
var _fog_img:  Image          = null
var _fog_tex:  ImageTexture   = null

# Minimap
var _mm_cp_dots:  Array       = []    # ColorRect dots for CP ownership on minimap
var _mm_layer:    CanvasLayer = null
var _mm_panel:    Control     = null
var _mm_cam_rect: ColorRect   = null
var _mm_dots:     Dictionary  = {}

func setup(g: Node3D) -> void:
	game = g
	assert(TG == g.TG and TCELL == g.TCELL and HALF == g.HALF and HQ_X == g.HQ_X and HQ_Z == g.HQ_Z)
	assert(TILE_ROAD == g.TILE_ROAD and TILE_BUILDING == g.TILE_BUILDING and TILE_TREE == g.TILE_TREE \
		and TILE_WATER == g.TILE_WATER and TILE_PARK == g.TILE_PARK)

# ── MINIMAP ───────────────────────────────────────────────────

func build_minimap() -> void:
	_mm_layer = CanvasLayer.new(); _mm_layer.layer = 8; game.add_child(_mm_layer)
	_mm_panel = Control.new()
	_mm_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_mm_panel.offset_left   = -(MM_SIZE + MM_MARGIN)
	_mm_panel.offset_top    = -(MM_SIZE + MM_MARGIN)
	_mm_panel.offset_right  = -MM_MARGIN
	_mm_panel.offset_bottom = -MM_MARGIN
	_mm_panel.mouse_filter  = Control.MOUSE_FILTER_STOP
	_mm_panel.gui_input.connect(_on_minimap_click)
	_mm_layer.add_child(_mm_panel)
	# Dark border panel
	var border := Panel.new()
	border.set_anchors_preset(Control.PRESET_FULL_RECT)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ps := StyleBoxFlat.new()
	ps.bg_color     = Color(0.04, 0.08, 0.04, 0.85)
	ps.border_color = Color(0.22, 0.50, 0.22, 0.88)
	ps.set_border_width_all(2); ps.set_corner_radius_all(3)
	border.add_theme_stylebox_override("panel", ps)
	_mm_panel.add_child(border)
	# Terrain texture
	var tr := TextureRect.new()
	tr.texture = _build_minimap_texture()
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mm_panel.add_child(tr)
	# Camera viewport rect
	_mm_cam_rect = ColorRect.new()
	_mm_cam_rect.color = Color(1.0, 1.0, 1.0, 0.18)
	_mm_cam_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mm_panel.add_child(_mm_cam_rect)
	# CP dots (dynamic — colored by owner, updated each frame)
	_mm_cp_dots.clear()
	for cp in game.capture_points:
		var dot := ColorRect.new()
		dot.size = Vector2(8.0, 8.0)
		dot.color = Color(0.95, 0.85, 0.10)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mp := _mm_w2s(Vector3(float(cp.x), 0.0, float(cp.z)))
		dot.position = mp - dot.size * 0.5
		_mm_panel.add_child(dot)
		_mm_cp_dots.append(dot)

func _build_minimap_texture() -> ImageTexture:
	var tmap: Array = game.tmap
	var img := Image.create(TG, TG, false, Image.FORMAT_RGB8)
	for r in TG:
		for c in TG:
			var col: Color
			match tmap[r][c]:
				TILE_ROAD:     col = Color(0.24, 0.24, 0.24)
				TILE_BUILDING: col = Color(0.48, 0.44, 0.38)
				TILE_TREE:     col = Color(0.10, 0.26, 0.07)
				TILE_WATER:    col = Color(0.08, 0.20, 0.40)
				TILE_PARK:     col = Color(0.14, 0.32, 0.10)
				_:             col = Color(0.12, 0.16, 0.09)
			img.set_pixel(c, r, col)
	# Mark HQ zones
	for dr in range(-1, 2):
		for dc in range(-1, 2):
			img.set_pixel(clampi(18+dc,0,TG-1), clampi(18+dr,0,TG-1), Color(0.28, 1.0, 0.43))
			img.set_pixel(clampi(2+dc,0,TG-1),  clampi(2+dr,0,TG-1),  Color(1.0, 0.22, 0.15))
	# Mark capture points
	for cp_v in UnitDefs.CP_DEFS:
		var cc: int = clampi(int((float(cp_v.x) + HALF) / TCELL), 0, TG-1)
		var cr: int = clampi(int((float(cp_v.y) + HALF) / TCELL), 0, TG-1)
		img.set_pixel(cc, cr, Color(0.95, 0.85, 0.10))
	return ImageTexture.create_from_image(img)

func update_minimap() -> void:
	if _mm_panel == null: return
	for u in _mm_dots:
		var unit := u as Unit
		var dot  := _mm_dots[u] as ColorRect
		if unit == null or dot == null: continue
		var mp := _mm_w2s(unit.global_position)
		dot.position = mp - dot.size * 0.5
	if _mm_cam_rect:
		var cam_target: Vector3 = game._cam.target
		var cam_zoom: float = game._cam.zoom
		var ctr   := _mm_w2s(Vector3(cam_target.x, 0.0, cam_target.z))
		var ppw   := MM_SIZE / (HALF * 2.0)
		var vw    := cam_zoom * ppw * 1.25
		var vh    := vw * 0.58
		_mm_cam_rect.size     = Vector2(vw, vh)
		_mm_cam_rect.position = ctr - _mm_cam_rect.size * 0.5
	# Update CP dot colors to reflect current ownership
	var capture_points: Array = game.capture_points
	for i in _mm_cp_dots.size():
		if i >= capture_points.size(): break
		var dot := _mm_cp_dots[i] as ColorRect
		if dot == null: continue
		var cp_owner: String = str(capture_points[i].owner)
		match cp_owner:
			"player": dot.color = Color(0.28, 1.0, 0.43)
			"enemy":  dot.color = Color(1.0, 0.22, 0.15)
			_:        dot.color = Color(0.95, 0.85, 0.10)

func add_mm_dot(u: Unit) -> void:
	if _mm_panel == null: return
	var dot := ColorRect.new()
	dot.size         = Vector2(5.0, 5.0)
	dot.color        = Color(0.28, 1.0, 0.43, 0.95) if u.team == "player" else Color(1.0, 0.22, 0.15, 0.95)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mm_panel.add_child(dot)
	_mm_dots[u] = dot

func remove_mm_dot(u: Unit) -> void:
	if _mm_dots.has(u):
		var dot = _mm_dots[u]; _mm_dots.erase(u)
		if is_instance_valid(dot): dot.queue_free()

func _on_minimap_click(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var e := event as InputEventMouseButton
		if e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
			_jump_camera_to(_mm_s2w(e.position))
	elif event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			_jump_camera_to(_mm_s2w(e.position))

func _jump_camera_to(world: Vector3) -> void:
	var t: Vector3 = game._cam.target
	t.x = world.x; t.z = world.z
	game._cam.target = t

func _mm_w2s(world: Vector3) -> Vector2:
	return Vector2((world.x + HALF) / (HALF*2.0), (world.z + HALF) / (HALF*2.0)) * MM_SIZE

func _mm_s2w(mm: Vector2) -> Vector3:
	return Vector3(mm.x / MM_SIZE * HALF*2.0 - HALF, 0.0, mm.y / MM_SIZE * HALF*2.0 - HALF)

# ── FOG OF WAR ────────────────────────────────────────────────

func init_fog() -> void:
	fog = []
	for _r in TG:
		var row: Array = []; for _c in TG: row.append(0)
		fog.append(row)
	# Pre-reveal the player HQ area so they can see their start zone
	var hq_col := clampi(int((HQ_X + HALF) / TCELL), 0, TG - 1)
	var hq_row := clampi(int((HQ_Z + HALF) / TCELL), 0, TG - 1)
	for dr in range(-4, 5):
		for dc in range(-4, 5):
			if dr*dr + dc*dc <= 20:
				var r := hq_row + dr; var c := hq_col + dc
				if r >= 0 and r < TG and c >= 0 and c < TG:
					fog[r][c] = 1
	# Build fog overlay mesh
	var pm := PlaneMesh.new()
	pm.size = Vector2(HALF * 2.0 + 2.0, HALF * 2.0 + 2.0)
	_fog_mesh = MeshInstance3D.new()
	_fog_mesh.mesh = pm
	_fog_mesh.position = Vector3(0.0, 0.5, 0.0)
	_fog_img = Image.create(TG, TG, false, Image.FORMAT_RGBA8)
	_fog_tex = ImageTexture.create_from_image(_fog_img)
	var mat := ShaderMaterial.new()
	mat.shader = _SHADER_FOG
	mat.render_priority = 120   # under the wave-warning markers (127), over everything else
	mat.set_shader_parameter("fog_texture", _fog_tex)
	_fog_mesh.set_surface_override_material(0, mat)
	game.add_child(_fog_mesh)

func update_fog() -> void:
	var units: Array = game.units
	var changed := false
	# Decay visible → seen
	for r in TG:
		for c in TG:
			if fog[r][c] == 2:
				fog[r][c] = 1
				changed = true
	# Reveal tiles in range of each living player unit
	for u in units:
		var unit := u as Unit
		if unit == null or unit.hp <= 0 or unit.team != "player": continue
		var vision: int = VISION_R_SNIP if unit.kind == "sniper" else VISION_R
		var uc := clampi(int((unit.global_position.x + HALF) / TCELL), 0, TG - 1)
		var ur := clampi(int((unit.global_position.z + HALF) / TCELL), 0, TG - 1)
		for dr in range(-vision, vision + 1):
			for dc in range(-vision, vision + 1):
				if dr*dr + dc*dc > vision*vision: continue
				var r := ur + dr; var c := uc + dc
				if r >= 0 and r < TG and c >= 0 and c < TG:
					if fog[r][c] != 2:
						fog[r][c] = 2
						changed = true
	# Only upload to GPU when the fog state actually changed this frame
	if not changed: return
	for r in TG:
		for c in TG:
			var a: float
			match fog[r][c]:
				0: a = 0.93
				1: a = 0.55
				_: a = 0.0
			_fog_img.set_pixel(c, r, Color(0.0, 0.01, 0.04, a))
	_fog_tex.update(_fog_img)
	# Show/hide enemy units and their minimap dots
	for u in units:
		var unit := u as Unit
		if unit == null or unit.team != "enemy": continue
		var ec := clampi(int((unit.global_position.x + HALF) / TCELL), 0, TG - 1)
		var er := clampi(int((unit.global_position.z + HALF) / TCELL), 0, TG - 1)
		var in_sight: bool = fog[er][ec] == 2
		unit.visible = in_sight
		if _mm_dots.has(unit):
			var dot := _mm_dots[unit] as ColorRect
			if dot: dot.visible = in_sight
