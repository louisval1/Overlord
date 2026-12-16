class_name ConstructionService
extends RefCounted
## Places and removes rooms: validates, moves funds through the Wallet and
## updates the RoomRegistry as one atomic step (design-bible sections 3-4,
## Milestone 2 batch 4). Pure logic, everything injected. Digging stays in
## DigRules / ToolController (no try_dig exists to preserve).

## Emitted after a room was placed and paid for.
signal room_placed(room: PlacedRoom)
## Emitted after a room was removed and its refund credited.
signal room_removed(room: PlacedRoom, refund: int)

var _map: MapData
var _tile_catalog: TileCatalog
var _room_catalog: RoomCatalog
var _registry: RoomRegistry
var _wallet: Wallet
var _refund_rate: float
var _unfinished_refund_rate: float
## Optional provider of the cells workers stand on: func() -> Array[Vector2i].
## Retained for callers; zone placement is no longer blocked by crew standing there.
var worker_cells_source: Callable = Callable()
## Optional hook func(room_id: int) called just before a room is removed, to
## remove its furniture with refunds (FurnitureService.remove_room_furniture).
var room_removal_hook: Callable = Callable()


## Creates the service. refund_rate is the fraction of price paid returned
## on removal (economy.json).
func _init(map: MapData, tile_catalog: TileCatalog, room_catalog: RoomCatalog,
		registry: RoomRegistry, wallet: Wallet, refund_rate: float,
		unfinished_refund_rate: float = 1.0) -> void:
	_map = map
	_tile_catalog = tile_catalog
	_room_catalog = room_catalog
	_registry = registry
	_wallet = wallet
	_refund_rate = refund_rate
	_unfinished_refund_rate = unfinished_refund_rate


## The room catalog (for UI listings and names).
func room_catalog() -> RoomCatalog:
	return _room_catalog


## The room covering a cell, or null.
func room_at(cell: Vector2i) -> PlacedRoom:
	return _registry.room_at(cell)


## What placing would do, without changing anything (used for previews).
func validate(type_id: StringName, rect: Rect2i) -> PlacementResult:
	var workers: Array[Vector2i] = []
	if worker_cells_source.is_valid():
		workers.assign(worker_cells_source.call())
	return PlacementValidator.validate(type_id, rect, _map, _tile_catalog, _room_catalog, _registry, _wallet, workers)


## Places a room: validates, spends the exact cost, registers it. On any
## failure nothing changes and the result says why.
func try_place(type_id: StringName, rect: Rect2i) -> PlacementResult:
	var result: PlacementResult = validate(type_id, rect)
	if not result.ok:
		return result
	if not _wallet.spend(result.cost):
		result.ok = false
		result.reason = &"cannot_afford"
		result.text = _room_catalog.reason_text(&"cannot_afford", [result.cost])
		return result
	if not _wallet.spend_supplies(result.supplies_cost):
		_wallet.credit(result.cost) # roll back the Coin: placement is atomic
		result.ok = false
		result.reason = &"cannot_afford_supplies"
		result.text = _room_catalog.reason_text(&"cannot_afford_supplies", [result.supplies_cost])
		return result
	room_placed.emit(_registry.add_room(type_id, rect, result.cost, false, result.supplies_cost)) # starts as a foundation (GT-03)
	return result


## Removes a room and credits floor(rate x price paid) Coin and floor(rate x Supplies paid) Supplies. Returns
## {ok, reason, refund, text}; text is the player-facing reason ("" when ok).
func try_remove(room_id: int) -> Dictionary:
	var check: Dictionary = RemovalRules.can_remove(room_id, _registry, _room_catalog)
	if not bool(check["ok"]):
		var reason: StringName = check["reason"]
		return {"ok": false, "reason": reason, "refund": 0, "text": _room_catalog.reason_text(reason)}
	var room: PlacedRoom = _registry.get_room(room_id)
	var rate: float = _refund_rate if room.is_complete() else _unfinished_refund_rate
	var refund: int = RoomCost.refund_of(room.price_paid, rate)
	if room_removal_hook.is_valid():
		room_removal_hook.call(room_id)
	_registry.remove_room(room_id)
	_wallet.credit(refund)
	_wallet.credit_supplies(RoomCost.refund_of(room.supplies_paid, rate)) # clamped to the cap
	room_removed.emit(room, refund)
	return {"ok": true, "reason": &"", "refund": refund, "text": ""}
