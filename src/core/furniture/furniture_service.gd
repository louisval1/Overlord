class_name FurnitureService
extends RefCounted
## Places and removes furniture: validates, pays Coin + Supplies up front via
## the Wallet and updates the FurnitureRegistry atomically
## (design/zones-and-furniture.md sections 2 and 4). Placed pieces start
## unbuilt; a Runner build job (later story) calls registry.mark_built.

signal furniture_placed(item: PlacedFurniture)
signal furniture_removed(item: PlacedFurniture, coin_refund: int, supplies_refund: int)

var _catalog: FurnitureCatalog
var _registry: FurnitureRegistry
var _rooms: RoomRegistry
var _wallet: Wallet
var _refund_rate: float
var _unfinished_refund_rate: float
## Removal-block hook: func(item: PlacedFurniture) -> bool, true = blocked
## (bed or seat in use). Invalid Callable = always allowed.
var removal_blocker: Callable = Callable()


func _init(catalog: FurnitureCatalog, registry: FurnitureRegistry, rooms: RoomRegistry,
		wallet: Wallet, refund_rate: float, unfinished_refund_rate: float = 1.0) -> void:
	_catalog = catalog
	_registry = registry
	_rooms = rooms
	_wallet = wallet
	_refund_rate = refund_rate
	_unfinished_refund_rate = unfinished_refund_rate


## Preview: what placing would do, nothing changes.
func validate(piece_id: StringName, room_id: int, origin: Vector2i, rotation: int) -> FurnitureResult:
	return FurnitureValidator.validate(piece_id, _rooms.get_room(room_id), origin, rotation, _catalog, _registry, _wallet)


## Validates, spends Coin and Supplies, adds the piece unbuilt.
func try_place(piece_id: StringName, room_id: int, origin: Vector2i, rotation: int) -> FurnitureResult:
	var res: FurnitureResult = validate(piece_id, room_id, origin, rotation)
	if not res.ok:
		return res
	var piece: FurniturePiece = _catalog.get_piece(piece_id)
	if not _wallet.spend(piece.coin):
		return FurnitureValidator._fail(_catalog, &"cannot_afford", [piece.coin], res)
	if not _wallet.spend_supplies(piece.supplies):
		_wallet.credit(piece.coin)
		return FurnitureValidator._fail(_catalog, &"cannot_afford_supplies", [piece.supplies], res)
	res.item = _registry.add(piece, room_id, origin, rotation, false, piece.coin, piece.supplies)
	furniture_placed.emit(res.item)
	return res


## Removes a piece: unbuilt refunds unfinished_refund_rate, built refund_rate
## (floored). Returns {ok, reason, coin_refund, supplies_refund, text}.
func try_remove(id: int) -> Dictionary:
	var item: PlacedFurniture = _registry.get_item(id)
	if item == null:
		return _remove_fail(&"not_found")
	if removal_blocker.is_valid() and bool(removal_blocker.call(item)):
		return _remove_fail(&"in_use")
	var rate: float = _refund_rate if item.built else _unfinished_refund_rate
	var coin: int = RoomCost.refund_of(item.coin_paid, rate)
	var sup: int = RoomCost.refund_of(item.supplies_paid, rate)
	_registry.remove(id)
	_wallet.credit(coin)
	_wallet.credit_supplies(sup)
	furniture_removed.emit(item, coin, sup)
	return {"ok": true, "reason": &"", "coin_refund": coin, "supplies_refund": sup, "text": ""}


## Removes every piece of a room (zone removal): no in-use block, refunds as
## try_remove. Returns {coin_refund, supplies_refund, count}.
func remove_room_furniture(room_id: int) -> Dictionary:
	var coin: int = 0
	var sup: int = 0
	var count: int = 0
	for item: PlacedFurniture in _registry.by_room(room_id):
		var rate: float = _refund_rate if item.built else _unfinished_refund_rate
		var c: int = RoomCost.refund_of(item.coin_paid, rate)
		var s: int = RoomCost.refund_of(item.supplies_paid, rate)
		_registry.remove(item.id)
		_wallet.credit(c)
		_wallet.credit_supplies(s)
		furniture_removed.emit(item, c, s)
		coin += c
		sup += s
		count += 1
	return {"coin_refund": coin, "supplies_refund": sup, "count": count}


func _remove_fail(reason: StringName) -> Dictionary:
	return {"ok": false, "reason": reason, "coin_refund": 0, "supplies_refund": 0, "text": _catalog.reason_text(reason)}
