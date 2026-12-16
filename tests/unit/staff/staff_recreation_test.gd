extends GdUnitTestSuite
## GT-11 (design/recreation.md sections 1, 2, 5): the Recreation need, its
## Loyalty rules and the master switch (ships off).

const TICKS_PER_DAY := 6000

var _config: StaffConfig
var _needs: Needs
var _loyalty: Loyalty
var _member: StaffMember


func before_test() -> void:
	_config = StaffConfig.load_file()
	_member = StaffMember.new()
	_member.loyalty = _config.loyalty_start


func _on() -> void:
	_config.recreation_enabled = true
	_needs = Needs.new(_config, TICKS_PER_DAY)
	_loyalty = Loyalty.new(_config)
	_needs.reset(_member)


func test_switch_ships_on() -> void:
	var shipped := StaffConfig.load_file()
	assert_bool(shipped.recreation_enabled).is_true()


func test_switch_off_changes_nothing() -> void:
	_config.recreation_enabled = false # the game ships with it on; the switch still works
	_needs = Needs.new(_config, TICKS_PER_DAY)
	_loyalty = Loyalty.new(_config)
	_needs.reset(_member)
	_needs.tick(_member, TICKS_PER_DAY, 10)
	assert_float(_member.recreation).is_equal(100.0)
	_member.food = 100.0
	_member.rest = 100.0
	_member.recreation = 0.0
	_member.no_unwind_today = true
	_member.social_today = true
	assert_bool(_needs.is_bored(_member)).is_false()
	assert_float(_needs.work_multiplier(_member)).is_equal(1.0)
	assert_int(_loyalty.care_term(_member)).is_equal(1)
	assert_int(_loyalty.social_term(_member)).is_equal(0)


func test_decay_is_40_per_awake_day() -> void:
	_on()
	_needs.tick(_member, TICKS_PER_DAY, 5)
	assert_float(_member.recreation).is_equal_approx(60.0, 0.1)


func test_no_decay_while_asleep() -> void:
	_on()
	_member.asleep = true
	_needs.tick(_member, TICKS_PER_DAY, 5)
	assert_float(_member.recreation).is_equal(100.0)


func test_decay_starts_at_day_three() -> void:
	_on()
	_needs.tick(_member, TICKS_PER_DAY, 2)
	assert_float(_member.recreation).is_equal(100.0)
	_needs.tick(_member, TICKS_PER_DAY, 3)
	assert_float(_member.recreation).is_equal_approx(60.0, 0.1)


func test_bored_line_and_work_multiplier() -> void:
	_on()
	_member.recreation = 35.0
	assert_bool(_needs.is_bored(_member)).is_false()
	_member.recreation = 34.0
	assert_bool(_needs.is_bored(_member)).is_true()
	assert_float(_needs.work_multiplier(_member)).is_equal(1.0)
	_member.recreation = 19.0
	assert_float(_needs.work_multiplier(_member)).is_equal_approx(0.9, 0.0001)


func test_worked_example_good_day_is_plus_three() -> void:
	_on()
	_member.social_today = true
	_loyalty.apply_day(_member)
	assert_int(_member.loyalty).is_equal(53)


func test_worked_example_bored_no_unwind_is_minus_one() -> void:
	_on()
	_member.food = 55.0
	_member.rest = 60.0
	_member.recreation = 20.0
	_member.no_unwind_today = true
	_loyalty.apply_day(_member)
	assert_int(_member.loyalty).is_equal(49)


func test_worked_example_worst_day_caps_at_minus_eight() -> void:
	_on()
	_member.food = 20.0
	_member.rest = 20.0
	_member.recreation = 10.0
	_member.meal_failed_today = true
	_member.slept_in_place_today = true
	_member.no_unwind_today = true
	assert_int(_loyalty.care_term(_member)).is_equal(-8)
	_loyalty.apply_day(_member)
	assert_int(_member.loyalty).is_equal(50 - 7)


func test_care_ok_needs_all_three_needs() -> void:
	_on()
	assert_int(_loyalty.care_term(_member)).is_equal(1)
	_member.recreation = 30.0
	assert_int(_loyalty.care_term(_member)).is_equal(-1)


func test_social_is_once_per_day_outside_the_floor() -> void:
	_on()
	_member.food = 20.0
	_member.rest = 20.0
	_member.recreation = 10.0
	_member.meal_failed_today = true
	_member.slept_in_place_today = true
	_member.no_unwind_today = true
	_member.social_today = true
	_loyalty.apply_day(_member)
	assert_int(_member.loyalty).is_equal(50 + 1 - 8 + 1)
	assert_bool(_member.social_today).is_false()
	assert_bool(_member.no_unwind_today).is_false()


func test_shipped_data_keys() -> void:
	assert_int(_config.loyalty_bored).is_equal(-1)
	assert_int(_config.loyalty_no_unwind).is_equal(-1)
	assert_int(_config.loyalty_social).is_equal(1)
	assert_float(_config.recreation_decay_per_awake_day).is_equal(40.0)
	assert_int(_config.recreation_grace_days).is_equal(3)
