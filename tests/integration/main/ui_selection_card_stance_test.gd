extends GdUnitTestSuite
## M45-S12: select a Lookout in the real main scene, press the Stance button on the
## command bar, and the Engagement stance changes.

const MAIN_SCENE := "res://src/main.tscn"


func test_hold_button_changes_lookout_stance() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	MainTableHelper.place_table_and_map_table(main)
	var service: RosterService = main.debug_roster_service()
	assert_bool(service.roster.hire(service.pool.candidates()[0], &"lookout")["ok"]).is_true()
	var member: StaffMember = service.roster.members().back()
	var engagement: Engagement = main.debug_engagement()
	assert_bool(engagement.set_stance(member, Stance.KILL)).is_true()
	main.debug_command().selection.select_one(member.id)
	await runner.simulate_frames(2)
	var hud: Hud = main.debug_hud()
	var bar: CommandBar = hud.command_bar()
	assert_bool(hud.shows_unit_commands()).is_true()
	assert_bool(hud.selection_card().is_card_visible()).is_false() # the command bar replaced the card panel
	assert_int(bar.portrait_count()).is_equal(1)
	assert_str(bar.command_button(&"stance").text).contains("Kill")
	bar.command_button(&"stance").pressed.emit() # Kill -> Hold
	assert_str(String(engagement.stance_of(member))).is_equal("hold")
	bar.command_button(&"move").pressed.emit()
	assert_str(bar.armed_text()).contains("Move")
