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
	assert_str(skin.current()).is_equal("forbidden")
	tools.set_tool(ToolController.Tool.WALL)
	assert_str(skin.current()).is_equal("build")
