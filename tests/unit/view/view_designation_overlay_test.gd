extends GdUnitTestSuite
## M3-S08: designation overlay: one MultiMesh, incremental, red when unreachable.

const MAP := "bbbbbbbb\nb.sssb.s\nbbbbbbbb\n" # (7,1) is rock beside a sealed floor pocket


func _setup() -> Array:
	var world := StaffWorld.new(MAP, Vector2i(1, 1))
	var overlay: DesignationOverlay = auto_free(DesignationOverlay.new())
	add_child(overlay)
	overlay.bind(world.board, world.controller, world.map, world.tiles)
	return [world, overlay]


func _designate(world: StaffWorld, cells: Array[Vector2i]) -> void:
	JobDesignation.designate(world.board, world.map, world.tiles, world.jobs_config, cells)


func test_marker_count_equals_open_plus_claimed_jobs() -> void:
	var parts := _setup()
	var world: StaffWorld = parts[0]
	var overlay: DesignationOverlay = parts[1]
	_designate(world, [Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1)] as Array[Vector2i])
	world.hire(1)
	world.controller.tick(1) # one job claimed
	assert_int(world.board.count(Job.CLAIMED)).is_equal(1)
	assert_int(overlay.marker_count()).is_equal(world.board.count(Job.OPEN) + world.board.count(Job.CLAIMED))
	assert_int(overlay.marker_count()).is_equal(3)


func test_markers_are_amber_and_one_multimesh_serves_many_cells() -> void:
	var parts := _setup()
	var world: StaffWorld = parts[0]
	var overlay: DesignationOverlay = parts[1]
	_designate(world, [Vector2i(2, 1), Vector2i(3, 1)] as Array[Vector2i])
	var colour: Color = overlay.marker_color_at(Vector2i(2, 1))
	assert_float(colour.r).is_equal_approx(UiPalette.AMBER.r, 0.001)
	assert_float(colour.g).is_equal_approx(UiPalette.AMBER.g, 0.001)
	assert_float(colour.a).is_greater(0.0)
	assert_int(overlay.node_count()).is_equal(1)


func test_large_designation_still_uses_one_node() -> void:
	var rows: PackedStringArray = ["b".repeat(102)]
	for _y: int in 100:
		rows.append("b" + "s".repeat(100) + "b")
	rows.append("b".repeat(102))
	var world := StaffWorld.new("\n".join(rows) + "\n", Vector2i(1, 1))
	var overlay: DesignationOverlay = auto_free(DesignationOverlay.new())
	add_child(overlay)
	overlay.bind(world.board, world.controller, world.map, world.tiles)
	var cells: Array[Vector2i] = []
	for y: int in range(1, 101):
		for x: int in range(1, 101):
			cells.append(Vector2i(x, y))
	_designate(world, cells)
	assert_int(overlay.marker_count()).is_equal(10000)
	assert_int(overlay.node_count()).is_equal(1)


func test_unreachable_job_is_red_and_reachable_stays_amber() -> void:
	var parts := _setup()
	var world: StaffWorld = parts[0]
	var overlay: DesignationOverlay = parts[1]
	_designate(world, [Vector2i(2, 1), Vector2i(7, 1)] as Array[Vector2i])
	world.hire(1)
	world.controller.tick(1)
	assert_float(overlay.marker_color_at(Vector2i(7, 1)).r).is_equal_approx(UiPalette.SIGNAL_RED.r, 0.001)
	assert_float(overlay.marker_color_at(Vector2i(7, 1)).g).is_equal_approx(UiPalette.SIGNAL_RED.g, 0.001)
	assert_float(overlay.marker_color_at(Vector2i(2, 1)).g).is_equal_approx(UiPalette.AMBER.g, 0.001)


func test_cancel_removes_only_that_marker() -> void:
	var parts := _setup()
	var world: StaffWorld = parts[0]
	var overlay: DesignationOverlay = parts[1]
	_designate(world, [Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1)] as Array[Vector2i])
	world.board.cancel(world.board.active_job_at(Vector2i(2, 1)).id)
	assert_int(overlay.marker_count()).is_equal(2)
	assert_bool(overlay.has_marker_at(Vector2i(2, 1))).is_false()
	assert_bool(overlay.has_marker_at(Vector2i(3, 1))).is_true()
	assert_bool(overlay.has_marker_at(Vector2i(4, 1))).is_true()
	assert_float(overlay.marker_color_at(Vector2i(4, 1)).g).is_equal_approx(UiPalette.AMBER.g, 0.001)


func test_completed_job_removes_its_marker() -> void:
	var parts := _setup()
	var world: StaffWorld = parts[0]
	var overlay: DesignationOverlay = parts[1]
	_designate(world, [Vector2i(2, 1)] as Array[Vector2i])
	world.hire(1)
	var steps: int = 0
	while world.board.count(Job.DONE) == 0 and steps < 400:
		world.controller.tick(1)
		steps += 1
	assert_int(world.board.count(Job.DONE)).is_equal(1)
	assert_int(overlay.marker_count()).is_equal(0)


func test_existing_jobs_are_drawn_on_bind() -> void:
	var world := StaffWorld.new(MAP, Vector2i(1, 1))
	_designate(world, [Vector2i(2, 1), Vector2i(3, 1)] as Array[Vector2i])
	var overlay: DesignationOverlay = auto_free(DesignationOverlay.new())
	add_child(overlay)
	overlay.bind(world.board, world.controller, world.map, world.tiles)
	assert_int(overlay.marker_count()).is_equal(2)
