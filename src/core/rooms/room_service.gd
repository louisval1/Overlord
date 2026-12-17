class_name RoomService
extends RefCounted
## Edits existing zones: expand / shrink to a new rectangle and delete
## (design/zones-and-furniture.md; Louis: "expand, shrink and delete zones").
## Pure logic over injected collaborators, like ConstructionService.
##
## RESIZE: the new rectangle must be a valid zone (same validator as placement:
## min_size, max_size, dug floor, no overlap with other zones). Only the NEW tiles
## are charged; they start unbuilt (the zone is a foundation again until Runners
## build them). Cut tiles refund per tile: unbuilt 100% (unfinished rate), built
## refund_rate (50%), floored. A shrink is REFUSED while any furniture footprint
## would fall outside the new rectangle (`furniture_in_cut`).
## DELETE: removes the zone (also the Guildmaster's Office: hiring is then
## disabled again, crew stay), refunds its furniture and tiles by the same
## rules, drops its build jobs (BuildJobs on room_removed) and its bed / seat
## reservations (reservation_release hook).

## Emitted after a zone was resized: the room, its rectangle before, and the net
## Coin change (negative = paid, positive = refunded).
signal room_resized(room: PlacedRoom, old_rect: Rect2i, coin_delta: int)
## Emitted after a zone was deleted, with the Coin and Supplies refunded in total.
signal room_deleted(room: PlacedRoom, coin_refund: int, supplies_refund: int)

var _map: MapData
var _tile_catalog: TileCatalog
var _room_catalog: RoomCatalog
var _registry: RoomRegistry
var _wallet: Wallet
var _furniture_registry: FurnitureRegistry
var _furniture_service: FurnitureService
var _board: JobBoard
var _refund_rate: float
var _unfinished_refund_rate: float
## Optional func() -> Array[Vector2i]: cells workers stand on (new tiles only).
var worker_cells_source: Callable = Callable()
## Optional func(room_id: int): frees bed / seat reservations (NeedSeeking.release_room).
var reservation_release: Callable = Callable()


func _init(map: MapData, tile_catalog: TileCatalog, room_catalog: RoomCatalog, registry: RoomRegistry,
		wallet: Wallet, furniture_registry: FurnitureRegistry, furniture_service: FurnitureService,
		board: JobBoard, refund_rate: float, unfinished_refund_rate: float = 1.0) -> void:
	_map = map
	_tile_catalog = tile_catalog
	_room_catalog = room_catalog
	_registry = registry
	_wallet = wallet
	_furniture_registry = furniture_registry
	_furniture_service = furniture_service
	_board = board
	_refund_rate = refund_rate
	_unfinished_refund_rate = unfinished_refund_rate


## The zone with this id, or null.
func room(room_id: int) -> PlacedRoom:
	return _registry.get_room(room_id)


## What resizing would do, nothing changes (used for the live preview). `cost`
## is the price of the new tiles only.
func validate_resize(room_id: int, new_rect: Rect2i) -> PlacementResult:
	var room: PlacedRoom = _registry.get_room(room_id)
	var result := PlacementResult.new()
	if room == null:
		result.reason = &"unknown_room"
		result.text = _room_catalog.reason_text(&"unknown_room")
		return result
	var area: Rect2i = new_rect.abs()
	var workers: Array[Vector2i] = []
	if worker_cells_source.is_valid():
		workers.assign(worker_cells_source.call())
	result = PlacementValidator.validate(room.type_id, area, _map, _tile_catalog, _room_catalog,
		_registry, _wallet, workers, room_id)
	if not result.ok:
		return result
	if area == room.rect:
		return _fail(result, &"no_change")
	for item: PlacedFurniture in _furniture_registry.by_room(room_id):
		for cell: Vector2i in item.cells():
			if not area.has_point(cell):
				return _fail(result, &"furniture_in_cut")
	return result


