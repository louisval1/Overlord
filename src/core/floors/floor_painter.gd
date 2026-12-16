class_name FloorPainter
extends RefCounted
## Paints floors onto the cells of a finished zone (design/floors-and-hallways.md 1.3).
## Floors are stored per cell on the PlacedRoom; only cells whose floor changes are charged, a zone's own
## default floor is free, and nothing is refunded for the floor that was replaced.

signal floors_changed(room: PlacedRoom)

var _floors: FloorCatalog
var _rooms: RoomCatalog
var _registry: RoomRegistry
var _wallet: Wallet


func _init(floors: FloorCatalog, rooms: RoomCatalog, registry: RoomRegistry, wallet: Wallet) -> void:
	_floors = floors
	_rooms = rooms
	_registry = registry
	_wallet = wallet


func catalog() -> FloorCatalog:
	return _floors


## The floor of a cell of `room`: its painted floor, else the zone's default.
func floor_of(room: PlacedRoom, cell: Vector2i) -> StringName:
	return room.floors.get(cell, _rooms.default_floor(room.type_id))


## True if the zone type allows this floor.
func allowed(room: PlacedRoom, floor_id: StringName) -> bool:
	return _floors.has_floor(floor_id) and not _rooms.blocked_floors(room.type_id).has(floor_id)


## What painting `cells` would do: {ok, text, changed (cells), coin, supplies}.
func quote(room: PlacedRoom, cells: Array[Vector2i], floor_id: StringName) -> Dictionary:
	if room == null or not room.is_complete():
		return _fail("Finish building the zone first.")
	if not _floors.has_floor(floor_id):
		return _fail("Pick a floor first.")
	if not allowed(room, floor_id):
		return _fail("%s does not take %s." % [_rooms.display_name(room.type_id), _floors.display_name(floor_id)])
	var changed: Array[Vector2i] = []
	for c: Vector2i in cells:
		if room.rect.has_point(c) and floor_of(room, c) != floor_id:
			changed.append(c)
	if changed.is_empty():
		return _fail("Those tiles already have that floor.")
	var is_default: bool = floor_id == _rooms.default_floor(room.type_id)
	var price: Dictionary = {"coin": 0, "supplies": 0} if is_default else _floors.price(floor_id, changed.size())
	return {"ok": true, "text": "", "changed": changed, "coin": int(price["coin"]), "supplies": int(price["supplies"])}


## Pays for and paints `cells`. Nothing changes on failure.
func paint(room: PlacedRoom, cells: Array[Vector2i], floor_id: StringName) -> Dictionary:
	var q: Dictionary = quote(room, cells, floor_id)
	if not bool(q["ok"]):
		return q
	if _wallet.funds < int(q["coin"]):
		return _fail("Not enough Coin: %d needed." % int(q["coin"]))
	if not _wallet.can_afford_supplies(int(q["supplies"])):
		return _fail("Not enough Supplies: %d needed." % int(q["supplies"]))
	if int(q["coin"]) > 0:
		_wallet.spend(int(q["coin"]))
	if int(q["supplies"]) > 0:
		_wallet.spend_supplies(int(q["supplies"]))
	var default_floor: StringName = _rooms.default_floor(room.type_id)
	for c: Vector2i in q["changed"]:
		if floor_id == default_floor:
			room.floors.erase(c)
		else:
			room.floors[c] = floor_id
	floors_changed.emit(room)
	return q


## Rest recovery multiplier of the bed cell: plank under a bunk is x1.10, in Bunks only.
func rest_multiplier(room: PlacedRoom, cell: Vector2i) -> float:
	if room == null or room.type_id != &"bone_bunks":
		return 1.0
	return _floors.rest_mult(floor_of(room, cell))


func _fail(text: String) -> Dictionary:
	return {"ok": false, "text": text, "changed": [] as Array[Vector2i], "coin": 0, "supplies": 0}
