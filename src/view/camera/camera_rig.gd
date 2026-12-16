class_name CameraRig
extends Node3D
## Orthographic camera at an isometric angle that pans over the ground,
## zooms, and rotates in 90 degree steps. Node structure:
## CameraRig (focus point, yaw) -> Pitch (x rotation) -> Camera3D.

## Emitted after a rotation step finishes.
signal rotated(index: int)

## The camera; read by picking code.
var camera: Camera3D
var _pitch: Node3D
var _config: Dictionary = {}
var _map_size := Vector2i.ONE
var _rotation_index: int = 0
var _yaw: float = 45.0
var _tween: Tween
var _drag_panning: bool = false
var _top_down: bool = false
var _pitch_tween: Tween

## Emitted after the view switches between isometric and top-down.
signal view_changed(top_down: bool)


## Applies tuning values (assets/data/camera.json) and the map size, then
## centres the camera on focus.
func configure(config: Dictionary, map_size: Vector2i, focus: Vector3) -> void:
	_config = config
	_map_size = map_size
	_yaw = float(config.get("start_yaw_degrees", 45.0))
	rotation_degrees = Vector3(0.0, _yaw, 0.0)
	_pitch.rotation_degrees = Vector3(float(config.get("pitch_degrees", -35.264)), 0.0, 0.0)
	camera.position = Vector3(0.0, 0.0, float(config.get("camera_distance", 80.0)))
	camera.size = float(config.get("zoom_start", 22.0))
	position = CameraMath.clamp_focus(focus, _map_size)


func _init() -> void:
	_pitch = Node3D.new()
	_pitch.name = "Pitch"
	add_child(_pitch)
	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.1
	camera.far = 400.0
	_pitch.add_child(camera)


func _process(delta: float) -> void:
	var input := Vector2(
		Input.get_axis(&"cam_pan_left", &"cam_pan_right"),
		Input.get_axis(&"cam_pan_down", &"cam_pan_up"))
	if input.is_zero_approx() and _window_has_mouse():
		input = CameraMath.edge_pan_input(
			get_viewport().get_mouse_position(),
			get_viewport().get_visible_rect().size,
			float(_config.get("edge_pan_margin_px", 12)))
	if not input.is_zero_approx():
		_pan_by(CameraMath.pan_direction(input, _yaw) * _pan_speed() * delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"cam_zoom_in"):
		_zoom(1)
	elif event.is_action_pressed(&"cam_zoom_out"):
		_zoom(-1)
	elif event.is_action_pressed(&"cam_top_down"):
		toggle_top_down()
	elif event.is_action_pressed(&"cam_rotate_left"):
		rotate_step(-1)
	elif event.is_action_pressed(&"cam_rotate_right"):
		rotate_step(1)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_MIDDLE:
		_drag_panning = (event as InputEventMouseButton).pressed
	elif event is InputEventMouseMotion and _drag_panning:
		var rel: Vector2 = (event as InputEventMouseMotion).relative
		var metres_per_pixel: float = camera.size / get_viewport().get_visible_rect().size.y
		var move := CameraMath.pan_direction(Vector2(-rel.x, rel.y), _yaw) * rel.length() * metres_per_pixel
		_pan_by(move)


## Moves the view focus to the centre of a map cell (clamped to the map).
func focus_cell(cell: Vector2i) -> void:
	position = CameraMath.clamp_focus(Vector3(cell.x + 0.5, position.y, cell.y + 0.5), _map_size)


## Rotates the view by 90 degrees; direction is +1 (clockwise) or -1.
func rotate_step(direction: int) -> void:
	_rotation_index = posmod(_rotation_index + direction, 4)
	var step: float = float(_config.get("rotate_step_degrees", 90.0))
	var target: float = _yaw + step * float(direction)
	_yaw = target
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "rotation_degrees:y", target, float(_config.get("rotate_duration", 0.25)))
	_tween.finished.connect(func() -> void: rotated.emit(_rotation_index))


## Switches between the isometric angle and a straight-down view (data:
## top_down_pitch_degrees, top_down_duration). Pan, zoom and rotate still work.
func set_top_down(on: bool, animate: bool = true) -> void:
	if on == _top_down:
		return
	_top_down = on
	var target: float = float(_config.get("top_down_pitch_degrees", -90.0)) if on else float(_config.get("pitch_degrees", -35.264))
	# The top-down view also squares the grid to the screen: yaw moves by top_down_yaw_offset
	# (default -45, the isometric start yaw is 45) and moves back when the view returns.
	var offset: float = float(_config.get("top_down_yaw_offset", -45.0))
	_yaw += offset if on else -offset
	if _pitch_tween and _pitch_tween.is_valid():
		_pitch_tween.kill()
	if _tween and _tween.is_valid():
		_tween.kill()
	if animate:
		var duration: float = float(_config.get("top_down_duration", 0.3))
		_pitch_tween = create_tween().set_parallel(true)
		_pitch_tween.tween_property(_pitch, "rotation_degrees:x", target, duration)
		_pitch_tween.tween_property(self, "rotation_degrees:y", _yaw, duration)
	else:
		_pitch.rotation_degrees.x = target
		rotation_degrees.y = _yaw
	view_changed.emit(on)


## Flips the view mode (key V).
func toggle_top_down() -> void:
	set_top_down(not _top_down)


## True while the straight-down view is active.
func is_top_down() -> bool:
	return _top_down


## Current rotation index, 0..3.
func rotation_index() -> int:
	return _rotation_index


func _zoom(direction: int) -> void:
	camera.size = CameraMath.step_zoom(camera.size, direction,
		float(_config.get("zoom_step", 1.15)),
		float(_config.get("zoom_min", 8.0)),
		float(_config.get("zoom_max", 60.0)))


func _pan_by(offset: Vector3) -> void:
	position = CameraMath.clamp_focus(position + offset, _map_size)


func _pan_speed() -> float:
	return float(_config.get("pan_speed_at_zoom_20", 18.0)) * camera.size / 20.0 * GameSettings.pan_speed_mult


func _window_has_mouse() -> bool:
	return get_window().has_focus() and get_viewport().get_visible_rect().has_point(get_viewport().get_mouse_position())
