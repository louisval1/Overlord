extends GdUnitTestSuite
## M45-S09b through main with real key events: Ctrl+1 saves, 1 recalls, Shift+right-click queues.

const MAIN_SCENE := "res://src/main.tscn"


func _key(main: Node, code: Key, ctrl: bool) -> void:
	var press := InputEventKey.new()
	press.physical_keycode = code
	press.keycode = code
	press.ctrl_pressed = ctrl
	press.pressed = true
	main.get_viewport().push_input(press)


func test_ctrl_digit_saves_and_digit_recalls_through_main() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	MainTableHelper.place_table_and_map_table(main)
	var service: RosterService = main.debug_roster_service()
	for i: int in 2:
		assert_bool(service.roster.hire(service.pool.candidates()[0])["ok"]).is_true()
	var command: CommandController = main.debug_command()
	var ids: Array[int] = []
	for m: StaffMember in service.roster.members():
		ids.append(m.id)
	command.selection.set_ids(ids)
	_key(main, KEY_3, true)
	await runner.simulate_frames(2)
	assert_array(command.groups.get(3, [])).is_equal(ids)
	command.selection.clear()
	_key(main, KEY_3, false)
	await runner.simulate_frames(2)
	assert_array(command.selection.ids()).is_equal(ids)
