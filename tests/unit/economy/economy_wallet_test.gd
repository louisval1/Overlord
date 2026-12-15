extends GdUnitTestSuite
## Wallet rules and economy.json contents.

const START: int = 100


func test_spend_affordable_deducts_and_returns_true() -> void:
	var wallet := Wallet.new(START)
	assert_bool(wallet.spend(30)).is_true()
	assert_int(wallet.funds).is_equal(70)


func test_spend_exact_balance_reaches_zero() -> void:
	var wallet := Wallet.new(START)
	assert_bool(wallet.spend(START)).is_true()
	assert_int(wallet.funds).is_equal(0)


func test_spend_insufficient_changes_nothing_and_stays_non_negative() -> void:
	var wallet := Wallet.new(START)
	assert_bool(wallet.spend(START + 1)).is_false()
	assert_int(wallet.funds).is_equal(START)
	assert_bool(wallet.can_afford(START + 1)).is_false()
	assert_bool(wallet.can_afford(START)).is_true()


func test_spend_negative_amount_is_rejected() -> void:
	var wallet := Wallet.new(START)
	assert_bool(wallet.spend(-5)).is_false()
	assert_int(wallet.funds).is_equal(START)


func test_credit_adds_funds_and_ignores_negative() -> void:
	var wallet := Wallet.new(START)
	wallet.credit(25)
	wallet.credit(-10)
	assert_int(wallet.funds).is_equal(125)


func test_negative_start_funds_clamp_to_zero() -> void:
	assert_int(Wallet.new(-5).funds).is_equal(0)


func test_funds_changed_emits_on_spend_and_credit_only_when_changed() -> void:
	var wallet := Wallet.new(START)
	var seen: Array[int] = []
	wallet.funds_changed.connect(func(f: int) -> void: seen.append(f))
	wallet.spend(40)
	wallet.spend(1000) # rejected
	wallet.credit(10)
	wallet.credit(0)
	assert_array(seen).is_equal([60, 70])


func test_economy_json_has_required_keys() -> void:
	var data: Dictionary = DataFile.load_dict(EconomyConfig.PATH)
	assert_bool(data.has("start_funds")).is_true()
	assert_bool(data.has("refund_rate")).is_true()
	var config := EconomyConfig.load_file()
	assert_int(config.start_funds).is_equal(5000)
	assert_float(config.refund_rate).is_equal(0.5)


func test_hud_json_no_longer_owns_funds() -> void:
	assert_bool(DataFile.load_dict("res://assets/data/hud.json").has("start_funds")).is_false()
