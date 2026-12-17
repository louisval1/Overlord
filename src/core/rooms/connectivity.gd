class_name Connectivity
extends RefCounted
## Floor connectivity for room placement (design-bible section 4).


## True if the candidate cells connect to the seed cells (the Guildmaster's Office).
## 4-neighbour flood fill from the seeds over non-solid cells (room cells are
## floor, so passable). The candidate is connected if any of its cells
## overlaps, or is edge-adjacent to, a reached cell.
static func is_linked(map: MapData, catalog: TileCatalog, from_rect_cells: Array[Vector2i], to_cells: Array[Vector2i]) -> bool:
	var reached: Dictionary = {}
	var queue: Array[Vector2i] = []
	for seed_cell: Vector2i in to_cells:
		if _passable(map, catalog, seed_cell) and not reached.has(seed_cell):
			reached[seed_cell] = true
			queue.append(seed_cell)
	var head: int = 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		for dir: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + dir
			if not reached.has(next) and _passable(map, catalog, next):
				reached[next] = true
				queue.append(next)
	for cell: Vector2i in from_rect_cells:
		if reached.has(cell):
			return true
		for dir: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if reached.has(cell + dir):
				return true
	return false


static func _passable(map: MapData, catalog: TileCatalog, cell: Vector2i) -> bool:
	return map.in_bounds(cell) and not catalog.is_solid(map.get_kind(cell))
