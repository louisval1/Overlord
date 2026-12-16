class_name RoomRegistry
extends RefCounted
## The rooms that exist in the base. Pure data; does not validate (see
## PlacementValidator) and does not touch the wallet.

## Emitted after a room was added.
signal room_added(room: PlacedRoom)
## Emitted once when a room's last tile was built (stores recompute on it).
signal room_completed(room: PlacedRoom)
## Emitted after a room was removed.
signal room_removed(room: PlacedRoom)
## Emitted after a room's rectangle changed (zone expand / shrink); old_rect is
## the rectangle before. Views, nav, build jobs and stores recompute on it.
signal room_resized(room: PlacedRoom, old_rect: Rect2i)

var _rooms: Dictionary = {}
var _by_cell: Dictionary = {}
var _next_id: int = 1


## Adds a room and returns it. built = false creates a foundation (no tiles
## built); ConstructionService places rooms that way. The default keeps direct
## registry use complete.
func add_room(type_id: StringName, rect: Rect2i, price_paid: int, built: bool = true, supplies_paid: int = 0) -> PlacedRoom:
	var room := PlacedRoom.new()
	room.id = _next_id
	_next_id += 1
	room.type_id = type_id
	room.rect = rect.abs()
	room.price_paid = maxi(price_paid, 0)
	room.supplies_paid = maxi(supplies_paid, 0)
	if built:
		room.built_tiles = room.total_tiles()
	room.completed.connect(func(r: PlacedRoom) -> void: room_completed.emit(r))
	_rooms[room.id] = room
	for cell: Vector2i in room.cells():
		_by_cell[cell] = room
	room_added.emit(room)
	return room


## Adds a room with a saved id and build progress (loading a save). Later ids continue after it.
## Progress is set before room_added fires, so views draw the right state at once.
func restore_room(id: int, type_id: StringName, rect: Rect2i, price_paid: int, supplies_paid: int, built_tiles: int) -> PlacedRoom:
	var room := PlacedRoom.new()
	room.id = id
	_next_id = maxi(_next_id, id + 1)
	room.type_id = type_id
	room.rect = rect.abs()
	room.price_paid = maxi(price_paid, 0)
	room.supplies_paid = maxi(supplies_paid, 0)
	room.built_tiles = clampi(built_tiles, 0, room.total_tiles())
	room.completed.connect(func(r: PlacedRoom) -> void: room_completed.emit(r))
	_rooms[room.id] = room
	for cell: Vector2i in room.cells():
		_by_cell[cell] = room
	room_added.emit(room)
	return room


## Removes a room by id. Returns false if there is no such room.
func remove_room(id: int) -> bool:
	if not _rooms.has(id):
		return false
	var room: PlacedRoom = _rooms[id]
	_rooms.erase(id)
	for cell: Vector2i in room.cells():
		_by_cell.erase(cell)
	room_removed.emit(room)
	return true


## Gives a room a new rectangle (RoomService validates first). Updates the cell
## index and emits room_resized. Returns false if there is no such room.
func resize_room(id: int, new_rect: Rect2i) -> bool:
	if not _rooms.has(id):
		return false
	var room: PlacedRoom = _rooms[id]
	var old: Rect2i = room.rect
	for cell: Vector2i in room.cells():
		_by_cell.erase(cell)
	room.rect = new_rect.abs()
	for cell: Vector2i in room.cells():
		_by_cell[cell] = room
	room_resized.emit(room, old)
	return true


## Room by id, or null.
func get_room(id: int) -> PlacedRoom:
	return _rooms.get(id, null)


## Room covering a cell, or null.
func room_at(cell: Vector2i) -> PlacedRoom:
	return _by_cell.get(cell, null)


## True if a room covers the cell.
func is_occupied(cell: Vector2i) -> bool:
	return _by_cell.has(cell)


## Number of rooms of a type.
func count_of_type(type_id: StringName) -> int:
	var count: int = 0
	for room: PlacedRoom in _rooms.values():
		if room.type_id == type_id:
			count += 1
	return count


## Finished rooms of one type; foundations are ignored by every consumer
## (Supplies cap, need seeking, stations).
func complete_rooms_of_type(type_id: StringName) -> Array[PlacedRoom]:
	var result: Array[PlacedRoom] = []
	for room: PlacedRoom in rooms_of_type(type_id):
		if room.is_complete():
			result.append(room)
	return result


## Builds the tile at a cell of a foundation. Returns the room or null.
func build_tile_at(cell: Vector2i) -> PlacedRoom:
	var room: PlacedRoom = room_at(cell)
	if room != null:
		room.build_tile()
	return room


## All rooms, in the order they were added.
func rooms() -> Array[PlacedRoom]:
	var result: Array[PlacedRoom] = []
	for room: PlacedRoom in _rooms.values():
		result.append(room)
	return result


## Rooms of one type.
func rooms_of_type(type_id: StringName) -> Array[PlacedRoom]:
	var result: Array[PlacedRoom] = []
	for room: PlacedRoom in _rooms.values():
		if room.type_id == type_id:
			result.append(room)
	return result
