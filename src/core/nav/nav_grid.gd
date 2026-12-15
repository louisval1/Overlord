class_name NavGrid
extends RefCounted
## 4-way pathfinding over the walkable cells (M3 spec 4.6). Wraps AStarGrid2D
## with DIAGONAL_MODE_NEVER and the Manhattan heuristic. Built with one
## update(); afterwards only set_point_solid per changed cell. Walkability is
## the single rule for what is passable.

var _map: MapData
var _walk: Walkability
var _astar := AStarGrid2D.new()


## Builds the grid from the map's current state and follows MapData.cell_changed.
func _init(map: MapData, walkability: Walkability) -> void:
	_map = map
	_walk = walkability
	_astar.region = Rect2i(0, 0, map.width, map.height)
	_astar.cell_size = Vector2.ONE
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	_astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	if map.width > 0 and map.height > 0:
		_astar.update()
		for y: int in map.height:
			for x: int in map.width:
				_astar.set_point_solid(Vector2i(x, y), not _walk.is_walkable(Vector2i(x, y)))
	map.cell_changed.connect(_on_cell_changed)


## True if a unit can stand on the cell (in bounds and passable in the grid).
func is_walkable(cell: Vector2i) -> bool:
	return _in_grid(cell) and not _astar.is_point_solid(cell)


## Re-reads the walkability of one cell. Call when a room appears or goes.
func refresh_cell(cell: Vector2i) -> void:
	if _in_grid(cell):
		_astar.set_point_solid(cell, not _walk.is_walkable(cell))


## Re-reads every cell of a rectangle (a room footprint).
func refresh_rect(rect: Rect2i) -> void:
	var area: Rect2i = rect.abs()
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			refresh_cell(Vector2i(x, y))


## Cells from `from` to `to` inclusive, or empty if either end is outside the
## map or not walkable, or no route exists.
func path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	if not is_walkable(from) or not is_walkable(to):
		return []
	return _astar.get_id_path(from, to)


## The walkable cell to stand on to work `target`: the nearest-by-path
## neighbour of `target` reachable from `from`. One A* run with the target
## temporarily open; the second-to-last point. GridMath.INVALID_CELL if the
## target is outside the map, `from` is not walkable, or nothing is reachable.
func approach_cell(target: Vector2i, from: Vector2i) -> Vector2i:
	var route: Array[Vector2i] = route_to(target, from)
	if route.size() < 2:
		return GridMath.INVALID_CELL
	return route[route.size() - 2]


## Route from `from` to a (solid) target cell, target included as the last
## point; the target is treated as open for this one run. Empty if the target
## is outside the map, `from` is not walkable or `from` == target or no route.
func route_to(target: Vector2i, from: Vector2i) -> Array[Vector2i]:
	if not _in_grid(target) or not is_walkable(from) or from == target:
		return []
	var was_solid: bool = _astar.is_point_solid(target)
	_astar.set_point_solid(target, false)
	var route: Array[Vector2i] = _astar.get_id_path(from, target)
	_astar.set_point_solid(target, was_solid)
	return route


## True for a non-walkable cell inside the map with a walkable 4-neighbour
## (rock that a worker could dig from outside).
func is_frontier(cell: Vector2i) -> bool:
	if not _in_grid(cell) or is_walkable(cell):
		return false
	for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if is_walkable(cell + step):
			return true
	return false


func _in_grid(cell: Vector2i) -> bool:
	return _map.in_bounds(cell)


func _on_cell_changed(cell: Vector2i, _old_kind: StringName, _new_kind: StringName) -> void:
	refresh_cell(cell)
