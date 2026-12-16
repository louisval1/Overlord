extends GdUnitTestSuite
## M45-S08: a Lookout in Capture stance engages and downs a burglar (seeded);
## Attack through the smart order uses the unit's stance.

var _world: CommandWorld
var _eng: Engagement
var _roster: IntruderRoster
var _downed: Array = []


func _setup() -> void:
	_world = CommandWorld.new()
	var combat: CombatConfig = CombatConfig.load_file()
	_roster = IntruderRoster.new()
	_downed = []
	_eng = Engagement.new(combat, _world.command, CombatResolver.new(combat, CombatRng.new(combat.rng_seed)), _roster,
		func() -> Array[StaffMember]: return _world.roster.members(),
		func(_id: int, _alive: bool) -> bool: return true,
		_world.sim_config.ticks_per_second)
	_world.controller.bind_engagement(_eng)
	_eng.intruder_downed.connect(func(id: int, source: StringName) -> void: _downed.append([id, source]))


func _lookout(cell: Vector2i) -> StaffMember:
	var m: StaffMember = _world.hire(1)[0]
	m.role = &"lookout"
	m.cell = cell
	return m


func _burglar(cell: Vector2i) -> Intruder:
	return _roster.add(&"burglar", {"grit": 8, "fight": 40, "nerve": 40, "weapon": "knife"}, cell)


func _run_fight(until_ticks: int = 900) -> void:
	for _i: int in until_ticks:
		_world.controller.tick(1)
		_eng.step_intruders()
		if not _downed.is_empty():
			return


func test_lookout_in_capture_stance_downs_a_nearby_burglar() -> void:
	_setup()
	var m: StaffMember = _lookout(Vector2i(2, 1))
	var it: Intruder = _burglar(Vector2i(5, 1))
	_run_fight()
	assert_int(_downed.size()).is_equal(1)
	assert_int(_downed[0][0]).is_equal(it.id)
	assert_str(_downed[0][1]).is_equal("capture")
	assert_int(it.combatant.health_state).is_equal(Combatant.Health.DOWNED)
	assert_int(_eng.combatant_of(m).health_state).is_not_equal(Combatant.Health.DOWNED)


func test_smart_order_on_an_intruder_attacks_by_stance() -> void:
	_setup()
	var m: StaffMember = _lookout(Vector2i(1, 3))
	_eng.set_stance(m, Stance.KILL)
	var it: Intruder = _burglar(Vector2i(12, 3)) # outside the engage radius
	var smart := SmartOrder.new(_world.nav)
	smart.intruder_resolver = Callable(_eng, "intruder_order_at")
	var order: Order = smart.resolve(it.cell, null)
	assert_object(order).is_not_null()
	assert_int(order.target_id).is_equal(it.id)
	assert_bool(_world.controller.give_order(m.id, order)).is_true()
	_run_fight(1500)
	assert_int(_downed.size()).is_equal(1)
	assert_str(_downed[0][1]).is_equal("kill")
	assert_object(smart.resolve(Vector2i(3, 3), null)).is_not_null() # floor: still a Move
	assert_int(smart.resolve(Vector2i(3, 3), null).type).is_equal(Order.Type.MOVE)
