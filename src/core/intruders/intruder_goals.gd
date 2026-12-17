class_name IntruderGoals
extends RefCounted
## Candidate goal cells per goal id, best first (design/m45 section 5, burglar).
## hoard: the chest_closed piece of every Hoard zone, else any cell of any
## placed zone (nearest to `from` first, at most MAX_LOOSE). table: the centre
## of a Guildmaster's Office zone. The controller takes the first reachable one.

const MAX_LOOSE := 12
const CHEST_PIECE := &"chest_closed"

var _rooms: RoomRegistry
var _furniture: FurnitureRegistry
var _hoard_room: StringName
var _table_room: StringName
var _barriers: BarrierRegistry
var _hidden_range: int = 8


func _init(rooms: RoomRegistry, furniture: FurnitureRegistry, hoard_room: StringName, table_room: StringName) -> void:
	_rooms = rooms
	_furniture = furniture
	_hoard_room = hoard_room
	_table_room = table_room


## Gives the Watch goal its hidden doors (M45-S05d): barriers of tier hidden within `hint_range`
## (Manhattan) of the Table are candidates.
func bind_barriers(barriers: BarrierRegistry, hint_range: int) -> void:
	_barriers = barriers
	_hidden_range = hint_range


## Cell of the first Table zone, or INVALID_CELL.
func table_cell() -> Vector2i:
	var tables: Array[PlacedRoom] = _rooms.rooms_of_type(_table_room)
	if tables.is_empty():
		return GridMath.INVALID_CELL
	var r: Rect2i = tables[0].rect
	return r.position + r.size / 2


func candidates(goal_id: StringName, from: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if goal_id == &"hidden_door":
		return _hidden_cells(from)
	if goal_id == &"table":
		if table_cell() != GridMath.INVALID_CELL:
			out.append(table_cell())
		return out
	for room: PlacedRoom in _rooms.rooms_of_type(_hoard_room):
		for piece: PlacedFurniture in _furniture.by_room(room.id):
			if piece.piece_id == CHEST_PIECE:
				out.append(piece.origin)
	if not out.is_empty():
		return out
	var loose: Array[Vector2i] = []
	for room: PlacedRoom in _rooms.rooms():
		loose.append_array(room.cells())
	loose.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a - from).length_squared() < (b - from).length_squared())
	for i: int in mini(MAX_LOOSE, loose.size()):
		out.append(loose[i])
	return out


## Both cells beside every unfound hidden door near the Table (any distance when there is no
## Table), nearest to `from` first. A search stands on one of them.
func _hidden_cells(from: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if _barriers == null:
		return out
	var table: Vector2i = table_cell()
	for rec: BarrierRecord in _barriers.all():
		if not rec.is_door() or rec.tier != &"hidden" or rec.found or rec.state == BarrierRecord.STATE_FOUNDATION:
			continue
		for c: Vector2i in [rec.cell_a, rec.cell_b]:
			if table == GridMath.INVALID_CELL or absi(c.x - table.x) + absi(c.y - table.y) <= _hidden_range:
				out.append(c)
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a - from).length_squared() < (b - from).length_squared())
	return out
