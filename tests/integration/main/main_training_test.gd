extends GdUnitTestSuite
## M45-T1 / T2 through the real main scene: a Runner trains into a Lookout at a Guard post,
## is off duty meanwhile, and the trained Lookout takes a Guard order.

const MAIN_SCENE := "res://src/main.tscn"


func test_runner_retrains_to_lookout_and_takes_guard_orders() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	MainTableHelper.place_table_and_map_table(main)
	var service: RosterService = main.debug_roster_service()
	assert_bool(service.roster.hire(service.pool.candidates()[0])["ok"]).is_true()
	main.debug_wallet().credit(500)
	main.debug_wallet().credit_supplies(20)
	var member: StaffMember = service.roster.members()[0]
	var training: TrainingService = main.debug_training()
	assert_bool(bool(training.quote(&"lookout")["ok"])).is_false() # no site yet
	main._posts.add_guard(main._construction.spawn_cell + Vector2i(1, 0))
	assert_bool(bool(training.quote(&"lookout")["ok"])).is_true()
	var panel: StaffPanel = main.debug_staff_panel()
	panel.toggle()
	await runner.simulate_frames(3)
	var button: Button = panel.train_button(member.id, &"lookout")
	assert_object(button).is_not_null()
	assert_bool(button.disabled).is_false()
	button.pressed.emit()
	await runner.simulate_frames(3)
	assert_bool(training.is_training(member.id)).is_true()
	assert_object(panel.train_cancel_button(member.id)).is_not_null()
	assert_int(member.job_id).is_equal(StaffMember.NO_JOB)
	training.advance(100000)
	assert_str(String(member.role)).is_equal("lookout")
	var grit: int = main.debug_engagement().combatant_of(member).max_grit
	assert_int(grit).is_equal(CombatConfig.load_file().role_combat(&"lookout")["grit"])
	assert_bool(main.debug_staff().give_order(member.id, Order.guard(main._construction.spawn_cell))).is_true()
