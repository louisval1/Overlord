extends GdUnitTestSuite
## M45-S08b: bind 3 s, carry speed 0.5 / 1.0, nearest free slot, unbound Downed
## intruder stands after 60 s at Grit 3 / Nerve 10 and flees, escape flees again.

var _f: CaptureFixture


func before_test() -> void:
	_f = CaptureFixture.new()


func test_bind_takes_bind_seconds() -> void:
	var m: StaffMember = _f.lookout(Vector2i(3, 1))
	var it: Intruder = _f.intruder(Vector2i(4, 1))
	_f.down(it)
	assert_int(_f.flow.assign(it.id)).is_equal(m.id)
	var ticks: int = _f.run_until(func() -> bool: return it.mode == IntruderController.BOUND, 200)
	assert_int(ticks).is_equal(int(_f.combat.bind_seconds * float(_f.tps)))


func test_carry_speed_is_half_with_one_carrier() -> void:
	_f.put(&"cot", 12, 2)
	var m: StaffMember = _f.lookout(Vector2i(3, 1))
	var it: Intruder = _f.intruder(Vector2i(4, 1))
	_f.down(it)
	_f.ctl.bind(it.id)
	_f.flow.assign(it.id)
	var steps: Array[int] = _f.step_intervals(m, 4)
	var per_cell: int = _f.world.controller.ticks_per_cell()
	assert_int(steps.size()).is_equal(4)
	assert_int(steps[2]).is_equal(int(ceil(float(per_cell) / _f.combat.carry_speed_mult)))
	assert_float(_f.combat.carry_speed_mult).is_equal(0.5)


func test_two_carriers_walk_at_full_speed() -> void:
	_f.put(&"cot", 12, 2)
	var a: StaffMember = _f.lookout(Vector2i(3, 1))
	var b: StaffMember = _f.lookout(Vector2i(3, 2))
	var it: Intruder = _f.intruder(Vector2i(4, 1))
	_f.down(it)
	_f.ctl.bind(it.id)
	assert_int(_f.flow.assign(it.id)).is_equal(a.id)
	assert_bool(_f.flow.add_helper(it.id, b.id)).is_true()
	assert_float(_f.combat.two_carrier_speed_mult).is_equal(1.0)
	var two: int = _f.run_until(func() -> bool: return it.mode == IntruderController.CAPTIVE)
	var single := CaptureFixture.new()
	single.put(&"cot", 12, 2)
	single.lookout(Vector2i(3, 1))
	var it2: Intruder = single.intruder(Vector2i(4, 1))
	single.down(it2)
	single.ctl.bind(it2.id)
	single.flow.assign(it2.id)
	var one: int = single.run_until(func() -> bool: return it2.mode == IntruderController.CAPTIVE)
	assert_int(it.mode.length()).is_greater(0)
	assert_str(String(it.mode)).is_equal("captive")
	assert_bool(float(two) <= float(one) * 0.65).is_true()


func test_captive_is_placed_in_the_nearest_free_slot() -> void:
	_f.put(&"cot", 13, 1)
	_f.put(&"shackle_post", 11, 3)
	_f.lookout(Vector2i(3, 3))
	var it: Intruder = _f.intruder(Vector2i(4, 3))
	_f.down(it)
	_f.flow.assign(it.id)
	_f.run_until(func() -> bool: return it.mode == IntruderController.CAPTIVE)
	var c: Captive = _f.holding.captive(it.id)
	assert_object(c).is_not_null()
	assert_vector(c.slot_cell).is_equal(Vector2i(11, 3))
	assert_str(String(c.piece_id)).is_equal("shackle_post")
	assert_vector(it.cell).is_equal(Vector2i(11, 3))


func test_one_carrier_per_captive() -> void:
	_f.lookout(Vector2i(3, 1))
	_f.lookout(Vector2i(3, 2))
	var it: Intruder = _f.intruder(Vector2i(4, 1))
	_f.down(it)
	var first: int = _f.flow.assign(it.id)
	assert_int(first).is_not_equal(-1)
	assert_int(_f.flow.assign(it.id)).is_equal(-1)
	assert_int(_f.flow.carrier_of(it.id)).is_equal(first)


func test_hold_stance_unit_is_not_assigned() -> void:
	var m: StaffMember = _f.lookout(Vector2i(3, 1))
	_f.eng.set_stance(m, Stance.HOLD)
	var it: Intruder = _f.intruder(Vector2i(4, 1))
	_f.down(it)
	assert_int(_f.flow.assign(it.id)).is_equal(-1)


func test_unbound_downed_intruder_stands_after_60s_and_flees() -> void:
	var it: Intruder = _f.intruder(Vector2i(8, 1))
	_f.down(it)
	var ticks: int = _f.run_until(func() -> bool: return it.mode != IntruderController.DOWNED, 900)
	assert_str(String(it.mode)).is_equal("fleeing")
	assert_bool(absi(ticks - int(_f.combat.downed_recover_seconds * float(_f.tps))) <= 2).is_true()
	assert_int(it.combatant.grit).is_equal(3)
	assert_int(it.combatant.nerve).is_equal(10)


func test_bound_intruder_does_not_stand_up() -> void:
	var it: Intruder = _f.intruder(Vector2i(8, 1))
	_f.down(it)
	_f.ctl.bind(it.id)
	_f.run(700)
	assert_str(String(it.mode)).is_equal("bound")


func test_escaped_captive_becomes_a_fleeing_intruder() -> void:
	var c: Captive = _f.captive(&"burglar", Vector2i(12, 3))
	_f.holding.captive_escaped.emit(c)
	assert_str(String(_f.ctl.mode_of(c.intruder_id))).is_equal("fleeing")
