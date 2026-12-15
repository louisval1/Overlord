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
