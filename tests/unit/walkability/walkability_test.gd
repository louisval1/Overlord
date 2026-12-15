extends GdUnitTestSuite
## M3-S01: the single walkability rule and the worker-blocks-placement rule.


func _rule(map: MapData, registry: RoomRegistry) -> Walkability:
	return Walkability.new(map, RoomsFixtures.tiles(), registry, RoomsFixtures.rooms())


func test_rock_is_not_walkable_and_floor_is_() -> void:
	var rule := _rule(RoomsFixtures.map_of(RoomsFixtures.SPLIT_MAP), RoomRegistry.new())
	assert_bool(rule.is_walkable(Vector2i(6, 0))).is_false()
	assert_bool(rule.is_walkable(Vector2i(0, 0))).is_true()
	assert_bool(rule.is_walkable(Vector2i(-1, 0))).is_false()


func test_room_cell_is_walkable() -> void:
	var registry := RoomsFixtures.registry_with_cc()
	var rule := _rule(RoomsFixtures.map_of(RoomsFixtures.OPEN_MAP), registry)
	assert_bool(rule.is_walkable(Vector2i(1, 1))).is_true()


func test_room_cell_not_walkable_when_type_says_so() -> void:
	var rooms: RoomCatalog = RoomCatalog.from_json_text('{"types": {"vault": {"walkable": false}}}')
	var registry := RoomRegistry.new()
	registry.add_room(&"vault", Rect2i(0, 0, 2, 2), 0)
	var rule := Walkability.new(RoomsFixtures.map_of(RoomsFixtures.OPEN_MAP), RoomsFixtures.tiles(), registry, rooms)
	assert_bool(rule.is_walkable(Vector2i(0, 0))).is_false()
	assert_bool(rule.is_walkable(Vector2i(5, 5))).is_true()


func test_placement_refused_when_worker_in_rectangle() -> void:
	var map := RoomsFixtures.map_of(RoomsFixtures.OPEN_MAP)
	var workers: Array[Vector2i] = [Vector2i(4, 1)]
	var result := PlacementValidator.validate(&"fences_hoard", Rect2i(3, 0, 2, 2), map, RoomsFixtures.tiles(),
		RoomsFixtures.rooms(), RoomsFixtures.registry_with_cc(), Wallet.new(100000, 100000), workers)
	assert_bool(result.ok).is_false()
	assert_str(String(result.reason)).is_equal("blocked_by_worker")
	assert_str(result.text).is_not_empty()
	assert_str(result.text).is_not_equal("blocked_by_worker")
	assert_array(result.bad_cells).is_equal([Vector2i(4, 1)])


func test_placement_allowed_when_worker_outside_rectangle() -> void:
	var map := RoomsFixtures.map_of(RoomsFixtures.OPEN_MAP)
	var workers: Array[Vector2i] = [Vector2i(9, 5)]
	var result := PlacementValidator.validate(&"fences_hoard", Rect2i(3, 0, 2, 2), map, RoomsFixtures.tiles(),
		RoomsFixtures.rooms(), RoomsFixtures.registry_with_cc(), Wallet.new(100000, 100000), workers)
	assert_bool(result.ok).is_true()


func test_service_uses_worker_cells_source() -> void:
	var map := RoomsFixtures.map_of(RoomsFixtures.OPEN_MAP)
	var wallet := Wallet.new(100000, 100000)
	var service := ConstructionService.new(map, RoomsFixtures.tiles(), RoomsFixtures.rooms(),
		RoomsFixtures.registry_with_cc(), wallet, 0.5)
	service.worker_cells_source = func() -> Array[Vector2i]: return [Vector2i(3, 0)]
	var result := service.try_place(&"fences_hoard", Rect2i(3, 0, 2, 2))
	assert_str(String(result.reason)).is_equal("blocked_by_worker")
	assert_int(wallet.funds).is_equal(100000)


func test_supplies_stub_credit_and_spend() -> void:
	var wallet := Wallet.new(0, 5)
	assert_bool(wallet.spend_supplies(6)).is_false()
	assert_bool(wallet.spend_supplies(5)).is_true()
	wallet.credit_supplies(3)
	assert_int(wallet.supplies).is_equal(3)
	assert_int(wallet.funds).is_equal(0)
