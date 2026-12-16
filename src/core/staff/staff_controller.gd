class_name StaffController
extends RefCounted
## Runs every worker (M3 spec 4.5 to 4.8, 6): idle -> select -> claim -> walk
## -> work -> finish -> idle. Driven by SimClock.tick (bind_clock) or by an
## explicit tick(n). All timers are whole ticks kept as integers: work ticks =
## ceil(work_seconds / skill * ticks_per_second); ticks per cell =
## ceil(ticks_per_second / move_speed). Selection and claiming run one worker
## at a time in id order, at most MAX_SELECTIONS_PER_TICK workers per tick,
## round-robin by worker id. Pure logic: no nodes; views read the getters.

## A worker finished a job (before the cell changed).
signal job_finished(worker_id: int, job: Job)

## A job was newly found unreachable (no path to any approach cell).
signal unreachable_marked(job_id: int)
## The unreachable cache was emptied (map changed); every job gets another try.
signal unreachable_reset

## Workers that may select per tick (spec 4.6 budget guard).
const MAX_SELECTIONS_PER_TICK: int = 4
## Float noise guard so exact products such as 100.00000000000001 do not ceil up.
const _EPSILON: float = 1e-6

## Per-worker working data (plain values).
class _Run:
	var path: Array[Vector2i] = [] # from the current cell to the approach cell
	var path_index: int = 0
	var step_ticks: int = 0 # ticks spent on the current step
	var work_left: int = 0
	var work_acc: float = 0.0 # fractional work progress (Food/Rest slowdown)

const IDLE_SPREAD_TICKS := 20 # how often idle crew sharing a tile are separated

var _roster: StaffRoster
var _board: JobBoard
var _priorities: JobPriorities
var _nav: NavGrid
var _map: MapData
var _catalog: TileCatalog
var _jobs_config: JobsConfig
var _wallet: Wallet
var _dug_kind: StringName
var _ticks_per_second: int
var _ticks_per_cell: int
var _runs: Dictionary = {} # worker id -> _Run
var _unreachable: Dictionary = {} # job id -> true, cleared on map change
var _announced: Dictionary = {} # job id -> true, those already sent as unreachable_marked
var _changed_cells: Array[Vector2i] = []
var _map_dirty: bool = false
var _seeker: NeedSeeking
var _light: LampLight # lamp speed bonus on station shifts; null when not bound
var _stations: StationService # shift yields (GT-07); null when not bound
var _registry: RoomRegistry # build jobs raise built_tiles here (null until bind_needs)
var _barriers: BarrierRegistry # doors notified when a Runner crosses them (null = none)
var _door_control: DoorControl
var _orders: OrderRunner # player orders (M45-S07); null = none
var _training: TrainingService
var _patrol: PatrolBehaviour # idle guard autopilot; null = none
var _eligibility: JobEligibility # which job types each role may take
var _engagement: Engagement # fights and stances (M45-S08); null = none
var _barrier_jobs: BarrierBuildJobs # barrier build jobs finish here (null = none)
var _trap_jobs: TrapJobs # trap build jobs finish here (null = none)
var _furniture: FurnitureRegistry # furniture build jobs mark pieces built here (null = none)
var _staff_cfg: StaffConfig # info-line texts (set in _init)
var _needs: Needs # work speed multiplier source (null until bind_needs)
var _coin_per_dug_cell: int = 0 # TEMPORARY stub income (see economy.json)
var _economy: EconomyConfig # rock Supplies (supplies_per_soft_rock / hard_rock); null until bind_needs
var _tick_count: int = 0
var _next_select_id: int = 0 # round-robin cursor: lowest worker id served next


