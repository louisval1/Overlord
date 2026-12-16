extends GdUnitTestSuite
## Integration: real main scene. A hired worker digs a designated drag, the
## clock advances, the cells become floor (M3-S07).

const MAIN_SCENE := "res://src/main.tscn"
const WINDOW_SIZE := Vector2i(1280, 720)

var _original_window_size := Vector2i.ZERO


func before_test() -> void:
	_original_window_size = get_tree().root.size
	get_tree().root.size = WINDOW_SIZE


func after_test() -> void:
	get_tree().root.size = _original_window_size


func test_hired_worker_digs_a_designated_drag() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	main._camera_rig.set_process(false) # a held pan key left by an earlier test must not move the view mid-drag
	assert_str(String(main._construction.dig_mode)).is_equal("designate")
	MainTableHelper.place_table_and_map_table(main)
	var service: RosterService = main.debug_roster_service()
	for _i: int in 3:
		var result: Dictionary = service.roster.hire(service.pool.candidates()[0])
		assert_bool(result["ok"]).is_true()
	assert_int(service.roster.count()).is_equal(3)
	var viewport: Viewport = main.get_viewport()
	runner.simulate_key_pressed(KEY_X)
	await runner.await_input_processed()
	var drag: Dictionary = MainDragHelper.rock_drag(main)
	assert_bool(drag.is_empty()).is_false()
	var start: Vector2 = drag["start"]
	var finish: Vector2 = drag["finish"]
	var rect: Rect2i = CellRect.from_cells(main._cell_under_mouse(start), main._cell_under_mouse(finish), main._map.size())
	var diggable: int = DigRules.count_diggable(main._map, main._catalog, rect)
	assert_int(diggable).is_greater(0)
	var floors_before: int = main._map.count_kind(&"floor")
	_push_button(viewport, start, true)
	_push_motion(viewport, finish)
	_push_button(viewport, finish, false)
	await runner.simulate_frames(2)
	var board: JobBoard = main.debug_board()
	assert_int(board.count(Job.OPEN) + board.count(Job.CLAIMED)).is_equal(diggable)
	assert_int(main._map.count_kind(&"floor")).is_equal(floors_before) # nothing dug yet
	var steps: int = 0
	while board.count(Job.OPEN) + board.count(Job.CLAIMED) > 0 and steps < 600:
		main._clock.advance(1.0)
		steps += 1
	assert_int(board.count(Job.DONE)).is_equal(diggable)
	assert_int(main._map.count_kind(&"floor")).is_equal(floors_before + diggable)
	assert_int(DigRules.count_diggable(main._map, main._catalog, rect)).is_equal(0)


func _push_button(viewport: Viewport, position: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = position
	event.global_position = position
	viewport.push_input(event)


func _push_motion(viewport: Viewport, position: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = position
	event.global_position = position
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	viewport.push_input(event)
