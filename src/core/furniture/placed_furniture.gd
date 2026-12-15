class_name PlacedFurniture
extends RefCounted
## One piece placed in a zone. Unbuilt = ghost (paid, does nothing).

var id: int = 0
var piece_id: StringName = &""
var room_id: int = 0
## Top-left cell of the footprint.
var origin := Vector2i.ZERO
## Quarter turns, 0-3.
var rotation: int = 0
var built: bool = false
## Coin and Supplies actually paid (refunds are based on these).
var coin_paid: int = 0
var supplies_paid: int = 0
## Footprint size at rotation 0; rect() swaps it on odd rotations.
var base_size := Vector2i(1, 1)


## Footprint rectangle honouring rotation.
func rect() -> Rect2i:
	return Rect2i(origin, FurnitureFootprint.size_for(base_size, rotation))


## Cells covered.
func cells() -> Array[Vector2i]:
	return RoomCells.of(rect())
