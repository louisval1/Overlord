extends GdUnitTestSuite
## M3-S04: priorities and jobs.json config.


func test_every_type_defaults_to_normal() -> void:
	var priorities := JobPriorities.new(JobsFixtures.config())
	assert_str(String(priorities.level_of(&"dig"))).is_equal("Normal")
	assert_str(String(priorities.level_of(&"mine"))).is_equal("Normal")
	assert_int(priorities.order_of(&"dig")).is_equal(2)
	assert_bool(priorities.is_off(&"dig")).is_false()


func test_set_level_and_off() -> void:
	var priorities := JobPriorities.new(JobsFixtures.config())
	assert_bool(priorities.set_level(&"mine", &"High")).is_true()
	assert_int(priorities.order_of(&"mine")).is_greater(priorities.order_of(&"dig"))
	priorities.set_level(&"dig", &"Off")
	assert_bool(priorities.is_off(&"dig")).is_true()


func test_set_level_rejects_unknown_type_or_level() -> void:
	var priorities := JobPriorities.new(JobsFixtures.config())
	assert_bool(priorities.set_level(&"nope", &"High")).is_false()
	assert_bool(priorities.set_level(&"dig", &"Urgent")).is_false()
	assert_str(String(priorities.level_of(&"dig"))).is_equal("Normal")


func test_level_changed_signal_only_on_real_change() -> void:
	var priorities := JobPriorities.new(JobsFixtures.config())
	var count: Array[int] = [0]
	priorities.level_changed.connect(func(_t: StringName, _l: StringName) -> void: count[0] += 1)
	priorities.set_level(&"dig", &"Normal")
	priorities.set_level(&"dig", &"Low")
	assert_int(count[0]).is_equal(1)


func test_round_trips_through_a_plain_dictionary() -> void:
	var config := JobsFixtures.config()
	var priorities := JobPriorities.new(config)
	priorities.set_level(&"dig", &"Low")
	priorities.set_level(&"mine", &"High")
	var data: Dictionary = priorities.to_dict()
	assert_dict(data).is_equal({"dig": "Low", "mine": "High"})
	var restored := JobPriorities.new(config)
	restored.from_dict(JSON.parse_string(JSON.stringify(data)))
	assert_str(String(restored.level_of(&"dig"))).is_equal("Low")
	assert_str(String(restored.level_of(&"mine"))).is_equal("High")


func test_from_dict_ignores_junk() -> void:
	var priorities := JobPriorities.new(JobsFixtures.config())
	priorities.from_dict({"dig": "Bogus", "ghost": "High", "mine": "Low"})
	assert_str(String(priorities.level_of(&"dig"))).is_equal("Normal")
	assert_str(String(priorities.level_of(&"mine"))).is_equal("Low")


func test_job_type_by_kind_comes_from_data() -> void:
	var config := JobsFixtures.config()
	assert_str(String(config.type_for_kind(&"soft_rock"))).is_equal("dig")
	assert_str(String(config.type_for_kind(&"hard_rock"))).is_equal("dig")
	assert_str(String(config.type_for_kind(&"ore_vein"))).is_equal("mine")
	assert_str(String(config.type_for_kind(&"bedrock"))).is_empty()
	assert_float(config.work_seconds(&"hard_rock")).is_equal(12.0)
	assert_int(config.supplies_yield(&"mine")).is_equal(10)
	assert_int(config.level_order(&"High")).is_equal(3)
	assert_array(config.level_names()).is_equal([&"High", &"Normal", &"Low", &"Off"])


func test_shipped_jobs_json_loads_cleanly() -> void:
	var config := JobsConfig.load_file()
	assert_array(config.type_ids()).is_equal([&"dig", &"build", &"mine", &"repair_barrier", &"reset_trap", &"repaint_floor", &"research", &"sort_hoard"])
	assert_str(String(config.default_level())).is_equal("Normal")
	for kind: StringName in [&"soft_rock", &"hard_rock", &"ore_vein"]:
		assert_bool(config.type_for_kind(kind) != &"").is_true()


func test_bad_data_falls_back_safely() -> void:
	var config := JobsConfig.from_dict({"levels": "nope", "types": 5})
	assert_int(config.type_ids().size()).is_equal(0)
	assert_str(String(config.default_level())).is_equal("Normal")
	assert_int(config.level_order(&"Off")).is_equal(0)
	var priorities := JobPriorities.new(config)
	assert_bool(priorities.set_level(&"dig", &"High")).is_false()
	assert_int(JobsConfig.from_json_text("not json").type_ids().size()).is_equal(0)
