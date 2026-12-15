class_name Walkability
extends RefCounted
## The one walkability rule (M3 spec section 8, item 6). A cell is walkable
## if it is inside the map, its tile is not solid, and any room on it allows
## walking (rooms.json "walkable", default true). Nav uses only this rule.

var _map: MapData
var _tiles: TileCatalog
var _registry: RoomRegistry
var _rooms: RoomCatalog


## Creates the rule over injected map, catalogs and registry.
func _init(map: MapData, tiles: TileCatalog, registry: RoomRegistry, rooms: RoomCatalog) -> void:
	_map = map
	_tiles = tiles
	_registry = registry
	_rooms = rooms


## True if a unit can stand on / walk through the cell.
func is_walkable(cell: Vector2i) -> bool:
	if not _map.in_bounds(cell) or _tiles.is_solid(_map.get_kind(cell)):
		return false
	var room: PlacedRoom = _registry.room_at(cell)
	return room == null or _rooms.is_walkable(room.type_id)
