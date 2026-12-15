class_name DigRules
extends RefCounted
## Digging rules (design-bible section 3). Which kinds are diggable comes from
## the TileCatalog (tiles.json); nothing about kinds is hardcoded here.


## True if the cell is inside the map and its kind is diggable.
static func can_dig(map: MapData, catalog: TileCatalog, cell: Vector2i) -> bool:
	return map.in_bounds(cell) and catalog.is_diggable(map.get_kind(cell))


## Number of diggable cells inside the rectangle (cells off the map ignored).
static func count_diggable(map: MapData, catalog: TileCatalog, rect: Rect2i) -> int:
	var count: int = 0
	for cell: Vector2i in _cells_of(rect):
		if can_dig(map, catalog, cell):
			count += 1
	return count


## Digs every diggable cell in the rectangle, turning it into dug_kind, and
## silently skips the rest. Returns the cells actually dug (row by row).
## An empty or unknown dug_kind digs nothing.
static func dig_rect(map: MapData, catalog: TileCatalog, rect: Rect2i, dug_kind: StringName) -> Array[Vector2i]:
	var dug: Array[Vector2i] = []
	if dug_kind == &"" or not catalog.has_kind(dug_kind):
		return dug
	for cell: Vector2i in _cells_of(rect):
		if can_dig(map, catalog, cell) and map.set_kind(cell, dug_kind):
			dug.append(cell)
	return dug


static func _cells_of(rect: Rect2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var area: Rect2i = rect.abs()
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			cells.append(Vector2i(x, y))
	return cells
