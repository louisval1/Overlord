extends GdUnitTestSuite
## Integration: after leaving a zone (Esc, or clicking away), clicking any other zone opens
## that zone's item panel (the zone's allowed furniture, with pictures and effects).


func _click_cell(main: Node, cell: Vector2i) -> void:
	main._tools.press(cell)
	main._tools.release(cell)


func _piece_names(panel: FurniturePalettePanel) -> Array[String]:
	var found: Array[String] = [] # names, since the rows are rebuilt for each zone
	for node: Node in panel.find_children("Piece_*", "Button", true, false):
		if not node.is_queued_for_deletion():
			found.append(String(node.name))
	return found


func test_selecting_zone_a_esc_then_zone_b_shows_b_items() -> void:
	var runner := scene_runner("res://src/main.tscn")
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	main._apply_evidence_args(PackedStringArray([
		"--evidence-place=guildmasters_table,31,6,33,8",
		"--evidence-place=holding_cells,34,6,37,9",
		"--evidence-complete",
	]))
	main._tools.set_tool(ToolController.Tool.SELECT)
	var palette: FurniturePalettePanel = main._hud.palette_panel()
	_click_cell(main, Vector2i(32, 7)) # zone A: the Table
	await runner.simulate_frames(2)
	assert_bool(palette.is_open()).is_true()
	assert_str(String(palette.zone_type())).is_equal("guildmasters_table")
	var items_a: Array[String] = _piece_names(palette)
	assert_int(items_a.size()).is_greater(0)
	main._handle_cancel() # Esc leaves the zone
	await runner.simulate_frames(2)
	assert_bool(palette.is_open()).is_false()
	_click_cell(main, Vector2i(35, 7)) # zone B: the Holding Cells
	await runner.simulate_frames(2)
	assert_bool(palette.is_open()).is_true()
	assert_str(String(palette.zone_type())).is_equal("holding_cells")
	var items_b: Array[String] = _piece_names(palette)
	assert_int(items_b.size()).is_greater(0)
	assert_array(items_b).is_not_equal(items_a) # B lists its own pieces, not A's


func test_clicking_straight_from_zone_a_to_zone_b_switches_the_panel() -> void:
	var runner := scene_runner("res://src/main.tscn")
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	main._apply_evidence_args(PackedStringArray([
		"--evidence-place=guildmasters_table,31,6,33,8",
		"--evidence-place=holding_cells,34,6,37,9",
		"--evidence-complete",
	]))
	main._tools.set_tool(ToolController.Tool.SELECT)
	var palette: FurniturePalettePanel = main._hud.palette_panel()
	_click_cell(main, Vector2i(32, 7))
	await runner.simulate_frames(2)
	_click_cell(main, Vector2i(35, 7))
	await runner.simulate_frames(2)
	assert_str(String(palette.zone_type())).is_equal("holding_cells")
