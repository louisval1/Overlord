extends GdUnitTestSuite
## M45-S05 / M45-S03k: IntruderController state machine on a hand-built corridor,
## with injected navigation, clock and dice. Spec: design/m45-intruders-and-command.md
## section 5 (burglar) and design/walls-and-doors.md 4.1 to 4.3.

const CORRIDOR := "bbbbbbbbbbbb\nb..........b\nbbbbbbbbbbbb\n"
const ENTRANCE := Vector2i(1, 1)
const GOAL := Vector2i(9, 1)
const DOOR_A := Vector2i(5, 1)
const DOOR_B := Vector2i(6, 1)
const TPS := 10


## Dice with a scripted sequence of roll results, then a fallback.
class ScriptedRng extends CombatRng:
	var results: Array[bool] = []
	var fallback: bool = true

	func percent_roll(_percent: float) -> bool:
		return results.pop_front() if not results.is_empty() else fallback


## Goal source with one fixed cell.
class FixedGoals extends IntruderGoals:
	var cell: Vector2i = Vector2i(9, 1)

	func _init(p_cell: Vector2i) -> void:
		super(RoomRegistry.new(), FurnitureRegistry.new(), &"", &"")
		cell = p_cell

	func candidates(_goal_id: StringName, _from: Vector2i) -> Array[Vector2i]:
		return [cell]


var _catalog: BarrierCatalog
var _reg: BarrierRegistry
var _control: DoorControl
var _resolver: BreachResolver
var _nav: NavGrid
var _rng: ScriptedRng
var _ctl: IntruderController
var _left: Array = []
var _gave_up: Array[int] = []
var _breaches: Array[int] = []
var _noises: Array[Vector2i] = []
var _radii: Array[int] = []


func before_test() -> void:
	var tiles: TileCatalog = GridFixtures.catalog()
	var map: MapData = MapLoader.parse(CORRIDOR, tiles)["map"]
	_nav = NavGrid.new(map, Walkability.new(map, tiles, RoomRegistry.new(), RoomsFixtures.rooms()))
	_catalog = BarrierCatalog.load_file()
	_reg = BarrierRegistry.new(_catalog)
	_control = DoorControl.new(_reg, _catalog, TPS)
	_resolver = BreachResolver.load_file(_catalog)
	var pass_q := BarrierPassability.new(_reg, _catalog, _control)
	pass_q.intruder = IntruderWalkability.new(_resolver)
	_nav.bind_barriers(pass_q)
	_rng = ScriptedRng.new()
	_ctl = IntruderController.new(_nav, _reg, _resolver, _catalog, IntruderConfig.load_file(), CombatConfig.load_file(), _rng, TPS)
	_ctl.set_omniscient(true)
	_ctl.entrance = ENTRANCE
	_ctl.bind_goals(FixedGoals.new(GOAL))
	_left = []
	_gave_up = []
	_breaches = []
	_noises = []
	_radii = []
	_ctl.intruder_left.connect(func(id: int, reason: StringName) -> void: _left.append([id, reason]))
	_ctl.gave_up.connect(func(id: int) -> void: _gave_up.append(id))
	_ctl.breach_started.connect(func(id: int, _b: int, _m: StringName) -> void: _breaches.append(id))
	_ctl.breach_noise.connect(func(cell: Vector2i, radius: int) -> void:
		_noises.append(cell)
		_radii.append(radius))


func _door(tier: StringName) -> BarrierRecord:
	var rec: BarrierRecord = _reg.add(DOOR_A, DOOR_B, &"door", tier, true)
	_control.set_mode(rec.id, &"locked")
	return rec


## Ticks until `pred` holds or `limit` ticks passed; returns ticks run.
func _until(pred: Callable, limit: int = 1200) -> int:
	var n: int = 0
	while n < limit and not pred.call():
		_ctl.tick(1)
		n += 1
	return n


func test_spawn_is_at_the_entrance() -> void:
	var it: Intruder = _ctl.spawn(&"burglar")
	assert_that(it.cell).is_equal(ENTRANCE)
	assert_that(_ctl.position_of(it.id)).is_equal(Vector2(ENTRANCE))
	assert_str(_ctl.mode_of(it.id)).is_equal("entering")


