class_name BarrierRecord
extends RefCounted
## Plain data for one barrier piece (one leaf for a double door) sitting on the
## edge between cell_a and cell_b (design/walls-and-doors.md section 6).

const STATE_FOUNDATION := &"foundation"
const STATE_CLOSED := &"closed"
const STATE_OPEN := &"open"
const STATE_BROKEN := &"broken"
const STATE_RUBBLE := &"rubble"

const MODE_AUTO := &"auto"
const MODE_OPEN := &"open"
const MODE_LOCKED := &"locked"
const MODE_SEALED := &"sealed"

var id: int = -1
var cell_a: Vector2i = Vector2i.ZERO
var cell_b: Vector2i = Vector2i.ZERO
## &"door" or &"wall".
var kind: StringName = &"wall"
var tier: StringName = &""
var state: StringName = STATE_FOUNDATION
var hp: int = 0
## Door mode (empty for walls).
var mode: StringName = &""
## Crew roles that may use the door in Auto or Locked.
var roles: Array[StringName] = []
## 0, or 1 for the second leaf of a double door.
var leaf: int = 0
## Id of leaf 0 for double doors; -1 for single pieces.
var group_id: int = -1
## True once the build finished (drives the 50 percent refund).
var built: bool = false
## Per-door flag: crew may unbar a Sealed door themselves (spec open decision, default off).
var crew_may_unbar: bool = false
## Tick at which an Auto or Locked door that opened for crew closes again.
var open_until_tick: int = 0


func is_door() -> bool:
	return kind == &"door"

## Hidden doors only: true once crew or a search Found it (until then intruders
## see a wall).
var found: bool = false
