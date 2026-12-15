class_name GridMath
extends RefCounted
## Conversions between grid cells and world space. 1 cell = 1 metre;
## cell (x, y) covers world X in [x, x+1) and Z in [y, y+1).

## Returned when no cell applies.
const INVALID_CELL := Vector2i(-1, -1)


## World position of a cell's centre at the given height.
static func cell_to_world(cell: Vector2i, world_y: float = 0.0) -> Vector3:
	return Vector3(cell.x + 0.5, world_y, cell.y + 0.5)


## Cell containing a world position (height ignored).
static func world_to_cell(position: Vector3) -> Vector2i:
	return Vector2i(floori(position.x), floori(position.z))


## World-space centre of the whole map on the ground plane.
static func map_center(map_size: Vector2i) -> Vector3:
	return Vector3(map_size.x * 0.5, 0.0, map_size.y * 0.5)
