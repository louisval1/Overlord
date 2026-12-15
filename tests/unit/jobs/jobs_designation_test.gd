extends GdUnitTestSuite
## M3-S04: designation turns cells into jobs.


func _cells(list: Array) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for item: Vector2i in list:
		cells.append(item)
	return cells


func _designate(board: JobBoard, map: MapData, cells: Array) -> Array[Job]:
	return JobDesignation.designate(board, map, JobsFixtures.tiles(), JobsFixtures.config(), _cells(cells))


func test_one_job_per_diggable_cell_with_type_by_kind() -> void:
	var board := JobBoard.new()
	var created := _designate(board, JobsFixtures.map(), [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)])
	assert_int(created.size()).is_equal(3)
	assert_str(String(created[0].type_id)).is_equal("dig")
	assert_str(String(created[1].type_id)).is_equal("dig")
	assert_str(String(created[2].type_id)).is_equal("mine")
	assert_float(created[0].work_seconds).is_equal(4.0)
	assert_float(created[1].work_seconds).is_equal(12.0)
	assert_float(created[2].work_seconds).is_equal(6.0)


func test_non_diggable_and_uncovered_cells_are_skipped() -> void:
	var board := JobBoard.new()
	var cells := [Vector2i(0, 0), Vector2i(3, 1), Vector2i(4, 1), Vector2i(-1, 0), Vector2i(50, 50)]
	var created := _designate(board, JobsFixtures.map(), cells) # bedrock, floor, gem, off map
	assert_int(created.size()).is_equal(0)
	assert_int(board.with_status(Job.OPEN).size()).is_equal(0)


func test_duplicate_designation_is_a_no_op() -> void:
	var board := JobBoard.new()
	var map := JobsFixtures.map()
	_designate(board, map, [Vector2i(0, 1), Vector2i(1, 1)])
	var again := _designate(board, map, [Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 1)])
	assert_int(again.size()).is_equal(0)
	assert_int(board.with_status(Job.OPEN).size()).is_equal(2)


func test_duplicate_inside_one_payload_makes_one_job() -> void:
	var board := JobBoard.new()
	var created := _designate(board, JobsFixtures.map(), [Vector2i(0, 1), Vector2i(0, 1)])
	assert_int(created.size()).is_equal(1)


func test_tool_designated_payload_feeds_the_board() -> void:
	var map := JobsFixtures.map()
	var config := ConstructionConfig.new()
	config.dug_kind = &"floor"
	config.dig_mode = ConstructionConfig.MODE_DESIGNATE
	var tools := ToolController.new(map, JobsFixtures.tiles(), config)
	tools.set_tool(ToolController.Tool.DIG)
	var board := JobBoard.new()
	tools.designated.connect(func(cells: Array[Vector2i]) -> void:
		JobDesignation.designate(board, map, JobsFixtures.tiles(), JobsFixtures.config(), cells))
	tools.press(Vector2i(0, 0))
	tools.drag_to(Vector2i(4, 1))
	tools.release(Vector2i(4, 1))
	assert_int(board.with_status(Job.OPEN).size()).is_equal(3) # soft, hard, ore; floor, gem and bedrock skipped
