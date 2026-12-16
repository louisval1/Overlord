extends GdUnitTestSuite
## M45-S08: stances, engage radius, leash, adjacency rolls, defender recovery.

class _FixedRng extends CombatRng:
	var value: float = 0.0
	var calls: int = 0

	func _init(v: float = 0.0) -> void:
		super(1)
		value = v

	func next_float() -> float:
		calls += 1
		return value

var _world: CommandWorld
var _combat: CombatConfig
var _roster: IntruderRoster
var _eng: Engagement
var _rng: _FixedRng
var _downs: Array = []
var _tps: int = 10


func _setup(rng_value: float = 0.0) -> void:
	_world = CommandWorld.new()
	_combat = CombatConfig.load_file()
	_roster = IntruderRoster.new()
	_rng = _FixedRng.new(rng_value)
	_downs = []
	_tps = _world.sim_config.ticks_per_second
	_eng = Engagement.new(_combat, _world.command, CombatResolver.new(_combat, _rng), _roster,
		func() -> Array[StaffMember]: return _world.roster.members(),
		func(id: int, alive: bool) -> bool:
			_downs.append([id, alive])
			return true,
		_tps)
	_world.controller.bind_engagement(_eng)


func _crew(role: StringName, cell: Vector2i) -> StaffMember:
	var m: StaffMember = _world.hire(1)[0]
	m.role = role
	m.cell = cell
	return m


func _burglar(cell: Vector2i, grit: int = 8) -> Intruder:
	return _roster.add(&"burglar", {"grit": grit, "fight": 40, "nerve": 40, "weapon": "knife"}, cell)


func test_default_stances_follow_staff_json() -> void:
	_setup()
	assert_str(_eng.stance_of(_crew(&"lookout", Vector2i(2, 1)))).is_equal("capture")
	assert_str(_eng.stance_of(_crew(&"runner", Vector2i(3, 1)))).is_equal("hold")


func test_capture_engages_inside_the_radius_only() -> void:
	_setup()
	var m: StaffMember = _crew(&"lookout", Vector2i(2, 2))
	_burglar(Vector2i(2 + _world.command.engage_radius + 1, 2))
	_world.controller.tick(1)
	assert_bool(_world.runner.is_ordered(m.id)).is_false()
	var near: Intruder = _burglar(Vector2i(2 + _world.command.engage_radius, 2))
	_world.controller.tick(1)
	assert_bool(_world.runner.is_ordered(m.id)).is_true()
	assert_int(_world.runner.queue_of(m.id).front().target_id).is_equal(near.id)
	assert_bool(_world.runner.queue_of(m.id).front().auto).is_true()


func test_hold_never_chases() -> void:
	_setup()
	var m: StaffMember = _crew(&"runner", Vector2i(2, 2))
	_burglar(Vector2i(4, 2))
	_world.controller.tick(100)
	assert_that(m.cell).is_equal(Vector2i(2, 2))
	assert_bool(_world.runner.is_ordered(m.id)).is_false()


func test_leash_is_respected_and_the_unit_walks_home() -> void:
	_setup()
	var m: StaffMember = _crew(&"lookout", Vector2i(1, 1))
	var it: Intruder = _burglar(Vector2i(4, 1))
	_world.controller.tick(1)
	assert_bool(_world.runner.is_ordered(m.id)).is_true()
	it.cell = Vector2i(16, 1) # bolts away beyond the leash
	var far: int = 0
	for _i: int in 600:
		_world.controller.tick(1)
		far = maxi(far, Engagement.distance(m.cell, Vector2i(1, 1)))
	assert_int(far).is_equal(_world.command.leash)
	assert_that(m.cell).is_equal(Vector2i(1, 1))


func test_adjacency_rolls_once_per_second() -> void:
	_setup()
	_crew(&"runner", Vector2i(3, 1)) # Hold fights adjacent
	_burglar(Vector2i(4, 1))
	_world.controller.tick(_tps - 1)
	assert_int(_rng.calls).is_equal(0)
	_world.controller.tick(2) # float slack on the 1 s boundary
	assert_int(_rng.calls).is_greater(0)
	var first: int = _rng.calls
	_world.controller.tick(_tps)
	assert_int(_rng.calls).is_greater(first)
	# A roll uses 1 draw (hit) or 2 (hit + alive roll); 3 s ~ 3 rolls, never one per tick.
	assert_int(_rng.calls).is_less_equal(8)


func test_downed_defender_recovers_at_half_grit_after_60_seconds() -> void:
	_setup()
	var m: StaffMember = _crew(&"lookout", Vector2i(2, 2))
	var c: Combatant = _eng.combatant_of(m)
	c.grit = 0
	c.health_state = Combatant.Health.DOWNED
	c.downed_fate = Combatant.FATE_ALIVE
	var recovered: Array[int] = []
	_eng.defender_recovered.connect(func(id: int) -> void: recovered.append(id))
	var ticks: int = 0
	while c.health_state == Combatant.Health.DOWNED and ticks < 800:
		assert_bool(_eng.step(m)).is_true()
		ticks += 1
	assert_int(ticks).is_between(int(_combat.downed_recover_seconds) * _tps - 1, int(_combat.downed_recover_seconds) * _tps + 2)
	assert_int(c.grit).is_equal(5) # 50 percent of Grit 10
	assert_array(recovered).is_equal([m.id])
	assert_bool(_eng.step(m)).is_false() # back on autopilot


func test_kill_source_uses_the_kill_alive_chance() -> void:
	_setup(0.5) # 0.5 < capture 0.9 (alive), 0.5 > kill 0.15 (dead)
	var m: StaffMember = _crew(&"lookout", Vector2i(2, 1))
	var a: Intruder = _burglar(Vector2i(3, 1), 1)
	var sources: Array[StringName] = []
	_eng.intruder_downed.connect(func(_id: int, s: StringName) -> void: sources.append(s))
	_eng.fight(m, _eng.combatant_of(m), a, &"kill")
	for _i: int in _tps + 2:
		_eng.fight(m, _eng.combatant_of(m), a, &"kill")
	assert_str(a.combatant.downed_fate).is_equal("dead")
	assert_array(_downs).is_equal([[a.id, false]])
	assert_array(sources).is_equal([&"kill"])
	var b: Intruder = _burglar(Vector2i(3, 2), 1)
	for _i: int in _tps + 2:
		_eng.fight(m, _eng.combatant_of(m), b, &"capture")
	assert_str(b.combatant.downed_fate).is_equal("alive")
