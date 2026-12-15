extends GdUnitTestSuite
## M4-S04: wages at payday.

var _config: StaffConfig
var _wallet: Wallet
var _roster: StaffRoster
var _payroll: Payroll


func _setup(funds: int, hires: int) -> void:
	_config = StaffConfig.load_file()
	_wallet = Wallet.new(100000)
	_roster = StaffFixtures.roster(_wallet, StaffConfig.from_dict(_roster_dict(hires)))
	for i: int in hires:
		var pool: CandidatePool = StaffFixtures.pool_of(_roster)
		_roster.hire(pool.candidates()[0])
	_wallet = _roster._wallet
	_wallet.funds = funds
	_payroll = Payroll.new(_config, _wallet, _roster)


func _roster_dict(cap: int) -> Dictionary:
	var d: Dictionary = DataFile.load_dict(StaffConfig.PATH)
	d["roster_cap"] = cap
	d["hire_fee"] = 0
	return d


func test_exact_coin_pays_and_zeroes_owed() -> void:
	_setup(4, 1)
	_roster.members()[0].owed = 0
	_payroll.pay_day()
	assert_int(_wallet.funds).is_equal(0)
	assert_int(_roster.members()[0].owed).is_equal(0)
	assert_int(_roster.members()[0].days_late).is_equal(0)


func test_one_short_carries_owed() -> void:
	_setup(3, 1)
	_payroll.pay_day()
	var m: StaffMember = _roster.members()[0]
	assert_int(m.owed).is_equal(4)
	assert_int(m.days_late).is_equal(1)
	assert_int(_wallet.funds).is_equal(3)


func test_three_missed_days_accumulate_then_catch_up() -> void:
	_setup(0, 1)
	var m: StaffMember = _roster.members()[0]
	for i: int in 3:
		_payroll.pay_day()
	assert_int(m.owed).is_equal(12)
	assert_int(m.days_late).is_equal(3)
	_wallet.funds = 16
	_payroll.pay_day()
	assert_int(m.owed).is_equal(0)
	assert_int(m.days_late).is_equal(0)
	assert_int(_wallet.funds).is_equal(0)


func test_id_order_decides_who_is_paid() -> void:
	_setup(4, 2)
	_payroll.pay_day()
	var members: Array[StaffMember] = _roster.members()
	assert_int(members[0].days_late).is_equal(0)
	assert_int(members[1].days_late).is_equal(1)
	assert_int(members[1].owed).is_equal(4)
