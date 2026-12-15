extends GdUnitTestSuite
## M4-S03: economy.json keys, OilStore capacity, Supplies cap, bad-file fallback.

var _config: EconomyConfig
var _registry: RoomRegistry
var _kit: RoomsFixtures.FurnitureKit


func before_test() -> void:
	_config = EconomyConfig.load_file()
	_registry = RoomRegistry.new()
	_kit = RoomsFixtures.FurnitureKit.new()


func test_config_reads_spec_values() -> void:
	assert_int(_config.supplies_cap_base).is_equal(50)
	assert_int(_config.start_supplies).is_equal(30)
	assert_float(_config.oil_start).is_equal(100.0)
	assert_float(_config.oil_inflow_per_tile_per_day).is_equal(0.0) # GT-07: oil comes from tending
	assert_int(_config.oil_price).is_equal(1)
	assert_float(_config.dark_work_mult).is_equal(0.5)


func _cistern(rect: Rect2i = Rect2i(0, 0, 3, 3), tank: bool = true) -> PlacedRoom:
	var room: PlacedRoom = _registry.add_room(&"lamp_cistern", rect, 0)
	if tank:
		_kit.place(room, &"oil_tank", rect.position)
	return room


func test_oil_capacity_sums_built_furniture_and_follows_changes() -> void:
	var store := OilStore.new(_config, _registry, _kit.rooms)
	assert_float(store.capacity()).is_equal(0.0)
	var room: PlacedRoom = _cistern()
	assert_float(store.capacity()).is_equal(200.0) # oil_tank
	var rack: PlacedFurniture = _kit.place(room, &"oil_drum_rack", Vector2i(2, 0))
	assert_float(store.capacity()).is_equal(250.0)
	_registry.add_room(&"fences_hoard", Rect2i(5, 0, 2, 2), 0)
	assert_float(store.capacity()).is_equal(250.0)
	_kit.furniture.remove(rack.id)
	assert_float(store.capacity()).is_equal(200.0)
	_registry.remove_room(room.id)
	assert_float(store.capacity()).is_equal(0.0)


func test_ghost_furniture_and_missing_tank_add_no_oil() -> void:
	var store := OilStore.new(_config, _registry, _kit.rooms)
	var room: PlacedRoom = _cistern(Rect2i(0, 0, 3, 3), false)
	_kit.place(room, &"oil_drum_rack", Vector2i(2, 0)) # built, but no tank: zone does nothing
	assert_float(store.capacity()).is_equal(0.0)
	var tank: PlacedFurniture = _kit.place(room, &"oil_tank", Vector2i(0, 0), false) # ghost
	assert_float(store.capacity()).is_equal(0.0)
	_kit.furniture.mark_built(tank.id)
	assert_float(store.capacity()).is_equal(250.0)


func test_start_stock_clamps_to_capacity() -> void:
	_cistern(Rect2i(0, 0, 2, 2))
	var data: Dictionary = DataFile.load_dict(EconomyConfig.PATH)
	data["oil_start"] = 500
	var store := OilStore.new(EconomyConfig.from_dict(data), _registry, _kit.rooms)
	assert_float(store.stock).is_equal(200.0)
	var none := OilStore.new(_config, RoomRegistry.new(), _kit.rooms)
	assert_float(none.stock).is_equal(0.0)


func test_capacity_loss_clamps_stock_and_signals() -> void:
	var room: PlacedRoom = _cistern()
	var store := OilStore.new(_config, _registry, _kit.rooms)
	assert_float(store.stock).is_equal(100.0)
	var rack: PlacedFurniture = _kit.place(room, &"oil_drum_rack", Vector2i(2, 0))
	store.add(1000.0)
	assert_float(store.stock).is_equal(250.0)
	var seen: Array[float] = []
	store.oil_changed.connect(func(_s: float, c: float) -> void: seen.append(c))
	_kit.furniture.remove(rack.id)
	assert_float(store.capacity()).is_equal(200.0)
	assert_float(store.stock).is_equal(200.0)
	assert_array(seen).is_equal([200.0])


func test_add_and_drain_are_bounded() -> void:
	_cistern()
	var store := OilStore.new(_config, _registry, _kit.rooms)
	assert_float(store.add(500.0)).is_equal(100.0)
	assert_float(store.stock).is_equal(200.0)
	assert_float(store.drain(500.0)).is_equal(200.0)
	assert_float(store.stock).is_equal(0.0)


func _hoard(chest: bool = true) -> PlacedRoom:
	var room: PlacedRoom = _registry.add_room(&"fences_hoard", Rect2i(0, 0, 3, 3), 0)
	if chest:
		_kit.place(room, &"chest_closed", Vector2i(0, 0))
	return room


func test_supplies_cap_is_base_plus_hoard_furniture() -> void:
	var wallet := Wallet.new(0, 0)
	var cap := SuppliesCap.new(_config, _registry, wallet, _kit.rooms)
	assert_int(wallet.supplies_cap).is_equal(50)
	var room: PlacedRoom = _hoard()
	assert_int(wallet.supplies_cap).is_equal(100) # chest +50
	_kit.place(room, &"crate_sacks", Vector2i(1, 0))
	assert_int(cap.compute()).is_equal(125)
	assert_int(wallet.supplies_cap).is_equal(125)
	_registry.remove_room(room.id)
	assert_int(wallet.supplies_cap).is_equal(50)


func test_hoard_without_chest_or_with_ghost_adds_no_cap() -> void:
	var wallet := Wallet.new(0, 0)
	var cap := SuppliesCap.new(_config, _registry, wallet, _kit.rooms)
	var room: PlacedRoom = _hoard(false)
	_kit.place(room, &"crate_sacks", Vector2i(1, 0)) # no chest: zone does nothing
	assert_int(cap.compute()).is_equal(50)
	var chest: PlacedFurniture = _kit.place(room, &"chest_closed", Vector2i(0, 0), false)
	assert_int(cap.compute()).is_equal(50)
	_kit.furniture.mark_built(chest.id)
	assert_int(cap.compute()).is_equal(125)


func test_mining_at_the_cap_loses_the_excess() -> void:
	var wallet := Wallet.new(0, 48)
	var cap := SuppliesCap.new(_config, _registry, wallet, _kit.rooms)
	wallet.credit_supplies(5)
	assert_int(wallet.supplies).is_equal(50)
	wallet.credit_supplies(3)
	assert_int(wallet.supplies).is_equal(50)


func test_cap_drop_clamps_existing_supplies() -> void:
	var wallet := Wallet.new(0, 0)
	var room: PlacedRoom = _hoard()
	var cap := SuppliesCap.new(_config, _registry, wallet, _kit.rooms)
	wallet.credit_supplies(120)
	assert_int(wallet.supplies).is_equal(100)
	_registry.remove_room(room.id)
	assert_int(cap.compute()).is_equal(50)
	assert_int(wallet.supplies).is_equal(50)


func test_bad_file_falls_back_with_error() -> void:
	var config: EconomyConfig = EconomyConfig.load_file("res://assets/data/does_not_exist.json")
	assert_int(config.supplies_cap_base).is_equal(50)
	assert_float(config.dark_work_mult).is_equal(0.5)
	var bad: EconomyConfig = EconomyConfig.from_dict({"oil_price": -3, "dark_work_mult": "x"})
	assert_int(bad.oil_price).is_equal(1)
	assert_float(bad.dark_work_mult).is_equal(0.5)
