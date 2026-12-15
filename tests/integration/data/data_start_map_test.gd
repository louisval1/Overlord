extends GdUnitTestSuite
## Integration: the shipped data files load together (reads res:// files).


func test_shipped_tiles_and_start_map_load() -> void:
	var catalog := TileCatalog.load_file("res://assets/data/tiles.json")
	assert_that(catalog).is_not_null()
	var result := MapLoader.load_file("res://assets/data/maps/start_map.txt", catalog)
	assert_str(result["error"]).is_empty()
	var map: MapData = result["map"]
	assert_that(map.size()).is_equal(Vector2i(64, 64))


func test_start_map_has_bedrock_border_and_a_dug_start() -> void:
	var catalog := TileCatalog.load_file("res://assets/data/tiles.json")
	var map: MapData = MapLoader.load_file("res://assets/data/maps/start_map.txt", catalog)["map"]
	for i: int in 64:
		assert_str(String(map.get_kind(Vector2i(i, 0)))).is_equal("bedrock")
		assert_str(String(map.get_kind(Vector2i(i, 63)))).is_equal("bedrock")
		assert_str(String(map.get_kind(Vector2i(0, i)))).is_equal("bedrock")
		assert_str(String(map.get_kind(Vector2i(63, i)))).is_equal("bedrock")
	assert_int(map.count_kind(&"floor")).is_greater(50)


func test_camera_config_has_required_keys() -> void:
	var config := DataFile.load_dict("res://assets/data/camera.json")
	for key: String in ["pitch_degrees", "zoom_start", "zoom_min", "zoom_max", "zoom_step"]:
		assert_bool(config.has(key)).override_failure_message("missing " + key).is_true()


func test_spawn_cell_is_walkable_on_shipped_map() -> void:
	var catalog := TileCatalog.load_file("res://assets/data/tiles.json")
	var map: MapData = MapLoader.load_file("res://assets/data/maps/start_map.txt", catalog)["map"]
	var rule := Walkability.new(map, catalog, RoomRegistry.new(), RoomCatalog.load_file())
	var spawn: Vector2i = ConstructionConfig.load_file().spawn_cell
	assert_bool(rule.is_walkable(spawn)).is_true()
