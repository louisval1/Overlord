class_name PlacedRoom
extends RefCounted
## One room that exists in the base.

## Unique id within a registry.
var id: int = 0
## Room type id (see RoomCatalog).
var type_id: StringName = &""
## Cell rectangle (normalised, positive size).
var rect := Rect2i()
## Funds actually paid; the refund is based on this.
var price_paid: int = 0
## Supplies actually paid; refunded at the same rate as price_paid.
var supplies_paid: int = 0
## Tiles built so far (GT-03, design/gate-tuning.md D). A room that is not
## complete is a foundation: it does nothing until every tile is built.
var built_tiles: int = 0
## Emitted once, when the last tile is built.
signal completed(room: PlacedRoom)


## Number of tiles the room covers.
func total_tiles() -> int:
	return rect.get_area()


## True once every tile is built.
func is_complete() -> bool:
	return built_tiles >= total_tiles()


## Builds one tile; emits `completed` once, on the last one. Returns true if
## this call completed the room.
func build_tile() -> bool:
	if is_complete():
		return false
	built_tiles += 1
	if is_complete():
		completed.emit(self)
		return true
	return false


## Builds every remaining tile (test helper and instant rooms).
func build_all() -> void:
	built_tiles = maxi(built_tiles, 0)
	while not is_complete():
		build_tile()


## Every cell of the room, row by row.
func cells() -> Array[Vector2i]:
	return RoomCells.of(rect)
## Sentinel: no per-room dark order override.
const NO_OVERRIDE: int = -1
## Per-room dark order override (plain data, no UI in M4); NO_OVERRIDE uses the type's.
var dark_order_override: int = NO_OVERRIDE
## True while the room has no lamp oil (set by LampOil; M4 spec 5). Work in it
## runs at economy.dark_work_mult.
var is_dark: bool = false
