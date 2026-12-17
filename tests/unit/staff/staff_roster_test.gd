extends GdUnitTestSuite
## M3-S06: roster, hiring and staff.json.


func test_hire_at_exact_funds_works_and_charges_the_fee() -> void:
	var wallet := Wallet.new(100)
	var roster := StaffFixtures.roster(wallet)
	var result: Dictionary = roster.hire(StaffFixtures.pool_of(roster).candidates()[0])
	assert_bool(result["ok"]).is_true()
	assert_int(wallet.funds).is_equal(0)
	assert_int(roster.count()).is_equal(1)


func test_hire_one_short_fails_with_reason_and_text() -> void:
	var wallet := Wallet.new(99)
	var roster := StaffFixtures.roster(wallet)
	var pool := StaffFixtures.pool_of(roster)
	var result: Dictionary = roster.hire(pool.candidates()[0])
	assert_bool(result["ok"]).is_false()
	assert_str(String(result["reason"])).is_equal("cannot_afford")
	assert_str(result["text"]).is_equal("Poor")
	assert_int(wallet.funds).is_equal(99)
	assert_int(pool.count()).is_equal(3)
	assert_int(roster.count()).is_equal(0)


func test_cap_blocks_the_next_hire() -> void:
	var wallet := Wallet.new(1000)
	var roster := StaffFixtures.roster(wallet)
	var pool := StaffFixtures.pool_of(roster)
	roster.hire(pool.candidates()[0])
	roster.hire(pool.candidates()[0])
	var result: Dictionary = roster.hire(pool.candidates()[0])
	assert_bool(result["ok"]).is_false()
	assert_str(String(result["reason"])).is_equal("roster_full")
	assert_str(result["text"]).is_equal("Full")
	assert_int(wallet.funds).is_equal(800)
	assert_str(String(roster.hire_block_reason())).is_equal("roster_full")


func test_unknown_or_already_hired_candidate_is_rejected() -> void:
	var wallet := Wallet.new(1000)
	var roster := StaffFixtures.roster(wallet)
	var first: Candidate = StaffFixtures.pool_of(roster).candidates()[0]
	roster.hire(first)
	var again: Dictionary = roster.hire(first)
	assert_str(String(again["reason"])).is_equal("no_such_candidate")
	assert_str(String(roster.hire(null)["reason"])).is_equal("no_such_candidate")
	assert_int(wallet.funds).is_equal(900)


func test_hired_worker_spawns_on_the_spawn_cell_with_candidate_data() -> void:
	var roster := StaffFixtures.roster(Wallet.new(500))
	var candidate: Candidate = StaffFixtures.pool_of(roster).candidates()[1]
	var member: StaffMember = roster.hire(candidate)["member"]
	assert_object(member).is_not_null()
	assert_vector(member.cell).is_equal(StaffFixtures.SPAWN)
	assert_str(String(member.role)).is_equal("runner")
	assert_str(String(member.state)).is_equal("idle")
	assert_int(member.job_id).is_equal(StaffMember.NO_JOB)
	assert_str(member.name).is_equal(candidate.name)
	assert_float(member.skill).is_equal(candidate.skill)


func test_member_hired_signal_and_unique_ids() -> void:
	var roster := StaffFixtures.roster(Wallet.new(500))
	var ids: Array[int] = []
	roster.member_hired.connect(func(m: StaffMember) -> void: ids.append(m.id))
	var pool := StaffFixtures.pool_of(roster)
	roster.hire(pool.candidates()[0])
	roster.hire(pool.candidates()[0])
	assert_array(ids).is_equal([1, 2])


func test_staff_config_declares_five_roles_runner_lookout_and_tinker_live() -> void:
	var config := StaffConfig.load_file()
	assert_int(config.role_ids().size()).is_equal(5)
	assert_bool(config.is_live(&"runner")).is_true()
	for role: StringName in config.role_ids():
		var expect_live: bool = role == &"runner" or role == &"lookout" or role == &"tinker"
		assert_bool(config.is_live(role)).is_equal(expect_live)
	assert_int(config.roster_cap).is_equal(60)
	assert_int(config.hire_fee).is_equal(100)
	assert_float(config.move_speed).is_equal(2.0)
	assert_int(config.candidate_count).is_equal(3)
	assert_float(config.skill_min).is_equal(0.8)
	assert_float(config.skill_max).is_equal(1.2)
	assert_str(config.text("no_candidates")).is_equal("No candidates until tomorrow")


