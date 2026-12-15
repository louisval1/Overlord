class_name Job
extends RefCounted
## One cell of work (M3 spec 4.3). Plain data: ids, cells, numbers.

const OPEN: StringName = &"open"
const CLAIMED: StringName = &"claimed"
const DONE: StringName = &"done"
const CANCELLED: StringName = &"cancelled"
## Value of claimed_by when nobody holds the job.
const NO_WORKER: int = -1

## Unique id, assigned by the board (ascending).
var id: int = 0
## Job type id (jobs.json).
var type_id: StringName = &""
## Target cell.
var cell: Vector2i = Vector2i.ZERO
## Tile kind at designation time (decides the work time).
var kind: StringName = &""
## One of OPEN, CLAIMED, DONE, CANCELLED.
var status: StringName = OPEN
## Worker id holding the job, or NO_WORKER.
var claimed_by: int = NO_WORKER
## Base work seconds at skill 1.0 (from data).
var work_seconds: float = 0.0


## True for work done standing on a walkable floor cell (build, station
## shifts) rather than digging a rock cell from outside.
var floor_work: bool = false


## True if the worker works on the cell itself from the floor (GT-04, GT-06).
func is_floor_work() -> bool:
	return floor_work or type_id == &"build"


## True while the job still needs doing (open or claimed).
func is_active() -> bool:
	return status == OPEN or status == CLAIMED
