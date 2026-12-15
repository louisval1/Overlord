class_name LampOil
extends RefCounted
## Hourly lamp oil tick and dark order (spec: design/m4-economy-and-needs.md
## section 5). Inflow (coin-limited), then demand, then darken by
## (dark_order asc, room id desc) with the Guildmaster's Table last, then burn.
## The lit set is recomputed each hour, so rooms relight in reverse order.

## Emitted once when a room went dark.
signal room_darkened(room: PlacedRoom)
## Emitted once when a dark room was relit.
signal room_relit(room: PlacedRoom)

const HOURS_PER_DAY: float = 24.0

var _config: EconomyConfig
var _registry: RoomRegistry
var _catalog: RoomCatalog
var _store: OilStore
var _wallet: Wallet
var _dark: Dictionary = {} # room id -> true


## Binds the economy numbers, rooms, oil store and wallet.
func _init(config: EconomyConfig, registry: RoomRegistry, catalog: RoomCatalog, store: OilStore, wallet: Wallet) -> void:
	_config = config
	_registry = registry
	_catalog = catalog
	_store = store
	_wallet = wallet
	registry.room_removed.connect(_on_room_removed)


## True if the room is dark.
func is_dark(room_id: int) -> bool:
	return _dark.has(room_id)


## Number of dark rooms.
func dark_count() -> int:
	return _dark.size()


## Dark order of a room: its override, else its type's.
func order_of(room: PlacedRoom) -> int:
	if room.dark_order_override != PlacedRoom.NO_OVERRIDE:
		return room.dark_order_override
	return _catalog.dark_order(room.type_id)


## Oil one room burns per hour.
func demand(room: PlacedRoom) -> float:
	return room.rect.get_area() * _config.oil_burn_per_lit_tile_per_day / HOURS_PER_DAY


## Runs one hour: inflow, darkening, burn.
func hourly_tick() -> void:
	_inflow()
	var rooms: Array[PlacedRoom] = []
	for room: PlacedRoom in _registry.rooms():
		if room.is_complete(): # foundations burn no oil and are never dark
			rooms.append(room)
	rooms.sort_custom(func(a: PlacedRoom, b: PlacedRoom) -> bool:
		var oa: int = order_of(a)
		var ob: int = order_of(b)
		return oa < ob if oa != ob else a.id > b.id)
	var lit: Array[PlacedRoom] = rooms.duplicate()
	var total: float = 0.0
	for room: PlacedRoom in lit:
		total += demand(room)
	var table: PlacedRoom = null
	while _store.stock < total and not lit.is_empty():
		var victim: PlacedRoom = null
		for room: PlacedRoom in lit:
			if room.type_id != _catalog.command_center_id():
				victim = room
				break
		if victim == null:
			victim = lit[0] # only the Table remains
		lit.erase(victim)
		total -= demand(victim)
	var lit_ids: Dictionary = {}
	for room: PlacedRoom in lit:
		lit_ids[room.id] = true
	for room: PlacedRoom in rooms:
		var was_dark: bool = _dark.has(room.id)
		var now_dark: bool = not lit_ids.has(room.id)
		if now_dark and not was_dark:
			_dark[room.id] = true
			room.is_dark = true
			room_darkened.emit(room)
		elif was_dark and not now_dark:
			_dark.erase(room.id)
			room.is_dark = false
			room_relit.emit(room)
	_store.drain(total)


func _inflow() -> void:
	var tiles: int = 0
	for room: PlacedRoom in _registry.complete_rooms_of_type(_config.cistern_room):
		tiles += room.rect.get_area()
	var oil: float = minf(_config.oil_inflow_per_tile_per_day / HOURS_PER_DAY * tiles, _store.capacity() - _store.stock)
	if oil <= 0.0:
		return
	var cost: int = ceili(oil * _config.oil_price)
	if cost > _wallet.funds:
		cost = _wallet.funds
		oil = float(cost) / float(_config.oil_price)
	if cost > 0:
		_wallet.spend(cost)
	_store.add(oil)


func _on_room_removed(room: PlacedRoom) -> void:
	_dark.erase(room.id)