func _init(
	roster: StaffRoster, board: JobBoard, priorities: JobPriorities, nav: NavGrid, map: MapData,
	catalog: TileCatalog, jobs_config: JobsConfig, wallet: Wallet, staff_config: StaffConfig,
	sim_config: SimConfig, dug_kind: StringName
) -> void:
	_roster = roster
	_board = board
	_priorities = priorities
	_nav = nav
	_map = map
	_catalog = catalog
	_jobs_config = jobs_config
	_wallet = wallet
	_dug_kind = dug_kind
	_staff_cfg = staff_config
	_eligibility = JobEligibility.new(staff_config)
	_ticks_per_second = maxi(sim_config.ticks_per_second, 1)
	_ticks_per_cell = maxi(_whole_ticks(float(_ticks_per_second) / maxf(staff_config.move_speed, 0.01)), 1)
	_map.cell_changed.connect(_on_cell_changed)
	_board.job_cancelled.connect(_on_job_cancelled)


## Turns on need seeking (M4-S08). Without it workers never eat or sleep.
func bind_needs(needs: Needs, registry: RoomRegistry, room_catalog: RoomCatalog, staff_config: StaffConfig,
		economy: EconomyConfig, sim_config: SimConfig) -> void:
	_needs = needs
	_staff_cfg = staff_config # the data file carries the info-line texts
	_eligibility = JobEligibility.new(staff_config)
	_registry = registry
	_coin_per_dug_cell = economy.stub_coin_per_dug_cell
	_economy = economy
	_light = LampLight.new(economy, registry, room_catalog)
	_seeker = NeedSeeking.new(needs, registry, room_catalog, _nav, _wallet, staff_config, economy,
		sim_config.ticks_per_second, sim_config.ticks_per_day, _ticks_per_cell)


## Binds the station service that applies a finished tend/sort shift (GT-07).
func bind_stations(stations: StationService) -> void:
	_stations = stations


## M45-S04: trap build jobs finish through `jobs`.
func bind_traps(jobs: TrapJobs) -> void:
	_trap_jobs = jobs


## Binds walls and doors: crossing a door edge opens Auto doors (DoorControl) and
## build jobs on a Foundation finish it (BarrierBuildJobs).
func bind_barriers(barriers: BarrierRegistry, door_control: DoorControl, jobs: BarrierBuildJobs) -> void:
	_barriers = barriers
	_door_control = door_control
	_barrier_jobs = jobs


## Binds combat engagement (M45-S08; bind orders first): crew fight, auto-engage and
## Downed crew skip their normal step.
func bind_engagement(engagement: Engagement) -> void:
	_engagement = engagement
	engagement.order_giver = Callable(self, "give_order")
	if _orders != null:
		engagement.bind_runner(_orders)


## Binds the order runner (M45-S07): ordered crew skip jobs and need seeking.
func bind_orders(runner: OrderRunner) -> void:
	_orders = runner
	runner.crossing = Callable(self, "_notify_crossing")
	runner.reclaim = Callable(self, "_reclaim_after_orders")


## Gives a crew member an order: releases its job (remembered, reclaimed after)
## and its need trip. `append` queues behind existing orders. Works while paused.
func give_order(worker_id: int, order: Order, append: bool = false) -> bool:
	var member: StaffMember = _member(worker_id)
	if member == null or _orders == null or not _orders.issue(worker_id, order, append, member.job_id):
		return false
	if member.job_id != StaffMember.NO_JOB:
		_board.release(member.job_id)
	if _seeker != null:
		_seeker.release_member(worker_id)
	member.asleep = false
	_free_worker(worker_id)
	return true


## Esc: clears a unit's orders. True if it had any.
func cancel_orders(worker_id: int) -> bool:
	var member: StaffMember = _member(worker_id)
	return member != null and _orders != null and _orders.cancel(member)


## Binds the idle guard patrol (bind orders first).
func bind_patrol(patrol: PatrolBehaviour) -> void:
	_patrol = patrol


## Gives the controller the retrain service: a member in training is off duty (M45-T1).
func bind_training(training: TrainingService) -> void:
	_training = training


