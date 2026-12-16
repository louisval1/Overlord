extends GdUnitTestSuite
## GT-08: status icon priority table (design/gate-tuning.md C).

const SEEK := 40.0
const FED := 100.0
const HUNGRY_FOOD := 10.0


func _r(state: StringName, job: StringName = &"", kind: StringName = &"", food: float = FED) -> StringName:
	return StatusIcon.resolve(state, job, kind, food, SEEK)


func test_sleeping_beats_everything() -> void:
	assert_str(_r(StaffMember.SLEEPING, &"build", &"rest", HUNGRY_FOOD)).is_equal(StatusIcon.SLEEPING)


func test_eating_beats_hungry() -> void:
	assert_str(_r(StaffMember.EATING, &"", &"food", HUNGRY_FOOD)).is_equal(StatusIcon.EATING)


func test_hungry_when_food_low_even_while_working() -> void:
	assert_str(_r(StaffMember.WORKING, &"dig", &"", HUNGRY_FOOD)).is_equal(StatusIcon.HUNGRY)


func test_hungry_when_walking_to_kitchen() -> void:
	assert_str(_r(StaffMember.SEEKING, &"", &"food")).is_equal(StatusIcon.HUNGRY)


func test_walking_to_bunks_is_walking() -> void:
	assert_str(_r(StaffMember.SEEKING, &"", &"rest")).is_equal(StatusIcon.WALKING)


func test_job_icons_while_working() -> void:
	assert_str(_r(StaffMember.WORKING, &"build")).is_equal(StatusIcon.BUILDING)
	assert_str(_r(StaffMember.WORKING, &"dig")).is_equal(StatusIcon.MINING)
	assert_str(_r(StaffMember.WORKING, &"mine")).is_equal(StatusIcon.MINING)
	assert_str(_r(StaffMember.WORKING, &"sort_hoard")).is_equal(StatusIcon.TENDING)


func test_walking_to_a_job_is_walking() -> void:
	assert_str(_r(StaffMember.WALKING, &"build")).is_equal(StatusIcon.WALKING)


func test_idle_and_unknown_job() -> void:
	assert_str(_r(StaffMember.IDLE)).is_equal(StatusIcon.IDLE)
	assert_str(_r(StaffMember.WORKING, &"mystery")).is_equal(StatusIcon.IDLE)


func test_food_exactly_at_threshold_is_not_hungry() -> void:
	assert_str(_r(StaffMember.IDLE, &"", &"", SEEK)).is_equal(StatusIcon.IDLE)


func test_every_state_has_hud_data() -> void:
	var states: Dictionary = DataFile.load_dict("res://assets/data/hud.json")["status_icons"]["states"]
	for id: StringName in StatusIcon.ALL:
		assert_bool(states.has(String(id))).is_true()


func test_taking_a_break_shows_the_unwinding_icon() -> void:
	assert_str(_r(StaffMember.UNWINDING, &"", &"fun")).is_equal(StatusIcon.UNWINDING)
	assert_bool(StatusIcon.ALL.has(StatusIcon.UNWINDING)).is_true()
