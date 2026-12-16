extends GdUnitTestSuite
## RoomCatalog and the shipped rooms.json.


func test_shipped_file_has_eight_unlocked_types() -> void:
	var catalog := RoomsFixtures.rooms()
	var ids: Array[StringName] = catalog.unlocked_ids()
	assert_int(ids.size()).is_equal(8)
	for id: StringName in [&"hallway", &"guildmasters_table", &"bone_bunks", &"cellar_kitchen", &"fences_hoard", &"holding_cells", &"crown_and_rat", &"cartographers_crypt"]:
		assert_bool(catalog.is_unlocked(id)).is_true()


func test_locked_types_are_reported_locked_with_tier() -> void:
	var catalog := RoomsFixtures.rooms()
	for id: StringName in [&"watchers_nook", &"long_table"]:
		assert_bool(catalog.has_type(id)).is_true()
		assert_bool(catalog.is_unlocked(id)).is_false()
		assert_int(catalog.tier_of(id)).is_greater(0)
	# The Crown and Rat (GT-12) is unlocked now that Recreation is on.
	assert_bool(catalog.has_type(&"crown_and_rat")).is_true()
	assert_bool(catalog.is_unlocked(&"crown_and_rat")).is_true()
	assert_int(catalog.type_ids().size()).is_equal(10)


func test_shipped_values() -> void:
	var catalog := RoomsFixtures.rooms()
	assert_vector(catalog.min_size(&"bone_bunks")).is_equal(Vector2i(2, 2))
	assert_int(catalog.cost_per_tile(&"bone_bunks")).is_equal(5)
	assert_int(catalog.cost_per_tile(&"guildmasters_table")).is_equal(10)
	assert_int(catalog.supplies_per_tile(&"bone_bunks")).is_equal(0)
	assert_str(catalog.display_name(&"cellar_kitchen")).is_equal("Cellar Kitchen")
	assert_bool(catalog.is_unique(&"guildmasters_table")).is_true()
	assert_bool(catalog.is_unique(&"fences_hoard")).is_false()
	assert_bool(catalog.is_removable(&"guildmasters_table")).is_false()
	assert_bool(catalog.is_removable(&"fences_hoard")).is_true()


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
	assert_str(catalog.reason_text(&"cannot_afford", [90])).is_equal("Not enough coin: costs 90.")


func test_invalid_json_returns_null() -> void:
	assert_object(RoomCatalog.from_json_text("[]")).is_null()


func test_catalog_has_eight_room_types_and_five_roles() -> void:
	assert_int(RoomsFixtures.rooms().type_ids().size()).is_equal(10)
	var staff := StaffConfig.load_file()
	assert_int(staff.role_ids().size()).is_equal(5)
	assert_str(String(staff.default_role)).is_equal("runner")
	assert_bool(staff.is_live(&"runner")).is_true()
	assert_bool(staff.is_live(&"fixer")).is_false()
