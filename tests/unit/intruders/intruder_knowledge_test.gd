extends GdUnitTestSuite
## M45-S05b: intruder fog of knowledge, sight with line of sight, doors,
## frontier exploration and the vault hint.

const CORRIDOR := "bbbbbbbbbbbbbbbbbbbbbbbbbbb\nb.........................b\nbbbbbbbbbbbbbbbbbbbbbbbbbbb\n"
const ROOMS := "bbbbbbbbbb\nb..b.....b\nb..b.....b\nbbbbbbbbbb\n"


func _door(f: FogFixture, tier: StringName, state: StringName, a: Vector2i, b: Vector2i) -> BarrierRecord:
	var rec: BarrierRecord = f.reg.add(a, b, &"door", tier, true)
	f.reg.set_state(rec.id, state)
	return rec


func test_reveal_wall_blocks_line_of_sight_but_is_itself_seen() -> void:
	var f := FogFixture.build(ROOMS)
	var k: IntruderKnowledge = f.knowledge()
	var it: Intruder = f.intruder(Vector2i(1, 1))
	k.reveal(it)
	assert_bool(k.is_known(it, Vector2i(2, 1))).is_true()
	assert_bool(k.is_known(it, Vector2i(3, 1))).is_true()
	assert_bool(k.is_known(it, Vector2i(4, 1))).is_false()


func test_reveal_only_within_sight_radius() -> void:
	var f := FogFixture.build(CORRIDOR)
	var k: IntruderKnowledge = f.knowledge()
	var it: Intruder = f.intruder(Vector2i(1, 1))
	k.reveal(it)
	assert_bool(k.is_known(it, Vector2i(6, 1))).is_true()
	assert_bool(k.is_known(it, Vector2i(7, 1))).is_false()


func test_closed_door_blocks_sight_but_is_a_seen_barrier() -> void:
	var f := FogFixture.build(CORRIDOR)
	var door: BarrierRecord = _door(f, &"normal", BarrierRecord.STATE_CLOSED, Vector2i(4, 1), Vector2i(5, 1))
	var k: IntruderKnowledge = f.knowledge()
	var it: Intruder = f.intruder(Vector2i(1, 1))
	k.reveal(it)
	assert_bool(k.has_seen_barrier(it, door.id)).is_true()
	assert_bool(k.is_known(it, Vector2i(4, 1))).is_true()
	assert_bool(k.is_known(it, Vector2i(5, 1))).is_false()


func test_open_door_lets_sight_through() -> void:
	var f := FogFixture.build(CORRIDOR)
	var door: BarrierRecord = _door(f, &"normal", BarrierRecord.STATE_OPEN, Vector2i(4, 1), Vector2i(5, 1))
	var k: IntruderKnowledge = f.knowledge()
	var it: Intruder = f.intruder(Vector2i(1, 1))
	k.reveal(it)
	assert_bool(k.has_seen_barrier(it, door.id)).is_true()
	assert_bool(k.is_known(it, Vector2i(6, 1))).is_true()


func test_hidden_door_is_wall_until_found() -> void:
	var f := FogFixture.build(CORRIDOR)
	var door: BarrierRecord = _door(f, &"hidden", BarrierRecord.STATE_CLOSED, Vector2i(2, 1), Vector2i(3, 1))
	var k: IntruderKnowledge = f.knowledge()
	var it: Intruder = f.intruder(Vector2i(1, 1))
	k.reveal(it)
	assert_bool(k.has_seen_barrier(it, door.id)).is_false()
	assert_bool(k.plan(it, it.cell, Vector2i(3, 1))["found"]).is_false()
	f.reg.set_found(door.id)
	k.reveal(it, true)
	assert_bool(k.has_seen_barrier(it, door.id)).is_true()


