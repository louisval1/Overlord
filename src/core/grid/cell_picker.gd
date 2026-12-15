class_name CellPicker
extends RefCounted
## Finds which map cell a camera ray points at, taking block heights into
## account. The ray is walked cell by cell across the ground (a grid
## traversal); the first cell where the ray has dropped to or below that
## cell's block top is the hit. This catches both top faces and the side
## faces of rock seen at an angle.

## Upper bound on cells walked per pick (map diagonal is far below this).
const MAX_STEPS: int = 512


## Returns the picked cell, or GridMath.INVALID_CELL if the ray hits nothing.
static func pick(ray_origin: Vector3, ray_direction: Vector3, map: MapData, catalog: TileCatalog) -> Vector2i:
	var dir: Vector3 = ray_direction.normalized()
	if dir.y >= 0.0:
		return GridMath.INVALID_CELL
	# Start where the ray comes down to the tallest block top.
	var top: float = _max_height(catalog)
	var t: float = 0.0
	if ray_origin.y > top:
		t = (top - ray_origin.y) / dir.y
	var t_ground: float = -ray_origin.y / dir.y
	var start: Vector3 = ray_origin + dir * t
	var cell: Vector2i = GridMath.world_to_cell(start)
	var step := Vector2i(signi(int(signf(dir.x))), signi(int(signf(dir.z))))
	var t_delta := Vector2(
		INF if is_zero_approx(dir.x) else absf(1.0 / dir.x),
		INF if is_zero_approx(dir.z) else absf(1.0 / dir.z))
	var t_next := Vector2(
		_first_boundary_t(start.x, dir.x, cell.x) + t,
		_first_boundary_t(start.z, dir.z, cell.y) + t)
	for _i: int in MAX_STEPS:
		var t_exit: float = minf(minf(t_next.x, t_next.y), t_ground)
		if map.in_bounds(cell):
			var y_exit: float = ray_origin.y + dir.y * t_exit
			if y_exit <= catalog.height_of(map.get_kind(cell)) + 0.0001:
				return cell
		if t_exit >= t_ground:
			return GridMath.INVALID_CELL
		if t_next.x < t_next.y:
			cell.x += step.x
			t_next.x += t_delta.x
		else:
			cell.y += step.y
			t_next.y += t_delta.y
	return GridMath.INVALID_CELL


## Ray parameter from a start coordinate to the first cell boundary.
static func _first_boundary_t(start: float, direction: float, cell_index: int) -> float:
	if is_zero_approx(direction):
		return INF
	var boundary: float = float(cell_index + 1) if direction > 0.0 else float(cell_index)
	return (boundary - start) / direction


static func _max_height(catalog: TileCatalog) -> float:
	var highest: float = 0.0
	for id: StringName in catalog.kind_ids():
		highest = maxf(highest, catalog.height_of(id))
	return highest