func test_bad_staff_data_logs_error_and_falls_back() -> void:
	var config := StaffConfig.from_json_text("[1, 2")
	assert_bool(config.is_live(&"runner")).is_true()
	assert_int(config.roster_cap).is_equal(60)
	assert_int(config.names.size()).is_greater(0)
	var partial := StaffConfig.from_dict({"roster_cap": "many", "hire_fee": -5, "names": []})
	assert_int(partial.roster_cap).is_equal(60)
	assert_int(partial.hire_fee).is_equal(100)
	assert_bool(partial.is_live(&"runner")).is_true()


# --- Table rule: hiring needs a BUILT map table in a complete Table zone; roster_cap is the hard max ---

const TABLE_JSON := '"roster_cap": 2,'


func _table_roster(ready_ref: Array, hard_cap: int = 2) -> StaffRoster:
	var json: String = StaffFixtures.STAFF_JSON.replace(TABLE_JSON, '"roster_cap": %d,' % hard_cap)
	json = json.replace('"roster_full": "Full",', '"roster_full": "Full", "no_table": "Build the Table",')
	var roster := StaffFixtures.roster(Wallet.new(5000), StaffConfig.from_json_text(json))
	roster.table_ready_source = func() -> bool: return ready_ref[0]
	return roster


func test_hiring_blocked_without_a_built_map_table() -> void:
	var ready: Array = [false]
	var roster := _table_roster(ready)
	var pool := StaffFixtures.pool_of(roster)
	assert_str(String(roster.hire_block_reason())).is_equal("no_table")
	var result: Dictionary = roster.hire(pool.candidates()[0])
	assert_bool(result["ok"]).is_false()
	assert_str(String(result["reason"])).is_equal("no_table")
	assert_str(result["text"]).is_equal("Build the Table")
	assert_int(roster.count()).is_equal(0)
	assert_int(pool.count()).is_equal(3)
	ready[0] = true
	assert_str(String(roster.hire_block_reason())).is_equal("")
	assert_bool(roster.hire(pool.candidates()[0])["ok"]).is_true()


func test_hiring_blocked_at_roster_cap_with_reason() -> void:
	var roster := _table_roster([true]) # cap 2
	var pool := StaffFixtures.pool_of(roster)
	assert_bool(roster.hire(pool.candidates()[0])["ok"]).is_true()
	assert_bool(roster.hire(pool.candidates()[0])["ok"]).is_true()
	var result: Dictionary = roster.hire(pool.candidates()[0])
	assert_bool(result["ok"]).is_false()
	assert_str(String(result["reason"])).is_equal("roster_full")
	assert_str(result["text"]).is_equal("Full")


func test_cap_is_the_hard_roster_cap() -> void:
	assert_int(_table_roster([true], 60).cap()).is_equal(60)


func test_shipped_staff_data_has_no_crew_rule_and_a_no_table_text() -> void:
	var config := StaffConfig.load_file()
	assert_str(config.text("no_table")).is_equal("Place the Guildmaster's Office to hire")
	assert_bool("crew_base" in DataFile.load_dict(StaffConfig.PATH)).is_false()


func test_hire_as_lookout_sets_role_and_charges_the_same_fee() -> void:
	var wallet := Wallet.new(500)
	var roster := StaffFixtures.roster(wallet)
	var result: Dictionary = roster.hire(StaffFixtures.pool_of(roster).candidates()[0], &"lookout")
	assert_bool(result["ok"]).is_true()
	assert_str(String((result["member"] as StaffMember).role)).is_equal("lookout")
	assert_int(wallet.funds).is_equal(400)


func test_hire_without_role_is_a_runner() -> void:
	var roster := StaffFixtures.roster(Wallet.new(500))
	var result: Dictionary = roster.hire(StaffFixtures.pool_of(roster).candidates()[0])
	assert_str(String((result["member"] as StaffMember).role)).is_equal("runner")


func test_tinker_and_unknown_roles_are_unhireable_and_cost_nothing() -> void:
	var wallet := Wallet.new(500)
	var roster := StaffFixtures.roster(wallet)
	var pool := StaffFixtures.pool_of(roster)
	for role: StringName in [&"tinker", &"nobody"]:
		var result: Dictionary = roster.hire(pool.candidates()[0], role)
		assert_bool(result["ok"]).is_false()
		assert_str(String(result["reason"])).is_equal("role_not_hireable")
	assert_int(wallet.funds).is_equal(500)
	assert_int(pool.count()).is_equal(3)


func test_real_staff_json_has_live_lookout_with_wage_6_and_tinker_live() -> void:
	var config: StaffConfig = StaffConfig.load_file()
	assert_bool(config.is_live(&"lookout")).is_true()
	assert_int(config.wage_of(&"lookout")).is_equal(6)
	assert_bool(config.is_live(&"tinker")).is_true()
