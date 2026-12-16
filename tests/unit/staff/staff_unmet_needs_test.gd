extends GdUnitTestSuite
## GT-10 (design/gate-tuning.md F): unmet needs cost Loyalty.

var _config: StaffConfig
var _loyalty: Loyalty
var _member: StaffMember


func before_test() -> void:
	_config = StaffConfig.load_file()
	_loyalty = Loyalty.new(_config)
	_member = StaffMember.new()
	_member.loyalty = _config.loyalty_start


func test_data_keys_load() -> void:
	assert_int(_config.loyalty_no_bed).is_equal(-2)
	assert_int(_config.loyalty_no_meal).is_equal(-2)
	assert_int(_config.loyalty_care_floor).is_equal(-8)
	assert_str(_config.text("slept_on_floor")).is_equal("Slept on the floor")
	assert_str(_config.text("went_hungry")).is_equal("Went hungry")


func test_tired_and_no_bed_is_minus_three() -> void:
	_member.rest = 10.0
	_member.slept_in_place_today = true
	assert_int(_loyalty.care_term(_member)).is_equal(-3)


func test_hungry_and_no_seat_is_minus_four() -> void:
	_member.food = 10.0
	_member.meal_failed_today = true
	assert_int(_loyalty.care_term(_member)).is_equal(-4)


func test_flag_counts_once_however_many_failures() -> void:
	_member.meal_failed_today = true
	_member.meal_failed_today = true
	assert_int(_loyalty.care_term(_member)).is_equal(-2)


func test_all_four_terms_with_recreation_off_is_minus_seven() -> void:
	_member.food = 10.0
	_member.rest = 10.0
	_member.slept_in_place_today = true
	_member.meal_failed_today = true
	assert_int(_loyalty.care_term(_member)).is_equal(-7)


func test_floor_clamps_care_term() -> void:
	var cfg: StaffConfig = StaffConfig.load_file()
	cfg.loyalty_care_floor = -6 # the original gate-tuning F cap, injected
	var loyalty := Loyalty.new(cfg)
	_member.food = 10.0
	_member.rest = 10.0
	_member.slept_in_place_today = true
	_member.meal_failed_today = true
	assert_int(loyalty.care_term(_member)).is_equal(-6)


func test_fed_rested_runner_is_still_plus_one() -> void:
	assert_int(_loyalty.care_term(_member)).is_equal(1)


func test_flags_clear_after_the_day_step() -> void:
	_member.slept_in_place_today = true
	_member.meal_failed_today = true
	_loyalty.apply_day(_member)
	assert_int(_member.loyalty).is_equal(50 + 1 - 4)
	assert_bool(_member.slept_in_place_today).is_false()
	assert_bool(_member.meal_failed_today).is_false()
	_loyalty.apply_day(_member)
	assert_int(_member.loyalty).is_equal(47 + 2)
