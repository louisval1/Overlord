extends GdUnitTestSuite
## Lookout (guard) behaviour end to end: ignores an open dig job and a hoard sort job
## (a Runner takes them), patrols between zones, and the selection card's Guard and
## Patrol buttons, hotkey action and status strings work.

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


func _sort_job() -> Job:
	var job: Job = _w.board.add(&"sort_hoard", Vector2i(13, 2), &"floor", 5.0)
	job.floor_work = true
	return job


func test_lookout_ignores_dig_and_sort_jobs_and_patrols_between_zones() -> void:
	_setup()
	var dig: Array[Job] = _w.designate_rect(Rect2i(8, 4, 5, 1))
	_sort_job()
	var open_before: int = _w.board.count(Job.OPEN)
	assert_int(open_before).is_greater(dig.size() - 1)
	var m: StaffMember = _lookout()
	var seen: Dictionary = {}
	for _i: int in 60 * _w.sim_config.ticks_per_second:
		_w.controller.tick(1)
		seen[m.cell] = true
		assert_int(m.job_id).is_equal(StaffMember.NO_JOB)
		assert_bool(m.state == StaffMember.WORKING).is_false()
	assert_int(_w.board.count(Job.OPEN)).is_equal(open_before)
	assert_bool(seen.has(Vector2i(3, 2))).is_true() # Table
	assert_bool(seen.has(Vector2i(13, 2))).is_true() # Hoard


func test_a_runner_still_takes_the_dig_job() -> void:
	_setup()
	_w.designate_rect(Rect2i(8, 4, 5, 1))
	var r: StaffMember = _w.hire(1)[0]
	var took: bool = false
	for _i: int in 120:
		_w.controller.tick(1)
		took = took or r.job_id != StaffMember.NO_JOB
	assert_bool(took).is_true()


func test_selection_card_guard_and_patrol_buttons() -> void:
	_setup()
	var m: StaffMember = _lookout()
	var texts: Dictionary = DataFile.load_dict("res://assets/data/hud.json").get("texts", {})
	var command := CommandController.new(_w.controller, _w.roster, _w.nav, _w.command)
	var model := SelectionCardModel.new(command.selection, func(id: int) -> StaffMember: return m if id == m.id else null,
		_eng, texts, Callable(_w.controller, "behaviour_of"))
	var card := SelectionCard.new()
	add_child(card)
	auto_free(card)
	card.setup(model, command, texts, StyleBoxFlat.new())
	command.selection.select_one(m.id)
	_w.controller.tick(2)
	assert_str(model.entries()[0]["behaviour_text"]).is_equal("Patrolling")
	assert_str(card.order_button("guard").text).is_equal("Guard [Y]")
	# Esc cancels the arming without ordering anything
	card.order_button("guard").pressed.emit()
	assert_bool(command.guard_armed).is_true()
	assert_str(card.hint_text()).is_not_empty()
	assert_bool(command.disarm_guard()).is_true()
	assert_bool(command.consume_guard_click(Vector2i(10, 2))).is_false()
	assert_bool(_w.runner.is_ordered(m.id)).is_false()
	# Guard button, then the next map click sets the guard cell
	card.order_button("guard").pressed.emit()
	assert_bool(command.consume_guard_click(Vector2i(10, 2))).is_true()
	assert_bool(command.guard_armed).is_false()
	_tick_until_at(m, Vector2i(10, 2), 600)
	assert_str(model.entries()[0]["behaviour_text"]).is_equal("Guarding")
	# Patrol button clears the order and returns the unit to patrol
	card.order_button("patrol").pressed.emit()
	_w.controller.tick(2)
	assert_bool(_w.runner.is_ordered(m.id)).is_false()
	assert_str(model.entries()[0]["behaviour_text"]).is_equal("Patrolling")


func test_guard_needs_a_selection_and_hotkey_y_is_bound() -> void:
	_setup()
	var command := CommandController.new(_w.controller, _w.roster, _w.nav, _w.command)
	assert_bool(command.arm_guard()).is_false()
	InputSetup.ensure_actions()
	assert_bool(InputMap.has_action(&"order_guard")).is_true()
	var keys: Array[int] = []
	for e: InputEvent in InputMap.action_get_events(&"order_guard"):
		keys.append((e as InputEventKey).physical_keycode)
	assert_array(keys).is_equal([KEY_Y])
	for action: StringName in InputSetup.DEFAULT_BINDINGS:
		if action != &"order_guard":
			assert_bool(InputSetup.DEFAULT_BINDINGS[action].has(KEY_Y)).override_failure_message(String(action)).is_false()