## What a unit is doing, for the selection card: &"guarding", &"fighting",
## &"carrying", &"patrolling" or &"" (jobs, plain moves, need trips).
func behaviour_of(worker_id: int) -> StringName:
	if _member(worker_id) == null:
		return &""
	if _orders != null and _orders.is_ordered(worker_id):
		var front: Order = _orders.queue_of(worker_id).front()
		if front == null:
			return &""
		match front.type:
			Order.Type.GUARD:
				return &"guarding"
			Order.Type.ATTACK, Order.Type.CAPTURE:
				return &"fighting"
			Order.Type.CARRY:
				return &"carrying"
		return &""
	if _seeker != null and _seeker.is_busy(worker_id):
		return &""
	if _patrol != null and _patrol.is_patrolling(worker_id):
		return &"patrolling"
	return &""


## The order runner (null until bind_orders).
func orders() -> OrderRunner:
	return _orders


## Orders finished: take the remembered job back if still open, else idle.
func _reclaim_after_orders(member: StaffMember, job_id: int) -> void:
	_runs.erase(member.id)
	var job: Job = _board.get_job(job_id) if job_id != StaffMember.NO_JOB else null
	if job != null and job.status == Job.OPEN and not _unreachable.has(job_id) and _board.claim(job_id, member.id):
		_begin_claimed(member, job_id)


## Spec 3.3: a Runner about to step through a door edge opens it for the auto-close window.
func _notify_crossing(member: StaffMember, from: Vector2i, to: Vector2i) -> void:
	if _barriers == null or _door_control == null:
		return
	var rec: BarrierRecord = _barriers.at_edge(from, to)
	if rec == null or not rec.is_door():
		return
	var role: StringName = member.role if member.role != &"" else NavGrid.DEFAULT_ROLE
	for leaf: BarrierRecord in _barriers.members(rec):
		_door_control.notify_passage(leaf.id, role)


## Binds the furniture registry so finished build jobs on a piece mark it built (Z3).
func bind_furniture(furniture: FurnitureRegistry) -> void:
	_furniture = furniture


## The need seeker (null until bind_needs).
func seeker() -> NeedSeeking:
	return _seeker


## Runs the controller on the clock's tick signal.
func bind_clock(clock: SimClock) -> void:
	clock.tick.connect(tick)


## The map or the walkability changed without a cell_changed (a room was
## placed or removed). Wakes unreachable jobs on the next tick.
func notify_nav_changed() -> void:
	_map_dirty = true


## Furniture was built or removed on these cells: re-reads their walkability and
## moves anyone standing on a now-blocked cell to the nearest free one.
func furniture_changed(cells: Array[Vector2i]) -> void:
	for cell: Vector2i in cells:
		_nav.refresh_cell(cell)
	for member: StaffMember in _roster.members():
		if cells.has(member.cell) and not _nav.is_walkable(member.cell):
			var spots: Array[Vector2i] = CommandController.formation_cells(_nav, member.cell, 1)
			if not spots.is_empty():
				member.cell = spots[0]
				_free_worker(member.id)
	_map_dirty = true


## A new hire stands on a free tile near the spawn cell instead of on top of the others.
func spread_new_member(member: StaffMember) -> void:
	var taken: Dictionary = {}
	for other: StaffMember in _roster.members():
		if other != member:
			taken[other.cell] = true
	for cell: Vector2i in CommandController.formation_cells(_nav, member.cell, _roster.members().size() + 1):
		if not taken.has(cell):
			member.cell = cell
			return


## Runs `count` simulation ticks.
func tick(count: int = 1) -> void:
	for _i: int in count:
		_step()


## Cells every worker stands on (for ConstructionService.worker_cells_source).
func worker_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for member: StaffMember in _roster.members():
		cells.append(member.cell)
	return cells


## Cell a worker stands on (INVALID_CELL if unknown).
func cell_of(worker_id: int) -> Vector2i:
	var member: StaffMember = _member(worker_id)
	return member.cell if member != null else GridMath.INVALID_CELL


