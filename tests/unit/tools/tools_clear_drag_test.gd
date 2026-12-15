extends GdUnitTestSuite
## M3-S10: right-drag with the Dig tool clears designations; a plain
## right-click still cancels.

const MAP := "bbbbbbbb\nb.ssssss\nb.ssssss\nbbbbbbbb\n"


func _tools() -> ToolController:
	var config := ConstructionConfig.new()
	config.dug_kind = &"floor"
	return ToolController.new(GridFixtures.small_map(), GridFixtures.catalog(), config)


func test_right_drag_with_dig_emits_clear_requested_with_rect() -> void:
	var tools := _tools()
	tools.set_tool(ToolController.Tool.DIG)
	var rects: Array[Rect2i] = []
	tools.clear_requested.connect(func(r: Rect2i) -> void: rects.append(r))
	tools.press_secondary(Vector2i(0, 1))
	tools.drag_to(Vector2i(1, 2))
	tools.release_secondary(Vector2i(1, 2))
	assert_int(rects.size()).is_equal(1)
	assert_that(rects[0]).is_equal(Rect2i(0, 1, 2, 2))
	assert_bool(tools.is_dragging()).is_false()


func test_clear_drag_reports_preview_rect_and_ends() -> void:
	var tools := _tools()
	tools.set_tool(ToolController.Tool.DIG)
	var previews: Array[Rect2i] = []
	var ended: Array[bool] = []
	tools.clear_drag_changed.connect(func(r: Rect2i) -> void: previews.append(r))
	tools.drag_ended.connect(func() -> void: ended.append(true))
	tools.press_secondary(Vector2i(0, 1))
	tools.drag_to(Vector2i(2, 2))
	tools.release_secondary(Vector2i(2, 2))
	assert_that(previews[previews.size() - 1]).is_equal(Rect2i(0, 1, 3, 2))
	assert_int(ended.size()).is_equal(1)


func test_plain_right_click_with_dig_only_cancels_and_clears_nothing() -> void:
	var tools := _tools()
	tools.set_tool(ToolController.Tool.SELECT)
	tools.click(Vector2i(0, 1))
	tools.set_tool(ToolController.Tool.DIG)
	tools.selected_cell = Vector2i(0, 1)
	var requested: Array[Rect2i] = []
	var cleared: Array[bool] = []
	tools.clear_requested.connect(func(r: Rect2i) -> void: requested.append(r))
	tools.selection_cleared.connect(func() -> void: cleared.append(true))
	tools.press_secondary(Vector2i(1, 1))
	tools.release_secondary(Vector2i(1, 1))
	assert_int(requested.size()).is_equal(0)
	assert_int(cleared.size()).is_equal(1)
	assert_that(tools.selected_cell).is_equal(GridMath.INVALID_CELL)


func test_right_press_with_select_tool_cancels_immediately() -> void:
	var tools := _tools()
	var cleared: Array[bool] = []
	tools.selection_cleared.connect(func() -> void: cleared.append(true))
	tools.click(Vector2i(0, 1))
	tools.press_secondary(Vector2i(0, 1))
	assert_int(cleared.size()).is_equal(1)
	assert_bool(tools.is_dragging()).is_false()


func test_right_press_during_a_dig_drag_cancels_it_as_before() -> void:
	var tools := _tools()
	tools.set_tool(ToolController.Tool.DIG)
	var requested: Array[Rect2i] = []
	tools.clear_requested.connect(func(r: Rect2i) -> void: requested.append(r))
	tools.press(Vector2i(0, 1))
	tools.press_secondary(Vector2i(1, 1))
	assert_bool(tools.is_dragging()).is_false()
	tools.release_secondary(Vector2i(1, 1))
	assert_int(requested.size()).is_equal(0)


func test_cancel_during_clear_drag_abandons_it() -> void:
	var tools := _tools()
	tools.set_tool(ToolController.Tool.DIG)
	var requested: Array[Rect2i] = []
	tools.clear_requested.connect(func(r: Rect2i) -> void: requested.append(r))
	tools.press_secondary(Vector2i(0, 1))
	tools.drag_to(Vector2i(2, 2))
	tools.cancel()
	tools.release_secondary(Vector2i(2, 2))
	assert_int(requested.size()).is_equal(0)
	assert_bool(tools.is_dragging()).is_false()


func test_left_release_does_not_end_a_clear_drag() -> void:
	var tools := _tools()
	tools.set_tool(ToolController.Tool.DIG)
	tools.press_secondary(Vector2i(0, 1))
	tools.release(Vector2i(0, 1))
	assert_bool(tools.is_dragging()).is_true()