func test_unknown_type_or_missing_entrance_spawns_nothing() -> void:
	assert_object(_ctl.spawn(&"dragon")).is_null()
	_ctl.entrance = GridMath.INVALID_CELL
	assert_object(_ctl.spawn(&"burglar")).is_null()


func test_farthest_walkable_is_the_far_end() -> void:
	var far: Vector2i = IntruderController.farthest_walkable(_nav, Vector2i(12, 3), ENTRANCE)
	assert_that(far).is_equal(Vector2i(10, 1))


func test_walks_to_goal_takes_loot_after_ten_seconds_and_leaves() -> void:
	var it: Intruder = _ctl.spawn(&"burglar")
	var looted: Array[int] = []
	_ctl.loot_taken.connect(func(id: int, _c: Vector2i) -> void: looted.append(id))
	var walk_ticks: int = _until(func() -> bool: return it.mode == IntruderController.AT_GOAL)
	assert_that(it.cell).is_equal(GOAL)
	# 8 cells at 2 cells per second is 4 s, plus the planning tick.
	assert_float(float(walk_ticks) / TPS).is_equal_approx(4.0, 0.3)
	var wait_ticks: int = _until(func() -> bool: return it.mode == IntruderController.LEAVING)
	assert_float(float(wait_ticks) / TPS).is_equal_approx(10.0, 0.3)
	assert_int(looted.size()).is_equal(1)
	assert_bool(it.has_loot).is_true()
	_until(func() -> bool: return _left.size() > 0)
	assert_str(_left[0][1]).is_equal("loot")
	assert_int(_ctl.roster.count()).is_equal(0)


func test_breaches_a_normal_door_in_the_resolver_time() -> void:
	var rec: BarrierRecord = _door(&"normal")
	var it: Intruder = _ctl.spawn(&"burglar")
	_rng.fallback = true
	_until(func() -> bool: return it.mode == IntruderController.BREACHING)
	assert_that(it.cell).is_equal(DOOR_A)
	assert_int(_breaches.size()).is_equal(1)
	var ticks: int = _until(func() -> bool: return it.mode != IntruderController.BREACHING)
	# First roll lands at the attempt interval; the priced mean (3.3 s) is a bit above it.
	assert_float(float(ticks) / TPS).is_equal_approx(_resolver.attempt_seconds(), 0.2)
	assert_float(_resolver.price(&"burglar", rec)["seconds"]).is_equal_approx(3.3, 0.1)
	_until(func() -> bool: return it.mode == IntruderController.AT_GOAL)
	assert_that(it.cell).is_equal(GOAL)


func test_a_failed_pick_repeats_and_makes_noise() -> void:
	_door(&"secure")
	var it: Intruder = _ctl.spawn(&"burglar")
	_rng.results = [false, false, true]
	_until(func() -> bool: return it.mode == IntruderController.BREACHING)
	var ticks: int = _until(func() -> bool: return it.mode != IntruderController.BREACHING)
	assert_float(float(ticks) / TPS).is_equal_approx(_resolver.attempt_seconds() * 3.0, 0.3)
	assert_int(_noises.size()).is_greater_equal(2) # one per failed roll (radius 2)
	assert_int(_radii[0]).is_equal(_resolver.failed_pick_noise())


func test_gives_up_at_a_vault_door_with_no_detour() -> void:
	_door(&"vault")
	var it: Intruder = _ctl.spawn(&"burglar")
	_until(func() -> bool: return _left.size() > 0)
	assert_int(_gave_up.size()).is_equal(1)
	assert_int(_breaches.size()).is_equal(0)
	assert_str(_left[0][1]).is_equal("gave_up")
	assert_bool(_ctl.roster.has(it.id)).is_false()


func test_gives_up_when_a_door_is_sealed_midway_and_walks_out() -> void:
	var rec: BarrierRecord = _door(&"secure")
	var it: Intruder = _ctl.spawn(&"burglar")
	_until(func() -> bool: return it.cell.x >= 3)
	assert_bool(_control.set_mode(rec.id, &"sealed")).is_true()
	_until(func() -> bool: return _left.size() > 0)
	assert_str(_left[0][1]).is_equal("gave_up")
	assert_int(_gave_up.size()).is_equal(1)