## Position in cell units between cells for smooth movement (cell + fraction
## toward the next path cell). Add 0.5 for the cell centre.
func position_of(worker_id: int) -> Vector2:
	var member: StaffMember = _member(worker_id)
	if member == null:
		return Vector2(GridMath.INVALID_CELL)
	var position := Vector2(member.cell)
	var run: _Run = _runs.get(worker_id, null)
	if member.state == StaffMember.WALKING and run != null and run.path_index + 1 < run.path.size():
		var next := Vector2(run.path[run.path_index + 1])
		position += (next - position) * (float(run.step_ticks) / float(_ticks_per_cell))
	elif member.state == StaffMember.SEEKING and _seeker != null:
		position += _seeker.walk_offset(worker_id)
	elif _orders != null and _orders.is_ordered(worker_id):
		position += _orders.walk_offset(worker_id)
	elif _patrol != null and member.state == StaffMember.WALKING:
		position += _patrol.walk_offset(worker_id)
	return position


## True if the job was found unreachable and the map has not changed since.
func is_unreachable(job_id: int) -> bool:
	return _unreachable.has(job_id)


## Worker drawn on a cell, or -1. A walking worker counts for the cell its
## capsule is over (the nearest cell), so clicking the capsule picks it.
## Several workers on one cell: the lowest id.
func worker_at(cell: Vector2i) -> int:
	for member: StaffMember in _roster.members():
		if visible_cell_of(member.id) == cell:
			return member.id
	return -1


## Cell the worker's capsule is over (INVALID_CELL if unknown).
func visible_cell_of(worker_id: int) -> Vector2i:
	var member: StaffMember = _member(worker_id)
	if member == null:
		return GridMath.INVALID_CELL
	var centre: Vector2 = position_of(worker_id) + Vector2(0.5, 0.5) # world X/Z of the capsule
	return Vector2i(floori(centre.x), floori(centre.y))


## Cell of the job a WORKING worker is busy with (INVALID_CELL when not working or no job).
## The view turns the model to face it.
func work_target_of(worker_id: int) -> Vector2i:
	var member: StaffMember = _member(worker_id)
	if member == null or member.state != StaffMember.WORKING or member.job_id == StaffMember.NO_JOB:
		return GridMath.INVALID_CELL
	var job: Job = _board.get_job(member.job_id)
	return job.cell if job != null else GridMath.INVALID_CELL


## What the info panel shows about a worker (null if unknown).
func worker_info(worker_id: int) -> WorkerInfo:
	var member: StaffMember = _member(worker_id)
	if member == null:
		return null
	var info := WorkerInfo.new()
	info.worker_id = member.id
	info.display_name = member.name
	info.skill = member.skill
	info.state = member.state
	info.food = member.food
	info.rest = member.rest
	info.recreation = member.recreation
	info.shows_recreation = _needs != null and _needs.recreation_enabled()
	info.loyalty = member.loyalty
	info.informer = member.informer
	if member.slept_in_place_today:
		info.notes.append(_staff_cfg.text("slept_on_floor"))
	if member.meal_failed_today:
		info.notes.append(_staff_cfg.text("went_hungry"))
	var job: Job = _board.get_job(member.job_id) if member.job_id != StaffMember.NO_JOB else null
	if job != null:
		info.job_name = _jobs_config.display_name(job.type_id)
		info.job_cell = job.cell
	return info


## StaffMember.IDLE, WALKING or WORKING (&"" if unknown).
func state_of(worker_id: int) -> StringName:
	var member: StaffMember = _member(worker_id)
	return member.state if member != null else &""


## Status icon state id for the worker (StatusIcon), &"" if unknown.
func status_of(worker_id: int) -> StringName:
	var member: StaffMember = _member(worker_id)
	if member == null:
		return &""
	var job: Job = _board.get_job(member.job_id) if member.job_id != StaffMember.NO_JOB else null
	var kind: StringName = _seeker.kind_of(worker_id) if _seeker != null else &""
	var seek_below: float = _needs.food_seek_below() if _needs != null else 0.0
	return StatusIcon.resolve(member.state, job.type_id if job != null else &"", kind, member.food, seek_below)


