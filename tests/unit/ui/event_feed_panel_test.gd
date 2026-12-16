extends GdUnitTestSuite
## M45-S13: the event feed panel shows at most 6 lines, fades, colours by level, and focuses cells.

var _feed: EventFeed
var _config: CommandConfig
var _panel: EventFeedPanel
var _clicked: Array[Vector2i] = []


func before_test() -> void:
	InputSetup.ensure_actions()
	_feed = EventFeed.new(50)
	_config = CommandConfig.load_file()
	_panel = auto_free(EventFeedPanel.new())
	add_child(_panel)
	_panel.bind(_feed, _config)
	_clicked.clear()
	_panel.cell_focus_requested.connect(func(c: Vector2i) -> void: _clicked.append(c))


func test_line_count_is_capped_at_six_newest_first() -> void:
	for i: int in 9:
		_feed.record(i, &"seen", Vector2i(i, 0), "x%d" % i)
	assert_int(_panel.line_count()).is_equal(6)
	assert_str(String(_panel.line_record(0)["text"])).is_equal("x8")
	assert_str(String(_panel.line_record(5)["text"])).is_equal("x3")


func test_line_fades_and_expires_after_twelve_seconds() -> void:
	_feed.record(1, &"seen", Vector2i(1, 1), "a")
	assert_float(_panel.line_alpha(0)).is_equal(1.0)
	_panel.advance(11.0)
	assert_float(_panel.line_alpha(0)).is_between(0.0, 0.99)
	assert_int(_panel.line_count()).is_equal(1)
	_panel.advance(1.0)
	assert_int(_panel.line_count()).is_equal(0)


func test_colour_follows_alert_level() -> void:
	_feed.record(1, &"seen", Vector2i(1, 1), "amber")
	_feed.record(2, &"escape", Vector2i(2, 2), "red")
	assert_that(_panel.line_color(0)).is_equal(Color(_config.ping_color(&"red")))
	assert_that(_panel.line_color(1)).is_equal(Color(_config.ping_color(&"amber")))


func test_click_emits_cell_focus() -> void:
	_feed.record(1, &"seen", Vector2i(3, 4), "a")
	_feed.record(2, &"bell", Vector2i(7, 8), "b")
	_panel.click_line(1)
	assert_that(_clicked).is_equal([Vector2i(3, 4)] as Array[Vector2i])


func test_next_alert_cycles_newest_first_and_wraps() -> void:
	_feed.record(1, &"seen", Vector2i(3, 4), "a")
	_feed.record(2, &"bell", Vector2i(7, 8), "b")
	_panel.next_alert()
	_panel.next_alert()
	_panel.next_alert()
	assert_that(_clicked).is_equal([Vector2i(7, 8), Vector2i(3, 4), Vector2i(7, 8)] as Array[Vector2i])


func test_every_kind_icon_exists() -> void:
	for kind: StringName in EventFeedPanel.KIND_ICONS:
		assert_bool(ResourceLoader.exists(EventFeedPanel.icon_path(kind))).is_true()
