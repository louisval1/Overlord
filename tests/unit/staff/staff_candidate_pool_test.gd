extends GdUnitTestSuite
## M3-S06: candidate pool and its day-change refresh.


func _snapshot(pool: CandidatePool) -> Array:
	var out: Array = []
	for c: Candidate in pool.candidates():
		out.append([c.name, c.skill])
	return out


func test_starts_with_configured_count_and_skill_in_range_rounded() -> void:
	var pool := CandidatePool.new(StaffFixtures.config())
	assert_int(pool.count()).is_equal(3)
	for c: Candidate in pool.candidates():
		assert_float(c.skill).is_between(0.8, 1.2)
		assert_float(c.skill).is_equal_approx(snappedf(c.skill, 0.01), 0.0000001)


func test_same_seed_gives_same_candidates_and_other_seed_differs() -> void:
	var a := CandidatePool.new(StaffFixtures.config())
	var b := CandidatePool.new(StaffFixtures.config())
	assert_array(_snapshot(a)).is_equal(_snapshot(b))
	var other := CandidatePool.new(StaffConfig.from_json_text(StaffFixtures.STAFF_JSON.replace('"rng_seed": 42', '"rng_seed": 7')))
	assert_array(_snapshot(other)).is_not_equal(_snapshot(a))


func test_hired_candidate_leaves_the_pool() -> void:
	var roster := StaffFixtures.roster(Wallet.new(500))
	var pool := StaffFixtures.pool_of(roster)
	var chosen: Candidate = pool.candidates()[1]
	roster.hire(chosen)
	assert_int(pool.count()).is_equal(2)
	assert_bool(pool.has_candidate(chosen)).is_false()


func test_no_refill_until_day_change_then_only_empty_slots() -> void:
	var roster := StaffFixtures.roster(Wallet.new(500))
	var pool := StaffFixtures.pool_of(roster)
	var kept: Array[Candidate] = [pool.candidates()[1], pool.candidates()[2]]
	roster.hire(pool.candidates()[0])
	assert_int(pool.count()).is_equal(2)
	pool.refresh_on_day_change()
	assert_int(pool.count()).is_equal(3)
	assert_bool(pool.has_candidate(kept[0])).is_true()
	assert_bool(pool.has_candidate(kept[1])).is_true()
	pool.refresh_on_day_change() # full: nothing changes
	assert_int(pool.count()).is_equal(3)


func test_refilled_candidates_get_fresh_ids() -> void:
	var roster := StaffFixtures.roster(Wallet.new(500))
	var pool := StaffFixtures.pool_of(roster)
	roster.hire(pool.candidates()[0])
	pool.refresh_on_day_change()
	var ids: Array[int] = []
	for c: Candidate in pool.candidates():
		ids.append(c.id)
	assert_int(ids.max()).is_equal(4)


func test_empty_pool_shows_data_text() -> void:
	var roster := StaffFixtures.roster(Wallet.new(5000), StaffConfig.from_json_text(StaffFixtures.STAFF_JSON.replace('"roster_cap": 2', '"roster_cap": 9')))
	var pool := StaffFixtures.pool_of(roster)
	for _i: int in 3:
		roster.hire(pool.candidates()[0])
	assert_int(pool.count()).is_equal(0)
	assert_str(pool.empty_text()).is_equal("None today")


func test_clock_day_change_refreshes_through_the_service() -> void:
	var clock := SimClock.new(SimConfig.from_json_text('{"ticks_per_second":10,"speeds":{"0":0,"1":1},"ticks_per_day":10,"start_hour":0.0,"max_ticks_per_frame":50}'))
	var service := RosterService.new(StaffFixtures.config(), Wallet.new(500), clock, StaffFixtures.SPAWN)
	service.roster.hire(service.pool.candidates()[0])
	assert_int(service.pool.count()).is_equal(2)
	clock.advance(0.5) # 5 ticks: same day
	assert_int(service.pool.count()).is_equal(2)
	clock.advance(0.5) # tick 10: day 2
	assert_int(service.pool.count()).is_equal(3)


func test_every_candidate_has_exactly_one_live_role() -> void:
	var pool := CandidatePool.new(StaffFixtures.config())
	assert_array(pool.offered_roles()).contains_exactly([&"runner", &"lookout"])
	for c: Candidate in pool.candidates():
		assert_int(c.roles.size()).is_equal(1)
		assert_bool(pool.offered_roles().has(c.roles[0])).is_true()


func test_specialists_are_rare_in_the_real_data() -> void:
	var config := StaffConfig.load_file()
	assert_int(config.offer_weight(&"runner")).is_greater(config.offer_weight(&"lookout") * 4)


func test_candidate_names_do_not_repeat_until_all_are_used() -> void:
	var config := StaffFixtures.config()
	var pool := CandidatePool.new(config)
	var seen: Dictionary = {}
	for c: Candidate in pool.candidates():
		assert_bool(seen.has(c.name)).is_false()
		seen[c.name] = true
