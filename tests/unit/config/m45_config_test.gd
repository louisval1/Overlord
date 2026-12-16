extends GdUnitTestSuite
## M45-S01: combat, intruders, holding, command data and loaders.


func test_combat_values() -> void:
	var c := CombatConfig.load_file()
	assert_int(c.rng_seed).is_not_equal(0)
	assert_float(c.roll_interval_seconds).is_equal(1.0)
	assert_float(c.hit_chance_base).is_equal(50.0)
	assert_float(c.hit_chance_min).is_equal(10.0)
	assert_float(c.hit_chance_max).is_equal(90.0)
	assert_int(c.weapon_damage(&"cudgel")).is_equal(2)
	assert_int(c.weapon_damage(&"knife")).is_equal(2)
	assert_int(c.weapon_damage(&"sword")).is_equal(3)
	assert_float(c.alive_chance(&"capture")).is_equal(0.9)
	assert_float(c.alive_chance(&"kill")).is_equal(0.15)
	assert_float(c.alive_chance(&"net")).is_equal(1.0)
	assert_float(c.hurt_fraction).is_equal(0.5)
	assert_float(c.downed_recover_seconds).is_equal(60.0)
	assert_float(c.bind_seconds).is_equal(3.0)
	assert_float(c.carry_speed_mult).is_equal(0.5)
	assert_float(c.nerve_value("first_hurt")).is_equal(-15.0)
	assert_float(c.nerve_value("ally_downed")).is_equal(-10.0)
	assert_float(c.nerve_value("trap_fired")).is_equal(-10.0)
	assert_float(c.nerve_value("crowd_per_extra_hostile")).is_equal(-5.0)
	assert_float(c.nerve_value("crowd_radius")).is_equal(3.0)
	assert_float(c.nerve_value("flee_at_or_below")).is_equal(20.0)


func test_staff_role_combat_blocks() -> void:
	var c := CombatConfig.load_file()
	var r: Dictionary = c.role_combat(&"runner")
	assert_int(r["grit"]).is_equal(6)
	assert_int(r["fight"]).is_equal(30)
	assert_str(r["weapon"]).is_equal("cudgel")
	assert_str(r["stance"]).is_equal("hold")
	var l: Dictionary = c.role_combat(&"lookout")
	assert_int(l["grit"]).is_equal(10)
	assert_int(l["fight"]).is_equal(55)
	assert_str(l["stance"]).is_equal("capture")
	for role in [&"tinker", &"cutpurse", &"fixer"]:
		assert_int(c.role_combat(role)["grit"]).is_greater(0)


func test_intruder_types_and_schedule() -> void:
	var c := IntruderConfig.load_file()
	assert_dict(c.stats(&"burglar")).is_equal({"grit": 8, "fight": 40, "nerve": 40})
	assert_dict(c.stats(&"spy")).is_equal({"grit": 6, "fight": 35, "nerve": 50})
	assert_dict(c.stats(&"watchman")).is_equal({"grit": 10, "fight": 55, "nerve": 60})
	assert_bool(c.has_type(&"sergeant")).is_true()
	assert_float(c.speed(&"burglar")).is_equal(2.0)
	assert_float(c.speed(&"spy")).is_equal(2.4)
	assert_float(c.speed(&"watchman")).is_equal(1.8)
	assert_str(c.weapon(&"watchman")).is_equal("sword")
	var first: Dictionary = c.schedule()[0]
	assert_int(first["day"]).is_equal(3) # first burglar at minute 25 (GDD section 13)
	assert_int(first["hour"]).is_equal(20)
	assert_str(first["type"]).is_equal("burglar")
	assert_str(c.debug_spawn_type(&"F5")).is_equal("burglar")
	assert_bool(c.is_recruitable(&"spy")).is_false()


func test_holding_values() -> void:
	var h := HoldingConfig.load_file()
	assert_str(h.zone_id).is_equal("holding_cells")
	assert_int(h.slots(&"cot")).is_equal(1)
	assert_int(h.slots(&"shackle_post")).is_equal(1)
	assert_int(h.slots(&"cell_door")).is_equal(0)
	assert_float(h.escape_per_hour(&"shackle_post")).is_equal(0.1)
	assert_float(h.escape_per_hour(&"cot")).is_equal(0.0)
	assert_float(h.unslotted_escape_per_hour).is_equal(0.1)
	assert_int(h.ransom(&"burglar")).is_equal(60)
	assert_int(h.ransom(&"spy")).is_equal(120)
	assert_bool(h.has_ransom(&"watchman")).is_false()
	assert_int(h.recruit_loyalty).is_equal(30)


func test_command_values() -> void:
	var c := CommandConfig.load_file()
	assert_int(c.selection_max).is_equal(40)
	assert_int(c.engage_radius).is_equal(8)
	assert_int(c.leash).is_equal(14)
	assert_array(c.stances()).contains_exactly([&"capture", &"kill", &"hold"])
	assert_int(c.suspicion_delta(&"watch_killed")).is_equal(8)
	assert_int(c.suspicion_delta(&"release_watchman")).is_equal(-4)
	assert_int(c.feed_max_visible).is_equal(6)


func test_files_have_doc_strings() -> void:
	for f in ["combat", "intruders", "holding", "command"]:
		var d: Dictionary = DataFile.load_dict("res://assets/data/%s.json" % f)
		assert_bool(String(d.get("_doc", "")).length() > 20).is_true()


func test_missing_key_falls_back() -> void:
	var c := CombatConfig.from_json_text('{"roll_interval_seconds": 2.0}')
	assert_float(c.roll_interval_seconds).is_equal(2.0)
	assert_int(c.weapon_damage(&"sword")).is_equal(3)
	assert_float(c.alive_chance(&"kill")).is_equal(0.15)
	assert_int(CommandConfig.from_json_text('{"leash": 5}').engage_radius).is_equal(4)
	assert_int(HoldingConfig.from_json_text('{}').ransom(&"burglar")).is_equal(60)
	assert_int(IntruderConfig.from_json_text('{"types":{"burglar":{"grit":9}}}').stats(&"burglar")["grit"]).is_equal(9)
	assert_int(IntruderConfig.from_json_text('{"types":{"burglar":{"grit":9}}}').stats(&"spy")["grit"]).is_equal(6)


func test_broken_file_does_not_crash() -> void:
	var c := CombatConfig.from_json_text("not json {")
	assert_int(c.weapon_damage(&"cudgel")).is_equal(2)
	assert_int(CommandConfig.from_json_text("[1]").selection_max).is_equal(40)
	assert_int(HoldingConfig.load_file("res://nope.json").slots(&"cot")).is_equal(1)
	assert_int(IntruderConfig.load_file("res://nope.json").schedule().size()).is_equal(3)
	assert_int(CombatConfig.load_file("res://nope.json", "res://nope2.json").role_combat(&"x")["grit"]).is_equal(6)
