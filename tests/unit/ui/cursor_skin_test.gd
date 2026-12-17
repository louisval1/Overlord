extends GdUnitTestSuite
## CursorSkin follows the active tool: select, dig, forbidden (remove) and the build hammer.

const MAIN_SCENE := "res://src/main.tscn"


func test_cursor_follows_the_active_tool() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(3)
	var main: Node = runner.scene()
	var skin: CursorSkin = main.get_node("CursorSkin")
	var tools: ToolController = main.debug_tools()
	assert_str(skin.current()).is_equal("select")
	tools.set_tool(ToolController.Tool.DIG)
	assert_str(skin.current()).is_equal("dig")
	tools.set_tool(ToolController.Tool.REMOVE)
	assert_str(skin.current()).is_equal("remove")
	tools.set_tool(ToolController.Tool.WALL)
	assert_str(skin.current()).is_equal("wall")


func test_armed_command_overrides_the_tool_cursor() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(3)
	var main: Node = runner.scene()
	var skin: CursorSkin = main.get_node("CursorSkin")
	main.debug_command_mode().arm(CommandMode.Kind.GUARD)
	assert_str(skin.current()).is_equal("guard")
	main.debug_command_mode().cancel()
	assert_str(skin.current()).is_equal("select")


func test_refused_placement_swaps_to_the_forbidden_cursor() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(3)
	var main: Node = runner.scene()
	var skin: CursorSkin = main.get_node("CursorSkin")
	main.debug_tools().set_tool(ToolController.Tool.DOOR)
	var door_stem: String = skin.current()
	skin.set_placement_ok(false)
	assert_str(skin.current()).is_equal("forbidden")
	skin.set_placement_ok(true)
	assert_str(skin.current()).is_equal(door_stem)
	main.debug_tools().set_tool(ToolController.Tool.DIG) # not a placement tool: never forbidden
	skin.set_placement_ok(false)
	assert_str(skin.current()).is_equal("dig")


func test_every_tool_and_command_has_its_own_cursor_file() -> void:
	for entry: Variant in CursorSkin.BY_TOOL.values() + CursorSkin.BY_COMMAND.values():
		var stem: String = String((entry as Array)[0])
		assert_bool(ResourceLoader.exists(CursorSkin.DIR + "cursor_%s.png" % stem)).override_failure_message("missing cursor_%s.png" % stem).is_true()
