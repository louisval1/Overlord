extends GdUnitTestSuite
## M4-S02: per-cell plain-data fields and sparse to_dict()/from_dict().


func _one_of_each() -> MapData:
	var map := MapData.new(4, 3, &"floor")
	map.set_kind(Vector2i(1, 1), &"soft_rock")
	map.set_level(Vector2i(0, 0), 2)
	map.set_wet(Vector2i(1, 0), 3)
	map.set_support(Vector2i(2, 0), 4)
	map.set_hidden(Vector2i(3, 0), true)
	map.set_fittings(Vector2i(0, 2), [&"lamp", &"door"])
	return map


func test_defaults_come_from_tiles_json() -> void:
	var map := MapData.new(2, 2, &"floor")
	var cell := Vector2i(1, 1)
	assert_int(map.get_level(cell)).is_equal(0)
	assert_int(map.get_wet(cell)).is_equal(0)
	assert_int(map.get_support(cell)).is_equal(0)
	assert_bool(map.is_hidden(cell)).is_false()
	assert_array(map.get_fittings(cell)).is_empty()


func test_default_map_round_trips_to_equal_map() -> void:
	var map := MapData.new(4, 3, &"floor")
	var copy: MapData = MapData.from_dict(map.to_dict())
	assert_bool(copy.equals(map)).is_true()


func test_one_non_default_of_each_field_round_trips_exactly() -> void:
	var map: MapData = _one_of_each()
	var copy: MapData = MapData.from_dict(map.to_dict())
	assert_bool(copy.equals(map)).is_true()
	assert_int(copy.get_level(Vector2i(0, 0))).is_equal(2)
	assert_int(copy.get_wet(Vector2i(1, 0))).is_equal(3)
	assert_int(copy.get_support(Vector2i(2, 0))).is_equal(4)
	assert_bool(copy.is_hidden(Vector2i(3, 0))).is_true()
	assert_array(copy.get_fittings(Vector2i(0, 2))).is_equal([&"lamp", &"door"])
	assert_str(String(copy.get_kind(Vector2i(1, 1)))).is_equal("soft_rock")


func test_survives_json_text_round_trip() -> void:
	var map: MapData = _one_of_each()
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(map.to_dict()))
	assert_bool(MapData.from_dict(parsed).equals(map)).is_true()


func test_sparse_dict_omits_default_cells() -> void:
	assert_dict(MapData.new(4, 3, &"floor").to_dict()["cells"]).is_empty()
	var map: MapData = _one_of_each()
	assert_int((map.to_dict()["cells"] as Dictionary).size()).is_equal(5)
	map.set_level(Vector2i(0, 0), 0)
	assert_bool((map.to_dict()["cells"] as Dictionary).has("0,0")).is_false()


func test_unknown_keys_are_ignored_with_error_log() -> void:
	var data: Dictionary = _one_of_each().to_dict()
	data["bogus"] = 1
	(data["cells"] as Dictionary)["0,0"]["mystery"] = 9
	var copy: MapData = MapData.from_dict(data)
	assert_bool(copy.equals(_one_of_each())).is_true()


func test_out_of_bounds_writes_are_rejected() -> void:
	var map := MapData.new(2, 2, &"floor")
	assert_bool(map.set_wet(Vector2i(5, 5), 1)).is_false()
	assert_int(map.get_wet(Vector2i(5, 5))).is_equal(0)
