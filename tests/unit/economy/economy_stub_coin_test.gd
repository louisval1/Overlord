extends GdUnitTestSuite
## TEMPORARY stub coin income (design/playtest-gate.md section 1, addition 1).
## Removed together with the stub when M7 supply runs land.


func test_config_reads_stub_keys_with_defaults() -> void:
	var c: EconomyConfig = EconomyConfig.from_dict({"stub_coin_per_dug_cell": 7, "stub_coin_per_hour": 9})
	assert_int(c.stub_coin_per_dug_cell).is_equal(7)
	assert_int(c.stub_coin_per_hour).is_equal(9)
	var d: EconomyConfig = EconomyConfig.from_dict({})
	assert_int(d.stub_coin_per_dug_cell).is_equal(3)
	assert_int(d.stub_coin_per_hour).is_equal(4)


func test_hourly_tithe_is_paid_on_the_hour_tick() -> void:
	var wallet := Wallet.new(100)
	var roster: StaffRoster = StaffFixtures.roster(wallet)
	var clock := SimClock.new(SimConfig.load_file())
	var config: StaffConfig = StaffFixtures.config()
	var economy := EconomyController.new(Payroll.new(config, wallet, roster), Needs.new(config, 6000),
		roster, clock, 6000, null, wallet, 4)
	clock.advance(0.1)
	assert_int(wallet.funds).is_equal(100)
	for _i: int in 260:
		clock.advance(0.1)
	assert_int(wallet.funds).is_equal(104) # one hour (250 ticks) passed
	assert_object(economy).is_not_null()


func test_config_reads_the_fence_visit() -> void:
	var c: EconomyConfig = EconomyConfig.from_dict({"fence_visit": {"hours": [10, 18], "coin": 30, "text": "paid %d"}})
	assert_array(c.fence_visit_hours).contains_exactly([10, 18])
	assert_int(c.fence_visit_coin).is_equal(30)
	assert_int(EconomyConfig.from_dict({}).fence_visit_coin).is_equal(0)


func test_fence_visit_pays_at_its_hours_only_with_a_ready_hoard() -> void:
	var wallet := Wallet.new(0)
	var roster: StaffRoster = StaffFixtures.roster(wallet)
	var clock := SimClock.new(SimConfig.load_file())
	var config: StaffConfig = StaffFixtures.config()
	var economy := EconomyController.new(Payroll.new(config, wallet, roster), Needs.new(config, 6000),
		roster, clock, 6000, null, wallet, 0)
	var hours: Array[int] = [2]
	var notes: Array[String] = []
	var ready: Array[bool] = [false]
	economy.bind_fence_visits(hours, 30, "paid %d", func() -> bool: return ready[0], func(t: String) -> void: notes.append(t))
	for _i: int in 760: # 3 hours pass (250 ticks each): hours 1, 2 (no Hoard yet) and 3
		clock.advance(0.1)
	assert_int(wallet.funds).is_equal(0)
	ready[0] = true
	for _i: int in 6000 * 1: # a whole day later hour 2 comes round again
		clock.advance(0.1)
	assert_int(wallet.funds).is_equal(30)
	assert_array(notes).contains_exactly(["paid 30"])
