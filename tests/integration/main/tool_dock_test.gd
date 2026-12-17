extends GdUnitTestSuite
## Integration: the bottom-left tool dock, its flyouts, the zone icon grid, the legacy tab shim and
## the Esc order (menu rework, stage 1).

const MAIN_SCENE := "res://src/main.tscn"


func _main() -> Node:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	return runner.scene()


func test_dock_has_five_categories_and_remove_all_focusable() -> void:
	var main: Node = await _main()
	var dock: ToolDock = main.debug_hud().dock()
	assert_array(dock.category_ids()).is_equal([&"dig", &"zones", &"defence", &"crew", &"research"])
	for id: StringName in dock.category_ids():
		assert_int(dock.dock_button(id).focus_mode).is_equal(Control.FOCUS_ALL)
	assert_int(dock.remove_button().focus_mode).is_equal(Control.FOCUS_ALL)
	assert_bool(dock.is_flyout_open()).is_false()


func test_dock_key_opens_flyout_and_second_press_closes_it() -> void:
	var main: Node = await _main()
	var dock: ToolDock = main.debug_hud().dock()
	main.debug_hud().activate_category(&"zones")
	assert_str(String(dock.flyout_id())).is_equal("zones")
	main.debug_hud().activate_category(&"dig")
	assert_str(String(dock.flyout_id())).is_equal("dig")
	main.debug_hud().activate_category(&"dig")
	assert_bool(dock.is_flyout_open()).is_false()


func test_dig_flyout_items_switch_tool_and_floor_swatch_picks_floor() -> void:
	var main: Node = await _main()
	var dock: ToolDock = main.debug_hud().dock()
	dock.open_flyout(&"dig")
	dock.item_button(ToolController.Tool.DIG).pressed.emit()
	assert_int(main.debug_tools().current_tool()).is_equal(ToolController.Tool.DIG)
	assert_bool(dock.floor_buttons().is_empty()).is_false()
	var floor_id: StringName = dock.floor_buttons().keys()[0]
	dock.floor_buttons()[floor_id].pressed.emit()
	assert_int(main.debug_tools().current_tool()).is_equal(ToolController.Tool.FLOOR)


func test_defence_flyout_items_switch_tool() -> void:
	var main: Node = await _main()
	var dock: ToolDock = main.debug_hud().dock()
	dock.open_flyout(&"defence")
	for tool: ToolController.Tool in [ToolController.Tool.WALL, ToolController.Tool.DOOR, ToolController.Tool.TRAP]:
		dock.item_button(tool).pressed.emit()
		assert_int(main.debug_tools().current_tool()).is_equal(tool)


func test_zone_grid_is_one_flat_list_and_marks_locked_ones() -> void:
	var main: Node = await _main()
	var dock: ToolDock = main.debug_hud().dock()
	dock.open_flyout(&"zones")
	for id: StringName in dock.zone_buttons(): # every zone is listed by name, no sub-menu
		assert_bool((dock.zone_buttons()[id] as Button).is_visible_in_tree()).is_true()
	assert_str((dock.zone_buttons()[&"guildmasters_table"] as Button).text).contains("Guildmaster")
	var locked: Button = dock.zone_buttons()[&"watchers_nook"]
	assert_bool(locked.disabled).is_true()
	assert_str(locked.text).contains("Tier")
	locked.mouse_entered.emit()
	assert_str(dock.detail_text()).contains("tier")
	(dock.zone_buttons()[&"bone_bunks"] as Button).pressed.emit()
	assert_int(main.debug_tools().current_tool()).is_equal(ToolController.Tool.PLACE_ROOM)
	assert_str(String(main.debug_tools().room_type())).is_equal("bone_bunks")
	assert_bool(dock.is_flyout_open()).is_false() # picking a zone closes the flyout


func test_crew_and_research_buttons_toggle_their_windows() -> void:
	var main: Node = await _main()
	var dock: ToolDock = main.debug_hud().dock()
	dock.dock_button(&"crew").pressed.emit()
	assert_str(String(dock.flyout_id())).is_equal("crew") # Crew opens a flyout first
	assert_bool(main.debug_staff_panel().is_open()).is_false()
	(main.debug_hud().find_child("Crew_HireJobs", true, false) as Button).pressed.emit()
	assert_bool(main.debug_staff_panel().is_open()).is_true()
	assert_bool(dock.is_flyout_open()).is_false()
	dock.dock_button(&"crew").pressed.emit() # window open: the dock button closes it
	assert_bool(main.debug_staff_panel().is_open()).is_false()
	dock.dock_button(&"research").pressed.emit()
	assert_bool(main._research_panel.is_open()).is_true()


func test_legacy_tab_shim_maps_old_ids_to_categories() -> void:
	var main: Node = await _main()
	var hud: Hud = main.debug_hud()
	assert_str(String(hud.current_tab())).is_equal("build")
	hud.show_tab(&"rooms")
	assert_str(String(hud.current_tab())).is_equal("rooms")
	assert_str(String(hud.dock().flyout_id())).is_equal("zones")
	hud.show_tab(&"defence")
	assert_str(String(hud.dock().flyout_id())).is_equal("defence")
	hud.show_tab(&"crew")
	assert_str(String(hud.current_tab())).is_equal("crew")
	assert_str(String(hud.dock().flyout_id())).is_equal("crew") # Crew opens its flyout


