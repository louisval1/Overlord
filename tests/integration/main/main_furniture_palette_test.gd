extends GdUnitTestSuite
## Z7: the furniture palette panel in the real main scene.

const MAIN_SCENE := "res://src/main.tscn"
const ZONES: Array[StringName] = [&"guildmasters_table", &"bone_bunks", &"cellar_kitchen", &"fences_hoard"]


func _main() -> Node:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	return runner.scene()


func test_palette_lists_the_pieces_of_each_zone_type() -> void:
	var main: Node = await _main()
	var hud: Hud = main.debug_hud()
	var catalog: FurnitureCatalog = FurnitureCatalog.load_file()
	for zone: StringName in ZONES:
		hud.open_palette_for(zone)
		var panel: FurniturePalettePanel = hud.palette_panel()
		assert_bool(panel.is_open()).is_true()
		for piece: FurniturePiece in catalog.pieces_for_zone(zone):
			var button: Button = panel.row_button(piece.id)
			assert_object(button).is_not_null()
			assert_str(button.text).contains(piece.display_name)
		assert_str(panel.hint_text()).is_equal("R rotates, right-click cancels")


func test_clicking_a_row_activates_the_tool_with_that_piece() -> void:
	var main: Node = await _main()
	var hud: Hud = main.debug_hud()
	main.debug_wallet().credit(500)
	hud.open_palette_for(&"guildmasters_table")
	hud.palette_panel().row_button(&"chair").pressed.emit()
	assert_int(main.debug_tools().current_tool()).is_equal(ToolController.Tool.FURNITURE)
	assert_str(main.debug_tools().piece()).is_equal(&"chair")


func test_disabled_row_shows_its_reason_and_cannot_be_clicked() -> void:
	var main: Node = await _main()
	var hud: Hud = main.debug_hud()
	hud.open_palette_for(&"fences_hoard", -1)
	var wallet: Wallet = main.debug_wallet()
	wallet.spend(wallet.funds)
	var button: Button = hud.palette_panel().row_button(&"chest_closed")
	assert_bool(button.disabled).is_true()
	assert_str(button.text).contains("\n")
	assert_str(button.tooltip_text).is_not_empty()
	assert_str(button.text).contains(button.tooltip_text)


func test_f_key_and_toolbar_button_open_the_palette() -> void:
	var main: Node = await _main()
	var hud: Hud = main.debug_hud()
	var button: Button = main.get_node("Hud/Root/ToolbarArea/Toolbar").find_child("Tool_Furniture", true, false)
	assert_str(button.text).is_equal("Furniture [F]")
	assert_bool(hud.palette_panel().is_open()).is_false()
	button.pressed.emit()
	assert_int(main.debug_tools().current_tool()).is_equal(ToolController.Tool.FURNITURE)
	assert_bool(hud.palette_panel().is_open()).is_true()
	main.debug_tools().set_tool(ToolController.Tool.DIG)
	assert_bool(hud.palette_panel().is_open()).is_false()


func test_selecting_a_zone_opens_its_palette_and_esc_returns_to_select() -> void:
	var main: Node = await _main()
	var hud: Hud = main.debug_hud()
	var tools: ToolController = main.debug_tools()
	assert_bool(main._service.try_place(&"guildmasters_table", Rect2i(29, 5, 3, 3)).ok).is_true()
	tools.set_tool(ToolController.Tool.SELECT)
	tools.click(Vector2i(30, 6))
	assert_bool(hud.palette_panel().is_open()).is_true()
	assert_str(hud.palette_panel().zone_type()).is_equal(&"guildmasters_table")
	hud.palette_panel().row_button(&"map_table").pressed.emit()
	assert_int(tools.current_tool()).is_equal(ToolController.Tool.FURNITURE)
	tools.cancel() # drops the piece, palette stays
	assert_bool(hud.palette_panel().is_open()).is_true()
	tools.cancel() # clears the selection: palette closes, back to Select
	assert_bool(hud.palette_panel().is_open()).is_false()
	assert_int(tools.current_tool()).is_equal(ToolController.Tool.SELECT)
	tools.click(Vector2i(2, 2)) # a non-zone cell keeps it closed
	assert_bool(hud.palette_panel().is_open()).is_false()


func test_zone_grid_shows_hint_and_no_zero_supplies_part() -> void:
	var main: Node = await _main()
	var dock: ToolDock = main.debug_hud().dock()
	dock.open_flyout(&"zones")
	# The detail strip shows the hint, or the focused zone's cost and size once the first zone has focus.
	assert_str(dock.detail_text()).is_not_empty()
	var bunks: Button = dock.zone_buttons()[&"bone_bunks"]
	bunks.mouse_entered.emit()
	assert_str(dock.detail_text()).starts_with("Bone Bunks").not_contains("Supp")


func test_select_click_opens_the_palette_for_the_clicked_zone_only() -> void:
	var main: Node = await _main()
	var hud: Hud = main.debug_hud()
	var tools: ToolController = main.debug_tools()
	assert_bool(main._service.try_place(&"guildmasters_table", Rect2i(29, 5, 3, 3)).ok).is_true()
	assert_bool(main._service.try_place(&"bone_bunks", Rect2i(32, 5, 2, 3)).ok).is_true()
	tools.set_tool(ToolController.Tool.SELECT)
	tools.click(Vector2i(33, 6))
	assert_bool(hud.palette_panel().is_open()).is_true()
	assert_str(hud.palette_panel().zone_type()).is_equal(&"bone_bunks")
	assert_object(hud.palette_panel().row_button(&"bunk")).is_not_null()
	assert_object(hud.palette_panel().row_button(&"chair")).is_null()
	assert_str(hud.palette_panel().row_button(&"bunk").text).contains("+2 beds")
	tools.click(Vector2i(30, 6)) # another zone retargets it
	assert_str(hud.palette_panel().zone_type()).is_equal(&"guildmasters_table")
	assert_object(hud.palette_panel().row_button(&"chair")).is_not_null()


func test_cards_have_a_thumbnail_and_scroll_container() -> void:
	var main: Node = await _main()
	var hud: Hud = main.debug_hud()
	hud.open_palette_for(&"bone_bunks")
	var panel: FurniturePalettePanel = hud.palette_panel()
	assert_object(panel.row_button(&"bunk").icon).is_not_null()
	assert_object(panel.find_child("Scroll", true, false)).is_instanceof(ScrollContainer)
