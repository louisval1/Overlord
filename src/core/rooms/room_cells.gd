class_name RoomCells
extends RefCounted
## Helper: the cells of a rectangle.


## Cells of the (normalised) rectangle, row by row.
static func of(rect: Rect2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var area: Rect2i = rect.abs()
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			cells.append(Vector2i(x, y))
	return cells
