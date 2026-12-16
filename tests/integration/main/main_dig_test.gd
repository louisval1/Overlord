extends GdUnitTestSuite
## Integration: key 2 selects the dig tool; dragging across rock with real
## pushed mouse events digs it; toolbar clicks never dig.

const MAIN_SCENE := "res://src/main.tscn"
const WINDOW_SIZE := Vector2i(1280, 720)

var _original_window_size := Vector2i.ZERO


func before_test() -> void:
	_original_window_size = get_tree().root.size
	get_tree().root.size = WINDOW_SIZE


func after_test() -> void:
	get_tree().root.size = _original_window_size


## A held pan key or edge-pan left by an earlier test would move the view between the
## press and release, changing the dragged rectangle. Freeze the camera for drag tests.
func main_freeze_camera(main: Node) -> void:
	main._camera_rig.set_process(false)


func test_key_2_then_drag_digs_rock_into_floor() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	main_freeze_camera(main)
	main._construction.dig_mode = ConstructionConfig.MODE_INSTANT # this test covers the instant tool
	var viewport: Viewport = main.get_viewport()
	runner.simulate_key_pressed(KEY_X)
	await runner.await_input_processed()
	assert_int(main._tools.current_tool()).is_equal(ToolController.Tool.DIG)
	var drag: Dictionary = MainDragHelper.rock_drag(main)
	assert_bool(drag.is_empty()).is_false()
	var start: Vector2 = drag["start"]
	var finish: Vector2 = drag["finish"]
	var a: Vector2i = main._cell_under_mouse(start)
	var b: Vector2i = main._cell_under_mouse(finish)
	var rect: Rect2i = CellRect.from_cells(a, b, main._map.size())
	var diggable: int = DigRules.count_diggable(main._map, main._catalog, rect)
	assert_int(diggable).is_greater(0)
	var floors_before: int = main._map.count_kind(&"floor")
	_push_button(viewport, start, true)
	_push_motion(viewport, start.lerp(finish, 0.5))
	_push_motion(viewport, finish)
	await runner.simulate_frames(2)
	assert_bool(main._tools.is_dragging()).is_true()
	assert_bool(main._map_view.is_drag_preview_visible()).is_true()
	assert_int(main._map.count_kind(&"floor")).is_equal(floors_before) # nothing yet
	_push_button(viewport, finish, false)
	await runner.simulate_frames(2)
	assert_bool(main._map_view.is_drag_preview_visible()).is_false()
	assert_int(main._map.count_kind(&"floor")).is_equal(floors_before + diggable)
	assert_int(DigRules.count_diggable(main._map, main._catalog, rect)).is_equal(0)
	var status: Label = main.get_node("Hud/Root/ToolbarArea/StatusLine")
	assert_str(status.text).is_equal("Dug %d tiles" % diggable)


func test_escape_during_drag_cancels_without_digging() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	main_freeze_camera(main)
	main._construction.dig_mode = ConstructionConfig.MODE_INSTANT # instant tool under test
	var viewport: Viewport = main.get_viewport()
	runner.simulate_key_pressed(KEY_X)
	await runner.await_input_processed()
	var drag: Dictionary = MainDragHelper.rock_drag(main)
	assert_bool(drag.is_empty()).is_false()
	var start: Vector2 = drag["start"]
	var far: Vector2 = drag["finish"]
	var floors_before: int = main._map.count_kind(&"floor")
	_push_button(viewport, start, true)
	_push_motion(viewport, far)
	runner.simulate_key_pressed(KEY_ESCAPE)
	await runner.await_input_processed()
	_push_button(viewport, far, false)
	await runner.simulate_frames(2)
	assert_bool(main._tools.is_dragging()).is_false()
	assert_int(main._map.count_kind(&"floor")).is_equal(floors_before)


func test_click_on_toolbar_does_not_dig() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	var viewport: Viewport = main.get_viewport()
	runner.simulate_key_pressed(KEY_X)
	await runner.await_input_processed()
	var toolbar: Control = main.get_node("Hud/Root/ToolbarArea/Toolbar")
	assert_int(toolbar.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	var inside: Vector2 = toolbar.get_global_rect().position + Vector2(3.0, 3.0) # panel margin, no button
	var floors_before: int = main._map.count_kind(&"floor")
	_push_button(viewport, inside, true)
	_push_button(viewport, inside, false)
	await runner.simulate_frames(2)
	assert_bool(main._tools.is_dragging()).is_false()
	assert_int(main._map.count_kind(&"floor")).is_equal(floors_before)
	var dig_button: Button = main.get_node("Hud/Root/ToolbarArea/Toolbar").find_child("Tool_Dig", true, false)
	var centre: Vector2 = dig_button.get_global_rect().get_center()
	_push_button(viewport, centre, true)
	_push_button(viewport, centre, false)
	await runner.simulate_frames(2)
	assert_int(main._map.count_kind(&"floor")).is_equal(floors_before)


func test_toolbar_buttons_switch_tool_and_place_and_remove_buttons_are_enabled() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	var toolbar: Node = main.get_node("Hud/Root/ToolbarArea/Toolbar")
	var dig: Button = toolbar.find_child("Tool_Dig", true, false)
	var room: Button = toolbar.find_child("Tool_Place room", true, false)
	var remove: Button = toolbar.find_child("Tool_Remove", true, false)
	assert_bool(room.disabled).is_false()
	assert_bool(remove.disabled).is_false()
	room.pressed.emit()
	assert_int(main._tools.current_tool()).is_equal(ToolController.Tool.PLACE_ROOM)
	remove.pressed.emit()
	assert_int(main._tools.current_tool()).is_equal(ToolController.Tool.REMOVE)
	dig.pressed.emit()
	assert_int(main._tools.current_tool()).is_equal(ToolController.Tool.DIG)
	runner.simulate_key_pressed(KEY_Z)
	await runner.await_input_processed()
	assert_int(main._tools.current_tool()).is_equal(ToolController.Tool.SELECT)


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
