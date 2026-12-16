class_name SmartOrder
extends RefCounted
## Maps a right-click target to an order (M45-S09, spec section 7): a unit hook
## (S08: intruder -> Attack or Capture by stance), a door edge -> Seal when
## open or Auto, Unseal when Sealed, a walkable floor cell -> Move.

## Callable(cell: Vector2i) -> Order or null. S08 sets this to return Attack or
## Capture for an intruder on that cell.
var intruder_resolver: Callable

var _nav: NavGrid


func _init(nav: NavGrid) -> void:
	_nav = nav


## `door` is the door record under the pointer's edge (null if none).
## Returns null when the target means nothing (solid rock, off map).
func resolve(cell: Vector2i, door: BarrierRecord) -> Order:
	if intruder_resolver.is_valid():
		var hit: Variant = intruder_resolver.call(cell)
		if hit is Order:
			return hit
	if door != null and door.is_door():
		if door.mode == BarrierRecord.MODE_SEALED:
			return Order.unseal(door.cell_a, door.cell_b)
		return Order.seal(door.cell_a, door.cell_b)
	if cell != GridMath.INVALID_CELL and _nav.is_walkable(cell):
		return Order.move(cell)
	return null
