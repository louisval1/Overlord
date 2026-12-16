extends GdUnitTestSuite
## Lamps are furniture: each built lamp unit adds a lit speed bonus to its zone,
## capped; no upkeep, no dark rooms (design/zones-and-furniture.md, lamps).

var _config: EconomyConfig
var _registry: RoomRegistry
var _kit: RoomsFixtures.FurnitureKit
var _light: LampLight


func before_test() -> void:
	_config = EconomyConfig.load_file()
	_registry = RoomRegistry.new()
	_kit = RoomsFixtures.FurnitureKit.new()
	_light = LampLight.new(_config, _registry, _kit.rooms)


func _bunks() -> PlacedRoom:
	var room: PlacedRoom = _registry.add_room(&"bone_bunks", Rect2i(0, 0, 4, 4), 0)
	_kit.place(room, &"bunk", Vector2i(0, 0)) # required piece: the zone works
	return room


func test_bonus_for_units_scales_and_clamps_to_cap() -> void:
	assert_float(LampLight.bonus_for_units(0, 0.05, 0.25)).is_equal(0.0)
	assert_float(LampLight.bonus_for_units(3, 0.05, 0.25)).is_equal_approx(0.15, 0.0001)
	assert_float(LampLight.bonus_for_units(5, 0.05, 0.25)).is_equal_approx(0.25, 0.0001)
	assert_float(LampLight.bonus_for_units(50, 0.05, 0.25)).is_equal_approx(0.25, 0.0001)


func test_negative_units_and_negative_cap_never_slow_work() -> void:
	assert_float(LampLight.bonus_for_units(-4, 0.05, 0.25)).is_equal(0.0)
	assert_float(LampLight.bonus_for_units(4, 0.05, -1.0)).is_equal(0.0)


func test_zone_with_no_lamps_has_multiplier_one() -> void:
	var room: PlacedRoom = _bunks()
	assert_float(_light.bonus(room)).is_equal(0.0)
	assert_float(_light.multiplier(room.id)).is_equal(1.0)
	assert_float(_light.multiplier_at(Vector2i(1, 1))).is_equal(1.0)


func test_built_lamps_add_bonus_and_rack_counts_double() -> void:
	var room: PlacedRoom = _bunks()
	_kit.place(room, &"candle_stand", Vector2i(0, 3))
	assert_float(_light.multiplier(room.id)).is_equal_approx(1.05, 0.0001)
	_kit.place(room, &"lamp_rack", Vector2i(2, 2)) # 2 lamp units
	assert_float(_light.multiplier(room.id)).is_equal_approx(1.15, 0.0001)
	assert_float(_light.multiplier_at(Vector2i(0, 0))).is_equal_approx(1.15, 0.0001)


func test_unbuilt_lamps_add_nothing_until_built() -> void:
	var room: PlacedRoom = _bunks()
	var ghost: PlacedFurniture = _kit.place(room, &"candle_stand", Vector2i(0, 3), false)
	assert_float(_light.multiplier(room.id)).is_equal(1.0)
	_kit.furniture.mark_built(ghost.id)
	assert_float(_light.multiplier(room.id)).is_equal_approx(1.05, 0.0001)


func test_many_lamps_cap_at_the_configured_bonus() -> void:
	var room: PlacedRoom = _bunks()
	for x: int in 4:
		_kit.place(room, &"candle_stand", Vector2i(x, 3))
		_kit.place(room, &"candle_stand", Vector2i(x, 2))
	assert_float(_light.multiplier(room.id)).is_equal_approx(1.25, 0.0001)


func test_unknown_room_and_empty_cell_are_neutral() -> void:
	assert_float(_light.bonus(null)).is_equal(0.0)
	assert_float(_light.multiplier(9999)).is_equal(1.0)
	assert_float(_light.multiplier_at(Vector2i(40, 40))).is_equal(1.0)
