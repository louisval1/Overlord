extends GdUnitTestSuite
## DirectiveTracker: ordered, each waits for the one before, already-done ones skip quietly.

var _counts: Dictionary


func _tracker() -> DirectiveTracker:
	var config: Dictionary = {"done_seconds": 5.0, "directives": [
		{"id": "A", "when": {"probe": "x", "min": 2}, "done_text": "a done"},
		{"id": "B", "when": {"probe": "y", "arg": "z", "min": 1}, "done_text": "b done"},
	]}
	return DirectiveTracker.new(config, func(probe: String, arg: String) -> int:
		return int(_counts.get(probe + arg, 0)))


func before_test() -> void:
	_counts = {}


func test_waits_until_the_condition_is_met() -> void:
	var t: DirectiveTracker = _tracker()
	t.update(0.0)
	assert_str(String(t.current()["id"])).is_equal("A")
	_counts["x"] = 1
	t.update(1.0)
	assert_str(String(t.current()["id"])).is_equal("A")


func test_completion_advances_and_shows_done_text_for_a_while() -> void:
	var t: DirectiveTracker = _tracker()
	_counts["x"] = 2
	t.update(1.0)
	assert_str(String(t.current()["id"])).is_equal("B")
	assert_str(String(t.recent_done(2.0)["done_text"])).is_equal("a done")
	assert_bool(t.recent_done(7.0).is_empty()).is_true()


func test_second_waits_even_if_already_true() -> void:
	var t: DirectiveTracker = _tracker()
	_counts["x"] = 2
	_counts["yz"] = 1
	t.update(1.0)
	assert_str(String(t.current()["id"])).is_equal("B") # A announced first
	t.update(2.0)
	assert_bool(t.is_finished()).is_true()


func test_quiet_start_skips_what_is_already_done() -> void:
	var t: DirectiveTracker = _tracker()
	_counts["x"] = 5
	t.update(0.0, false)
	assert_str(String(t.current()["id"])).is_equal("B")
	assert_bool(t.recent_done(0.0).is_empty()).is_true()
