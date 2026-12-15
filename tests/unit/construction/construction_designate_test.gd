extends GdUnitTestSuite
## M3-S01: dig rule shared by instant and designate paths; designate mode.


func _tools(mode: StringName) -> ToolController:
	var config := ConstructionConfig.new()
	config.dug_kind = &"floor"
	config.dig_mode = mode
	var tools := ToolController.new(GridFixtures.small_map(), GridFixtures.catalog(), config)
	tools.set_tool(ToolController.Tool.DIG)
	return tools


func test_result_kind_is_dug_kind_only_for_diggable_cells() -> void:
	var map := GridFixtures.small_map()
	var catalog := GridFixtures.catalog()
	assert_str(String(DigRules.result_kind(map, catalog, Vector2i(0, 1), &"floor"))).is_equal("floor")
	assert_str(String(DigRules.result_kind(map, catalog, Vector2i(1, 1), &"floor"))).is_empty() # floor
	assert_str(String(DigRules.result_kind(map, catalog, Vector2i(0, 0), &"floor"))).is_empty() # bedrock
	assert_str(String(DigRules.result_kind(map, catalog, Vector2i(0, 1), &"nope"))).is_empty()


func test_instant_and_designate_paths_agree_on_cells() -> void:
	var rect := Rect2i(0, 0, 4, 3)
	var instant_map := GridFixtures.small_map()
	var dug: Array[Vector2i] = DigRules.dig_rect(instant_map, GridFixtures.catalog(), rect, &"floor")
	var picked: Array[Vector2i] = DigRules.diggable_cells(GridFixtures.small_map(), GridFixtures.catalog(), rect)
	assert_array(picked).is_equal(dug)
	assert_int(picked.size()).is_equal(DigRules.count_diggable(GridFixtures.small_map(), GridFixtures.catalog(), rect))


func test_designate_release_emits_cells_and_changes_nothing() -> void:
	var tools := _tools(ConstructionConfig.MODE_DESIGNATE)
	var map: MapData = tools._map
	var designated: Array = []
	var dug_counts: Array[int] = []
	tools.designated.connect(func(cells: Array[Vector2i]) -> void: designated.append(cells))
	tools.dug.connect(func(n: int) -> void: dug_counts.append(n))
	tools.press(Vector2i(0, 1))
	tools.drag_to(Vector2i(1, 2))
	tools.release(Vector2i(1, 2))
	assert_int(designated.size()).is_equal(1)
	assert_array(designated[0]).is_equal([Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2)])
	assert_array(dug_counts).is_empty()
	assert_int(map.count_kind(&"soft_rock")).is_equal(5)


func test_designate_over_nothing_diggable_emits_nothing() -> void:
	var tools := _tools(ConstructionConfig.MODE_DESIGNATE)
	var designated: Array = []
	tools.designated.connect(func(cells: Array[Vector2i]) -> void: designated.append(cells))
	tools.click(Vector2i(1, 1))
	assert_array(designated).is_empty()


func test_instant_mode_digs_and_does_not_designate() -> void:
	var tools := _tools(ConstructionConfig.MODE_INSTANT)
	var designated: Array = []
	tools.designated.connect(func(cells: Array[Vector2i]) -> void: designated.append(cells))
	tools.click(Vector2i(0, 1))
	assert_array(designated).is_empty()
	assert_int(tools._map.count_kind(&"soft_rock")).is_equal(4)


func test_shipped_config_defaults_to_instant_with_spawn_cell() -> void:
	var config := ConstructionConfig.load_file()
	assert_str(String(config.dig_mode)).is_equal("instant")
	assert_bool(config.spawn_cell != GridMath.INVALID_CELL).is_true()
