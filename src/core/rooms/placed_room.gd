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
