class_name FurnitureResult
extends RefCounted
## Outcome of validating or placing a piece.

var ok: bool = false
## Reason code ("" when ok).
var reason: StringName = &""
## Player-facing text ("" when ok).
var text: String = ""
var coin_cost: int = 0
var supplies_cost: int = 0
## The placed item (try_place success only).
var item: PlacedFurniture = null
