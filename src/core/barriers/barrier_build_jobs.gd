class_name BarrierBuildJobs
extends RefCounted
## Walls and doors (design/walls-and-doors.md 5.3): a Foundation posts one
## `build` job (work seconds = the tier's build_seconds) on one of its two
## cells; a Runner walks next to it and works it, then the StaffController
## calls complete_at(cell), which runs BarrierRegistry.finish_build. A double
## door is one job (both leaves finish together). Removing the barrier cancels
## the job. The board allows one active job per cell, so a barrier whose two
## cells are both busy waits and is retried when a job ends.

var _board: JobBoard
var _registry: BarrierRegistry
var _catalog: BarrierCatalog
var _by_cell: Dictionary = {} # Vector2i -> barrier id
var _pending: Array[int] = []


func _init(board: JobBoard, registry: BarrierRegistry, catalog: BarrierCatalog) -> void:
	_board = board
	_registry = registry
	_catalog = catalog
	registry.barrier_added.connect(_on_added)
	registry.barrier_removed.connect(_on_removed)
	board.job_completed.connect(_retry)
	board.job_cancelled.connect(_retry_cancelled)


## Barrier id whose build job sits on `cell`, or -1.
func barrier_at_job(cell: Vector2i) -> int:
	return int(_by_cell.get(cell, -1))


## A build job on `cell` finished: completes the barrier it belongs to.
## False if the cell holds no barrier job (furniture and room jobs go elsewhere).
func complete_at(cell: Vector2i) -> bool:
	if not _by_cell.has(cell):
		return false
	var id: int = _by_cell[cell]
	_by_cell.erase(cell)
	_registry.finish_build(id)
	return true


func _on_added(id: int) -> void:
	var rec: BarrierRecord = _registry.get_record(id)
	if rec == null or rec.built or rec.leaf > 0:
		return
	_post(rec)


func _post(rec: BarrierRecord) -> bool:
	var seconds: float = _catalog.number(rec.kind, rec.tier, "build_seconds", 4.0)
	for cell: Vector2i in [rec.cell_a, rec.cell_b]:
		if _board.add(BuildJobs.TYPE_ID, cell, &"", seconds) != null:
			_by_cell[cell] = rec.id
			return true
	if not _pending.has(rec.id):
		_pending.append(rec.id)
	return false


func _on_removed(id: int) -> void:
	_pending.erase(id)
	for cell: Vector2i in _by_cell.keys():
		if _by_cell[cell] == id:
			_by_cell.erase(cell)
			var job: Job = _board.active_job_at(cell)
			if job != null and job.type_id == BuildJobs.TYPE_ID:
				_board.cancel(job.id)


func _retry(_job: Job) -> void:
	if _pending.is_empty():
		return
	var waiting: Array[int] = _pending.duplicate()
	_pending.clear()
	for id: int in waiting:
		var rec: BarrierRecord = _registry.get_record(id)
		if rec != null and not rec.built:
			_post(rec)


func _retry_cancelled(job: Job, _freed: int) -> void:
	_retry(job)
