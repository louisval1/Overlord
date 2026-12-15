extends GdUnitTestSuite
## M4-S09: Loyalty daily rule and informer flag.

var _config: StaffConfig
var _loyalty: Loyalty
var _member: StaffMember


func before_test() -> void:
	_config = StaffConfig.load_file()
	_loyalty = Loyalty.new(_config)
	_member = StaffMember.new()
	_member.loyalty = _config.loyalty_start


func test_start_is_50() -> void:
	assert_int(_member.loyalty).is_equal(50)


func test_paid_fed_rested_gives_plus_two() -> void:
	_loyalty.apply_day(_member)
	assert_int(_member.loyalty).is_equal(52)


func test_late_three_days_hungry_tired_gives_minus_nine() -> void:
	_member.days_late = 3
	_member.food = 10.0
	_member.rest = 10.0
	_loyalty.apply_day(_member)
	assert_int(_member.loyalty).is_equal(41)


func test_pay_terms_by_days_late() -> void:
	var expected: Array[int] = [1, -2, -4, -6, -6]
	for days: int in expected.size():
		_member.days_late = days
		assert_int(_loyalty.pay_term(_member)).is_equal(expected[days])


func test_care_terms() -> void:
	_member.food = 39.0
	assert_int(_loyalty.care_term(_member)).is_equal(-2)
	_member.food = 40.0
	_member.rest = 29.0
	assert_int(_loyalty.care_term(_member)).is_equal(-1)
	_member.food = 40.0
	_member.rest = 30.0
	assert_int(_loyalty.care_term(_member)).is_equal(1)


func test_clamps_at_0_and_100() -> void:
	_member.loyalty = 99
	_loyalty.apply_day(_member)
	assert_int(_member.loyalty).is_equal(100)
	_member.loyalty = 3
	_member.days_late = 5
	_loyalty.apply_day(_member)
	assert_int(_member.loyalty).is_equal(0)


func test_informer_at_14_not_at_15_and_sticky() -> void:
	_member.days_late = 0
	_member.loyalty = 14 - 2 # +2 per good day lands on 14
	_loyalty.apply_day(_member)
	assert_int(_member.loyalty).is_equal(14)
	assert_bool(_member.informer).is_true()
	var other := StaffMember.new()
	other.loyalty = 13 # +2 = 15
	_loyalty.apply_day(other)
	assert_int(other.loyalty).is_equal(15)
	assert_bool(other.informer).is_false()
	for _i: int in 10:
		_loyalty.apply_day(_member) # Loyalty rises, flag stays
	assert_int(_member.loyalty).is_greater(15)
	assert_bool(_member.informer).is_true()


func test_runs_after_wages_at_day_change() -> void:
	var wallet := Wallet.new(1000)
	var roster: StaffRoster = StaffFixtures.roster(wallet)
	roster.hire(StaffFixtures.pool_of(roster).candidates()[0])
	var member: StaffMember = roster.members()[0]
	wallet.funds = 0
	assert_int(member.loyalty).is_equal(50)
	var clock := SimClock.new(SimConfig.load_file())
	var economy := EconomyController.new(Payroll.new(_config, wallet, roster), null, Needs.new(_config, 6000), roster, clock, 6000, _loyalty)
	economy._on_day_changed(2) # wage 4 unpayable: days_late 1 -> -2, care +1
	assert_int(member.days_late).is_equal(1)
	assert_int(member.loyalty).is_equal(49)
