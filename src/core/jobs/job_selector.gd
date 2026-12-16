class_name JobSelector
extends RefCounted
## Picks the next job for an idle worker (M3 spec 4.5, 4.6, 5).
## Key = (-priority level, path length, job id), smallest wins. Only open,
## frontier jobs of types above Off are candidates. Per priority tier the
## nearest SHORTLIST_SIZE by Manhattan distance (then id) get a real A* run,
## so the result is "shortest path within the shortlist" by design. Higher
## tiers are tried first; a tier with no reachable shortlisted job falls
## through to the next one. Pure: reads its arguments, changes nothing except
## the optional `unreachable` set. `eligible` (job type id -> bool) filters by role.

## Jobs per priority tier that get a real path (spec 4.6).
const SHORTLIST_SIZE: int = 8


## Job id chosen for a worker standing on `worker_cell`, or -1.
## `unreachable` (job id -> true) is an optional caller-owned cache: jobs in
## it are skipped, and shortlisted jobs that A* cannot reach are added to it.
## The caller clears it when the map changes (spec 4.6).
static func choose(
	worker_cell: Vector2i, board: JobBoard, priorities: JobPriorities, nav: NavGrid, unreachable: Dictionary = {},
	eligible: Callable = Callable()
) -> int:
	if not nav.is_walkable(worker_cell):
		return -1
	var tiers: Dictionary = {} # level order -> Array[Job], ascending id
	for job: Job in board.with_status(Job.OPEN):
		var order: int = priorities.order_of(job.type_id)
		if order <= 0 or unreachable.has(job.id) or not _workable(job, nav):
			continue
		if eligible.is_valid() and not bool(eligible.call(job.type_id)):
			continue # the worker's role may not take this job type
		if not tiers.has(order):
			tiers[order] = [] as Array[Job]
		(tiers[order] as Array[Job]).append(job)
	var orders: Array = tiers.keys()
	orders.sort()
	orders.reverse()
	for order: int in orders:
		var best: int = _best_in_tier(worker_cell, tiers[order], nav, unreachable)
		if best != -1:
			return best
	return -1


static func _best_in_tier(worker_cell: Vector2i, jobs: Array[Job], nav: NavGrid, unreachable: Dictionary) -> int:
	var ranked: Array[Job] = jobs.duplicate()
	ranked.sort_custom(func(a: Job, b: Job) -> bool:
		var da: int = _manhattan(worker_cell, a.cell)
		var db: int = _manhattan(worker_cell, b.cell)
		return a.id < b.id if da == db else da < db)
	var best_id: int = -1
	var best_length: int = 0
	for i: int in mini(SHORTLIST_SIZE, ranked.size()):
		var job: Job = ranked[i]
		var route: Array[Vector2i] = route_for(job, nav, worker_cell)
		if route.size() < 2:
			unreachable[job.id] = true
			continue
		var length: int = route.size() - 2 # steps to the approach cell
		if best_id == -1 or length < best_length or (length == best_length and job.id < best_id):
			best_id = job.id
			best_length = length
	return best_id


static func _manhattan(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


## True if a worker could reach the job's cell from outside: rock with a
## walkable neighbour (dig, mine), or any walkable cell for a build job
## (room foundations are walkable floor, GT-04).
static func _workable(job: Job, nav: NavGrid) -> bool:
	if job.is_floor_work():
		return nav.is_walkable(job.cell)
	return nav.is_frontier(job.cell)


## Route from `from` to the job cell, last point = the cell itself (the
## approach cell is the one before it). A build job whose cell the worker
## already stands on returns [from, from] so work starts at once.
static func route_for(job: Job, nav: NavGrid, from: Vector2i) -> Array[Vector2i]:
	if job.is_floor_work() and from == job.cell and nav.is_walkable(from):
		return [from, from] as Array[Vector2i]
	return nav.route_to(job.cell, from)
