extends GdUnitTestSuite
## M45-S07/S09 through main: click a Runner to select it, right-click the floor
## for a Move, right-click a door for a Seal; right-click with nothing selected
## keeps its old meaning (cancel).

const MAIN_SCENE := "res://src/main.tscn"
const WINDOW_SIZE := Vector2i(1280, 720)
const X := 33

var _original_window_size := Vector2i.ZERO


func before_test() -> void:
	_original_window_size = get_tree().root.size
	get_tree().root.size = WINDOW_SIZE


func after_test() -> void:
	get_tree().root.size = _original_window_size


func _boot() -> Array:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	MainTableHelper.place_table_and_map_table(main)
	var service: RosterService = main.debug_roster_service()
	assert_bool(service.roster.hire(service.pool.candidates()[0])["ok"]).is_true()
	return [runner, main, service.roster.members()[0]]


func _screen_of(main: Node, point: Vector2) -> Vector2:
	return main._camera_rig.camera.unproject_position(Vector3(point.x, main._floor_top, point.y))


func _click(main: Node, position: Vector2, button: MouseButton) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = button
	press.pressed = true
	press.position = position
	press.global_position = position
	main.get_viewport().push_input(press)
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	main.get_viewport().push_input(release)


func _free_cell_near(main: Node, from: Vector2i) -> Vector2i:
	for dx: int in [3, -3, 2, -2, 4, -4]:
		var c := Vector2i(from.x + dx, from.y)
		if main.debug_nav().is_walkable(c) and main._registry.room_at(c) == null:
			return c
	return GridMath.INVALID_CELL


func test_select_runner_and_right_click_floor_moves_it() -> void:
	var booted: Array = await _boot()
	var runner: GdUnitSceneRunner = booted[0]
	var main: Node = booted[1]
	var member: StaffMember = booted[2]
	var command: CommandController = main.debug_command()
	_click(main, _screen_of(main, main._staff.position_of(member.id) + Vector2(0.5, 0.5)), MOUSE_BUTTON_LEFT)
	await runner.simulate_frames(2)
	assert_array(command.selection.ids()).is_equal([member.id])
	var target: Vector2i = _free_cell_near(main, member.cell)
	assert_that(target).is_not_equal(GridMath.INVALID_CELL)
	_click(main, _screen_of(main, Vector2(target) + Vector2(0.5, 0.5)), MOUSE_BUTTON_RIGHT)
	await runner.simulate_frames(2)
	assert_bool(main._staff.orders().is_ordered(member.id)).is_true()
	assert_that(main._staff.orders().queue_of(member.id).front().cell).is_equal(target)
	var steps: int = 0
	while main._staff.orders().is_ordered(member.id) and steps < 600:
		main._clock.advance(1.0)
		steps += 1
	assert_that(member.cell).is_equal(target)


func test_escape_cancels_the_selected_units_orders() -> void:
	var booted: Array = await _boot()
	var runner: GdUnitSceneRunner = booted[0]
	var main: Node = booted[1]
	var member: StaffMember = booted[2]
	var command: CommandController = main.debug_command()
	command.selection.select_one(member.id)
	main._staff.give_order(member.id, Order.move(_free_cell_near(main, member.cell)))
	assert_bool(main._staff.orders().is_ordered(member.id)).is_true()
	runner.simulate_key_pressed(KEY_ESCAPE)
	await runner.await_input_processed()
	assert_bool(main._staff.orders().is_ordered(member.id)).is_false()


func test_right_click_a_door_orders_seal_and_the_door_becomes_sealed() -> void:
	var booted: Array = await _boot()
	var runner: GdUnitSceneRunner = booted[0]
	var main: Node = booted[1]
	var member: StaffMember = booted[2]
	var door: BarrierRecord = main.debug_barriers().add(Vector2i(X, 7), Vector2i(X + 1, 7), &"door", &"normal", true)
	main.debug_nav().refresh_rect(Rect2i(X, 7, 2, 1))
	main.debug_command().selection.select_one(member.id)
	_click(main, _screen_of(main, Vector2(X + 1.0, 7.5)), MOUSE_BUTTON_RIGHT)
	await runner.simulate_frames(2)
	var queue: OrderQueue = main._staff.orders().queue_of(member.id)
	assert_object(queue).is_not_null()
	assert_int(queue.front().type).is_equal(Order.Type.SEAL)
	var steps: int = 0
	while main._staff.orders().is_ordered(member.id) and steps < 1500:
		main._clock.advance(1.0)
		steps += 1
	assert_str(door.mode).is_equal(BarrierRecord.MODE_SEALED)


func test_right_click_with_no_selection_still_cancels_the_tile_selection() -> void:
	var booted: Array = await _boot()
	var runner: GdUnitSceneRunner = booted[0]
	var main: Node = booted[1]
	var center: Vector2 = main.get_viewport().get_visible_rect().size * 0.5
	_click(main, center, MOUSE_BUTTON_LEFT)
	await runner.simulate_frames(2)
	assert_that(main._tools.selected_cell).is_not_equal(GridMath.INVALID_CELL)
	_click(main, center, MOUSE_BUTTON_RIGHT)
	await runner.simulate_frames(2)
	assert_that(main._tools.selected_cell).is_equal(GridMath.INVALID_CELL)
