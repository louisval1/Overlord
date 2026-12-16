extends GdUnitTestSuite
## M45-S05 / M45-S03k on the real main scene: the F5 burglar crosses the start
## map, breaches a door in a wall line, reaches the Hoard, takes loot and leaves;
## a Locked secure door holds it; a broken door gets a repair job.

const MAIN_SCENE := "res://src/main.tscn"
const HOARD_RECT := Rect2i(34, 5, 3, 3)
const CHEST := Vector2i(35, 6)
const DOOR_A := Vector2i(31, 3)
const DOOR_B := Vector2i(31, 4)


func _boot() -> Node:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	MainTableHelper.place_table_and_map_table(main)
	main.debug_intruders().set_omniscient(true)
	return main


func _place_hoard(main: Node) -> void:
	var catalog: RoomCatalog = main._service.room_catalog()
	assert(main._service.try_place(&"fences_hoard", HOARD_RECT).ok, "hoard zone must be placeable")
	var room: PlacedRoom = main._registry.room_at(HOARD_RECT.position)
	room.build_all()
	var res: FurnitureResult = main.furniture_service().try_place(&"chest_closed", room.id, CHEST, 0)
	assert(res.ok, "chest must be placeable")
	main.furniture_registry().mark_built(res.item.id)
	assert(catalog != null)


## Seals the corridor mouth: wall on one edge, `tier` door (Locked) on the other.
func _wall_line(main: Node, tier: StringName) -> BarrierRecord:
	var barriers: BarrierRegistry = main.debug_barriers()
	barriers.add(Vector2i(32, 3), Vector2i(32, 4), &"wall", &"brick_wall", true)
	var door: BarrierRecord = barriers.add(DOOR_A, DOOR_B, &"door", tier, true)
	main.debug_door_control().set_mode(door.id, &"locked")
	return door


func _run(main: Node, until: Callable, limit: int = 4000) -> int:
	var ctl: IntruderController = main.debug_intruders()
	var n: int = 0
	while n < limit and not until.call():
		ctl.tick(1)
		n += 1
	return n


func test_f5_burglar_breaches_a_normal_door_reaches_the_hoard_and_leaves() -> void:
	var main: Node = await _boot()
	_place_hoard(main)
	var door: BarrierRecord = _wall_line(main, &"normal")
	var ctl: IntruderController = main.debug_intruders()
	var ev: Array[StringName] = []
	ctl.mode_changed.connect(func(_id: int, _o: StringName, n: StringName) -> void: ev.append(n))
	var left: Array = []
	ctl.intruder_left.connect(func(id: int, reason: StringName) -> void: left.append([id, reason]))
	var it: Intruder = ctl.spawn(main._intruder_config.debug_spawn_type(&"F5"))
	assert_str(it.type_id).is_equal("burglar")
	assert_that(it.cell).is_equal(main._construction.entrance_cell)
	_run(main, func() -> bool: return it.mode == IntruderController.AT_GOAL)
	assert_str(it.mode).is_equal("at_goal")
	assert_bool(ev.has(IntruderController.BREACHING)).is_true()
	assert_int(absi(it.cell.x - CHEST.x) + absi(it.cell.y - CHEST.y)).is_less_equal(1)
	assert_that(it.goal).is_equal(CHEST)
	assert_bool(door.mode == BarrierRecord.MODE_LOCKED).is_true()
	_run(main, func() -> bool: return not left.is_empty())
	assert_str(left[0][1]).is_equal("loot")


func test_a_locked_secure_door_holds_the_burglar_for_a_while() -> void:
	var main: Node = await _boot()
	_place_hoard(main)
	_wall_line(main, &"secure")
	var ctl: IntruderController = main.debug_intruders()
	var noises: Array[int] = []
	ctl.breach_noise.connect(func(_c: Vector2i, r: int) -> void: noises.append(r))
	var it: Intruder = ctl.spawn(&"burglar")
	_run(main, func() -> bool: return it.mode == IntruderController.BREACHING)
	assert_that(it.cell).is_equal(DOOR_A)
	assert_int(it.route.size()).is_greater(1)
	assert_float(float(it.known_route["seconds"])).is_greater(5.0) # walk plus the 5 s mean pick time
	var held: int = _run(main, func() -> bool: return it.mode != IntruderController.BREACHING)
	# One roll per 3 s attempt interval: the door holds it at least one interval.
	assert_float(float(held) / 10.0).is_greater_equal(2.9)
	assert_float(float(held) / 10.0).is_less(60.0)


func test_a_broken_door_posts_a_repair_job() -> void:
	var main: Node = await _boot()
	main.debug_wallet().credit(1000)
	main.debug_wallet().credit_supplies(100)
	_place_hoard(main)
	var door: BarrierRecord = _wall_line(main, &"normal")
	var board: JobBoard = main.debug_board()
	for job: Job in board.with_status(Job.OPEN) + board.with_status(Job.CLAIMED):
		board.cancel(job.id)
	var ctl: IntruderController = main.debug_intruders()
	ctl.spawn(&"watchman")
	_run(main, func() -> bool: return door.state == BarrierRecord.STATE_BROKEN)
	assert_str(door.state).is_equal(BarrierRecord.STATE_BROKEN)
	assert_bool(main.debug_repair_jobs().has_job_for(door.id)).is_true()
	var repairs: Array[Job] = board.with_status(Job.OPEN).filter(func(j: Job) -> bool: return j.type_id == RepairJobs.TYPE_ID)
	assert_int(repairs.size()).is_equal(1)
	assert_bool(repairs[0].floor_work).is_true()
