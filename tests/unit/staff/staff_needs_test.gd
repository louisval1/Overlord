extends GdUnitTestSuite
## M4-S07: needs model (Food and Rest).

const TICKS_PER_DAY := 6000

var _needs: Needs
var _member: StaffMember


func before_test() -> void:
	_needs = Needs.new(StaffConfig.load_file(), TICKS_PER_DAY)
	_member = StaffMember.new()
	_needs.reset(_member)


func test_food_falls_66_per_day() -> void:
	for i: int in TICKS_PER_DAY:
		_needs.tick(_member)
	assert_float(_member.food).is_equal_approx(34.0, 0.1)


func test_rest_falls_only_while_awake() -> void:
	_member.asleep = true
	_needs.tick(_member, TICKS_PER_DAY / 2)
	assert_float(_member.rest).is_equal(100.0)
	_member.asleep = false
	_needs.tick(_member, TICKS_PER_DAY / 2)
	assert_float(_member.rest).is_equal_approx(50.0, 0.1)


func test_work_multiplier() -> void:
	assert_float(_needs.work_multiplier(_member)).is_equal(1.0)
	_member.rest = 29.0
	assert_float(_needs.work_multiplier(_member)).is_equal_approx(0.8, 0.0001)
	_member.rest = 9.0
	assert_float(_needs.work_multiplier(_member)).is_equal_approx(0.5, 0.0001)
	_member.food = 0.0
	assert_float(_needs.work_multiplier(_member)).is_equal_approx(0.25, 0.0001)
	_member.rest = 100.0
	assert_float(_needs.work_multiplier(_member)).is_equal_approx(0.5, 0.0001)


func test_values_clamp_and_thresholds() -> void:
	_needs.tick(_member, TICKS_PER_DAY * 3)
	assert_float(_member.food).is_equal(0.0)
	assert_float(_member.rest).is_equal(0.0)
	assert_bool(_needs.is_hungry(_member)).is_true()
	assert_bool(_needs.is_tired(_member)).is_true()
	_needs.eat(_member)
	assert_float(_member.food).is_equal(100.0)
	assert_bool(_needs.is_hungry(_member)).is_false()


func test_sleep_recovers_and_wakes() -> void:
	_member.rest = 20.0
	_member.asleep = true
	_needs.sleep_tick(_member, TICKS_PER_DAY / 4) # +100 per quarter day
	assert_float(_member.rest).is_equal(100.0)
	assert_bool(_member.asleep).is_false()