## Job id the worker holds, or StaffMember.NO_JOB.
func job_of(worker_id: int) -> int:
	var member: StaffMember = _member(worker_id)
	return member.job_id if member != null else StaffMember.NO_JOB


## Whole ticks of work left on the worker's job (0 unless working).
func work_ticks_left(worker_id: int) -> int:
	var run: _Run = _runs.get(worker_id, null)
	var member: StaffMember = _member(worker_id)
	if run == null or member == null or member.state != StaffMember.WORKING:
		return 0
	return run.work_left


## Ticks a worker needs per cell (from move speed).
func ticks_per_cell() -> int:
	return _ticks_per_cell


func _step() -> void:
	_handle_map_changes()
	var workers: Array[StaffMember] = _roster.members() # hire order == ascending id
	_tick_count += 1
	for member: StaffMember in workers:
		if _engagement != null and _engagement.step(member):
			_drop_need_session(member)
			continue # Downed or fighting in place (Hold)
		if _training != null and _training.is_training(member.id):
			_hold_for_training(member)
			continue # off duty while retraining
		if _orders != null and _orders.step(member):
			_drop_need_session(member)
			continue # under player orders: no job work, no need trips
		if _seeker != null:
			_step_needs(member)
		if _patrol != null and not (_seeker != null and _seeker.is_busy(member.id)) and _patrol.patrol_step(member):
			continue # idle guard on patrol
		match member.state:
			StaffMember.WALKING:
				_walk(member)
			StaffMember.WORKING:
				_work(member)
	_select_round(workers)
	if _tick_count % IDLE_SPREAD_TICKS == 0:
		_spread_idle(workers)


## Idle crew sharing a tile step to the nearest free one, so nobody stands on top of another.
func _spread_idle(workers: Array[StaffMember]) -> void:
	var taken: Dictionary = {}
	for member: StaffMember in workers:
		taken[member.cell] = true
	var seen: Dictionary = {}
	for member: StaffMember in workers:
		var idle: bool = member.state == StaffMember.IDLE and not (_orders != null and _orders.is_ordered(member.id)) \
			and not (_seeker != null and _seeker.is_busy(member.id)) and not (_training != null and _training.is_training(member.id))
		if not idle:
			continue
		if not seen.has(member.cell):
			seen[member.cell] = true
			continue
		for cell: Vector2i in CommandController.formation_cells(_nav, member.cell, workers.size() + 1):
			if not taken.has(cell):
				taken.erase(member.cell)
				member.cell = cell
				taken[cell] = true
				seen[cell] = true
				break


## Coalesced once per tick: wake unreachable jobs, finish jobs whose target
## someone else dug (spec 6).
func _handle_map_changes() -> void:
	if not _map_dirty:
		return
	_map_dirty = false
	if not _unreachable.is_empty():
		_unreachable.clear()
		_announced.clear()
		unreachable_reset.emit()
	var cells: Array[Vector2i] = _changed_cells
	_changed_cells = []
	for cell: Vector2i in cells:
		var job: Job = _board.active_job_at(cell)
		if job == null or job.is_floor_work() or DigRules.can_dig(_map, _catalog, cell):
			continue
		if job.status == Job.CLAIMED:
			_free_worker(job.claimed_by)
			_board.release(job.id)
		_board.complete_unworked(job.id)


## A trainee gives up any job and stands still until the timer ends.
func _hold_for_training(member: StaffMember) -> void:
	if member.job_id != StaffMember.NO_JOB:
		_board.release(member.job_id)
	_free_worker(member.id)


## A member pulled into a fight or onto player orders gives up a meal, sleep or break in progress
## (its seat is freed); the need seeks again afterwards.
func _drop_need_session(member: StaffMember) -> void:
	if _seeker != null and _seeker.is_busy(member.id):
		_seeker.release_member(member.id)
		member.asleep = false


