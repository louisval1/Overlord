class_name FurnitureRegistry
extends RefCounted
## All placed furniture. Pure data; no cost or rule logic.

signal furniture_added(item: PlacedFurniture)
signal furniture_removed(item: PlacedFurniture)
signal furniture_built(item: PlacedFurniture)

var _items: Dictionary = {} # int -> PlacedFurniture
var _next_id: int = 1


## Adds a piece. rotation is normalised to 0-3.
func add(piece: FurniturePiece, room_id: int, origin: Vector2i, rotation: int,
		built: bool = false, coin_paid: int = 0, supplies_paid: int = 0) -> PlacedFurniture:
	var item := PlacedFurniture.new()
	item.id = _next_id
	_next_id += 1
	item.piece_id = piece.id
	item.room_id = room_id
	item.origin = origin
	item.rotation = FurnitureFootprint.norm(rotation)
	item.built = built
	item.base_size = piece.size
	item.coin_paid = coin_paid
	item.supplies_paid = supplies_paid
	_items[item.id] = item
	furniture_added.emit(item)
	return item


## Adds a piece under a saved id (loading a save). Later ids continue after it.
func restore(id: int, piece: FurniturePiece, room_id: int, origin: Vector2i, rotation: int,
		built: bool, coin_paid: int, supplies_paid: int) -> PlacedFurniture:
	_next_id = maxi(_next_id, id)
	var item: PlacedFurniture = add(piece, room_id, origin, rotation, built, coin_paid, supplies_paid)
	if item.id != id:
		_items.erase(item.id)
		item.id = id
		_items[id] = item
		_next_id = maxi(_next_id, id + 1)
	return item


## Removes by id; false if unknown.
func remove(id: int) -> bool:
	var item: PlacedFurniture = _items.get(id, null)
	if item == null:
		return false
	_items.erase(id)
	furniture_removed.emit(item)
	return true


func get_item(id: int) -> PlacedFurniture:
	return _items.get(id, null)


## Marks built; emits furniture_built once. False if unknown or already built.
func mark_built(id: int) -> bool:
	var item: PlacedFurniture = _items.get(id, null)
	if item == null or item.built:
		return false
	item.built = true
	furniture_built.emit(item)
	return true


## All items, in placement order.
func all() -> Array[PlacedFurniture]:
	var out: Array[PlacedFurniture] = []
	for item: PlacedFurniture in _items.values():
		out.append(item)
	return out


func by_room(room_id: int) -> Array[PlacedFurniture]:
	var out: Array[PlacedFurniture] = []
	for item: PlacedFurniture in _items.values():
		if item.room_id == room_id:
			out.append(item)
	return out


## The item covering a cell, or null.
func at_cell(cell: Vector2i) -> PlacedFurniture:
	for item: PlacedFurniture in _items.values():
		if item.rect().has_point(cell):
			return item
	return null


## True if any item of this piece exists in the room (built or not).
func room_has_piece(room_id: int, piece_id: StringName) -> bool:
	for item: PlacedFurniture in by_room(room_id):
		if item.piece_id == piece_id:
			return true
	return false
