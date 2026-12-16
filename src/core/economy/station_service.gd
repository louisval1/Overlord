class_name StationService
extends RefCounted
## GT-06/GT-07 (design/gate-tuning.md B): keeps one Low-priority job per
## station cell of every COMPLETE room that has a `station` block in rooms.json
## (Hoard: sort_hoard) while its store is below cap.
## At cap (Supplies full) no jobs are
## posted and open ones are withdrawn; they return when stock drops. A Runner
## finishing a shift calls apply_shift, which pays the yield.
##
## TEMPORARY: Hoard sorting makes
## Supplies from nothing until M7 supply runs land (like the stub Coin income).

var _board: JobBoard
var _registry: RoomRegistry
var _catalog: RoomCatalog
var _economy: EconomyConfig
var _wallet: Wallet
var _refreshing: bool = false


## Binds everything and posts jobs for rooms that already exist.
func _init(board: JobBoard, registry: RoomRegistry, catalog: RoomCatalog, economy: EconomyConfig,
		wallet: Wallet) -> void:
	_board = board
	_registry = registry
	_catalog = catalog
	_economy = economy
	_wallet = wallet
	registry.room_added.connect(func(_r: PlacedRoom) -> void: refresh())
	registry.room_completed.connect(func(_r: PlacedRoom) -> void: refresh())
	registry.room_removed.connect(_on_room_removed)
	registry.room_resized.connect(func(_r: PlacedRoom, _old: Rect2i) -> void: refresh())
	catalog.furniture_changed.connect(func() -> void: refresh())
	wallet.funds_changed.connect(func(_f: int) -> void: refresh())
	wallet.supplies_changed.connect(func(_s: int) -> void: refresh())
	refresh()


var _research: ResearchService


## Research stations only post shifts while a project is running.
func bind_research(research: ResearchService) -> void:
	_research = research
	research.changed.connect(refresh)


## Station cells of a room: the first cell of each BUILT furniture piece that adds
## `stations` (Z5), in a working zone only (complete, required pieces built).
## Empty for a room without a station block.
func station_cells(room: PlacedRoom) -> Array[Vector2i]:
	if _catalog.station_of(room.type_id).is_empty():
		return [] as Array[Vector2i]
	return _catalog.station_cells(room)


## True if the room's store wants another shift right now.
func wants_shift(room: PlacedRoom) -> bool:
	var station: Dictionary = _catalog.station_of(room.type_id)
	if station.is_empty() or not room.is_complete():
		return false
	if station["resource"] == &"research":
		return _research != null and _research.has_active()
	return _wallet.supplies_cap < 0 or _wallet.supplies < _wallet.supplies_cap


## Brings the board in step with the stores: posts missing jobs, withdraws
## open ones that have no demand.
func refresh() -> void:
	if _refreshing:
		return
	_refreshing = true
	var live: Array[Vector2i] = []
	for room: PlacedRoom in _registry.rooms():
		var station: Dictionary = _catalog.station_of(room.type_id)
		if station.is_empty():
			continue
		var type_id: StringName = station["job_type"]
		var wanted: bool = wants_shift(room)
		for cell: Vector2i in station_cells(room):
			live.append(cell)
			var job: Job = _board.active_job_at(cell)
			if wanted and job == null:
				var posted: Job = _board.add(type_id, cell, &"", float(station["shift_seconds"]))
				if posted != null:
					posted.floor_work = true
			elif not wanted and job != null and job.type_id == type_id and job.status == Job.OPEN:
				_board.cancel(job.id)
	_cancel_stray(live)
	_refreshing = false


## Withdraws station jobs whose cell is no longer a live station (piece removed
## or zone stopped working).
func _cancel_stray(live: Array[Vector2i]) -> void:
	var types: Array[StringName] = []
	for room: PlacedRoom in _registry.rooms():
		var station: Dictionary = _catalog.station_of(room.type_id)
		if not station.is_empty() and not types.has(station["job_type"]):
			types.append(station["job_type"])
	for job: Job in _board.with_status(Job.OPEN) + _board.with_status(Job.CLAIMED):
		if job.floor_work and types.has(job.type_id) and not live.has(job.cell):
			_board.cancel(job.id)


## Applies the yield of a finished station shift (job already completed on the
## board). Supplies: clamped to the cap.
func apply_shift(job: Job) -> void:
	var room: PlacedRoom = _registry.room_at(job.cell)
	if room == null:
		return
	var station: Dictionary = _catalog.station_of(room.type_id)
	if station.is_empty() or station["job_type"] != job.type_id:
		return
	var units: int = int(station["yield_per_shift"])
	if station["resource"] == &"research":
		if _research != null:
			_research.add_points(float(units))
		refresh()
		return
	_wallet.credit_supplies(units)
	refresh()


func _on_room_removed(room: PlacedRoom) -> void:
	for cell: Vector2i in room.cells():
		var job: Job = _board.active_job_at(cell)
		if job != null and job.floor_work:
			_board.cancel(job.id)
