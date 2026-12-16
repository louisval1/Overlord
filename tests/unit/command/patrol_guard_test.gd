extends GdUnitTestSuite
## Idle guard autopilot (PatrolBehaviour) and the Guard order (GuardOrderHandler):
## patrol walks the route and pauses, offsets differ per unit, Guard walks and stays,
## Esc or a new order ends it, engagement works from the guard cell.

var _w: CommandWorld
var _patrol: PatrolBehaviour
var _eng: Engagement
var _roster: IntruderRoster
var _downed: Array = []


func _setup(with_hoard: bool = true, table_built: bool = true) -> void:
	_w = CommandWorld.new()
	_w.add_room(&"guildmasters_table", Rect2i(2, 1, 3, 3)) # centre (3, 2)
	if not table_built:
		_w.registry.get_room(1).built_tiles = 0
	if with_hoard:
		_w.add_room(&"fences_hoard", Rect2i(12, 1, 3, 2)) # centre (13, 2)
	var cfg: CommandConfig = _w.command
	_patrol = PatrolBehaviour.new(_w.runner, cfg, PatrolPlanner.new(cfg.patrol_order))
	_patrol.rooms_source = func() -> Array[PlacedRoom]: return _w.registry.rooms()
	_patrol.entrance_source = func() -> Vector2i: return Vector2i(16, 2)
	_w.controller.bind_patrol(_patrol)
	var combat: CombatConfig = CombatConfig.load_file()
	_roster = IntruderRoster.new()
	_downed = []
	_eng = Engagement.new(combat, cfg, CombatResolver.new(combat, CombatRng.new(combat.rng_seed)), _roster,
		func() -> Array[StaffMember]: return _w.roster.members(),
		func(_id: int, _alive: bool) -> bool: return true,
		_w.sim_config.ticks_per_second)
	_w.controller.bind_engagement(_eng)
	_eng.intruder_downed.connect(func(id: int, source: StringName) -> void: _downed.append([id, source]))


func _lookout() -> StaffMember:
	var m: StaffMember = _w.hire(1)[0]
	m.role = &"lookout"
	return m


func _tick_until_at(m: StaffMember, cell: Vector2i, limit: int) -> bool:
	for _i: int in limit:
		if m.cell == cell:
			return true
		_w.controller.tick(1)
	return m.cell == cell


func _pause_ticks() -> int:
	return ceili(_w.command.patrol_pause_seconds * float(_w.sim_config.ticks_per_second))


func test_patrol_walks_to_its_first_point_pauses_then_goes_to_the_next() -> void:
	_setup()
	var m: StaffMember = _lookout()
	var route: Array[Vector2i] = [Vector2i(3, 2), Vector2i(13, 2), Vector2i(16, 2)]
	var first: int = _patrol._planner.start_index(m.id, route.size())
	assert_bool(_tick_until_at(m, route[first], 600)).is_true()
	var spot: Vector2i = m.cell
	_w.controller.tick(_pause_ticks())
	assert_object(m.cell).is_equal(spot) # paused patrol_pause_seconds
	var next: Vector2i = route[(first + 1) % route.size()]
	assert_bool(_tick_until_at(m, next, 600)).is_true()
	assert_object(_w.controller.behaviour_of(m.id)).is_equal(&"patrolling")


func test_pause_comes_from_data() -> void:
	_setup()
	assert_float(_w.command.patrol_pause_seconds).is_equal(6.0)
	assert_bool(_w.command.patrol_enabled).is_true()
	assert_bool(_w.command.patrol_roles.has(&"lookout")).is_true()


func test_several_lookouts_start_on_different_points() -> void:
	_setup()
	var ids: Dictionary = {}
	for _i: int in 3:
		ids[_patrol._planner.start_index(_lookout().id, 3)] = true
	assert_int(ids.size()).is_equal(3)


func test_a_runner_does_not_patrol() -> void:
	_setup()
	var r: StaffMember = _w.hire(1)[0]
	_w.controller.tick(50)
	assert_object(r.cell).is_equal(Vector2i(1, 1))
	assert_bool(_patrol.is_patrolling(r.id)).is_false()


func test_without_a_complete_zone_the_lookout_idles_at_the_table() -> void:
	_setup(false, false)
	var m: StaffMember = _lookout()
	assert_bool(_tick_until_at(m, Vector2i(3, 2), 600)).is_true()
	_w.controller.tick(100)
	assert_object(m.cell).is_equal(Vector2i(3, 2))


func test_guard_walks_to_the_cell_and_stays() -> void:
	_setup()
	var m: StaffMember = _lookout()
	assert_bool(_w.controller.give_order(m.id, Order.guard(Vector2i(10, 2)))).is_true()
	assert_bool(_tick_until_at(m, Vector2i(10, 2), 600)).is_true()
	_w.controller.tick(600)
	assert_object(m.cell).is_equal(Vector2i(10, 2))
	assert_bool(_w.runner.is_ordered(m.id)).is_true() # the order never completes by itself
	assert_object(_w.controller.behaviour_of(m.id)).is_equal(&"guarding")


func test_cancel_returns_the_guard_to_patrol() -> void:
	_setup()
	var m: StaffMember = _lookout()
	_w.controller.give_order(m.id, Order.guard(Vector2i(10, 2)))
	_tick_until_at(m, Vector2i(10, 2), 600)
	assert_bool(_w.controller.cancel_orders(m.id)).is_true()
	_w.controller.tick(2)
	assert_object(_w.controller.behaviour_of(m.id)).is_equal(&"patrolling")
	var moved: bool = false
	for _i: int in 600:
		_w.controller.tick(1)
		moved = moved or m.cell != Vector2i(10, 2)
	assert_bool(moved).is_true()


func test_a_new_order_replaces_the_guard() -> void:
	_setup()
	var m: StaffMember = _lookout()
	_w.controller.give_order(m.id, Order.guard(Vector2i(10, 2)))
	_w.controller.give_order(m.id, Order.move(Vector2i(4, 3)))
	assert_int(_w.runner.queue_of(m.id).front().type).is_equal(Order.Type.MOVE)
	assert_bool(_tick_until_at(m, Vector2i(4, 3), 600)).is_true()
	_w.controller.tick(3)
	assert_bool(_w.runner.is_ordered(m.id)).is_false()


func test_engagement_works_from_the_guard_cell_and_the_unit_returns() -> void:
	_setup()
	var m: StaffMember = _lookout()
	var spot := Vector2i(3, 2)
	_w.controller.give_order(m.id, Order.guard(spot))
	_tick_until_at(m, spot, 600)
	var it: Intruder = _roster.add(&"burglar", {"grit": 3, "fight": 10, "nerve": 40, "weapon": "knife"}, Vector2i(7, 2))
	var anchors: Array[Vector2i] = []
	for _i: int in 900:
		_w.controller.tick(1)
		_eng.step_intruders()
		var q: OrderQueue = _w.runner.queue_of(m.id)
		if q != null and q.front() != null and q.front().auto:
			anchors.append(q.front().anchor)
		if not _downed.is_empty():
			break
	assert_int(_downed.size()).is_equal(1)
	assert_int(_downed[0][0]).is_equal(it.id)
	assert_bool(anchors.is_empty()).is_false()
	for a: Vector2i in anchors:
		assert_object(a).is_equal(spot)
	_w.controller.tick(200)
	assert_object(m.cell).is_equal(spot)
	assert_object(_w.controller.behaviour_of(m.id)).is_equal(&"guarding")