func test_plan_never_goes_through_unseen_cells_or_doors() -> void:
	var f := FogFixture.build(CORRIDOR)
	_door(f, &"normal", BarrierRecord.STATE_CLOSED, Vector2i(12, 1), Vector2i(13, 1))
	var k: IntruderKnowledge = f.knowledge()
	var it: Intruder = f.intruder(Vector2i(1, 1))
	assert_bool(k.plan(it, it.cell, Vector2i(5, 1))["found"]).is_true()
	assert_bool(k.plan(it, it.cell, Vector2i(14, 1))["found"]).is_false()


func test_frontier_picks_nearest_unexplored_cell() -> void:
	var f := FogFixture.build(CORRIDOR)
	var k: IntruderKnowledge = f.knowledge()
	var it: Intruder = f.intruder(Vector2i(3, 1))
	var ex: Dictionary = k.explore(it, it.cell)
	assert_bool(ex["found"]).is_true()
	assert_bool(ex["partial"]).is_true()
	assert_that((ex["cells"] as Array[Vector2i]).back()).is_equal(Vector2i(8, 1))


func test_frontier_search_prefers_the_cheaper_of_two_targets() -> void:
	var known: Dictionary = {}
	for x: int in range(0, 10):
		known[Vector2i(x, 0)] = true
	var path: Array[Vector2i] = Frontier.search(Vector2i(4, 0), known,
		func(_c: Vector2i) -> bool: return true,
		func(_a: Vector2i, b: Vector2i) -> float: return 1.0 if b.y == 0 else INF,
		func(_a: Vector2i, _b: Vector2i) -> bool: return false,
		func(c: Vector2i) -> bool: return c.x == 2 or c.x == 9)
	assert_that(path.back()).is_equal(Vector2i(2, 0))
	assert_int(path.size()).is_equal(3)


func test_burglar_finds_the_hoard_in_a_small_map_by_exploring() -> void:
	var f := FogFixture.build(CORRIDOR)
	var goal := Vector2i(24, 1)
	var ctl: IntruderController = f.controller(Vector2i(1, 1), goal)
	var gave_up: Array[int] = []
	ctl.gave_up.connect(func(id: int) -> void: gave_up.append(id))
	var it: Intruder = ctl.spawn(&"burglar")
	ctl.tick(1)
	assert_bool(it.partial).is_true()
	var n: int = 0
	while n < 2000 and it.mode != IntruderController.AT_GOAL:
		ctl.tick(1)
		n += 1
	assert_str(it.mode).is_equal("at_goal")
	assert_int(absi(it.cell.x - goal.x)).is_less_equal(1)
	assert_array(gave_up).is_empty()


func test_burglar_gives_up_when_the_only_route_is_a_vault_door() -> void:
	var f := FogFixture.build(CORRIDOR)
	var door: BarrierRecord = _door(f, &"vault", BarrierRecord.STATE_CLOSED, Vector2i(8, 1), Vector2i(9, 1))
	f.reg.set_state(door.id, BarrierRecord.STATE_CLOSED)
	var ctl: IntruderController = f.controller(Vector2i(1, 1), Vector2i(20, 1))
	var gave_up: Array[int] = []
	ctl.gave_up.connect(func(id: int) -> void: gave_up.append(id))
	var it: Intruder = ctl.spawn(&"burglar")
	var n: int = 0
	while n < 3000 and gave_up.is_empty() and ctl.mode_of(it.id) != IntruderController.BREACHING:
		ctl.tick(1)
		n += 1
	assert_array(gave_up).has_size(1)
	assert_array(ctl.knowledge.vault_cells(it) if ctl.knowledge is IntruderKnowledge else []).contains([Vector2i(9, 1)])


func test_seen_vault_door_makes_the_room_behind_a_probable_goal() -> void:
	var f := FogFixture.build(CORRIDOR)
	_door(f, &"vault", BarrierRecord.STATE_CLOSED, Vector2i(4, 1), Vector2i(5, 1))
	var k: IntruderKnowledge = f.knowledge()
	var it: Intruder = f.intruder(Vector2i(1, 1))
	assert_bool(k.knows_goal(it, &"hoard", Vector2i(26, 1))).is_false()
	k.reveal(it)
	assert_bool(k.knows_goal(it, &"hoard", Vector2i(10, 1))).is_true()