## Resizes a zone. Atomic: on any failure nothing changes. Returns
## {ok, reason, text, coin_delta}.
func resize(room_id: int, new_rect: Rect2i) -> Dictionary:
	var res: PlacementResult = validate_resize(room_id, new_rect)
	if not res.ok:
		return {"ok": false, "reason": res.reason, "text": res.text, "coin_delta": 0}
	var room: PlacedRoom = _registry.get_room(room_id)
	var area: Rect2i = new_rect.abs()
	if not _wallet.spend(res.cost):
		return _refuse(&"cannot_afford", [res.cost])
	if not _wallet.spend_supplies(res.supplies_cost):
		_wallet.credit(res.cost)
		return _refuse(&"cannot_afford_supplies", [res.supplies_cost])
	var total_before: int = room.total_tiles()
	var coin_unit: int = room.price_paid / maxi(total_before, 1)
	var sup_unit: int = room.supplies_paid / maxi(total_before, 1)
	var cut_built: int = 0
	var cut_unbuilt: int = 0
	for cell: Vector2i in RoomCells.of(room.rect):
		if area.has_point(cell):
			continue
		if _tile_is_built(room, cell):
			cut_built += 1
		else:
			cut_unbuilt += 1
	var coin_back: int = RoomCost.refund_of(coin_unit * cut_unbuilt, _unfinished_refund_rate) \
		+ RoomCost.refund_of(coin_unit * cut_built, _refund_rate)
	var sup_back: int = RoomCost.refund_of(sup_unit * cut_unbuilt, _unfinished_refund_rate) \
		+ RoomCost.refund_of(sup_unit * cut_built, _refund_rate)
	var was_complete: bool = room.is_complete()
	var old_rect: Rect2i = room.rect
	room.built_tiles = maxi(room.built_tiles - cut_built, 0)
	room.price_paid = maxi(room.price_paid - coin_unit * (cut_built + cut_unbuilt), 0) + res.cost
	room.supplies_paid = maxi(room.supplies_paid - sup_unit * (cut_built + cut_unbuilt), 0) + res.supplies_cost
	_registry.resize_room(room_id, area) # BuildJobs reposts / drops jobs on this signal
	_wallet.credit(coin_back)
	_wallet.credit_supplies(sup_back)
	if not was_complete and room.is_complete():
		room.completed.emit(room) # a shrink finished the remaining tiles
	var delta: int = coin_back - res.cost
	room_resized.emit(room, old_rect, delta)
	return {"ok": true, "reason": &"", "text": "", "coin_delta": delta}


## What deleting would refund: {coin, supplies} (furniture + zone tiles).
func delete_refund(room_id: int) -> Dictionary:
	var room: PlacedRoom = _registry.get_room(room_id)
	if room == null:
		return {"coin": 0, "supplies": 0}
	var coin: int = 0
	var sup: int = 0
	for item: PlacedFurniture in _furniture_registry.by_room(room_id):
		var rate: float = _refund_rate if item.built else _unfinished_refund_rate
		coin += RoomCost.refund_of(item.coin_paid, rate)
		sup += RoomCost.refund_of(item.supplies_paid, rate)
	var total: int = maxi(room.total_tiles(), 1)
	var built: int = clampi(room.built_tiles, 0, total)
	var coin_unit: int = room.price_paid / total
	var sup_unit: int = room.supplies_paid / total
	coin += RoomCost.refund_of(coin_unit * (total - built), _unfinished_refund_rate) \
		+ RoomCost.refund_of(coin_unit * built, _refund_rate)
	sup += RoomCost.refund_of(sup_unit * (total - built), _unfinished_refund_rate) \
		+ RoomCost.refund_of(sup_unit * built, _refund_rate)
	return {"coin": coin, "supplies": sup}


## Deletes a zone with everything in it. Returns {ok, reason, text, coin,
## supplies}. The Guildmaster's Office zone may be deleted too (hiring turns off
## until a new one is placed; existing crew stay).
func delete(room_id: int) -> Dictionary:
	var room: PlacedRoom = _registry.get_room(room_id)
	if room == null:
		return {"ok": false, "reason": &"unknown_room", "text": _room_catalog.reason_text(&"unknown_room"), "coin": 0, "supplies": 0}
	var coin: int = int(delete_refund(room_id)["coin"])
	var sup: int = int(delete_refund(room_id)["supplies"])
	if reservation_release.is_valid():
		reservation_release.call(room_id)
	_furniture_service.remove_room_furniture(room_id) # refunds the pieces, cancels their jobs
	var total: int = maxi(room.total_tiles(), 1)
	var built: int = clampi(room.built_tiles, 0, total)
	var furniture_coin: int = coin - (RoomCost.refund_of(room.price_paid / total * (total - built), _unfinished_refund_rate)
		+ RoomCost.refund_of(room.price_paid / total * built, _refund_rate))
	var furniture_sup: int = sup - (RoomCost.refund_of(room.supplies_paid / total * (total - built), _unfinished_refund_rate)
		+ RoomCost.refund_of(room.supplies_paid / total * built, _refund_rate))
	_registry.remove_room(room_id) # BuildJobs / StationService cancel the zone's jobs
	_wallet.credit(coin - furniture_coin)
	_wallet.credit_supplies(sup - furniture_sup)
	room_deleted.emit(room, coin, sup)
	return {"ok": true, "reason": &"", "text": "", "coin": coin, "supplies": sup}


func _tile_is_built(room: PlacedRoom, cell: Vector2i) -> bool:
	if room.is_complete():
		return true
	if _board == null:
		return false
	var job: Job = _board.active_job_at(cell)
	return not (job != null and job.type_id == BuildJobs.TYPE_ID)


func _fail(result: PlacementResult, reason: StringName) -> PlacementResult:
	result.ok = false
	result.reason = reason
	result.text = _room_catalog.reason_text(reason)
	return result


func _refuse(reason: StringName, params: Array) -> Dictionary:
	return {"ok": false, "reason": reason, "text": _room_catalog.reason_text(reason, params), "coin_delta": 0}
