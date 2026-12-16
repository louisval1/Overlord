class_name Walkability
extends RefCounted
## The one walkability rule (M3 spec section 8, item 6). A cell is walkable
## if it is inside the map, its tile is not solid, and any room on it allows
## walking (rooms.json "walkable", default true). Nav uses only this rule.

var _map: MapData
var _tiles: TileCatalog
var _registry: RoomRegistry
var _rooms: RoomCatalog
var _furniture: FurnitureRegistry
var _pieces: FurnitureCatalog


## Creates the rule over injected map, catalogs and registry.
func _init(map: MapData, tiles: TileCatalog, registry: RoomRegistry, rooms: RoomCatalog) -> void:
	_map = map
	_tiles = tiles
	_registry = registry
	_rooms = rooms


## Built solid furniture (tables, chests) then blocks its cells.
func bind_furniture(registry: FurnitureRegistry, catalog: FurnitureCatalog) -> void:
	_furniture = registry
	_pieces = catalog


## True if a unit can stand on / walk through the cell.
func is_walkable(cell: Vector2i) -> bool:
	if not _map.in_bounds(cell) or _tiles.is_solid(_map.get_kind(cell)):
		return false
	var room: PlacedRoom = _registry.room_at(cell)
	if room != null and not _rooms.is_walkable(room.type_id):
		return false
	if _furniture != null:
		var item: PlacedFurniture = _furniture.at_cell(cell)
		if item != null and item.built and _pieces.has_piece(item.piece_id) and _pieces.get_piece(item.piece_id).solid:
			return false
	return true
