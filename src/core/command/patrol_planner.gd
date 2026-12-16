class_name PatrolPlanner
extends RefCounted
## Builds the guard patrol route (command.json patrol; Lookout autopilot). Pure:
## the centre of every COMPLETE zone in a stable order (types listed in `order`
## first, in that order, then the rest by zone id), then the entrance cell when
## known. No complete zone = empty route (the guard stands at the Table).

var _order: Array[StringName]


func _init(order: Array[StringName] = []) -> void:
	_order = order


## Route points for the given zones; `entrance` is appended when valid.
func route(rooms: Array[PlacedRoom], entrance: Vector2i = GridMath.INVALID_CELL) -> Array[Vector2i]:
	var complete: Array[PlacedRoom] = []
	for room: PlacedRoom in rooms:
		if room.is_complete():
			complete.append(room)
	var points: Array[Vector2i] = []
	if complete.is_empty():
		return points
	complete.sort_custom(_before)
	for room: PlacedRoom in complete:
		var c: Vector2i = centre_of(room.rect)
		if not points.has(c):
			points.append(c)
	if entrance != GridMath.INVALID_CELL and not points.has(entrance):
		points.append(entrance)
	return points


## Where a guard stands when there is no route: the Table zone's centre (any state), else INVALID_CELL.
func idle_post(rooms: Array[PlacedRoom]) -> Vector2i:
	if _order.is_empty():
		return GridMath.INVALID_CELL
	for room: PlacedRoom in rooms:
		if room.type_id == _order[0]:
			return centre_of(room.rect)
	return GridMath.INVALID_CELL


## First route index of a unit: spreads units over the route by id.
func start_index(unit_id: int, route_size: int) -> int:
	return posmod(unit_id, route_size) if route_size > 0 else 0


static func centre_of(rect: Rect2i) -> Vector2i:
	return rect.position + rect.size / 2


func _rank(room: PlacedRoom) -> int:
	var i: int = _order.find(room.type_id)
	return i if i >= 0 else _order.size()


func _before(a: PlacedRoom, b: PlacedRoom) -> bool:
	var ra: int = _rank(a)
	var rb: int = _rank(b)
	return a.id < b.id if ra == rb else ra < rb
