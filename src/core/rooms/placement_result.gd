class_name PlacementResult
extends RefCounted
## Outcome of PlacementValidator.validate.

## True if the room may be placed.
var ok: bool = false
## Failure reason code (&"" when ok).
var reason: StringName = &""
## Cells responsible for the failure (undug or occupied cells).
var bad_cells: Array[Vector2i] = []
## Price of the room (0 when the type is unknown).
var cost: int = 0
## Supplies price of the room (0 when the type is unknown).
var supplies_cost: int = 0
## Player-facing failure text from data ("" when ok).
var text: String = ""
