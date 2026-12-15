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
