class_name NavGrid
extends RefCounted
## 4-way pathfinding over the walkable cells (M3 spec 4.6), edge-aware for
## walls and doors (design/walls-and-doors.md 3.3). AStarGrid2D blocks cells
## only, so each role gets an internal DOUBLED grid of (2w+1) x (2h+1): cell
## (x, y) sits at (2x+1, 2y+1) and the edge between cells a and b at a+b+1.
## Corner points are always solid; an edge point is solid when the barrier on
## it is impassable for that role and carries weight 2*cost-1 otherwise, so a
## normal step costs 2. The public API still speaks ordinary cell paths. With
## no barriers bound, behaviour is identical to a plain cell grid.

## Role used when a query names none.
const DEFAULT_ROLE := &"runner"

var _map: MapData
var _walk: Walkability
var _grids: Dictionary = {} # StringName role -> AStarGrid2D (default role built eagerly)
var _passability: BarrierPassability


## Builds the grid from the map's current state and follows MapData.cell_changed.
func _init(map: MapData, walkability: Walkability) -> void:
	_map = map
	_walk = walkability
	_grids[DEFAULT_ROLE] = _build_grid(DEFAULT_ROLE)
	map.cell_changed.connect(_on_cell_changed)


## Makes edges barrier-aware: reads `passability` for every edge and follows
## its registry's edge_changed signal.
func bind_barriers(passability: BarrierPassability) -> void:
	if _passability != null and _passability.registry.edge_changed.is_connected(refresh_edge):
		_passability.registry.edge_changed.disconnect(refresh_edge)
	_passability = passability
	if passability == null:
		for role: StringName in _grids:
			_reset_edges(_grids[role])
		return
	passability.registry.edge_changed.connect(refresh_edge)
	for role: StringName in _grids:
		_reset_edges(_grids[role])
		for rec: BarrierRecord in passability.registry.all():
			_apply_edge(_grids[role], role, rec.cell_a, rec.cell_b)


## True if a unit can stand on the cell (in bounds and passable in the grid).
func is_walkable(cell: Vector2i) -> bool:
	return _in_grid(cell) and not _grids[DEFAULT_ROLE].is_point_solid(_pt(cell))


## Re-reads the walkability of one cell. Call when a room appears or goes.
func refresh_cell(cell: Vector2i) -> void:
	if _in_grid(cell):
		var solid: bool = not _walk.is_walkable(cell)
		for grid: AStarGrid2D in _grids.values():
			grid.set_point_solid(_pt(cell), solid)


## Re-reads the barrier on the edge between two neighbouring cells, in every
## role grid. Call when a barrier appeared, went or changed passability.
func refresh_edge(a: Vector2i, b: Vector2i) -> void:
	for role: StringName in _grids:
		_apply_edge(_grids[role], role, a, b)


## Re-reads every cell of a rectangle (a room footprint).
func refresh_rect(rect: Rect2i) -> void:
	var area: Rect2i = rect.abs()
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			refresh_cell(Vector2i(x, y))


## Cells from `from` to `to` inclusive, or empty if either end is outside the
## map or not walkable, or no route exists for `role`.
func path(from: Vector2i, to: Vector2i, role: StringName = DEFAULT_ROLE) -> Array[Vector2i]:
	if not is_walkable(from) or not is_walkable(to):
		return []
	return _cells(_grid(role).get_id_path(_pt(from), _pt(to)))


## The walkable cell to stand on to work `target`: the nearest-by-path
## neighbour of `target` reachable from `from`. One A* run with the target
## temporarily open; the second-to-last point. GridMath.INVALID_CELL if the
## target is outside the map, `from` is not walkable, or nothing is reachable.
func approach_cell(target: Vector2i, from: Vector2i, role: StringName = DEFAULT_ROLE) -> Vector2i:
	var route: Array[Vector2i] = route_to(target, from, role)
	if route.size() < 2:
		return GridMath.INVALID_CELL
	return route[route.size() - 2]


## Route from `from` to a (solid) target cell, target included as the last
## point; the target is treated as open for this one run. Empty if the target
## is outside the map, `from` is not walkable or `from` == target or no route.
func route_to(target: Vector2i, from: Vector2i, role: StringName = DEFAULT_ROLE) -> Array[Vector2i]:
	if not _in_grid(target) or not is_walkable(from) or from == target:
		return []
	var grid: AStarGrid2D = _grid(role)
	var was_solid: bool = grid.is_point_solid(_pt(target))
	grid.set_point_solid(_pt(target), false)
	var route: Array[Vector2i] = _cells(grid.get_id_path(_pt(from), _pt(target)))
	grid.set_point_solid(_pt(target), was_solid)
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


static func _pt(cell: Vector2i) -> Vector2i:
	return cell * 2 + Vector2i.ONE


func _grid(role: StringName) -> AStarGrid2D:
	if not _grids.has(role):
		_grids[role] = _build_grid(role)
	return _grids[role]


func _build_grid(role: StringName) -> AStarGrid2D:
	var grid := AStarGrid2D.new()
	var w: int = _map.width
	var h: int = _map.height
	grid.region = Rect2i(0, 0, 2 * w + 1, 2 * h + 1)
	grid.cell_size = Vector2.ONE
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	if w <= 0 or h <= 0:
		return grid
	grid.update()
	_reset_edges(grid)
	for y: int in h:
		for x: int in w:
			grid.set_point_solid(Vector2i(2 * x + 1, 2 * y + 1), not _walk.is_walkable(Vector2i(x, y)))
	if _passability != null:
		for rec: BarrierRecord in _passability.registry.all():
			_apply_edge(grid, role, rec.cell_a, rec.cell_b)
	return grid


## Corners and the map border solid, every inner edge open at weight 1.
func _reset_edges(grid: AStarGrid2D) -> void:
	var w: int = _map.width
	var h: int = _map.height
	if w <= 0 or h <= 0:
		return
	for y: int in 2 * h + 1:
		for x: int in 2 * w + 1:
			if (x & 1) == 1 and (y & 1) == 1:
				continue
			var point := Vector2i(x, y)
			var corner: bool = (x & 1) == 0 and (y & 1) == 0
			var border: bool = x == 0 or y == 0 or x == 2 * w or y == 2 * h
			grid.set_point_solid(point, corner or border)
			grid.set_point_weight_scale(point, 1.0)


func _apply_edge(grid: AStarGrid2D, role: StringName, a: Vector2i, b: Vector2i) -> void:
	if not _in_grid(a) or not _in_grid(b):
		return
	var step: Vector2i = b - a
	if absi(step.x) + absi(step.y) != 1:
		return
	var cost: float = 1.0 if _passability == null else _passability.edge_cost(role, a, b)
	var point: Vector2i = a + b + Vector2i.ONE
	var solid: bool = is_inf(cost)
	grid.set_point_solid(point, solid)
	grid.set_point_weight_scale(point, 1.0 if solid else maxf(1.0, 2.0 * cost - 1.0))


static func _cells(points: Array[Vector2i]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for p: Vector2i in points:
		if (p.x & 1) == 1 and (p.y & 1) == 1:
			out.append((p - Vector2i.ONE) / 2)
	return out


func _on_cell_changed(cell: Vector2i, _old_kind: StringName, _new_kind: StringName) -> void:
	refresh_cell(cell)
