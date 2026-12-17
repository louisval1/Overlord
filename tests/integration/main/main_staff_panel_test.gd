extends GdUnitTestSuite
## Integration: staff panel in the real main scene (M3-S09). Clicks go through
## the viewport like a player's mouse.

const MAIN_SCENE := "res://src/main.tscn"
const WINDOW_SIZE := Vector2i(1280, 720)

var _original_window_size := Vector2i.ZERO


func before_test() -> void:
	_original_window_size = get_tree().root.size
	get_tree().root.size = WINDOW_SIZE


func after_test() -> void:
	get_tree().root.size = _original_window_size


func _click(viewport: Viewport, control: Control) -> void:
	var position: Vector2 = control.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = position
		event.global_position = position
		viewport.push_input(event)


func _open(runner: GdUnitSceneRunner) -> StaffPanel:
	var main: Node = runner.scene()
	var panel: StaffPanel = main.debug_staff_panel()
	_click(main.get_viewport(), main.debug_hud().dock().dock_button(&"crew")) # the dock Crew button opens its flyout
	await runner.simulate_frames(3)
	_click(main.get_viewport(), main.debug_hud().find_child("Crew_HireJobs", true, false)) # whose Hire & Jobs opens the window
	await runner.simulate_frames(3)
	return panel


func test_staff_button_opens_and_closes_the_panel() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var panel: StaffPanel = await _open(runner)
	assert_bool(panel.is_open()).is_true()
	_click(runner.scene().get_viewport(), runner.scene().debug_hud().dock().dock_button(&"crew"))
	await runner.simulate_frames(2)
	assert_bool(panel.is_open()).is_false()


func test_clicking_hire_adds_a_worker_and_spends_funds() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	MainTableHelper.place_table_and_map_table(runner.scene())
	var panel: StaffPanel = await _open(runner)
	var main: Node = runner.scene()
	var service: RosterService = main.debug_roster_service()
	var wallet: Wallet = main.debug_wallet()
	var funds: int = wallet.funds
	var candidate: Candidate = service.pool.candidates()[0]
	var button: Button = panel.hire_button(candidate.id)
	assert_object(button).is_not_null()
	assert_bool(button.disabled).is_false()
	_click(main.get_viewport(), button)
	await runner.simulate_frames(3)
	assert_int(service.roster.count()).is_equal(1)
	assert_int(wallet.funds).is_equal(funds - StaffConfig.load_file().hire_fee)
	assert_int(service.pool.count()).is_equal(2)
	assert_str(panel.roster_lines()[0]).contains(candidate.name)


func test_clicking_a_priority_button_changes_the_level() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var panel: StaffPanel = await _open(runner)
	var main: Node = runner.scene()
	_click(main.get_viewport(), panel.find_child("Tab_jobs", true, false))
	await runner.simulate_frames(3)
	assert_bool(panel.current_tab() == StaffPanel.JOBS).is_true()
	var priorities: JobPriorities = main._priorities
	assert_str(String(priorities.level_of(&"dig"))).is_equal("Normal")
	_click(main.get_viewport(), panel.priority_button(&"dig", &"High"))
	await runner.simulate_frames(3)
	assert_str(String(priorities.level_of(&"dig"))).is_equal("High")
	_click(main.get_viewport(), panel.priority_button(&"dig", &"Off"))
	await runner.simulate_frames(3)
	assert_bool(priorities.is_off(&"dig")).is_true()


func test_unaffordable_hire_is_disabled_and_shows_its_reason() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	MainTableHelper.place_table_and_map_table(main)
	var wallet: Wallet = main.debug_wallet()
	wallet.spend(wallet.funds - 10)
	var panel: StaffPanel = await _open(runner)
	var candidate: Candidate = main.debug_roster_service().pool.candidates()[0]
	assert_bool(panel.hire_button(candidate.id).disabled).is_true()
	assert_str(panel.reason_text(candidate.id)).is_equal(StaffConfig.load_file().text("cannot_afford"))
	_click(main.get_viewport(), panel.hire_button(candidate.id))
	await runner.simulate_frames(2)
	assert_int(main.debug_roster_service().roster.count()).is_equal(0)
