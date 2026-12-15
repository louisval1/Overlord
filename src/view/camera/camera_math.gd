class_name CameraMath
extends RefCounted
## Pure math for the orthographic base camera, kept apart from the node so
## it can be unit tested.


## Orthographic size after one zoom step. direction > 0 zooms in (smaller
## size), < 0 zooms out. Result is clamped to [zoom_min, zoom_max].
static func step_zoom(size: float, direction: int, step: float, zoom_min: float, zoom_max: float) -> float:
	var next: float = size
	if direction > 0:
		next = size / step
	elif direction < 0:
		next = size * step
	return clampf(next, zoom_min, zoom_max)


## Yaw in degrees for a rotation index (0..3 for 90 degree steps).
static func yaw_for_index(start_yaw: float, step: float, index: int) -> float:
	return start_yaw + step * float(posmod(index, int(round(360.0 / step))))


## Ground-plane pan vector for screen-space input (x right, y up) when the
## camera faces yaw_degrees. Screen up moves away from the camera.
static func pan_direction(input: Vector2, yaw_degrees: float) -> Vector3:
	if input.is_zero_approx():
		return Vector3.ZERO
	var yaw: float = deg_to_rad(yaw_degrees)
	var forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	return (right * input.x + forward * input.y).normalized()


## Keeps the camera focus point inside the map rectangle (on the ground).
static func clamp_focus(focus: Vector3, map_size: Vector2i) -> Vector3:
	return Vector3(clampf(focus.x, 0.0, float(map_size.x)), 0.0, clampf(focus.z, 0.0, float(map_size.y)))


## Screen-edge pan input (-1..1 per axis, y up) for a mouse position.
static func edge_pan_input(mouse: Vector2, viewport_size: Vector2, margin: float) -> Vector2:
	var input := Vector2.ZERO
	if mouse.x < 0.0 or mouse.y < 0.0 or mouse.x > viewport_size.x or mouse.y > viewport_size.y:
		return input
	if mouse.x <= margin:
		input.x = -1.0
	elif mouse.x >= viewport_size.x - margin:
		input.x = 1.0
	if mouse.y <= margin:
		input.y = 1.0
	elif mouse.y >= viewport_size.y - margin:
		input.y = -1.0
	return input
