extends GdUnitTestSuite
## M45-S12: select a Lookout in the real main scene, press the Hold stance button on the
## selection card, and the Engagement stance changes.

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
	var card: SelectionCard = main.debug_hud().selection_card()
	assert_bool(card.is_card_visible()).is_true()
	assert_bool(card.stance_button(Stance.KILL).button_pressed).is_true()
	card.stance_button(Stance.HOLD).pressed.emit()
	assert_str(String(engagement.stance_of(member))).is_equal("hold")
	card.order_button("move").pressed.emit()
	assert_str(card.hint_text()).contains("Move")
