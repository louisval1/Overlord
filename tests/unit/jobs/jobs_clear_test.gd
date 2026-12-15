extends GdUnitTestSuite
## M3-S10: clearing a rectangle cancels open and claimed jobs inside it only.

const MAP := "bbbbbbbb\nb.ssssss\nb.ssssss\nbbbbbbbb\n"


func _cells(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y: int in range(from.y, to.y + 1):
		for x: int in range(from.x, to.x + 1):
			cells.append(Vector2i(x, y))
	return cells


func test_clear_cancels_only_jobs_inside_rect() -> void:
	var world := StaffWorld.new(MAP, Vector2i(1, 1))
	JobDesignation.designate(world.board, world.map, world.tiles, world.jobs_config, _cells(Vector2i(2, 1), Vector2i(7, 2)))
	assert_int(world.board.count(Job.OPEN)).is_equal(12)
	var cancelled: int = JobDesignation.clear(world.board, Rect2i(2, 1, 3, 2))
	assert_int(cancelled).is_equal(6)
	assert_int(world.board.count(Job.OPEN)).is_equal(6)
	assert_object(world.board.active_job_at(Vector2i(2, 1))).is_null()
	assert_object(world.board.active_job_at(Vector2i(5, 1))).is_not_null()


func test_clear_frees_claimed_worker_immediately() -> void:
	var world := StaffWorld.new(MAP, Vector2i(1, 1))
	JobDesignation.designate(world.board, world.map, world.tiles, world.jobs_config, _cells(Vector2i(2, 1), Vector2i(2, 2)))
	world.hire(1)
	world.controller.tick(1)
	assert_str(String(world.controller.state_of(1))).is_not_equal("idle")
	JobDesignation.clear(world.board, Rect2i(2, 1, 1, 2))
	assert_str(String(world.controller.state_of(1))).is_equal("idle")
	assert_int(world.controller.job_of(1)).is_equal(StaffMember.NO_JOB)
	assert_int(world.board.count(Job.OPEN) + world.board.count(Job.CLAIMED)).is_equal(0)


func test_clear_on_empty_area_cancels_nothing() -> void:
	var world := StaffWorld.new(MAP, Vector2i(1, 1))
	assert_int(JobDesignation.clear(world.board, Rect2i(0, 0, 8, 4))).is_equal(0)
