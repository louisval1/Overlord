extends GdUnitTestSuite
## Hallway zone V1: light, decor Loyalty, rug noise, crate cap, one statue per zone.

var _rooms: RoomCatalog
var _furniture: FurnitureRegistry
var _pieces: FurnitureCatalog
var _registry: RoomRegistry
var _hall: PlacedRoom


func before_test() -> void:
	_rooms = RoomCatalog.load_file()
	_pieces = FurnitureCatalog.load_file()
	_furniture = FurnitureRegistry.new()
	_registry = RoomRegistry.new()
	_rooms.bind_furniture(_furniture, _pieces)
	_hall = _registry.add_room(&"hallway", Rect2i(2, 2, 2, 8), 0)


func _put(id: StringName, cell: Vector2i, built: bool = true) -> PlacedFurniture:
	return _furniture.add(_pieces.get_piece(id), _hall.id, cell, 0, built)


func test_hallway_is_a_narrow_cheap_unlocked_zone() -> void:
	assert_bool(_rooms.is_unlocked(&"hallway")).is_true()
	assert_vector(_rooms.min_size(&"hallway")).is_equal(Vector2i(1, 2))
	assert_int(_rooms.cost_per_tile(&"hallway")).is_equal(3)
	assert_bool(_hall.is_complete()).is_true()


func test_lantern_lights_cells_in_reach_only_once_built() -> void:
	var lantern: PlacedFurniture = _put(&"hanging_lantern", Vector2i(2, 4), false)
	assert_int(_rooms.light_at(_hall, Vector2i(2, 5))).is_equal(0)
	lantern.built = true
	assert_int(_rooms.light_at(_hall, Vector2i(2, 5))).is_equal(3)
	assert_int(_rooms.light_at(_hall, Vector2i(2, 7))).is_equal(3)
	assert_int(_rooms.light_at(_hall, Vector2i(2, 8))).is_equal(0)


func test_lit_hallway_cell_counts_as_lit_for_sight() -> void:
	var query := LightQuery.new(_registry, _rooms)
	assert_bool(query.is_lit(Vector2i(2, 5))).is_false()
	_put(&"brazier", Vector2i(2, 5))
	assert_bool(query.is_lit(Vector2i(2, 8))).is_true()


func test_decor_points_add_up() -> void:
	_put(&"hall_bench", Vector2i(2, 2))
	_put(&"banner", Vector2i(2, 4))
	_put(&"statue_niche", Vector2i(2, 5))
	assert_int(_rooms.data_sum(_hall, "loyalty_points")).is_equal(5)


func test_decor_loyalty_is_capped_at_one_a_day() -> void:
	var config: StaffConfig = StaffConfig.load_file()
	var loyalty := Loyalty.new(config)
	loyalty.decor_points = func() -> int: return 3
	assert_int(loyalty.decor_term()).is_equal(0) # under 4 points
	loyalty.decor_points = func() -> int: return 40
	assert_int(loyalty.decor_term()).is_equal(1) # capped


func test_rug_hushes_the_floor() -> void:
	_put(&"rug_runner", Vector2i(2, 3))
	assert_int(_rooms.step_noise_delta_at(_hall, Vector2i(2, 3))).is_equal(-1)
	assert_int(_rooms.step_noise_delta_at(_hall, Vector2i(2, 4))).is_equal(0)


func test_only_one_statue_niche_per_zone() -> void:
	var wallet := Wallet.new(1000, 100)
	var first: FurnitureResult = FurnitureValidator.validate(&"statue_niche", _hall, Vector2i(2, 2), 0, _pieces, _furniture, wallet)
	assert_bool(first.ok).is_true()
	_put(&"statue_niche", Vector2i(2, 2))
	var second: FurnitureResult = FurnitureValidator.validate(&"statue_niche", _hall, Vector2i(2, 6), 0, _pieces, _furniture, wallet)
	assert_bool(second.ok).is_false()
	assert_str(String(second.reason)).is_equal("max_per_zone")


func test_crate_stack_raises_the_supplies_cap() -> void:
	_put(&"crate_stack", Vector2i(2, 3))
	assert_int(_rooms.furniture_sum(_hall, "supplies_cap")).is_equal(10)
