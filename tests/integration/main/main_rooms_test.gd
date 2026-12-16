extends GdUnitTestSuite
## Integration: place and remove rooms in the real main scene with pushed
## mouse events and key presses.

const MAIN_SCENE := "res://src/main.tscn"
const WINDOW_SIZE := Vector2i(1280, 720)

var _original_window_size := Vector2i.ZERO


func before_test() -> void:
	_original_window_size = get_tree().root.size
	get_tree().root.size = WINDOW_SIZE


func after_test() -> void:
	get_tree().root.size = _original_window_size


func test_place_table_then_bunks_then_remove_it() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	var viewport: Viewport = main.get_viewport()
	main._construction.dig_mode = ConstructionConfig.MODE_INSTANT # this test digs through the instant tool
	var wallet: Wallet = main._wallet
	var start_funds: int = wallet.funds
	var start_supplies: int = wallet.supplies
	var catalog: RoomCatalog = main._service.room_catalog()
	var table_cost: int = catalog.cost_per_tile(&"guildmasters_table") * 9
	var table_supplies: int = catalog.supplies_per_tile(&"guildmasters_table") * 9
	var bunk_cost: int = catalog.cost_per_tile(&"bone_bunks") * 6
	var bunk_supplies: int = catalog.supplies_per_tile(&"bone_bunks") * 6
	var bunk_refund: int = bunk_cost / 2
	# Dig a corridor east of the start cavern (cells x 38..40, row 6).
	main._tools.set_tool(ToolController.Tool.DIG)
	main._tools.press(Vector2i(38, 6))
	main._tools.release(Vector2i(40, 6))
	assert_bool(main._map.get_kind(Vector2i(40, 6)) == &"floor").is_true()
	# Key 3 + the picker choose the Guildmaster's Table.
	runner.simulate_key_pressed(KEY_T)
	await runner.await_input_processed()
	assert_int(main._tools.current_tool()).is_equal(ToolController.Tool.PLACE_ROOM)
	var picker: Control = main.get_node("Hud/Root/LeftDock/RoomPicker")
	assert_int(picker.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	var cc_button: Button = picker.find_child("Room_guildmasters_table", true, false)
	assert_str(cc_button.text).is_equal("Guildmaster's Table  3x3+  %d/tile" % catalog.cost_per_tile(&"guildmasters_table"))
	var locked: Button = picker.find_child("Room_cartographers_crypt", true, false)
	assert_bool(locked.disabled).is_true()
	cc_button.pressed.emit()
	await _drag_cells(runner, viewport, main, Vector2i(29, 5), Vector2i(31, 7))
	assert_int(wallet.funds).is_equal(start_funds - table_cost)
	assert_int(wallet.supplies).is_equal(start_supplies - table_supplies)
	assert_int(main._registry.count_of_type(&"guildmasters_table")).is_equal(1)
	assert_int(main._map_view.room_node_count()).is_equal(1)
	var status: Label = main.get_node("Hud/Root/ToolbarArea/StatusLine")
	assert_str(status.text).starts_with("Placed Guildmaster's Table for %d Coin" % table_cost)
	# Barracks 2x3 right next to it.
	var barracks_button: Button = picker.find_child("Room_bone_bunks", true, false)
	barracks_button.pressed.emit()
	await _drag_cells(runner, viewport, main, Vector2i(32, 5), Vector2i(33, 7))
	assert_int(wallet.funds).is_equal(start_funds - table_cost - bunk_cost)
	assert_int(wallet.supplies).is_equal(start_supplies - table_supplies - bunk_supplies)
	var bone_bunks: PlacedRoom = main._registry.room_at(Vector2i(32, 5))
	assert_object(bone_bunks).is_not_null()
	RoomsFixtures.complete(bone_bunks)
	# A placed zone is selected on release; clear that, then the Delete key picks the Remove tool.
	main._tools.cancel()
	runner.simulate_key_pressed(KEY_DELETE)
	await runner.await_input_processed()
	assert_int(main._tools.current_tool()).is_equal(ToolController.Tool.REMOVE)
	var screen: Vector2 = _screen_of(main, Vector2i(32, 5))
	_push_button(viewport, screen, true)
	_push_button(viewport, screen, false)
	await runner.simulate_frames(2)
	assert_int(wallet.funds).is_equal(start_funds - table_cost - bunk_cost + bunk_refund)
	assert_int(wallet.supplies).is_equal(start_supplies - table_supplies - bunk_supplies + bunk_supplies / 2) # half of the 6 Supplies back
	assert_bool(main._registry.is_occupied(Vector2i(32, 5))).is_false()
	assert_str(status.text).is_equal("Removed Bone Bunks, refunded %d" % bunk_refund)
	assert_int(main._map_view.room_node_count()).is_equal(1)


func test_click_on_room_picker_does_not_place() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	var viewport: Viewport = main.get_viewport()
	runner.simulate_key_pressed(KEY_T)
	await runner.await_input_processed()
	var picker: Control = main.get_node("Hud/Root/LeftDock/RoomPicker")
	var title_spot: Vector2 = picker.get_global_rect().position + Vector2(3.0, 3.0)
	var funds: int = main._wallet.funds
	_push_button(viewport, title_spot, true)
	_push_button(viewport, title_spot, false)
	await runner.simulate_frames(2)
	assert_bool(main._tools.is_dragging()).is_false()
	assert_int(main._registry.rooms().size()).is_equal(0)
	assert_int(main._wallet.funds).is_equal(funds)


func test_escape_cancels_room_drag() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	var viewport: Viewport = main.get_viewport()
	runner.simulate_key_pressed(KEY_T)
	await runner.await_input_processed()
	var a: Vector2 = _screen_of(main, Vector2i(29, 5))
	var b: Vector2 = _screen_of(main, Vector2i(31, 7))
	_push_button(viewport, a, true)
	_push_motion(viewport, b)
	await runner.simulate_frames(2)
	assert_bool(main._map_view.is_place_preview_visible()).is_true()
	runner.simulate_key_pressed(KEY_ESCAPE)
	await runner.await_input_processed()
	_push_button(viewport, b, false)
	await runner.simulate_frames(2)
	assert_bool(main._map_view.is_place_preview_visible()).is_false()
	assert_int(main._registry.rooms().size()).is_equal(0)


func _screen_of(main: Node, cell: Vector2i) -> Vector2:
	var camera: Camera3D = main._camera_rig.camera
	return camera.unproject_position(GridMath.cell_to_world(cell, 0.1))


func _drag_cells(runner: GdUnitSceneRunner, viewport: Viewport, main: Node, from: Vector2i, to: Vector2i) -> void:
	var a: Vector2 = _screen_of(main, from)
	var b: Vector2 = _screen_of(main, to)
	assert_that(main._cell_under_mouse(a)).is_equal(from)
	assert_that(main._cell_under_mouse(b)).is_equal(to)
	_push_button(viewport, a, true)
	_push_motion(viewport, a.lerp(b, 0.5))
	_push_motion(viewport, b)
	await runner.simulate_frames(2)
	assert_bool(main._map_view.is_place_preview_visible()).is_true()
	_push_button(viewport, b, false)
	await runner.simulate_frames(2)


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
