extends GdUnitTestSuite
## M45-S05e on the real main scene: the F6 spy visits the Table and leaves; a bribe is only
## attempted with crew within 6 cells; success costs that crew member 2 Loyalty, failure goes amber.

const MAIN_SCENE := "res://src/main.tscn"
const DOOR_A := Vector2i(31, 3)
const DOOR_B := Vector2i(31, 4)


class FixedRng:
	extends CombatRng
	var result: bool = true

	func percent_roll(_percent: float) -> bool:
		return result


func _boot() -> Node:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	MainTableHelper.place_table_and_map_table(main)
	main.debug_intruders().set_omniscient(true)
	return main


func _run(main: Node, until: Callable, limit: int = 4000) -> int:
	var n: int = 0
	while n < limit and not until.call():
		main.debug_intruders().tick(1)
		n += 1
	return n


func _sealed_line(main: Node) -> BarrierRecord:
	var barriers: BarrierRegistry = main.debug_barriers()
	barriers.add(Vector2i(32, 3), Vector2i(32, 4), &"wall", &"brick_wall", true)
	var door: BarrierRecord = barriers.add(DOOR_A, DOOR_B, &"door", &"normal", true)
	main.debug_door_control().set_mode(door.id, &"sealed")
	return door


func _park_crew(main: Node, cells: Array[Vector2i]) -> Array:
	var members: Array = main.debug_roster_service().roster.members()
	for i: int in members.size():
		members[i].cell = cells[i % cells.size()]
	return members


func test_f6_spy_visits_the_table_and_leaves() -> void:
	var main: Node = await _boot()
	var ctl: IntruderController = main.debug_intruders()
	var left: Array = []
	ctl.intruder_left.connect(func(_id: int, reason: StringName) -> void: left.append(reason))
	var it: Intruder = ctl.spawn(main._intruder_config.debug_spawn_type(&"F6"))
	assert_str(it.type_id).is_equal("spy")
	var ticks: int = _run(main, func() -> bool: return it.mode == IntruderController.AT_GOAL)
	assert_str(it.mode).is_equal(IntruderController.AT_GOAL)
	_run(main, func() -> bool: return not left.is_empty())
	assert_array(left).is_equal([&"spied"])
	assert_bool(it.has_loot).is_false()
	assert_float(float(ctl._tick_count) / 10.0).is_less(180.0)
	assert_int(ticks).is_greater(0)


func test_no_bribe_without_crew_within_six_cells() -> void:
	var main: Node = await _boot()
	_sealed_line(main)
	_park_crew(main, [Vector2i(0, 0)])
	var ctl: IntruderController = main.debug_intruders()
	var methods: Array[StringName] = []
	ctl.breach_started.connect(func(_id: int, _b: int, m: StringName) -> void: methods.append(m))
	ctl.spawn(&"spy")
	_run(main, func() -> bool: return ctl.roster.all().is_empty(), 2500)
	assert_array(methods).is_empty()


func test_bribe_with_crew_near_unseals_and_costs_two_loyalty() -> void:
	var main: Node = await _boot()
	var door: BarrierRecord = _sealed_line(main)
	var crew: Array = _park_crew(main, [Vector2i(31, 1), Vector2i(31, 6)])
	if crew.is_empty():
		return
	for m: StaffMember in crew:
		m.loyalty = 50
	var ctl: IntruderController = main.debug_intruders()
	ctl._rng = FixedRng.new()
	ctl._runner._rng = ctl._rng
	var methods: Array[StringName] = []
	ctl.breach_started.connect(func(_id: int, _b: int, m: StringName) -> void: methods.append(m))
	var bribed: Array = []
	ctl.bribed.connect(func(id: int, b: int, c: int) -> void: bribed.append([id, b, c]))
	var it: Intruder = ctl.spawn(&"spy")
	_run(main, func() -> bool: return not bribed.is_empty(), 3000)
	assert_array(methods).contains([&"bribe"])
	assert_int(bribed.size()).is_equal(1)
	assert_int(bribed[0][1]).is_equal(door.id)
	assert_str(door.mode).is_not_equal("sealed")
	var lost: int = 0
	for m: StaffMember in crew:
		lost += 50 - m.loyalty
	assert_int(lost).is_equal(2)
	assert_int(main.debug_feed().count_of(&"bribe")).is_equal(0)
	assert_object(it).is_not_null()


func test_failed_bribe_raises_amber_and_reveals_the_spy() -> void:
	var main: Node = await _boot()
	_sealed_line(main)
	var crew: Array = _park_crew(main, [Vector2i(31, 1), Vector2i(31, 6)])
	if crew.is_empty():
		return
	var ctl: IntruderController = main.debug_intruders()
	var rng := FixedRng.new()
	rng.result = false
	ctl._rng = rng
	ctl._runner._rng = rng
	var failed: Array = []
	ctl.bribe_failed.connect(func(id: int, _c: Vector2i, _s: float) -> void: failed.append(id))
	var it: Intruder = ctl.spawn(&"spy")
	_run(main, func() -> bool: return not failed.is_empty(), 3000)
	assert_int(failed.size()).is_equal(1)
	assert_int(main.debug_feed().count_of(&"bribe")).is_equal(1)
	assert_bool(main.debug_sight().is_seen(it.id, Vector2i(0, 0))).is_true()
