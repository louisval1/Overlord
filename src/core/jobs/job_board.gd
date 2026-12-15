class_name JobBoard
extends RefCounted
## All jobs and their lifecycle (M3 spec 4.3): open -> claimed -> done, or
## cancelled from open/claimed. At most one active job per cell. Claiming is
## exclusive. Pure data; no nodes.

## A job was added (open).
signal job_added(job: Job)
## A worker took an open job.
signal job_claimed(job: Job)
## A claimed job went back to open.
signal job_released(job: Job)
## A job finished.
signal job_completed(job: Job)
## A job was cancelled; freed_worker is the worker that held it, or Job.NO_WORKER.
signal job_cancelled(job: Job, freed_worker: int)

var _jobs: Dictionary = {} # id -> Job
var _active_by_cell: Dictionary = {} # Vector2i -> id
var _next_id: int = 1


## Adds an open job. Returns null (nothing changes) if the cell already has an
## active job or the type is empty.
func add(type_id: StringName, cell: Vector2i, kind: StringName, work_seconds: float) -> Job:
	if type_id == &"" or _active_by_cell.has(cell):
		return null
	var job := Job.new()
	job.id = _next_id
	_next_id += 1
	job.type_id = type_id
	job.cell = cell
	job.kind = kind
	job.work_seconds = maxf(work_seconds, 0.0)
	_jobs[job.id] = job
	_active_by_cell[cell] = job.id
	job_added.emit(job)
	return job


## Job by id, or null.
func get_job(id: int) -> Job:
	return _jobs.get(id, null)


## Active job (open or claimed) on a cell, or null.
func active_job_at(cell: Vector2i) -> Job:
	return get_job(_active_by_cell.get(cell, -1))


## Claims an open job for a worker. False if it is not open or no such job.
func claim(id: int, worker_id: int) -> bool:
	var job: Job = get_job(id)
	if job == null or job.status != Job.OPEN or worker_id < 0:
		return false
	job.status = Job.CLAIMED
	job.claimed_by = worker_id
	job_claimed.emit(job)
	return true


## Returns a claimed job to open. False if it is not claimed.
func release(id: int) -> bool:
	var job: Job = get_job(id)
	if job == null or job.status != Job.CLAIMED:
		return false
	job.status = Job.OPEN
	job.claimed_by = Job.NO_WORKER
	job_released.emit(job)
	return true


## Finishes a claimed job. False if it is not claimed.
func complete(id: int) -> bool:
	var job: Job = get_job(id)
	if job == null or job.status != Job.CLAIMED:
		return false
	_finish(job, Job.DONE)
	job_completed.emit(job)
	return true


## Marks an open job done without work (target dug by someone else, spec 6).
## False if the job is not open.
func complete_unworked(id: int) -> bool:
	var job: Job = get_job(id)
	if job == null or job.status != Job.OPEN:
		return false
	_finish(job, Job.DONE)
	job_completed.emit(job)
	return true


## Cancels an open or claimed job and frees its worker. False otherwise.
func cancel(id: int) -> bool:
	var job: Job = get_job(id)
	if job == null or not job.is_active():
		return false
	var freed: int = job.claimed_by
	_finish(job, Job.CANCELLED)
	job_cancelled.emit(job, freed)
	return true


## Jobs with a status, ascending id.
func with_status(status: StringName) -> Array[Job]:
	var result: Array[Job] = []
	for id: int in _sorted_ids():
		var job: Job = _jobs[id]
		if job.status == status:
			result.append(job)
	return result


## Open jobs of a type, ascending id.
func open_of_type(type_id: StringName) -> Array[Job]:
	var result: Array[Job] = []
	for job: Job in with_status(Job.OPEN):
		if job.type_id == type_id:
			result.append(job)
	return result


## Job claimed by a worker, or null.
func claimed_by(worker_id: int) -> Job:
	for job: Job in with_status(Job.CLAIMED):
		if job.claimed_by == worker_id:
			return job
	return null


## Number of jobs with a status.
func count(status: StringName) -> int:
	var n: int = 0
	for job: Job in _jobs.values():
		if job.status == status:
			n += 1
	return n


func _finish(job: Job, status: StringName) -> void:
	job.status = status
	job.claimed_by = Job.NO_WORKER
	_active_by_cell.erase(job.cell)


func _sorted_ids() -> Array:
	var ids: Array = _jobs.keys()
	ids.sort()
	return ids
