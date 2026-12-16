extends GdUnitTestSuite
## Integration: the Holding Cells furniture is placed through the real tool path
## (select zone, palette, choose piece, hover, press), not only by evidence args.


func test_cell_door_and_cot_place_through_the_tools() -> void:
	var runner := scene_runner("res://src/main.tscn")
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	main._apply_evidence_args(PackedStringArray([
		"--evidence-place=guildmasters_table,31,6,33,8",
		"--evidence-place=holding_cells,34,6,37,9",
		"--evidence-complete",
	]))
	var tools: ToolController = main._tools
	tools.set_tool(ToolController.Tool.SELECT)
	tools.press(Vector2i(35, 7))
	tools.release(Vector2i(35, 7))
	var palette: FurniturePalettePanel = main._hud.palette_panel()
	assert_bool(palette.is_open()).is_true()
	assert_str(palette.zone_type()).is_equal("holding_cells")
	tools.select_piece(&"cell_door")
	tools.hover(Vector2i(34, 6))
	tools.press(Vector2i(34, 6))
	tools.release(Vector2i(34, 6))
	assert_int(main._furniture_registry.all().size()).is_equal(1)
	tools.select_piece(&"cot")
	tools.hover(Vector2i(35, 7))
	tools.press(Vector2i(35, 7))
	tools.release(Vector2i(35, 7))
	assert_int(main._furniture_registry.all().size()).is_equal(2)
