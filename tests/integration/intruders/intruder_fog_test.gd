extends GdUnitTestSuite
## M45-S05b integration: a burglar in a 3-turn maze with a false room explores,
## enters the false room, then finds the Hoard; tick cost with 10 intruders is logged.

const MAZE := "bbbbbbbbbbb\nb.........b\nbbbb.bbbb.b\nbbbb...bb.b\nbbbbbbbbb.b\nb.........b\nbbbbbbbbbbb\n"
const ENTRANCE := Vector2i(1, 1)
const GOAL := Vector2i(2, 5)
## The false room is the dead-end branch at x 4 to 6, y 2 to 3.
const FALSE_ROOM := Rect2i(4, 2, 3, 2)
const MAX_MEAN_TICK_USEC := 2000.0


func test_burglar_explores_false_room_then_finds_the_hoard() -> void:
	var f := FogFixture.build(MAZE)
	var ctl: IntruderController = f.controller(ENTRANCE, GOAL)
	var gave_up: Array[int] = []
	ctl.gave_up.connect(func(id: int) -> void: gave_up.append(id))
	var it: Intruder = ctl.spawn(&"burglar")
	var visited_false_room: bool = false
	var n: int = 0
	while n < 3000 and it.mode != IntruderController.AT_GOAL and gave_up.is_empty():
		ctl.tick(1)
		visited_false_room = visited_false_room or FALSE_ROOM.has_point(it.cell)
		n += 1
	assert_array(gave_up).is_empty()
	assert_bool(visited_false_room).is_true()
	assert_str(it.mode).is_equal("at_goal")
	assert_int(absi(it.cell.x - GOAL.x) + absi(it.cell.y - GOAL.y)).is_less_equal(1)


func test_mean_tick_with_ten_intruders_stays_under_budget() -> void:
	var f := FogFixture.build(MAZE)
	var ctl: IntruderController = f.controller(ENTRANCE, GOAL)
	for _i: int in 10:
		ctl.spawn(&"burglar")
	var ticks: int = 200
	var start: int = Time.get_ticks_usec()
	ctl.tick(ticks)
	var mean: float = float(Time.get_ticks_usec() - start) / float(ticks)
	print("M45-S05b mean tick with 10 intruders: %.1f usec" % mean)
	assert_float(mean).is_less(MAX_MEAN_TICK_USEC)
