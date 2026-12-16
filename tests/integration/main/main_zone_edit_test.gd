extends GdUnitTestSuite
## Integration: resize and delete a zone through the ToolController of the real main scene.

const MAIN_SCENE := "res://src/main.tscn"
const ZONE := Rect2i(33, 5, 2, 2)


func test_resize_and_delete_through_tool_controller() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	main._wallet.credit(5000)
	MainTableHelper.place_table_and_map_table(main)
	assert_bool(main._service.try_place(&"bone_bunks", ZONE).ok).is_true()
	var room: PlacedRoom = main._registry.room_at(ZONE.position)
	var tools: ToolController = main.debug_tools()
	tools.set_tool(ToolController.Tool.RESIZE)
	tools.click(Vector2i(33, 5)) # picks the zone
	assert_int(tools.picked_zone()).is_equal(room.id)
	var funds: int = main._wallet.funds
	tools.press(Vector2i(34, 6)) # corner handle
	tools.drag_to(Vector2i(35, 6))
	tools.release(Vector2i(35, 6))
	assert_int(room.rect.size.x).is_equal(3)
	assert_bool(main._registry.is_occupied(Vector2i(35, 5))).is_true()
	assert_int(funds - main._wallet.funds).is_equal(main._service.room_catalog().cost_per_tile(&"bone_bunks") * 2)
	# Shrink back, refunding the unbuilt tiles.
	tools.press(Vector2i(35, 6))
	tools.drag_to(Vector2i(34, 6))
	tools.release(Vector2i(34, 6))
	assert_int(room.rect.size.x).is_equal(2)
	assert_int(main._wallet.funds).is_equal(funds)
	# Delete needs two presses.
	assert_bool(tools.request_delete_zone()).is_false()
	assert_object(main._registry.get_room(room.id)).is_not_null()
	assert_bool(tools.request_delete_zone()).is_true()
	assert_object(main._registry.get_room(room.id)).is_null()
	assert_int(tools.picked_zone()).is_equal(-1)
