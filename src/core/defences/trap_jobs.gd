class_name TrapJobs
extends RefCounted
## Runner work for traps (story M45-S04): a placed foundation posts one `build`
## job (StaffController calls complete_at(cell) when it is worked), and a
## sprung net posts one `reset_trap` job (floor work, priority Low, below
## building; completion arrives through JobBoard.job_completed). Removing a
## trap cancels its jobs. A cell whose board slot is taken retries when a
## job ends.

const RESET_TYPE := &"reset_trap"

var _board: JobBoard
var _registry: TrapRegistry
var _pending: Array[Vector2i] = []


func _init(board: JobBoard, registry: TrapRegistry) -> void:
	_board = board
	_registry = registry
	registry.trap_added.connect(func(cell: Vector2i, _k: StringName) -> void: _post(cell))
	registry.trap_sprung.connect(_post)
	registry.trap_removed.connect(_on_removed)
	board.job_completed.connect(_on_job_completed)
	board.job_cancelled.connect(func(_j: Job, _w: int) -> void: _retry())


## A build job on `cell` finished: makes the trap live. False if the cell holds no unbuilt trap.
func complete_at(cell: Vector2i) -> bool:
	return _registry.finish_build(cell)


func _post(cell: Vector2i) -> void:
	if not _registry.has_trap(cell):
		return
	var job: Job = null
	if not _registry.is_built(cell):
		job = _board.add(BuildJobs.TYPE_ID, cell, &"", _registry.catalog().number(_registry.kind_at(cell), "build_seconds", 4.0))
	elif _registry.is_sprung(cell):
		job = _board.add(RESET_TYPE, cell, &"", _registry.catalog().number(TrapCatalog.NET, "reset_seconds", 5.0) * maxf(0.1, 1.0 - ResearchService.bonus(&"trap_reset_cut")))
		if job != null:
			job.floor_work = true
	if job == null and not _pending.has(cell):
		_pending.append(cell)


func _on_removed(cell: Vector2i) -> void:
	_pending.erase(cell)
	var job: Job = _board.active_job_at(cell)
	if job != null and (job.type_id == BuildJobs.TYPE_ID or job.type_id == RESET_TYPE):
		_board.cancel(job.id)


func _on_job_completed(job: Job) -> void:
	if job.type_id == RESET_TYPE:
		_registry.reset(job.cell)
	_retry()


func _retry() -> void:
	if _pending.is_empty():
		return
	var waiting: Array[Vector2i] = _pending.duplicate()
	_pending.clear()
	for cell: Vector2i in waiting:
		_post(cell)
