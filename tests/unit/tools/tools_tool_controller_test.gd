extends GdUnitTestSuite
## ToolController routing (SELECT only for now).


func test_click_with_select_emits_cell_info() -> void:
	var tools := ToolController.new(GridFixtures.small_map(), GridFixtures.catalog())
	var infos: Array[CellInfo] = []
	tools.cell_selected.connect(func(i: CellInfo) -> void: infos.append(i))
	tools.click(Vector2i(0, 1))
	assert_int(infos.size()).is_equal(1)
	assert_str(infos[0].display_name).is_equal("Soft rock")
	assert_bool(infos[0].diggable).is_true()
	assert_that(tools.selected_cell).is_equal(Vector2i(0, 1))


func test_cancel_clears_selection_and_emits() -> void:
	var tools := ToolController.new(GridFixtures.small_map(), GridFixtures.catalog())
	var cleared: Array[bool] = []
	tools.selection_cleared.connect(func() -> void: cleared.append(true))
	tools.click(Vector2i(2, 1))
	tools.cancel()
	assert_that(tools.selected_cell).is_equal(GridMath.INVALID_CELL)
	assert_int(cleared.size()).is_equal(1)


func test_hover_emits_cell() -> void:
	var tools := ToolController.new(GridFixtures.small_map(), GridFixtures.catalog())
	var seen: Array[Vector2i] = []
	tools.hover_changed.connect(func(c: Vector2i) -> void: seen.append(c))
	tools.hover(Vector2i(2, 2))
	assert_array(seen).is_equal([Vector2i(2, 2)])


func test_non_select_tool_click_does_nothing_yet() -> void:
	var tools := ToolController.new(GridFixtures.small_map(), GridFixtures.catalog())
	tools.set_tool(ToolController.Tool.DIG)
	tools.click(Vector2i(0, 1))
	assert_that(tools.selected_cell).is_equal(GridMath.INVALID_CELL)


func _dig_tools() -> ToolController:
	var config := ConstructionConfig.new()
	config.dug_kind = &"floor"
	var tools := ToolController.new(GridFixtures.small_map(), GridFixtures.catalog(), config)
	tools.set_tool(ToolController.Tool.DIG)
	return tools


func test_dig_drag_applies_once_on_release() -> void:
	var tools := _dig_tools()
	var map: MapData = tools._map
	var counts: Array[int] = []
	tools.dug.connect(func(n: int) -> void: counts.append(n))
	tools.press(Vector2i(0, 1))
	tools.drag_to(Vector2i(0, 2))
	tools.drag_to(Vector2i(1, 2))
	assert_int(map.count_kind(&"soft_rock")).is_equal(5) # nothing dug yet
	tools.release(Vector2i(1, 2))
	assert_array(counts).is_equal([3]) # (0,1) (0,2) (1,2); (1,1) is floor
	assert_int(map.count_kind(&"soft_rock")).is_equal(2)
	tools.release(Vector2i(1, 2))
	assert_array(counts).is_equal([3])


func test_dig_drag_reports_preview_rect_and_diggable_count() -> void:
	var tools := _dig_tools()
	var rects: Array[Rect2i] = []
	var counts: Array[int] = []
	tools.drag_changed.connect(func(r: Rect2i, n: int) -> void:
		rects.append(r)
		counts.append(n))
	tools.press(Vector2i(2, 1)) # floor
	tools.drag_to(Vector2i(0, 0)) # bedrock row included
	assert_that(rects[0]).is_equal(Rect2i(2, 1, 1, 1))
	assert_int(counts[0]).is_equal(0)
	assert_that(rects[1]).is_equal(Rect2i(0, 0, 3, 2))
	assert_int(counts[1]).is_equal(1) # only (0,1) is soft rock; rest is bedrock or floor


func test_dig_cancel_does_not_dig_and_keeps_selection() -> void:
	var tools := _dig_tools()
	var map: MapData = tools._map
	var ended: Array[bool] = []
	tools.drag_ended.connect(func() -> void: ended.append(true))
	tools.press(Vector2i(0, 1))
	tools.drag_to(Vector2i(0, 2))
	tools.cancel()
	tools.release(Vector2i(0, 2))
	assert_bool(tools.is_dragging()).is_false()
	assert_int(ended.size()).is_equal(1)
	assert_int(map.count_kind(&"soft_rock")).is_equal(5)


func test_dig_single_click_digs_one_cell() -> void:
	var tools := _dig_tools()
	var map: MapData = tools._map
	var counts: Array[int] = []
	tools.dug.connect(func(n: int) -> void: counts.append(n))
	tools.click(Vector2i(0, 1))
	assert_array(counts).is_equal([1])
	assert_str(String(map.get_kind(Vector2i(0, 1)))).is_equal("floor")


func test_dig_click_on_bedrock_digs_nothing_and_emits_nothing() -> void:
	var tools := _dig_tools()
	var counts: Array[int] = []
	tools.dug.connect(func(n: int) -> void: counts.append(n))
	tools.click(Vector2i(0, 0))
	assert_array(counts).is_empty()


func test_dig_press_off_map_starts_no_drag() -> void:
	var tools := _dig_tools()
	tools.press(GridMath.INVALID_CELL)
	assert_bool(tools.is_dragging()).is_false()


func test_dig_release_over_nothing_uses_last_cell() -> void:
	var tools := _dig_tools()
	tools.press(Vector2i(0, 1))
	tools.drag_to(Vector2i(0, 2))
	tools.release(GridMath.INVALID_CELL)
	assert_str(String(tools._map.get_kind(Vector2i(0, 2)))).is_equal("floor")


func test_switching_tool_cancels_drag() -> void:
	var tools := _dig_tools()
	tools.press(Vector2i(0, 1))
	tools.set_tool(ToolController.Tool.SELECT)
	assert_bool(tools.is_dragging()).is_false()
	assert_int(tools._map.count_kind(&"soft_rock")).is_equal(5)


func test_select_press_still_selects_and_cancel_clears() -> void:
	var tools := ToolController.new(GridFixtures.small_map(), GridFixtures.catalog())
	tools.press(Vector2i(0, 1))
	assert_that(tools.selected_cell).is_equal(Vector2i(0, 1))
	tools.cancel()
	assert_that(tools.selected_cell).is_equal(GridMath.INVALID_CELL)
