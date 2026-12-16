class_name WorkerInfo
extends RefCounted
## What the info panel shows about one worker (M3-S08). Plain data; the HUD
## turns the state id and job name into player text from data/hud.json.

## Worker id (StaffMember.id).
var worker_id: int = -1
## Worker name.
var display_name: String = ""
## Skill multiplier.
var skill: float = 1.0
## StaffMember.IDLE, WALKING or WORKING.
var state: StringName = StaffMember.IDLE
## Display name of the job type held ("" when no job).
var job_name: String = ""
## Target cell of the held job (INVALID_CELL when no job).
var job_cell: Vector2i = GridMath.INVALID_CELL
## Food need 0..100.
var food: float = 100.0
## Rest need 0..100.
var rest: float = 100.0
## Recreation need; shown only when the Recreation rules are on.
var recreation: float = 100.0
var shows_recreation: bool = false
## Loyalty 0..100.
var loyalty: int = 50
## Informer flag (debug line only).
var informer: bool = false
## Extra info lines (data texts), e.g. "Slept on the floor", "Went hungry".
var notes: Array[String] = []
