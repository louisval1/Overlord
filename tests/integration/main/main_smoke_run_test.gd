extends GdUnitTestSuite
## Smoke run: a crew digs and the clock runs past the first scheduled burglar (day 3, 20:00).
## Catches script errors and stuck states in long runs that short tests never reach.

const MAIN_SCENE := "res://src/main.tscn"


func test_three_days_with_a_crew_and_the_first_burglar() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(3)
	var main: Node = runner.scene()
	MainTableHelper.place_table_and_map_table(main)
	var service: RosterService = main.debug_roster_service()
	for _i: int in 3:
		assert_bool(service.roster.hire(service.pool.candidates()[0])["ok"]).is_true()
	var marks: Array[Vector2i] = []
	for y: int in range(4, 11):
		marks.append(Vector2i(38, y))
	main._on_designated(marks)
	var spawned_at_day: int = 0
	var seconds: int = 0
	while main._clock.day() < 4 and seconds < 3600:
		main._clock.advance(1.0)
		seconds += 1
		if spawned_at_day == 0 and not main._intruders.roster.all().is_empty():
			spawned_at_day = main._clock.day()
	assert_int(main._clock.day()).is_greater_equal(4)
	assert_int(spawned_at_day).is_equal(3) # the first burglar came on day 3
	assert_int(service.roster.count()).is_equal(3)
	assert_bool(main._wallet.funds >= 0).is_true()
