extends GdUnitTestSuite
## M4-S05: lamp oil hourly tick and dark order.

const TABLE := &"guildmasters_table"
const SIDE := 3 # all test rooms are 3x3 so every room burns the same per hour

var _config: EconomyConfig
var _registry: RoomRegistry
var _catalog: RoomCatalog
var _store: OilStore
var _kit: RoomsFixtures.FurnitureKit
var _wallet: Wallet
var _oil: LampOil
var _rooms: Dictionary = {}
var _events: Array[String] = []


func before_test() -> void:
	var data: Dictionary = DataFile.load_dict(EconomyConfig.PATH)
	data["oil_inflow_per_tile_per_day"] = 20 # legacy refinery path (shipped value is 0 since GT-07)
	_config = EconomyConfig.from_dict(data)
	_registry = RoomRegistry.new()
	_catalog = RoomCatalog.load_file()
	_wallet = Wallet.new(0)
	_events.clear()
	for type_id: StringName in [TABLE, &"long_table", &"watchers_nook", &"cartographers_crypt", &"cellar_kitchen"]:
		_rooms[type_id] = _registry.add_room(type_id, Rect2i(0, 0, SIDE, SIDE), 0)
	_kit = RoomsFixtures.FurnitureKit.new()
	_store = OilStore.new(_config, _registry, _kit.rooms) # capacity 0: no Cistern
	_oil = LampOil.new(_config, _registry, _catalog, _store, _wallet)
	_oil.room_darkened.connect(func(r: PlacedRoom) -> void: _events.append("dark:" + String(r.type_id)))
	_oil.room_relit.connect(func(r: PlacedRoom) -> void: _events.append("lit:" + String(r.type_id)))


func _d() -> float:
	return _oil.demand(_rooms[TABLE])


## Stock is set directly (capacity is 0); the tick drains it.
func _tick_with(stock: float) -> void:
	_store.stock = stock
	_oil.hourly_tick()


func test_ample_oil_all_lit() -> void:
	_tick_with(100.0)
	assert_int(_oil.dark_count()).is_equal(0)
	assert_float(_store.stock).is_equal_approx(100.0 - 5.0 * _d(), 0.0001)


func test_shortfall_darkens_in_dark_order() -> void:
	_tick_with(4.5 * _d())
	assert_array(_events).is_equal(["dark:long_table"])
	_tick_with(3.5 * _d())
	assert_array(_events).is_equal(["dark:long_table", "dark:watchers_nook"])
	_tick_with(2.5 * _d())
	assert_array(_events).is_equal(["dark:long_table", "dark:watchers_nook", "dark:cartographers_crypt"])
	_tick_with(1.5 * _d())
	assert_array(_events).contains(["dark:cellar_kitchen"])
	assert_bool(_oil.is_dark(_rooms[TABLE].id)).is_false()


func test_table_goes_dark_only_when_it_alone_is_short() -> void:
	_tick_with(0.5 * _d())
	assert_bool(_oil.is_dark(_rooms[TABLE].id)).is_true()
	assert_int(_oil.dark_count()).is_equal(5)
	assert_float(_store.stock).is_equal_approx(0.5 * _d(), 0.0001) # nothing lit, nothing burned
	_events.clear()
	_tick_with(1.0 * _d())
	assert_array(_events).is_equal(["lit:guildmasters_table"])


func test_relight_is_reverse_order() -> void:
	_tick_with(0.0)
	_events.clear()
	for k: int in [1, 2, 3, 4, 5]:
		_tick_with(float(k) * _d())
	assert_array(_events).is_equal(["lit:guildmasters_table", "lit:cellar_kitchen", "lit:cartographers_crypt", "lit:watchers_nook", "lit:long_table"])


func test_equal_order_darkens_higher_id_first() -> void:
	var extra: PlacedRoom = _registry.add_room(&"long_table", Rect2i(0, 0, SIDE, SIDE), 0)
	_tick_with(5.5 * _d())
	assert_bool(_oil.is_dark(extra.id)).is_true()
	assert_bool(_oil.is_dark(_rooms[&"long_table"].id)).is_false()


func test_override_changes_order() -> void:
	_rooms[&"cellar_kitchen"].dark_order_override = 0
	_tick_with(4.5 * _d())
	assert_array(_events).is_equal(["dark:cellar_kitchen"])


func _cistern_with_tank() -> void:
	var room: PlacedRoom = _registry.add_room(&"lamp_cistern", Rect2i(10, 0, 2, 2), 0)
	_kit.place(room, &"oil_tank", Vector2i(10, 0))


func test_inflow_is_coin_limited_and_costs_coin() -> void:
	_cistern_with_tank() # 4 tiles, capacity 200 (oil tank), inflow 80/24 per hour
	_store.stock = 0.0
	_wallet.funds = 2
	_oil.hourly_tick()
	assert_int(_wallet.funds).is_equal(0)
	assert_float(_store.stock).is_less(2.0) # 2 oil bought, minus burn
	assert_float(_store.stock).is_greater(0.5)
	var before: float = _store.stock
	_oil.hourly_tick() # no coin: no inflow, stock only falls
	assert_float(_store.stock).is_less(before)


func test_inflow_buys_full_amount_when_coin_covers_it() -> void:
	_cistern_with_tank()
	_store.stock = 100.0
	_wallet.funds = 100
	_oil.hourly_tick()
	assert_int(_wallet.funds).is_equal(100 - ceili(80.0 / 24.0)) # 4 coin, rounded up
