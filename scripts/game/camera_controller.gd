extends Node
## RTS camera rig, extracted from game.gd: target/zoom/yaw state, keyboard pan + rotate,
## screen shake and the eased follow of the pivot/camera nodes. The mouse/touch input
## handlers stay in game.gd (they share drag state with unit selection) and write
## `target`, `zoom` and `yaw` here.

# Mirror of game.gd's HALF (asserted in setup() so it can't silently drift)
const HALF := 20.0

var game: Node3D = null
var _pivot: Node3D = null
var _camera: Camera3D = null

# Open framed on the whole board, nudged toward the HQ (south-east) so the deploy zone is in view
var target: Vector3 = Vector3(3.0, 0.0, 5.0)
var zoom: float     = 40.0
var yaw: float      = 0.0

# Screen shake
var _shake_intensity: float = 0.0
var _shake_timer: float     = 0.0

func setup(g: Node3D) -> void:
	game = g
	assert(HALF == g.HALF)
	_pivot = g.camera_pivot
	_camera = g.camera

func apply_shake(intensity: float) -> void:
	_shake_intensity = maxf(_shake_intensity, intensity)
	_shake_timer = 0.35

var _last_us: int = 0

func update(_scaled_delta: float) -> void:
	# Real (unscaled) frame time, so panning, zoom easing and shake feel the same in
	# slow-motion / tactical pause (Engine.time_scale < 1) as at normal speed.
	var now := Time.get_ticks_usec()
	var delta := clampf(float(now - _last_us) / 1000000.0, 0.0, 0.1) if _last_us > 0 else 0.016
	_last_us = now
	# Q/E rotate camera yaw
	if Input.is_key_pressed(KEY_Q): yaw += delta * 1.6
	if Input.is_key_pressed(KEY_E): yaw -= delta * 1.6

	# WASD / arrow key pan — corrected for camera yaw so W always moves "up screen"
	var kb := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):    kb.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):  kb.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):  kb.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): kb.x += 1.0
	if kb.length() > 0.0:
		var spd: float = 18.0 * delta
		var kbn := kb.normalized()
		var cy := cos(yaw); var sy := sin(yaw)
		target.x = clampf(target.x + (kbn.x * cy + kbn.y * sy) * spd, -HALF, HALF)
		target.z = clampf(target.z + (-kbn.x * sy + kbn.y * cy) * spd, -HALF, HALF)
	var cam_dest := Vector3(target.x, 0.0, target.z)
	if _shake_timer > 0.0:
		_shake_timer -= delta
		var t := _shake_timer / 0.35
		# Shares the per-map seeded RNG with the rest of the game (keeps its draw order unchanged)
		var rng: RandomNumberGenerator = game._rng
		cam_dest += Vector3(rng.randf_range(-1.0,1.0), 0.0, rng.randf_range(-1.0,1.0)) * _shake_intensity * t
	else:
		_shake_intensity = 0.0
	_pivot.position = _pivot.position.lerp(cam_dest, delta*5.0)
	_pivot.rotation.y = yaw
	_camera.position.y = lerpf(_camera.position.y, zoom,       delta*4.0)
	_camera.position.z = lerpf(_camera.position.z, zoom*0.78,  delta*4.0)
	_camera.look_at(_pivot.global_position, Vector3.UP)
