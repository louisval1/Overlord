extends GdUnitTestSuite
## M45-S02: combat core (design/m45-intruders-and-command.md section 4).

var _cfg: CombatConfig


func before_test() -> void:
	_cfg = CombatConfig.load_file()


func _resolver(seed_value: int = 7) -> CombatResolver:
	return CombatResolver.new(_cfg, CombatRng.new(seed_value))


func _lookout() -> Combatant:
	return Combatant.from_role(&"lookout", _cfg.role_combat(&"lookout"))


func _burglar() -> Combatant:
	return Combatant.from_intruder(&"b", IntruderConfig.load_file().type_def(&"burglar"))


func test_hit_chance_55_vs_40_is_57_5() -> void:
	assert_float(_resolver().hit_chance(55, 40)).is_equal(57.5)


func test_hit_chance_clamps_10_and_90() -> void:
	assert_float(_resolver().hit_chance(100, 0)).is_equal(90.0)
	assert_float(_resolver().hit_chance(0, 100)).is_equal(10.0)


func test_cudgel_does_2_damage() -> void:
	var r := _resolver()
	var a := _lookout()
	var t := Combatant.make(&"t", 100, 0, &"knife")
	var res: Dictionary = {}
	for i in 50:
		res = r.roll_attack(a, t)
		if res["hit"]:
			break
	assert_bool(res["hit"]).is_true()
	assert_int(res["damage"]).is_equal(2)
	assert_int(t.grit).is_equal(98)


func test_grit_zero_is_downed() -> void:
	var r := _resolver()
	var t := Combatant.make(&"t", 2, 0, &"knife")
	r.damage(t, 2)
	assert_int(t.grit).is_equal(0)
	assert_int(t.health_state).is_equal(Combatant.Health.DOWNED)


func test_hurt_at_50_percent_of_max_grit() -> void:
	var r := _resolver()
	var t := Combatant.make(&"t", 10, 0, &"knife")
	r.damage(t, 4)
	assert_int(t.health_state).is_equal(Combatant.Health.HEALTHY)
	r.damage(t, 1)
	assert_int(t.health_state).is_equal(Combatant.Health.HURT)


func _alive_rate(source: StringName) -> float:
	var r := _resolver(12345)
	var alive := 0
	for i in 2000:
		var t := Combatant.make(&"t", 2, 0, &"knife", 40, true)
		r.damage(t, 2, source)
		if t.downed_fate == Combatant.FATE_ALIVE:
			alive += 1
	return alive / 20.0


func test_alive_roll_by_source() -> void:
	assert_float(_alive_rate(&"capture")).is_between(87.0, 93.0)
	assert_float(_alive_rate(&"kill")).is_between(12.0, 18.0)
	assert_float(_alive_rate(&"net")).is_equal(100.0)


func test_defenders_never_die() -> void:
	var r := _resolver()
	var t := Combatant.make(&"d", 2, 30, &"cudgel")
	r.damage(t, 5, &"kill")
	assert_str(String(t.downed_fate)).is_equal("alive")


func test_nerve_first_hurt_only_once() -> void:
	var r := _resolver()
	var t := Combatant.make(&"i", 10, 40, &"knife", 40, true)
	r.damage(t, 5)
	assert_int(t.nerve).is_equal(25)
	r.damage(t, 1)
	assert_int(t.nerve).is_equal(25)


func test_nerve_ally_downed_trap_and_crowd() -> void:
	var r := _resolver()
	var t := Combatant.make(&"i", 10, 40, &"knife", 60, true)
	r.on_ally_downed(t)
	assert_int(t.nerve).is_equal(50)
	r.on_trap_fired(t)
	assert_int(t.nerve).is_equal(40)
	r.on_crowd(t, 3)
	assert_int(t.nerve).is_equal(30)
	r.on_crowd(t, 1)
	assert_int(t.nerve).is_equal(30)


func test_flee_at_nerve_20_or_less() -> void:
	var r := _resolver()
	var t := Combatant.make(&"i", 10, 40, &"knife", 21, true)
	assert_bool(r.is_fleeing(t)).is_false()
	r.on_trap_fired(t)
	assert_bool(r.is_fleeing(t)).is_true()


func test_defender_nerve_ignored() -> void:
	var r := _resolver()
	var d := _lookout()
	r.on_trap_fired(d)
	assert_int(d.nerve).is_equal(0)


func test_one_roll_per_second() -> void:
	var r := _resolver()
	var a := _lookout()
	var t := Combatant.make(&"t", 1000, 0, &"knife")
	assert_int(r.step(a, t, 0.4).size()).is_equal(0)
	assert_int(r.step(a, t, 0.4).size()).is_equal(0)
	assert_int(r.step(a, t, 0.4).size()).is_equal(1)
	assert_int(r.step(a, t, 2.0).size()).is_equal(2)


func _fight(seed_value: int) -> Array:
	var r := _resolver(seed_value)
	var a := _lookout()
	var b := _burglar()
	var log: Array = []
	for i in 40:
		if not a.can_fight() or not b.can_fight():
			break
		log.append(r.step(a, b, 1.0)[0]["hit"])
		log.append(r.step(b, a, 1.0)[0]["hit"])
	log.append([a.grit, b.grit, b.nerve, b.downed_fate])
	return log


func test_same_seed_same_fight() -> void:
	assert_array(_fight(99)).is_equal(_fight(99))


func test_default_rng_seeded_from_config() -> void:
	var a := CombatResolver.new(_cfg)
	var b := CombatResolver.new(_cfg)
	var x := Combatant.make(&"x", 1000, 50, &"cudgel")
	var y := Combatant.make(&"y", 1000, 50, &"cudgel")
	var ra: Array = []
	var rb: Array = []
	for i in 30:
		ra.append(a.roll_attack(x, y)["hit"])
		rb.append(b.roll_attack(x, y)["hit"])
	assert_array(ra).is_equal(rb)


func test_downed_recovery() -> void:
	var r := _resolver()
	var d := Combatant.make(&"d", 10, 30, &"cudgel")
	r.damage(d, 10)
	assert_bool(r.tick_downed(d, 59.0)).is_false()
	assert_bool(r.tick_downed(d, 1.0)).is_true()
	assert_int(d.grit).is_equal(5)
	var i := Combatant.make(&"i", 8, 40, &"knife", 40, true)
	r.damage(i, 8, &"net")
	r.tick_downed(i, 60.0)
	assert_int(i.grit).is_equal(3)
	assert_int(i.nerve).is_equal(10)
