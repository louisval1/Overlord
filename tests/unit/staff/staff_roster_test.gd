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
	assert_str(String(member.role)).is_equal("worker")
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


func test_staff_config_declares_four_roles_only_worker_live() -> void:
	var config := StaffConfig.load_file()
	assert_int(config.role_ids().size()).is_equal(4)
	assert_bool(config.is_live(&"worker")).is_true()
	for role: StringName in config.role_ids():
		if role != &"worker":
			assert_bool(config.is_live(role)).is_false()
	assert_int(config.roster_cap).is_equal(30)
	assert_int(config.hire_fee).is_equal(100)
	assert_float(config.move_speed).is_equal(2.0)
	assert_int(config.candidate_count).is_equal(3)
	assert_float(config.skill_min).is_equal(0.8)
	assert_float(config.skill_max).is_equal(1.2)
	assert_str(config.text("no_candidates")).is_equal("No candidates until tomorrow")


func test_bad_staff_data_logs_error_and_falls_back() -> void:
	var config := StaffConfig.from_json_text("[1, 2")
	assert_bool(config.is_live(&"worker")).is_true()
	assert_int(config.roster_cap).is_equal(30)
	assert_int(config.names.size()).is_greater(0)
	var partial := StaffConfig.from_dict({"roster_cap": "many", "hire_fee": -5, "names": []})
	assert_int(partial.roster_cap).is_equal(30)
	assert_int(partial.hire_fee).is_equal(100)
	assert_bool(partial.is_live(&"worker")).is_true()
