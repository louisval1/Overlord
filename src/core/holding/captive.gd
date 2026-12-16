class_name Captive
extends RefCounted
## One held intruder (design/m45-intruders-and-command.md section 8, M45-S10).
## Plain data: HoldingService owns the slot logic.

## Marker for "no slot": the captive is tied where it fell.
const NO_SLOT := Vector2i(-2147483648, -2147483648)

var intruder_id: int = -1
var type_id: StringName = &""
## Days held, in sim days (fractional).
var days_held: float = 0.0
## Where the captive was taken (and stays while unslotted).
var cell := Vector2i.ZERO
## Slot cell (NO_SLOT when tied in place) and the furniture piece that gives it.
var slot_cell: Vector2i = NO_SLOT
var piece_id: StringName = &""
var room_id: int = -1


## True when the captive holds a slot.
func is_slotted() -> bool:
	return slot_cell != NO_SLOT
