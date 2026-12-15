extends GdUnitTestSuite
## RoomCost and RemovalRules.


func test_cost_is_cost_per_tile_times_tiles() -> void:
	var catalog := RoomsFixtures.rooms()
	var per_tile: int = catalog.cost_per_tile(&"bone_bunks")
	assert_int(per_tile).is_greater(0)
	assert_int(RoomCost.cost_of(catalog, &"bone_bunks", Rect2i(0, 0, 2, 3))).is_equal(per_tile * 6)
	assert_int(RoomCost.cost_of(catalog, &"bone_bunks", Rect2i(0, 0, 3, 2))).is_equal(per_tile * 6)
	assert_int(RoomCost.cost_of(catalog, &"nope", Rect2i(0, 0, 3, 3))).is_equal(0)


func test_refund_is_half_rounded_down() -> void:
	assert_int(RoomCost.refund_of(90, 0.5)).is_equal(45)
	assert_int(RoomCost.refund_of(55, 0.5)).is_equal(27)
	assert_int(RoomCost.refund_of(0, 0.5)).is_equal(0)


func test_refund_uses_shipped_rate_and_price_paid() -> void:
	var rate: float = EconomyConfig.load_file().refund_rate
	assert_int(RoomCost.refund_of(90, rate)).is_equal(45)


func test_command_center_is_not_removable() -> void:
	var registry := RoomsFixtures.registry_with_cc()
	var room: PlacedRoom = registry.room_at(Vector2i(1, 1))
	var check: Dictionary = RemovalRules.can_remove(room.id, registry, RoomsFixtures.rooms())
	assert_bool(check["ok"]).is_false()
	assert_str(String(check["reason"])).is_equal("not_removable")


func test_unknown_room_id_cannot_be_removed() -> void:
	var check: Dictionary = RemovalRules.can_remove(99, RoomRegistry.new(), RoomsFixtures.rooms())
	assert_bool(check["ok"]).is_false()
	assert_str(String(check["reason"])).is_equal("unknown_room")


func test_ordinary_room_is_removable() -> void:
	var registry := RoomRegistry.new()
	var room := registry.add_room(&"fences_hoard", Rect2i(0, 0, 2, 2), 40)
	assert_bool(RemovalRules.can_remove(room.id, registry, RoomsFixtures.rooms())["ok"]).is_true()
