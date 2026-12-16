extends GdUnitTestSuite
## Integration: the Milestone 1 scene boots, picks the tile under the mouse,
## selects it on click, and the camera rotates and zooms from input.

const MAIN_SCENE := "res://src/main.tscn"
## The game's window size (project.godot); headless runs start at 64x64.
const WINDOW_SIZE := Vector2i(1280, 720)


var _original_window_size := Vector2i.ZERO


func before_test() -> void:
	_original_window_size = get_tree().root.size
	get_tree().root.size = WINDOW_SIZE


func after_test() -> void:
	get_tree().root.size = _original_window_size


func test_click_selects_tile_under_mouse_and_escape_clears() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	var center: Vector2 = main.get_viewport().get_visible_rect().size * 0.5
	var expected: Vector2i = main._cell_under_mouse(center)
	assert_that(expected).is_not_equal(GridMath.INVALID_CELL)
	_push_click(main.get_viewport(), center, MOUSE_BUTTON_LEFT)
	await runner.simulate_frames(2)
	assert_that(main._tools.selected_cell).is_equal(expected)
	var hud: Hud = main.get_node("Hud")
	assert_str(hud._info_title.text).is_not_equal("Nothing selected")
	runner.simulate_key_pressed(KEY_ESCAPE)
	await runner.await_input_processed()
	assert_that(main._tools.selected_cell).is_equal(GridMath.INVALID_CELL)
	assert_str(hud._info_title.text).is_equal("Nothing selected")


func test_click_on_hud_panel_does_not_select_tile_behind_it() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	var hud: Hud = main.get_node("Hud")
	var panel: Control = hud.get_node("Root/RightDock/InfoPanel")
	var inside: Vector2 = panel.get_global_rect().get_center()
	_push_click(main.get_viewport(), inside, MOUSE_BUTTON_LEFT)
	await runner.simulate_frames(2)
	assert_that(main._tools.selected_cell).is_equal(GridMath.INVALID_CELL)


func test_rotate_key_turns_view_90_degrees() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var rig: CameraRig = runner.scene().get_node("CameraRig")
	var start_yaw: float = rig.rotation_degrees.y
	runner.simulate_key_pressed(KEY_E)
	await runner.await_input_processed()
	await runner.simulate_frames(30, 20)
	assert_int(rig.rotation_index()).is_equal(1)
	assert_float(rig.rotation_degrees.y).is_equal_approx(start_yaw + 90.0, 0.5)


func test_wheel_zoom_changes_camera_size_within_limits() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var rig: CameraRig = runner.scene().get_node("CameraRig")
	var start_size: float = rig.camera.size
	var center: Vector2 = rig.get_viewport().get_visible_rect().size * 0.5
	_push_click(rig.get_viewport(), center, MOUSE_BUTTON_WHEEL_UP)
	await runner.simulate_frames(2)
	assert_float(rig.camera.size).is_less(start_size)
	for _i: int in 40:
		_push_click(rig.get_viewport(), center, MOUSE_BUTTON_WHEEL_DOWN)
	await runner.simulate_frames(2)
	var zoom_max: float = DataFile.load_dict("res://assets/data/camera.json")["zoom_max"]
	assert_float(rig.camera.size).is_equal_approx(zoom_max, 0.001)


## Sends a mouse button press through the viewport's real input pipeline
## (GUI first, then _unhandled_input), as a player's click would travel.
func _push_click(viewport: Viewport, position: Vector2, button: MouseButton) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = button
	press.pressed = true
	press.position = position
	press.global_position = position
	viewport.push_input(press)
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	viewport.push_input(release)
