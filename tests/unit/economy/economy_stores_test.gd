extends GdUnitTestSuite
## M4-S03: economy.json keys, OilStore capacity, Supplies cap, bad-file fallback.

var _config: EconomyConfig
var _registry: RoomRegistry


func before_test() -> void:
	_config = EconomyConfig.load_file()
	_registry = RoomRegistry.new()


func test_config_reads_spec_values() -> void:
	assert_int(_config.supplies_cap_base).is_equal(50)
	assert_int(_config.supplies_cap_per_hoard_tile).is_equal(25)
	assert_int(_config.start_supplies).is_equal(30)
	assert_float(_config.oil_start).is_equal(100.0)
	assert_float(_config.oil_capacity_per_tile).is_equal(50.0)
	assert_float(_config.oil_inflow_per_tile_per_day).is_equal(0.0) # GT-07: oil comes from tending
	assert_int(_config.oil_price).is_equal(1)
	assert_float(_config.dark_work_mult).is_equal(0.5)


func test_oil_capacity_follows_room_add_and_remove() -> void:
	var store := OilStore.new(_config, _registry)
	assert_float(store.capacity()).is_equal(0.0)
	var room: PlacedRoom = _registry.add_room(&"lamp_cistern", Rect2i(0, 0, 2, 2), 0)
	assert_float(store.capacity()).is_equal(200.0)
	_registry.add_room(&"fences_hoard", Rect2i(5, 0, 2, 2), 0)
	assert_float(store.capacity()).is_equal(200.0)
	_registry.remove_room(room.id)
	assert_float(store.capacity()).is_equal(0.0)


func test_start_stock_clamps_to_capacity() -> void:
	_registry.add_room(&"lamp_cistern", Rect2i(0, 0, 1, 1), 0)
	var store := OilStore.new(_config, _registry)
	assert_float(store.stock).is_equal(50.0)
	var none := OilStore.new(_config, RoomRegistry.new())
	assert_float(none.stock).is_equal(0.0)


func test_capacity_loss_clamps_stock_and_signals() -> void:
	var room: PlacedRoom = _registry.add_room(&"lamp_cistern", Rect2i(0, 0, 2, 2), 0)
	var store := OilStore.new(_config, _registry)
	assert_float(store.stock).is_equal(100.0)
	_registry.add_room(&"lamp_cistern", Rect2i(5, 0, 1, 1), 0)
	_registry.remove_room(room.id)
	assert_float(store.capacity()).is_equal(50.0)
	assert_float(store.stock).is_equal(50.0)


func test_add_and_drain_are_bounded() -> void:
	_registry.add_room(&"lamp_cistern", Rect2i(0, 0, 2, 2), 0)
	var store := OilStore.new(_config, _registry)
	assert_float(store.add(500.0)).is_equal(100.0)
	assert_float(store.stock).is_equal(200.0)
	assert_float(store.drain(500.0)).is_equal(200.0)
	assert_float(store.stock).is_equal(0.0)


func test_supplies_cap_follows_hoard_tiles() -> void:
	var wallet := Wallet.new(0, 0)
	var cap := SuppliesCap.new(_config, _registry, wallet)
	assert_int(wallet.supplies_cap).is_equal(50)
	var room: PlacedRoom = _registry.add_room(&"fences_hoard", Rect2i(0, 0, 2, 2), 0)
	assert_int(wallet.supplies_cap).is_equal(150)
	assert_int(cap.compute()).is_equal(150)
	_registry.remove_room(room.id)
	assert_int(wallet.supplies_cap).is_equal(50)


func test_mining_at_the_cap_loses_the_excess() -> void:
	var wallet := Wallet.new(0, 48)
	var cap := SuppliesCap.new(_config, _registry, wallet)
	wallet.credit_supplies(5)
	assert_int(wallet.supplies).is_equal(50)
	wallet.credit_supplies(3)
	assert_int(wallet.supplies).is_equal(50)


func test_cap_drop_clamps_existing_supplies() -> void:
	var wallet := Wallet.new(0, 0)
	var room: PlacedRoom = _registry.add_room(&"fences_hoard", Rect2i(0, 0, 2, 2), 0)
	var cap := SuppliesCap.new(_config, _registry, wallet)
	wallet.credit_supplies(120)
	_registry.remove_room(room.id)
	assert_int(cap.compute()).is_equal(50)
	assert_int(wallet.supplies).is_equal(50)


func test_bad_file_falls_back_with_error() -> void:
	var config: EconomyConfig = EconomyConfig.load_file("res://assets/data/does_not_exist.json")
	assert_int(config.supplies_cap_base).is_equal(50)
	assert_float(config.oil_capacity_per_tile).is_equal(50.0)
	assert_float(config.dark_work_mult).is_equal(0.5)
	var bad: EconomyConfig = EconomyConfig.from_dict({"oil_price": -3, "dark_work_mult": "x"})
	assert_int(bad.oil_price).is_equal(1)
	assert_float(bad.dark_work_mult).is_equal(0.5)
