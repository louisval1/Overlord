extends GdUnitTestSuite
## RoomCatalog and the shipped rooms.json.


func test_shipped_file_has_five_unlocked_types() -> void:
	var catalog := RoomsFixtures.rooms()
	var ids: Array[StringName] = catalog.unlocked_ids()
	assert_int(ids.size()).is_equal(5)
	for id: StringName in [&"command_center", &"barracks", &"mess_hall", &"generator_room", &"storage"]:
		assert_bool(catalog.is_unlocked(id)).is_true()


func test_locked_types_are_reported_locked_with_tier() -> void:
	var catalog := RoomsFixtures.rooms()
	for id: StringName in [&"laboratory", &"security_office", &"operations_room", &"training_room"]:
		assert_bool(catalog.has_type(id)).is_true()
		assert_bool(catalog.is_unlocked(id)).is_false()
		assert_int(catalog.tier_of(id)).is_greater(0)
	assert_int(catalog.type_ids().size()).is_equal(9)


func test_shipped_values() -> void:
	var catalog := RoomsFixtures.rooms()
	assert_vector(catalog.min_size(&"barracks")).is_equal(Vector2i(2, 3))
	assert_int(catalog.cost_per_tile(&"barracks")).is_equal(15)
	assert_int(catalog.cost_per_tile(&"generator_room")).is_equal(40)
	assert_str(catalog.display_name(&"mess_hall")).is_equal("Mess Hall")
	assert_bool(catalog.is_unique(&"command_center")).is_true()
	assert_bool(catalog.is_unique(&"storage")).is_false()
	assert_bool(catalog.is_removable(&"command_center")).is_false()
	assert_bool(catalog.is_removable(&"storage")).is_true()


func test_unknown_id_has_safe_fallbacks() -> void:
	var catalog := RoomsFixtures.rooms()
	assert_bool(catalog.has_type(&"nope")).is_false()
	assert_bool(catalog.is_unlocked(&"nope")).is_false()
	assert_int(catalog.cost_per_tile(&"nope")).is_equal(0)
	assert_vector(catalog.min_size(&"nope")).is_equal(Vector2i.ZERO)
	assert_str(catalog.display_name(&"nope")).is_equal("nope")
	assert_bool(catalog.is_removable(&"nope")).is_false()


func test_reason_texts_come_from_data() -> void:
	var catalog := RoomsFixtures.rooms()
	assert_str(catalog.reason_text(&"not_dug")).is_equal("All tiles must be dug floor.")
	assert_str(catalog.reason_text(&"too_small", [2, 3])).is_equal("Too small: needs at least 2 x 3.")
	assert_str(catalog.reason_text(&"cannot_afford", [90])).is_equal("Not enough funds: costs 90.")


func test_invalid_json_returns_null() -> void:
	assert_object(RoomCatalog.from_json_text("[]")).is_null()
