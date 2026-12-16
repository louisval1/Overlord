class_name BuildJobs
extends RefCounted
## GT-04 (design/gate-tuning.md D): keeps the job board in step with room
## foundations. A new unfinished room posts one `build` job per cell; removing
## a room cancels its open and claimed build jobs (cancelling frees the
## claiming Runner through JobBoard.job_cancelled). The StaffController does
## the walking and working and increments built_tiles.

## Job type id of build jobs (jobs.json).
const TYPE_ID: StringName = &"build"

var _board: JobBoard
var _registry: RoomRegistry
var _seconds_per_tile: float


## Binds to a registry and board. seconds_per_tile is construction.json
## build_seconds_per_tile (work seconds at skill 1.0).
func _init(board: JobBoard, registry: RoomRegistry, seconds_per_tile: float) -> void:
	_board = board
	_registry = registry
	_seconds_per_tile = seconds_per_tile
	registry.room_added.connect(_on_room_added)
	registry.room_removed.connect(_on_room_removed)
	registry.room_resized.connect(_on_room_resized)


func _on_room_added(room: PlacedRoom) -> void:
	if room.is_complete():
		return
	for cell: Vector2i in room.cells():
		_board.add(TYPE_ID, cell, &"", _seconds_per_tile)


func _on_room_removed(room: PlacedRoom) -> void:
	for cell: Vector2i in room.cells():
		var job: Job = _board.active_job_at(cell)
		if job != null and job.type_id == TYPE_ID:
			_board.cancel(job.id)


## Zone resize: build jobs of the cut tiles are dropped (freeing their Runners)
## and every new tile of an unfinished-by-growth room gets a build job.
func _on_room_resized(room: PlacedRoom, old_rect: Rect2i) -> void:
	for cell: Vector2i in RoomCells.of(old_rect):
		if room.rect.has_point(cell):
			continue
		var job: Job = _board.active_job_at(cell)
		if job != null and job.type_id == TYPE_ID:
			_board.cancel(job.id)
	for cell: Vector2i in room.cells():
		if not old_rect.has_point(cell):
			_board.add(TYPE_ID, cell, &"", _seconds_per_tile)
