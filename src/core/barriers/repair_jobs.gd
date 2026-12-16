class_name RepairJobs
extends RefCounted
## Walls and doors (design/walls-and-doors.md 5.3, story M45-S03k): when a
## barrier breaks, one `repair_barrier` Runner job (floor work, priority Low,
## below building) is posted on one of its two cells. The cost is
## `repair_cost_fraction` (0.4) of the tier cost, rounded up, taken up front
## with Supplies first (a Supplies shortfall is made up in Coin 1:1). An
## unaffordable repair waits in `pending` and is retried by `retry_pending`
## (every RETRY_TICKS when a clock is bound). When the job completes the
## barrier is restored through BarrierRegistry.repair.

const TYPE_ID := &"repair_barrier"
const RETRY_TICKS := 20

signal repair_queued(barrier_id: int)
signal repaired(barrier_id: int)

var _board: JobBoard
var _registry: BarrierRegistry
var _catalog: BarrierCatalog
var _wallet: Wallet
var _by_job: Dictionary = {} # job id -> {barrier: int, coin: int, supplies: int}
var _pending: Array[int] = []
var _tick_acc: int = 0


func _init(board: JobBoard, registry: BarrierRegistry, catalog: BarrierCatalog, wallet: Wallet = null) -> void:
	_board = board
	_registry = registry
	_catalog = catalog
	_wallet = wallet
	registry.barrier_broken.connect(_on_broken)
	registry.barrier_removed.connect(_on_removed)
	board.job_completed.connect(_on_job_completed)
	board.job_cancelled.connect(_on_job_cancelled)


func bind_clock(clock: SimClock) -> void:
	clock.tick.connect(func(count: int) -> void:
		_tick_acc += count
		if _tick_acc >= RETRY_TICKS:
			_tick_acc = 0
			retry_pending())


## Player order (panel Repair button): posts the repair job now for a broken
## barrier. True if a repair job is open afterwards; false when it cannot be paid
## yet (it then waits in `pending` and retries) or the barrier needs no repair.
func request(barrier_id: int) -> bool:
	_pending.erase(barrier_id)
	_post(barrier_id)
	return has_job_for(barrier_id)


## "none", "queued" (a Runner will do it) or "waiting" (for money).
func status_of(barrier_id: int) -> StringName:
	if has_job_for(barrier_id):
		return &"queued"
	return &"waiting" if _pending.has(barrier_id) else &"none"


## Barrier ids waiting for money.
func pending() -> Array[int]:
	return _pending.duplicate()


## True if an open or claimed repair job exists for the barrier.
func has_job_for(barrier_id: int) -> bool:
	for entry: Dictionary in _by_job.values():
		if int(entry["barrier"]) == barrier_id:
			return true
	return false


## Coin and Supplies a repair costs: {coin, supplies}, rounded up.
func cost_of(rec: BarrierRecord) -> Dictionary:
	var fraction: float = _catalog.number(rec.kind, rec.tier, "repair_cost_fraction", 0.4)
	return {"coin": ceili(_catalog.cost_coin(rec.kind, rec.tier) * fraction - 1e-6),
		"supplies": ceili(_catalog.cost_supplies(rec.kind, rec.tier) * fraction - 1e-6)}


## Retries every repair that was unaffordable.
func retry_pending() -> void:
	var waiting: Array[int] = _pending.duplicate()
	_pending.clear()
	for id: int in waiting:
		_post(id)


func _on_broken(id: int) -> void:
	_post(id)


func _post(id: int) -> void:
	var rec: BarrierRecord = _registry.get_record(id)
	if rec == null or has_job_for(id) or (rec.state != BarrierRecord.STATE_BROKEN and rec.state != BarrierRecord.STATE_RUBBLE):
		return
	var paid: Dictionary = _pay(cost_of(rec))
	if paid.is_empty():
		if not _pending.has(id):
			_pending.append(id)
		return
	var seconds: float = _catalog.number(rec.kind, rec.tier, "repair_seconds", _catalog.number(rec.kind, rec.tier, "build_seconds", 4.0))
	for cell: Vector2i in [rec.cell_a, rec.cell_b]:
		var job: Job = _board.add(TYPE_ID, cell, &"", seconds)
		if job != null:
			job.floor_work = true
			_by_job[job.id] = {"barrier": id, "coin": paid["coin"], "supplies": paid["supplies"]}
			repair_queued.emit(id)
			return
	_refund(paid)
	if not _pending.has(id):
		_pending.append(id)


## Supplies first: Supplies cost comes from Supplies, any shortfall from Coin.
func _pay(cost: Dictionary) -> Dictionary:
	if _wallet == null:
		return {"coin": 0, "supplies": 0}
	var from_supplies: int = mini(int(cost["supplies"]), _wallet.supplies)
	var coin: int = int(cost["coin"]) + int(cost["supplies"]) - from_supplies
	if not _wallet.can_afford(coin):
		return {}
	_wallet.spend_supplies(from_supplies)
	_wallet.spend(coin)
	return {"coin": coin, "supplies": from_supplies}


func _refund(paid: Dictionary) -> void:
	if _wallet != null:
		_wallet.credit(int(paid["coin"]))
		_wallet.credit_supplies(int(paid["supplies"]))


func _on_job_completed(job: Job) -> void:
	if not _by_job.has(job.id):
		return
	var barrier: int = int(_by_job[job.id]["barrier"])
	_by_job.erase(job.id)
	if _registry.repair(barrier):
		repaired.emit(barrier)


func _on_job_cancelled(job: Job, _freed: int) -> void:
	if _by_job.has(job.id):
		_refund(_by_job[job.id])
		_by_job.erase(job.id)


func _on_removed(id: int) -> void:
	_pending.erase(id)
	for job_id: int in _by_job.keys():
		if int(_by_job[job_id]["barrier"]) == id:
			_board.cancel(job_id) # job_cancelled refunds
