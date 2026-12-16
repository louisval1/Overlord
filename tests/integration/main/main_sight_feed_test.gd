extends GdUnitTestSuite
## M45-S06: a spawned burglar seen by crew puts an amber alert in the feed, and
## an unseen burglar is hidden in the view.

const MAIN_SCENE := "res://src/main.tscn"


func test_spawned_burglar_raises_amber_in_feed() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	MainTableHelper.place_table_and_map_table(main)
	var service: RosterService = main.debug_roster_service()
	assert_bool(service.roster.hire(service.pool.candidates()[0], &"lookout")["ok"]).is_true()
	var intruders: IntruderController = main.debug_intruders()
	service.roster.members()[0].cell = Vector2i(0, 0)
	var burglar: Intruder = intruders.spawn(&"burglar")
	var view: IntruderView = main.debug_intruder_view()
	view.refresh(-1.0)
	assert_bool(view.unit_of(burglar.id).visible).is_false()
	service.roster.members()[0].cell = intruders.entrance
	main._clock.advance(1.0)
	var feed: EventFeed = main.debug_feed()
	assert_int(feed.count_of(&"seen")).is_equal(1)
	assert_str(String(feed.recent()[0]["kind"])).is_equal("seen")
	view.refresh(-1.0)
	assert_bool(view.unit_of(burglar.id).visible).is_true()


func test_burglar_feed_line_and_tab_jumps_camera() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	MainTableHelper.place_table_and_map_table(main)
	var service: RosterService = main.debug_roster_service()
	assert_bool(service.roster.hire(service.pool.candidates()[0], &"lookout")["ok"]).is_true()
	var intruders: IntruderController = main.debug_intruders()
	service.roster.members()[0].cell = intruders.entrance
	intruders.spawn(&"burglar")
	main._clock.advance(1.0)
	var panel: EventFeedPanel = main.debug_feed_panel()
	assert_int(panel.line_count()).is_greater_equal(1)
	var cell: Vector2i = main.debug_feed().recent()[0]["cell"]
	var rig: CameraRig = main.debug_camera()
	rig.position = Vector3(1.0, 0.0, 1.0)
	runner.simulate_key_press(KEY_TAB)
	await runner.simulate_frames(2)
	assert_float(rig.position.x).is_equal_approx(clampf(cell.x + 0.5, 0.0, 1000.0), 3.0)
	assert_float(rig.position.distance_to(Vector3(1.0, 0.0, 1.0))).is_greater(0.5)
