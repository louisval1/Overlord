extends GdUnitTestSuite
## M45-S13: alert rings last about 3 s; last-known markers fade over 30 s.

var _feed: EventFeed
var _view: PingView


func before_test() -> void:
	_feed = EventFeed.new(50)
	_view = auto_free(PingView.new())
	add_child(_view)
	_view.bind(_feed, CommandConfig.load_file(), 0.0)


func test_ping_appears_and_expires() -> void:
	_feed.record(1, &"escape", Vector2i(2, 2), "x")
	assert_int(_view.ping_count()).is_equal(1)
	_view.advance(2.0)
	assert_int(_view.ping_count()).is_equal(1)
	_view.advance(1.5)
	assert_int(_view.ping_count()).is_equal(0)


func test_last_known_marker_after_losing_sight_fades_over_thirty_seconds() -> void:
	_view.note_intruder(5, Vector2i(4, 4), true)
	_view.note_intruder(5, Vector2i(6, 4), false)
	assert_that(_view.last_known_cell(5)).is_equal(Vector2i(4, 4))
	_view.advance(29.0)
	assert_int(_view.last_known_count()).is_equal(1)
	_view.advance(1.5)
	assert_int(_view.last_known_count()).is_equal(0)


func test_seen_again_removes_marker() -> void:
	_view.note_intruder(5, Vector2i(4, 4), true)
	_view.note_intruder(5, Vector2i(6, 4), false)
	_view.note_intruder(5, Vector2i(6, 4), true)
	assert_int(_view.last_known_count()).is_equal(0)
