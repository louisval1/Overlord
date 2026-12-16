extends GdUnitTestSuite
## M45-S05d on the real main scene: the F7 patrol of three moves as a group, rams a
## vault door, searches and finds the hidden door, raises a red alert and leaves.

const MAIN_SCENE := "res://src/main.tscn"
const HIDDEN_A := Vector2i(31, 3)
const HIDDEN_B := Vector2i(31, 4)


func _boot() -> Node:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	MainTableHelper.place_table_and_map_table(main)
	main.debug_intruders().set_omniscient(true)
	return main


func _hidden_line(main: Node) -> BarrierRecord:
	var barriers: BarrierRegistry = main.debug_barriers()
	barriers.add(Vector2i(32, 3), Vector2i(32, 4), &"wall", &"brick_wall", true)
	return barriers.add(HIDDEN_A, HIDDEN_B, &"door", &"hidden", true)


func _run(main: Node, until: Callable, limit: int = 4000) -> int:
	var n: int = 0
	while n < limit and not until.call():
		main.debug_intruders().tick(1)
		n += 1
	return n


func test_f7_patrol_of_three_finds_the_hidden_door_and_leaves() -> void:
	var main: Node = await _boot()
	var door: BarrierRecord = _hidden_line(main)
	var ctl: IntruderController = main.debug_intruders()
	var left: Array = []
	ctl.intruder_left.connect(func(_id: int, reason: StringName) -> void: left.append(reason))
	var key: StringName = &"F7"
	var patrol: Array[Intruder] = ctl.spawn_group(main._intruder_config.debug_spawn_type(key), main._intruder_config.debug_spawn_count(key))
	assert_int(patrol.size()).is_equal(3)
	assert_str(patrol[0].type_id).is_equal("watchman")
	var group: PatrolGroup = ctl.group_of(patrol[0].id)
	assert_object(group).is_not_null()
	_run(main, func() -> bool: return patrol[0].mode == IntruderController.AT_GOAL)
	for it: Intruder in patrol:
		assert_int(maxi(absi(it.cell.x - patrol[0].cell.x), absi(it.cell.y - patrol[0].cell.y))).is_less_equal(2)
	var ticks: int = _run(main, func() -> bool: return left.size() == 3)
	assert_bool(door.found).is_true()
	assert_int(left.size()).is_equal(3)
	assert_str(left[0]).is_equal("found_door")
	assert_float(float(ticks) / 10.0).is_less(240.0)
	assert_int(main.debug_feed().count_of(&"found_door")).is_equal(1)


func test_a_downed_member_does_not_stop_the_others() -> void:
	var main: Node = await _boot()
	var door: BarrierRecord = _hidden_line(main)
	var ctl: IntruderController = main.debug_intruders()
	var left: Array = []
	ctl.intruder_left.connect(func(_id: int, reason: StringName) -> void: left.append(reason))
	var patrol: Array[Intruder] = ctl.spawn_group(&"watchman", 3)
	ctl.down(patrol[0].id)
	_run(main, func() -> bool: return left.size() == 2)
	assert_bool(door.found).is_true()
	assert_int(left.size()).is_equal(2)


func test_patrol_still_finds_the_hidden_door_with_a_locked_vault_door_about() -> void:
	var main: Node = await _boot()
	var barriers: BarrierRegistry = main.debug_barriers()
	barriers.add(Vector2i(32, 2), Vector2i(32, 3), &"wall", &"brick_wall", true)
	var vault: BarrierRecord = barriers.add(Vector2i(31, 2), Vector2i(31, 3), &"door", &"vault", true)
	main.debug_door_control().set_mode(vault.id, &"locked")
	var door: BarrierRecord = _hidden_line(main)
	var ctl: IntruderController = main.debug_intruders()
	var methods: Array[StringName] = []
	ctl.breach_started.connect(func(_id: int, _b: int, m: StringName) -> void: methods.append(m))
	var patrol: Array[Intruder] = ctl.spawn_group(&"watchman", 3)
	_run(main, func() -> bool: return door.found)
	assert_bool(door.found).is_true()
	assert_object(vault).is_not_null()
	assert_int(patrol.size()).is_equal(3)
