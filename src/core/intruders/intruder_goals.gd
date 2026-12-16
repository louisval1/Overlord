class_name IntruderGoals
extends RefCounted
## Candidate goal cells per goal id, best first (design/m45 section 5, burglar).
## hoard: the chest_closed piece of every Hoard zone, else any cell of any
## placed zone (nearest to `from` first, at most MAX_LOOSE). table: the centre
## of a Guildmaster's Table zone. The controller takes the first reachable one.

const MAX_LOOSE := 12
const CHEST_PIECE := &"chest_closed"

var _rooms: RoomRegistry
var _furniture: FurnitureRegistry
var _hoard_room: StringName
var _table_room: StringName


func _init(rooms: RoomRegistry, furniture: FurnitureRegistry, hoard_room: StringName, table_room: StringName) -> void:
	_rooms = rooms
	_furniture = furniture
	_hoard_room = hoard_room
	_table_room = table_room


## Cell of the first Table zone, or INVALID_CELL.
func table_cell() -> Vector2i:
	var tables: Array[PlacedRoom] = _rooms.rooms_of_type(_table_room)
	if tables.is_empty():
		return GridMath.INVALID_CELL
	var r: Rect2i = tables[0].rect
	return r.position + r.size / 2


func candidates(goal_id: StringName, from: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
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