func test_flees_at_low_nerve_and_never_turns_back() -> void:
	var it: Intruder = _ctl.spawn(&"burglar")
	_until(func() -> bool: return it.cell.x >= 4)
	_ctl.reduce_nerve(it.id, int(it.combatant.nerve - _ctl.flee_threshold()))
	_ctl.tick(1)
	assert_str(_ctl.mode_of(it.id)).is_equal("fleeing")
	_until(func() -> bool: return _left.size() > 0)
	assert_str(_left[0][1]).is_equal("fled")
	assert_bool(it.has_loot).is_false()


func test_a_watchman_bashes_a_door_and_it_stays_broken() -> void:
	var rec: BarrierRecord = _door(&"normal")
	_ctl.spawn(&"watchman")
	_until(func() -> bool: return rec.state == BarrierRecord.STATE_BROKEN)
	assert_str(rec.state).is_equal(BarrierRecord.STATE_BROKEN)
	assert_int(rec.hp).is_equal(0)
	assert_int(_noises.size()).is_greater_equal(1)
	assert_int(_radii[0]).is_greater(2)
	assert_bool(_resolver.price(&"burglar", rec)["free"]).is_true()


func test_a_burglar_cannot_bash_a_wall_and_walks_around_nothing() -> void:
	_reg.add(DOOR_A, DOOR_B, &"wall", &"brick_wall", true)
	_ctl.spawn(&"burglar")
	_until(func() -> bool: return _left.size() > 0)
	assert_str(_left[0][1]).is_equal("gave_up")


func test_transition_table_rejects_illegal_moves() -> void:
	var it: Intruder = _ctl.spawn(&"burglar")
	assert_bool(_ctl.set_mode(it.id, IntruderController.AT_GOAL)).is_false()
	assert_bool(_ctl.down(it.id, true)).is_true()
	assert_bool(_ctl.set_mode(it.id, IntruderController.EXPLORING)).is_false()
	assert_bool(_ctl.bind(it.id)).is_true()
	assert_bool(_ctl.capture(it.id)).is_true()
	assert_bool(_ctl.down(it.id, false)).is_true()
	assert_str(_ctl.mode_of(it.id)).is_equal("dead")
	assert_bool(_ctl.set_mode(it.id, IntruderController.LEAVING)).is_false()


func test_a_downed_intruder_does_not_move() -> void:
	var it: Intruder = _ctl.spawn(&"burglar")
	_ctl.tick(10)
	_ctl.down(it.id)
	var at: Vector2 = _ctl.position_of(it.id)
	_ctl.tick(20)
	assert_that(_ctl.position_of(it.id)).is_equal(at)


func test_schedule_fires_a_burglar_on_day_2_hour_8() -> void:
	var sim: SimConfig = SimConfig.load_file()
	var clock := SimClock.new(sim)
	_ctl.bind_clock(clock)
	var spawned: Array[String] = []
	_ctl.intruder_spawned.connect(func(_id: int) -> void: spawned.append(clock.clock_text()))
	var steps: int = 0
	while spawned.is_empty() and steps < 5000:
		clock.advance(1.0)
		steps += 1
	assert_int(spawned.size()).is_equal(1)
	assert_int(clock.day()).is_equal(2)
	assert_float(clock.hour_of_day()).is_between(8.0, 8.5)
	assert_str(_ctl.roster.all()[0].type_id).is_equal("burglar")


func test_schedule_rows_fire_once_in_order() -> void:
	var sched := IntruderSchedule.new(IntruderConfig.load_file().schedule())
	assert_int(sched.poll(1, 23.9).size()).is_equal(0)
	assert_int(sched.poll(2, 7.9).size()).is_equal(0)
	var due: Array[Dictionary] = sched.poll(2, 8.0)
	assert_int(due.size()).is_equal(1)
	assert_str(due[0]["type"]).is_equal("burglar")
	assert_int(sched.poll(2, 9.0).size()).is_equal(0)
