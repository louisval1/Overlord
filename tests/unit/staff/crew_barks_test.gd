extends GdUnitTestSuite
## CrewBarks: a line only when a need is low, own voice first, generic fallback, per-member cooldown.

const DATA: Dictionary = {
	"Wren": {"hungry": "Not for me. For the little ones."},
	"generic": {"hungry": "Any bread?", "tired": "Sleepy.", "unhappy": "Pay up."},
}
const LIMITS: Dictionary = {"food_below": 40.0, "rest_below": 30.0, "loyalty_below": 40}


func _member(given: String) -> StaffMember:
	var m := StaffMember.new()
	m.id = 1
	m.name = given + " Someone"
	return m


func test_no_line_when_needs_are_fine() -> void:
	var barks := CrewBarks.new(DATA, LIMITS)
	var m: StaffMember = _member("Wren")
	m.loyalty = 80
	assert_str(barks.bark_for(m, 0.0)).is_empty()


func test_hungry_member_uses_own_voice() -> void:
	var barks := CrewBarks.new(DATA, LIMITS)
	var m: StaffMember = _member("Wren")
	m.food = 10.0
	m.loyalty = 80
	assert_str(barks.bark_for(m, 0.0)).is_equal("Not for me. For the little ones.")


func test_unknown_name_falls_back_to_generic() -> void:
	var barks := CrewBarks.new(DATA, LIMITS)
	var m: StaffMember = _member("Zed")
	m.food = 10.0
	m.loyalty = 80
	assert_str(barks.bark_for(m, 0.0)).is_equal("Any bread?")


func test_cooldown_blocks_repeat_then_allows() -> void:
	var barks := CrewBarks.new(DATA, LIMITS, 45.0)
	var m: StaffMember = _member("Zed")
	m.food = 10.0
	m.loyalty = 80
	assert_str(barks.bark_for(m, 0.0)).is_not_empty()
	assert_str(barks.bark_for(m, 10.0)).is_empty()
	assert_str(barks.bark_for(m, 46.0)).is_not_empty()


func test_sleeping_member_stays_quiet() -> void:
	var barks := CrewBarks.new(DATA, LIMITS)
	var m: StaffMember = _member("Zed")
	m.rest = 5.0
	m.asleep = true
	m.loyalty = 80
	assert_str(barks.bark_for(m, 0.0)).is_empty()