## Starts a need trip (releasing the job) or advances the running one.
func _step_needs(member: StaffMember) -> void:
	if _seeker.is_busy(member.id):
		if _seeker.step(member, _tick_count):
			member.state = _seeker.state_of(member.id)
		else:
			member.state = StaffMember.IDLE
		return
	if member.state in [StaffMember.IDLE, StaffMember.WALKING, StaffMember.WORKING] and _seeker.begin(member, _tick_count):
		if member.job_id != StaffMember.NO_JOB:
			_board.release(member.job_id)
		_free_worker(member.id)
		member.state = _seeker.state_of(member.id)


func _select_round(workers: Array[StaffMember]) -> void:
	var idle: Array[StaffMember] = []
	for member: StaffMember in workers:
		if member.state == StaffMember.IDLE and not (_orders != null and _orders.is_ordered(member.id)) \
			and _eligibility.takes_any(member.role):
			idle.append(member)
	if idle.is_empty() or _board.count(Job.OPEN) == 0:
		return
	# Round-robin: start at the first idle worker at or after the cursor.
	var start: int = 0
	while start < idle.size() and idle[start].id < _next_select_id:
		start += 1
	var batch: Array[StaffMember] = []
	for i: int in mini(MAX_SELECTIONS_PER_TICK, idle.size()):
		batch.append(idle[(start + i) % idle.size()])
	_next_select_id = batch[batch.size() - 1].id + 1
	batch.sort_custom(func(a: StaffMember, b: StaffMember) -> bool: return a.id < b.id)
	for member: StaffMember in batch: # one at a time, id order: no double claims
		_select_and_claim(member)


func _select_and_claim(member: StaffMember) -> void:
	var job_id: int = JobSelector.choose(member.cell, _board, _priorities, _nav, _unreachable,
		func(job_type: StringName) -> bool: return _eligibility.allows(member.role, job_type))
	_announce_unreachable()
	if job_id == -1 or not _board.claim(job_id, member.id):
		return
	_begin_claimed(member, job_id)


## Plans the route for a job the member just claimed and starts walking.
func _begin_claimed(member: StaffMember, job_id: int) -> void:
	var job: Job = _board.get_job(job_id)
	var route: Array[Vector2i] = JobSelector.route_for(job, _nav, member.cell)
	if route.size() < 2:
		_unreachable[job_id] = true
		_board.release(job_id)
		_announce_unreachable()
		return
	route.remove_at(route.size() - 1) # stop on the approach cell
	var run := _Run.new()
	run.path = route
	_runs[member.id] = run
	member.job_id = job_id
	member.state = StaffMember.WALKING
	if route.size() == 1:
		_start_work(member, run, job)


func _walk(member: StaffMember) -> void:
	var run: _Run = _runs[member.id]
	var job: Job = _board.get_job(member.job_id)
	var approach: Vector2i = run.path[run.path.size() - 1]
	var next: Vector2i = run.path[run.path_index + 1]
	if job == null or not _nav.is_walkable(approach) or not _nav.is_walkable(next):
		_lose_job(member) # lost approach cell or path (spec 6): release, re-select
		return
	run.step_ticks += 1
	if run.step_ticks == 1:
		_notify_crossing(member, member.cell, next)
	if run.step_ticks < _ticks_per_cell:
		return
	run.step_ticks = 0
	run.path_index += 1
	member.cell = next
	if run.path_index == run.path.size() - 1:
		_start_work(member, run, job)


func _start_work(member: StaffMember, run: _Run, job: Job) -> void:
	member.state = StaffMember.WORKING
	run.work_acc = 0.0
	run.work_left = _whole_ticks(job.work_seconds / maxf(member.skill, 0.01) * float(_ticks_per_second))
	if run.work_left == 0:
		_finish(member, job)


