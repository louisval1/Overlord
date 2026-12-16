extends GdUnitTestSuite
## M45-S06 alerts: amber first sight, heard with radius and 5 s repeat, red kinds.

var _tick: int = 0
var _feed: EventFeed
var _alerts: AlertService


func before_test() -> void:
	_tick = 0
	_feed = EventFeed.new(50)
	_alerts = AlertService.new(CommandConfig.new(), _feed, func() -> int: return _tick, 10)


func test_one_amber_per_intruder() -> void:
	assert_bool(_alerts.on_seen(1, Vector2i(1, 1))).is_true()
	assert_bool(_alerts.on_seen(1, Vector2i(2, 1))).is_false()
	assert_bool(_alerts.on_seen(2, Vector2i(3, 1))).is_true()
	assert_int(_feed.count_of(&"seen")).is_equal(2)
	assert_str(String(AlertService.level_of(&"seen"))).is_equal("amber")


func test_heard_needs_crew_inside_radius() -> void:
	var far: Array[Vector2i] = [Vector2i(30, 30)]
	var near: Array[Vector2i] = [Vector2i(12, 10)]
	assert_bool(_alerts.on_noise(Vector2i(10, 10), 4, far)).is_false()
	assert_bool(_alerts.on_noise(Vector2i(10, 10), 4, near)).is_true()
	assert_int(_feed.size()).is_equal(1)


func test_heard_repeats_at_most_every_five_seconds() -> void:
	var near: Array[Vector2i] = [Vector2i(10, 10)]
	assert_bool(_alerts.on_noise(Vector2i(10, 10), 4, near)).is_true()
	_tick = 49
	assert_bool(_alerts.on_noise(Vector2i(10, 10), 4, near)).is_false()
	_tick = 50
	assert_bool(_alerts.on_noise(Vector2i(10, 10), 4, near)).is_true()


func test_red_kinds_and_table_scan() -> void:
	assert_bool(_alerts.red(&"escape", Vector2i(1, 1))).is_true()
	assert_bool(_alerts.red(&"no_slot", Vector2i(1, 1))).is_true()
	assert_bool(_alerts.red(&"trapped", Vector2i(1, 1))).is_true()
	assert_bool(_alerts.red(&"escape", Vector2i(1, 1))).is_false()
	var cells: Array[Vector2i] = [Vector2i(21, 5)]
	assert_bool(_alerts.scan_table(Rect2i(10, 4, 10, 3), cells)).is_true()
	assert_str(String(_feed.recent()[0]["kind"])).is_equal("table")
	assert_str(String(AlertService.level_of(&"table"))).is_equal("red")
