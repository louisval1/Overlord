extends GdUnitTestSuite
## GT-10 integration: 3 Runners, 2 beds; the third sleeps on the floor and
## loses 2 extra Loyalty at day change. A hungry Runner with no Kitchen loses 2 extra.

const FLOOR := "bbbbbbbbbbbbbbbbbb\nb................b\nb................b\nb................b\nb.......sssss....b\nbbbbbbbbbbbbbbbbbb\n"
const BUNKS := Rect2i(14, 1, 3, 2)


func test_third_runner_sleeps_on_the_floor_and_loses_two_more() -> void:
	var world := StaffWorld.new(FLOOR, Vector2i(1, 1))
	world.enable_needs()
	world.add_bunks(BUNKS, 1) # 1 bunk = 2 beds
	var crew: Array[StaffMember] = world.hire(3)
	for m: StaffMember in crew:
		m.rest = 20.0
	world.step(1)
	var floored: int = 0
	for m: StaffMember in crew:
		if m.slept_in_place_today:
			floored += 1
	assert_int(floored).is_equal(1)
	var loyalty := Loyalty.new(StaffConfig.load_file())
	var losses: Array[int] = []
	for m: StaffMember in crew:
		var before: int = m.loyalty
		loyalty.apply_day(m)
		losses.append(m.loyalty - before)
	losses.sort()
	assert_array(losses).is_equal([-2, 0, 0]) # +1 paid, -1 tired; the floor adds -2


func test_hungry_runner_without_kitchen_gets_meal_flag_and_info_line() -> void:
	var world := StaffWorld.new(FLOOR, Vector2i(1, 1))
	world.enable_needs()
	var a: StaffMember = world.hire(1)[0]
	a.food = 20.0
	world.step(2)
	assert_bool(a.meal_failed_today).is_true()
	var info: WorkerInfo = world.controller.worker_info(a.id)
	assert_array(info.notes).contains(["Went hungry"])
