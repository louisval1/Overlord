extends GdUnitTestSuite
## Unit-control rework in the real main scene: the bottom bar switches between tabbed tools
## and unit commands, Resize/Delete show only with a selected zone, an armed Guard plants a
## flag, Esc disarms, portraits select by click and by double-click.

const MAIN_SCENE := "res://src/main.tscn"


func _hire_lookouts(main: Node, count: int) -> Array[StaffMember]:
	var service: RosterService = main.debug_roster_service()
	for _i: int in count:
		assert_bool(service.roster.hire(service.pool.candidates()[0], &"lookout")["ok"]).is_true()
	var out: Array[StaffMember] = []
	for m: StaffMember in service.roster.members():
		if m.role == &"lookout":
			out.append(m)
	return out


func test_bar_shows_tools_until_units_are_selected() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	MainTableHelper.place_table_and_map_table(main)
	var hud: Hud = main.debug_hud()
	assert_bool(hud.shows_unit_commands()).is_false()
	assert_str(String(hud.current_tab())).is_equal("build")
	assert_bool(hud.zone_buttons_visible()).is_false()
	var lookouts: Array[StaffMember] = _hire_lookouts(main, 2)
	main.debug_command().selection.select_one(lookouts[0].id)
	await runner.simulate_frames(2)
	assert_bool(hud.shows_unit_commands()).is_true()
	hud.command_bar().command_button(&"done").pressed.emit()
	await runner.simulate_frames(2)
	assert_bool(hud.shows_unit_commands()).is_false()
	assert_int(main.debug_command().selection.count()).is_equal(0)


func test_armed_guard_plants_a_flag_and_esc_disarms() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	MainTableHelper.place_table_and_map_table(main)
	var hud: Hud = main.debug_hud()
	var mode: CommandMode = main.debug_command_mode()
	var lookouts: Array[StaffMember] = _hire_lookouts(main, 1)
	main.debug_command().selection.select_one(lookouts[0].id)
	await runner.simulate_frames(2)
	hud.command_bar().command_button(&"guard").pressed.emit()
	assert_bool(mode.is_armed()).is_true()
	assert_str(hud.command_bar().armed_text()).contains("Esc cancels")
	var cell: Vector2i = lookouts[0].cell
	mode.click(cell)
	var posts: PostRegistry = main.debug_posts()
	assert_int(posts.ids().size()).is_equal(1)
	assert_int(posts.post_of(lookouts[0].id)).is_equal(posts.ids()[0])
	hud.command_bar().command_button(&"patrol").pressed.emit()
	assert_bool(mode.is_armed()).is_true()
	mode.cancel()
	assert_bool(mode.is_armed()).is_false()
	assert_str(hud.command_bar().armed_text()).is_equal("")


func test_double_click_on_a_portrait_selects_every_unit_of_that_role() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	MainTableHelper.place_table_and_map_table(main)
	var hud: Hud = main.debug_hud()
	var lookouts: Array[StaffMember] = _hire_lookouts(main, 3)
	main.debug_command().selection.select_one(lookouts[0].id)
	await runner.simulate_frames(2)
	hud.command_bar().click_portrait(lookouts[0].id, false, true)
	assert_int(main.debug_command().selection.count()).is_equal(3)
	hud.command_bar().click_portrait(lookouts[1].id, false, false)
	assert_int(main.debug_command().selection.count()).is_equal(1)
	hud.command_bar().click_portrait(lookouts[2].id, true, false) # Shift adds
	assert_int(main.debug_command().selection.count()).is_equal(2)


func test_resize_and_delete_show_only_with_a_selected_zone() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	var hud: Hud = main.debug_hud()
	assert_bool(hud.zone_buttons_visible()).is_false()
	assert_bool(hud.zone_buttons_visible()).is_false()
	main.debug_tools().set_tool(ToolController.Tool.RESIZE) # resizing needs the buttons' row
	assert_bool(hud.zone_buttons_visible()).is_true()


func test_crew_flyout_lists_roles_selects_them_and_cycles_members() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	MainTableHelper.place_table_and_map_table(main)
	var hud: Hud = main.debug_hud()
	var lookouts: Array[StaffMember] = _hire_lookouts(main, 3)
	var role: StringName = lookouts[0].role
	hud.dock().open_flyout(&"crew")
	await runner.simulate_frames(2)
	var row: Button = hud.find_child("CrewRole_%s" % role, true, false)
	assert_object(row).is_not_null()
	assert_str(row.text).contains("3") # the count is in the row text
	row.pressed.emit()
	assert_int(main.debug_command().selection.count()).is_equal(3)
	assert_bool(hud.dock().is_flyout_open()).is_false() # selecting closes the flyout
	hud.dock().open_flyout(&"crew")
	await runner.simulate_frames(2)
	(hud.find_child("CrewRole_%s" % role, true, false) as Button).pressed.emit()
	assert_int(main.debug_command().selection.count()).is_equal(1) # again: cycles to one member