func _work(member: StaffMember) -> void:
	var run: _Run = _runs[member.id]
	var job: Job = _board.get_job(member.job_id)
	if job == null or job.status != Job.CLAIMED or job.claimed_by != member.id:
		_free_worker(member.id)
		return
	# Hungry or tired Runners dig slower (spec m4 section 6); walking is unaffected.
	var speed: float = _needs.work_multiplier(member) if _needs != null else 1.0
	if job.floor_work and _light != null:
		speed *= _light.multiplier_at(job.cell) # lit zones work a little faster
	if job.type_id == &"dig" or job.type_id == &"mine":
		speed *= 1.0 + ResearchService.bonus(&"dig_speed") # Better Picks, Shoring Frames
	run.work_acc += speed
	if run.work_acc >= 1.0 - _EPSILON:
		run.work_acc -= 1.0
		run.work_left -= 1
	if run.work_left <= 0:
		_finish(member, job)


## Completes the job first so the cell_changed that follows finds no active
## job, then digs via the shared rule and pays the mine yield.
func _finish(member: StaffMember, job: Job) -> void:
	_board.complete(job.id)
	if job.type_id == BuildJobs.TYPE_ID:
		# Build job: a furniture piece (Z3) or one more tile of the room (the last fires room_completed).
		var piece: PlacedFurniture = _furniture.at_cell(job.cell) if _furniture != null else null
		if _barrier_jobs != null and _barrier_jobs.complete_at(job.cell):
			pass # a wall or door Foundation was finished
		elif _trap_jobs != null and _trap_jobs.complete_at(job.cell):
			pass # a trap Foundation was finished
		elif piece != null and not piece.built:
			_furniture.mark_built(piece.id)
		elif _registry != null:
			_registry.build_tile_at(job.cell)
		_free_worker(member.id)
		job_finished.emit(member.id, job)
		return
	if job.floor_work:
		# Station shift (tend Cistern, sort Hoard): apply the yield, the service reposts.
		if _stations != null:
			_stations.apply_shift(job)
		_free_worker(member.id)
		job_finished.emit(member.id, job)
		return
	var kind: StringName = DigRules.result_kind(_map, _catalog, job.cell, _dug_kind)
	if kind != &"":
		var dug_from: StringName = _map.get_kind(job.cell)
		_map.set_kind(job.cell, kind)
		if _economy != null:
			_wallet.credit_supplies(_economy.supplies_for_dug(dug_from)) # rock feeds room building
		# TEMPORARY stub income until M7 supply runs land (economy.json stub_coin_per_dug_cell).
		_wallet.credit(_coin_per_dug_cell)
	_wallet.credit_supplies(_jobs_config.supplies_yield(job.type_id))
	_free_worker(member.id)
	job_finished.emit(member.id, job)


func _lose_job(member: StaffMember) -> void:
	_board.release(member.job_id)
	_free_worker(member.id)


func _announce_unreachable() -> void:
	if _unreachable.size() == _announced.size():
		return
	for job_id: int in _unreachable:
		if not _announced.has(job_id):
			_announced[job_id] = true
			unreachable_marked.emit(job_id)


func _free_worker(worker_id: int) -> void:
	var member: StaffMember = _member(worker_id)
	_runs.erase(worker_id)
	if member != null:
		member.state = StaffMember.IDLE
		member.job_id = StaffMember.NO_JOB


func _member(worker_id: int) -> StaffMember:
	for member: StaffMember in _roster.members():
		if member.id == worker_id:
			return member
	return null


func _whole_ticks(value: float) -> int:
	return maxi(ceili(value - _EPSILON), 0)


func _on_cell_changed(cell: Vector2i, _old_kind: StringName, _new_kind: StringName) -> void:
	_changed_cells.append(cell)
	_map_dirty = true


func _on_job_cancelled(_job: Job, freed_worker: int) -> void:
	if freed_worker != Job.NO_WORKER:
		_free_worker(freed_worker)


## Replaces the job eligibility (which job types each role may take); tests and tools.
func bind_job_eligibility(eligibility: JobEligibility) -> void:
	_eligibility = eligibility
