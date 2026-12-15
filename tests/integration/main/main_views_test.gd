extends GdUnitTestSuite
## Integration: real main scene. Worker capsules, designation overlay, worker
## selection and right-drag clear (M3-S08, M3-S10). Input goes through
## Viewport.push_input like main_staff_test.gd.

const MAIN_SCENE := "res://src/main.tscn"
const WINDOW_SIZE := Vector2i(1280, 720)
## 3x3 patch of soft rock just below the starting cavern.
const AREA_FROM := Vector2i(30, 11)
const AREA_TO := Vector2i(32, 13)

var _original_window_size := Vector2i.ZERO


func before_test() -> void:
	_original_window_size = get_tree().root.size
	get_tree().root.size = WINDOW_SIZE


func after_test() -> void:
	get_tree().root.size = _original_window_size


func _hire(main: Node, count: int) -> void:
	MainTableHelper.place_table_and_map_table(main)
	var service: RosterService = main.debug_roster_service()
	for _i: int in count:
		assert_bool(service.roster.hire(service.pool.candidates()[0])["ok"]).is_true()


func test_designate_dig_then_clear_drag_updates_overlay_and_frees_worker() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	_hire(main, 1)
	var viewport: Viewport = main.get_viewport()
	runner.simulate_key_pressed(KEY_2)
	await runner.await_input_processed()
	var board: JobBoard = main.debug_board()
	var overlay: DesignationOverlay = main.debug_overlay()
	var from_pos: Vector2 = _screen_of(main, AREA_FROM)
	var to_pos: Vector2 = _screen_of(main, AREA_TO)
	assert_that(main._cell_under_mouse(from_pos)).is_equal(AREA_FROM)
	assert_that(main._cell_under_mouse(to_pos)).is_equal(AREA_TO)
	_push_button(viewport, MOUSE_BUTTON_LEFT, from_pos, true)
	_push_motion(viewport, to_pos)
	_push_button(viewport, MOUSE_BUTTON_LEFT, to_pos, false)
	await runner.simulate_frames(2)
	# The real-time clock runs during these frames, so the hired worker may
	# already have claimed one job: count open + claimed.
	assert_int(board.count(Job.OPEN) + board.count(Job.CLAIMED)).is_equal(9)
	assert_int(overlay.marker_count()).is_equal(9)
	var steps: int = 0
	while board.count(Job.DONE) < 3 and steps < 600:
		main._clock.advance(1.0)
		steps += 1
	assert_int(board.count(Job.DONE)).is_greater_equal(3)
	var remaining: int = board.count(Job.OPEN) + board.count(Job.CLAIMED)
	assert_int(remaining).is_less(9)
	assert_int(overlay.marker_count()).is_equal(remaining)
	# Right-drag across the whole area clears what is left and frees the worker.
	_push_button(viewport, MOUSE_BUTTON_RIGHT, from_pos, true)
	_push_motion(viewport, to_pos)
	await runner.simulate_frames(1)
	assert_bool(main._map_view.is_drag_preview_visible()).is_true()
	var preview: Color = ((main._map_view.drag_preview_node().mesh as BoxMesh).material as StandardMaterial3D).albedo_color
	assert_float(preview.g).is_equal_approx(UiPalette.SIGNAL_RED.g, 0.001)
	_push_button(viewport, MOUSE_BUTTON_RIGHT, to_pos, false)
	await runner.simulate_frames(2)
	assert_int(board.count(Job.OPEN) + board.count(Job.CLAIMED)).is_equal(0)
	assert_int(overlay.marker_count()).is_equal(0)
	assert_str(String(main.debug_staff().state_of(1))).is_equal("idle")
	assert_bool(main._map_view.is_drag_preview_visible()).is_false()


func test_plain_right_click_with_dig_does_not_clear_jobs() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	var viewport: Viewport = main.get_viewport()
	runner.simulate_key_pressed(KEY_2)
	await runner.await_input_processed()
	var from_pos: Vector2 = _screen_of(main, AREA_FROM)
	var to_pos: Vector2 = _screen_of(main, AREA_TO)
	_push_button(viewport, MOUSE_BUTTON_LEFT, from_pos, true)
	_push_motion(viewport, to_pos)
	_push_button(viewport, MOUSE_BUTTON_LEFT, to_pos, false)
	await runner.simulate_frames(2)
	var board: JobBoard = main.debug_board()
	assert_int(board.count(Job.OPEN)).is_equal(9)
	var middle: Vector2 = _screen_of(main, Vector2i(31, 12))
	_push_button(viewport, MOUSE_BUTTON_RIGHT, middle, true)
	_push_button(viewport, MOUSE_BUTTON_RIGHT, middle, false)
	await runner.simulate_frames(2)
	assert_int(board.count(Job.OPEN)).is_equal(9)
	assert_int(main.debug_overlay().marker_count()).is_equal(9)


func test_selecting_worker_tile_shows_worker_and_empty_tile_shows_tile() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	_hire(main, 1)
	var viewport: Viewport = main.get_viewport()
	var hud: Hud = main.debug_hud()
	var spawn: Vector2i = main._construction.spawn_cell
	var worker_pos: Vector2 = _screen_of(main, spawn)
	_push_button(viewport, MOUSE_BUTTON_LEFT, worker_pos, true)
	_push_button(viewport, MOUSE_BUTTON_LEFT, worker_pos, false)
	await runner.simulate_frames(2)
	var name: String = main.debug_roster_service().roster.members()[0].name
	assert_str(hud.info_title_text()).is_equal(name)
	assert_str(hud.info_body_text()).contains("Skill")
	var empty_pos: Vector2 = _screen_of(main, spawn + Vector2i(2, 1))
	_push_button(viewport, MOUSE_BUTTON_LEFT, empty_pos, true)
	_push_button(viewport, MOUSE_BUTTON_LEFT, empty_pos, false)
	await runner.simulate_frames(2)
	assert_str(hud.info_title_text()).is_equal("Floor")
	assert_str(hud.info_body_text()).not_contains("Skill")


func test_capsules_stay_over_their_tile_at_all_four_rotations() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	_hire(main, 1)
	var view: StaffView = main.debug_staff_view()
	var staff: StaffController = main.debug_staff()
	for _i: int in 4:
		main._camera_rig.rotate_step(1)
		await runner.simulate_frames(40)
		var base: Vector3 = view.capsule_of(1).global_position - Vector3(0.0, StaffView.HEIGHT * 0.5, 0.0)
		var screen: Vector2 = main._camera_rig.camera.unproject_position(base)
		assert_that(main._cell_under_mouse(screen)).is_equal(staff.cell_of(1))


func _screen_of(main: Node, cell: Vector2i) -> Vector2:
	var top: float = main._catalog.height_of(main._map.get_kind(cell))
	return main._camera_rig.camera.unproject_position(GridMath.cell_to_world(cell, top))


func _push_button(viewport: Viewport, button: MouseButton, position: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.position = position
	event.global_position = position
	viewport.push_input(event)


func _push_motion(viewport: Viewport, position: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = position
	event.global_position = position
	viewport.push_input(event)
