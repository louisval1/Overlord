class_name LightQuery
extends RefCounted
## The one lit-cell adapter for sight (M45-S06, design/m45-intruders-and-command.md
## section 6). A cell is lit when it is inside a working room with at least one
## built lamp unit (the same lamp furniture `adds.lamps` that LampLight uses).

var _rooms: RoomRegistry
var _catalog: RoomCatalog


func _init(rooms: RoomRegistry = null, catalog: RoomCatalog = null) -> void:
	_rooms = rooms
	_catalog = catalog


## True when `cell` lies in a working room that has a built lamp.
func is_lit(cell: Vector2i) -> bool:
	if _rooms == null or _catalog == null:
		return false
	var room: PlacedRoom = _rooms.room_at(cell)
	return room != null and (_catalog.furniture_sum(room, "lamps") > 0 or _catalog.light_at(room, cell) > 0)
