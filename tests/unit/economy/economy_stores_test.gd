extends GdUnitTestSuite
## M4-S03: economy.json keys, Supplies cap, bad-file fallback.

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
	assert_float(_config.lamp_bonus_per_piece).is_equal_approx(0.05, 0.0001)
	assert_float(_config.lamp_bonus_cap).is_equal_approx(0.25, 0.0001)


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
	assert_float(config.lamp_bonus_per_piece).is_equal_approx(0.05, 0.0001)
	var bad: EconomyConfig = EconomyConfig.from_dict({"lamp_bonus_per_piece": -3, "lamp_bonus_cap": "x"})
	assert_float(bad.lamp_bonus_per_piece).is_equal_approx(0.05, 0.0001)
	assert_float(bad.lamp_bonus_cap).is_equal_approx(0.25, 0.0001)
