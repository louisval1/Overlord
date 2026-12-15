extends GdUnitTestSuite
## M3-S08: picking a worker by cell, worker info for the panel.

const WALK_MAP := "bbbbbbbbbb\nb........s\nbbbbbbbbbb\n"


func test_worker_at_returns_lowest_id_on_cell_and_minus_one_elsewhere() -> void:
	var world := StaffWorld.new(WALK_MAP, Vector2i(1, 1))
	world.hire(2)
	assert_int(world.controller.worker_at(Vector2i(1, 1))).is_equal(1)
	assert_int(world.controller.worker_at(Vector2i(2, 1))).is_equal(-1)


func test_walking_worker_is_picked_on_the_cell_its_capsule_is_over() -> void:
	var world := StaffWorld.new(WALK_MAP, Vector2i(1, 1))
	world.hire(1)
	JobDesignation.designate(world.board, world.map, world.tiles, world.jobs_config, [Vector2i(9, 1)] as Array[Vector2i])
	world.controller.tick(1 + world.controller.ticks_per_cell() - 1 + 3) # past halfway into step 2
	var cell: Vector2i = world.controller.visible_cell_of(1)
	assert_int(world.controller.worker_at(cell)).is_equal(1)
	var position: Vector2 = world.controller.position_of(1)
	assert_int(cell.x).is_equal(floori(position.x + 0.5))


func test_worker_info_reports_state_and_job() -> void:
	var world := StaffWorld.new(WALK_MAP, Vector2i(1, 1))
	world.hire(1)
	JobDesignation.designate(world.board, world.map, world.tiles, world.jobs_config, [Vector2i(9, 1)] as Array[Vector2i])
	assert_str(world.controller.worker_info(1).job_name).is_equal("")
	world.controller.tick(2)
	var info: WorkerInfo = world.controller.worker_info(1)
	assert_str(info.display_name).is_equal(world.roster.members()[0].name)
	assert_str(String(info.state)).is_equal("walking")
	assert_str(info.job_name).is_equal("Dig")
	assert_that(info.job_cell).is_equal(Vector2i(9, 1))
	assert_object(world.controller.worker_info(99)).is_null()