func test_esc_closes_flyout_then_deselects_then_closes_window_then_opens_menu() -> void:
	var main: Node = await _main()
	var hud: Hud = main.debug_hud()
	var tools: ToolController = main.debug_tools()
	# 1. a flyout open over an armed tool: one Esc closes the flyout and returns to Select
	hud.dock().open_flyout(&"defence")
	tools.set_tool(ToolController.Tool.WALL)
	main._handle_cancel()
	assert_bool(hud.dock().is_flyout_open()).is_false()
	assert_int(tools.current_tool()).is_equal(ToolController.Tool.SELECT)
	# 2. an armed tool with no menu open: Esc leaves the tool
	tools.set_tool(ToolController.Tool.WALL)
	main._handle_cancel()
	assert_int(tools.current_tool()).is_equal(ToolController.Tool.SELECT)
	# 3. then a centre window (it sits on top of the map, so it closes before the selection does)
	tools.click(Vector2i(31, 8))
	assert_bool(tools.selected_cell != GridMath.INVALID_CELL).is_true()
	hud.dock().dock_button(&"crew").pressed.emit()
	(hud.find_child("Crew_HireJobs", true, false) as Button).pressed.emit()
	assert_bool(main.debug_staff_panel().is_open()).is_true()
	main._handle_cancel()
	assert_bool(main.debug_staff_panel().is_open()).is_false()
	assert_bool(tools.selected_cell != GridMath.INVALID_CELL).is_true() # the selection is still there
	# 4. then the selection
	main._handle_cancel()
	assert_bool(tools.selected_cell == GridMath.INVALID_CELL).is_true()
	assert_bool(main._game_menu.is_open()).is_false()
	# 5. last the game menu
	main._handle_cancel()
	assert_bool(main._game_menu.is_open()).is_true()


func test_motion_durations_are_zero_when_reduced_or_headless() -> void:
	assert_bool(UiMotion.instant_for(true, false)).is_true()
	assert_bool(UiMotion.instant_for(false, true)).is_true()
	assert_bool(UiMotion.instant_for(false, false)).is_false()
	assert_float(UiMotion.seconds("flyout_open_ms")).is_equal(0.0) # tests run headless


func test_holding_cells_selection_shows_prisoners_button_and_does_not_auto_open() -> void:
	var main: Node = await _main()
	var hud: Hud = main.debug_hud()
	hud._sel_zone = &"holding_cells"
	hud._sync_palette()
	for i: int in 3:
		await get_tree().process_frame
	var button: Button = hud.find_child("PrisonersButton", true, false)
	assert_bool(button.is_visible_in_tree()).is_true()
	assert_bool(hud.prisoner_screen().is_open()).is_false() # selecting no longer pops the screen
	button.pressed.emit()
	assert_bool(hud.prisoner_screen().is_open()).is_true()
	hud._sel_zone = &""
	hud._sync_palette()
	assert_bool(button.visible).is_false()


func test_esc_out_of_any_menu_returns_to_the_select_tool() -> void:
	var main: Node = await _main()
	var hud: Hud = main.debug_hud()
	var tools: ToolController = main.debug_tools()
	for category: StringName in [&"dig", &"zones", &"defence"]:
		hud.dock().open_flyout(category)
		tools.set_tool(ToolController.Tool.DIG)
		main._handle_cancel()
		assert_bool(hud.dock().is_flyout_open()).override_failure_message("%s flyout still open" % category).is_false()
		assert_int(tools.current_tool()).override_failure_message("%s: tool not Select" % category).is_equal(ToolController.Tool.SELECT)
	hud.dock().dock_button(&"crew").pressed.emit()
	(hud.find_child("Crew_HireJobs", true, false) as Button).pressed.emit()
	tools.set_tool(ToolController.Tool.DIG)
	main._handle_cancel() # closes the Crew window
	assert_bool(main.debug_staff_panel().is_open()).is_false()
	assert_int(tools.current_tool()).is_equal(ToolController.Tool.SELECT)
	main._research_panel.open()
	tools.set_tool(ToolController.Tool.FLOOR)
	main._handle_cancel() # closes Research
	assert_bool(main._research_panel.is_open()).is_false()
	assert_int(tools.current_tool()).is_equal(ToolController.Tool.SELECT)


func _lit(dock: ToolDock, id: StringName) -> bool:
	return dock.dock_button(id).get_theme_color("font_color") == UiPalette.CHARCOAL


func test_only_the_open_dock_item_is_lit() -> void:
	var main: Node = await _main()
	var dock: ToolDock = main.debug_hud().dock()
	dock.set_active_tool(ToolController.Tool.PLACE_ROOM) # a room type is armed
	assert_bool(_lit(dock, &"zones")).is_true()
	for other: StringName in [&"defence", &"crew", &"dig"]:
		dock.open_flyout(other)
		assert_bool(_lit(dock, other)).is_true()
		assert_bool(_lit(dock, &"zones")).is_false()
		for rest: StringName in dock.category_ids():
			if rest != other:
				assert_bool(_lit(dock, rest)).is_false()
	dock.close_flyout()
	assert_bool(_lit(dock, &"zones")).is_true() # back to the armed tool's owner
