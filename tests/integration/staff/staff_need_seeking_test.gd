extends GdUnitTestSuite
## M4-S06 and M4-S08: dark-room effect and need seeking on headless maps.
## 5 ticks per cell, 100 ticks per meal, 250 ticks per hour (data).

const FLOOR := "bbbbbbbbbbbbbbbbbb\nb................b\nb................b\nb................b\nb.......sssss....b\nbbbbbbbbbbbbbbbbbb\n"
const KITCHEN := Rect2i(10, 1, 3, 3) # 9 tiles: 4 seats
const BUNKS := Rect2i(14, 1, 2, 3) # 6 tiles: 3 beds
const HOUR := 250


func _world(spawn: Vector2i = Vector2i(1, 1)) -> StaffWorld:
	var world := StaffWorld.new(FLOOR, spawn)
	world.enable_needs()
	world.wallet.supplies = 30
	return world


func test_hungry_runner_eats_and_supplies_drop_by_one() -> void:
	var world: StaffWorld = _world()
	world.add_room(&"cellar_kitchen", KITCHEN)
	var a: StaffMember = world.hire(1)[0]
	a.food = 30.0
	world.step(1)
	assert_str(String(a.state)).is_equal("seeking")
	world.step(400)
	assert_int(world.wallet.supplies).is_equal(29)
	assert_float(a.food).is_greater(95.0)
	assert_str(String(a.state)).is_equal("idle")
	assert_bool(KITCHEN.has_point(a.cell)).is_true()


func test_hungry_runner_releases_job_walks_eats_and_returns_to_work() -> void:
	var world: StaffWorld = _world()
	world.add_room(&"cellar_kitchen", KITCHEN)
	var a: StaffMember = world.hire(1)[0]
	var jobs: Array[Job] = world.designate([Vector2i(8, 4)])
	world.step(60)
	assert_int(world.controller.job_of(a.id)).is_equal(jobs[0].id)
	a.food = 30.0
	world.step(1)
	assert_int(world.controller.job_of(a.id)).is_equal(StaffMember.NO_JOB)
	assert_str(String(jobs[0].status)).is_equal(String(Job.OPEN))
	var ticks: int = 0
	while world.board.count(Job.DONE) == 0 and ticks < 3000:
		world.step(1)
		ticks += 1
	assert_int(world.board.count(Job.DONE)).is_equal(1)
	# 30 - 1 meal + the soft rock the Runner then dug (economy.json supplies_per_soft_rock).
	assert_int(world.wallet.supplies).is_equal(29 + EconomyConfig.load_file().supplies_per_soft_rock)


func test_released_job_is_taken_by_another_runner() -> void:
	var world: StaffWorld = _world()
	world.add_room(&"cellar_kitchen", KITCHEN)
	var a: StaffMember = world.hire(1)[0]
	var jobs: Array[Job] = world.designate([Vector2i(8, 4)])
	world.step(60)
	var b: StaffMember = world.hire(1)[0]
	a.food = 30.0
	world.step(3)
	assert_int(jobs[0].claimed_by).is_equal(b.id)
	assert_int(world.controller.job_of(b.id)).is_equal(jobs[0].id)


func test_no_supplies_goes_back_to_work_and_retries_hourly() -> void:
	var world: StaffWorld = _world()
	world.add_room(&"cellar_kitchen", KITCHEN)
	var a: StaffMember = world.hire(1)[0]
	world.economy.supplies_per_soft_rock = 0 # keep digging from topping up Supplies in this test
	world.wallet.supplies = 0
	world.designate([Vector2i(8, 4)])
	world.step(30)
	a.food = 30.0
	world.step(5)
	assert_str(String(a.state)).is_not_equal("seeking")
	assert_int(world.controller.job_of(a.id)).is_not_equal(StaffMember.NO_JOB)
	world.wallet.supplies = 5
	world.step(HOUR - 40) # still inside the first hour: no retry yet
	assert_int(world.wallet.supplies).is_equal(5)
	world.step(HOUR + 100)
	assert_int(world.wallet.supplies).is_equal(4) # the retry fed it
	assert_float(a.food).is_greater(90.0)


func test_no_kitchen_keeps_working() -> void:
	var world: StaffWorld = _world()
	var a: StaffMember = world.hire(1)[0]
	world.designate([Vector2i(8, 4)])
	a.food = 30.0
	world.step(5)
	assert_str(String(a.state)).is_not_equal("seeking")
	assert_int(world.wallet.supplies).is_equal(30)


func test_nearest_kitchen_with_a_free_seat_is_chosen() -> void:
	var world: StaffWorld = _world(Vector2i(8, 1))
	var near: PlacedRoom = world.add_room(&"cellar_kitchen", Rect2i(10, 1, 3, 3))
	var far: PlacedRoom = world.add_room(&"cellar_kitchen", Rect2i(1, 1, 3, 3))
	var members: Array[StaffMember] = world.hire(5)
	for m: StaffMember in members:
		m.food = 30.0
	world.step(1)
	assert_int(world.controller.seeker().occupied(near.id)).is_equal(4) # 4 seats, then the far one
	assert_int(world.controller.seeker().occupied(far.id)).is_equal(1)


func test_tired_runner_sleeps_in_bunks_until_rested() -> void:
	var world: StaffWorld = _world()
	world.add_room(&"bone_bunks", BUNKS)
	var a: StaffMember = world.hire(1)[0]
	a.rest = 20.0
	world.step(100)
	assert_bool(BUNKS.has_point(a.cell)).is_true()
	assert_str(String(a.state)).is_equal("sleeping")
	assert_bool(a.asleep).is_true()
	world.step(1200)
	assert_float(a.rest).is_greater(99.0)
	assert_bool(a.asleep).is_false()
	assert_str(String(a.state)).is_equal("idle")
	assert_int(world.controller.seeker().occupied(1)).is_equal(0)


func test_full_bunks_mean_sleeping_in_place_at_half_rate() -> void:
	var world: StaffWorld = _world()
	world.add_room(&"bone_bunks", BUNKS)
	var members: Array[StaffMember] = world.hire(4)
	for m: StaffMember in members:
		m.rest = 20.0
	world.step(200)
	var fourth: StaffMember = members[3]
	assert_str(String(fourth.state)).is_equal("sleeping")
	assert_vector(fourth.cell).is_equal(Vector2i(1, 1))
	assert_float(fourth.rest).is_equal_approx(20.0 + 200.0 * 0.5 * 400.0 / 6000.0, 0.3)
	assert_bool(BUNKS.has_point(members[0].cell)).is_true()


func _tired(world: StaffWorld, count: int) -> Array[StaffMember]:
	var members: Array[StaffMember] = world.hire(count)
	for m: StaffMember in members:
		m.rest = 20.0
	return members


func test_three_tired_runners_take_three_different_bunk_cells() -> void:
	var world: StaffWorld = _world()
	world.add_room(&"bone_bunks", BUNKS)
	var members: Array[StaffMember] = _tired(world, 3)
	world.step(200)
	var cells: Dictionary = {}
	for m: StaffMember in members:
		assert_bool(BUNKS.has_point(m.cell)).is_true()
		cells[m.cell] = true
	assert_int(cells.size()).is_equal(3)


func test_fourth_tired_runner_uses_a_second_bunks_when_first_is_full() -> void:
	var world: StaffWorld = _world()
	var first: PlacedRoom = world.add_room(&"bone_bunks", BUNKS)
	var second: PlacedRoom = world.add_room(&"bone_bunks", Rect2i(1, 2, 2, 3))
	var members: Array[StaffMember] = _tired(world, 4)
	world.step(1)
	var seeker: NeedSeeking = world.controller.seeker()
	assert_int(seeker.occupied(first.id) + seeker.occupied(second.id)).is_equal(4)
	assert_int(maxi(seeker.occupied(first.id), seeker.occupied(second.id))).is_equal(3)
	assert_int(mini(seeker.occupied(first.id), seeker.occupied(second.id))).is_equal(1)
	world.step(300)
	var cells: Dictionary = {}
	for m: StaffMember in members:
		cells[m.cell] = true
	assert_int(cells.size()).is_equal(4)


func test_removing_the_room_frees_its_reservations() -> void:
	var world: StaffWorld = _world()
	var room: PlacedRoom = world.add_room(&"bone_bunks", BUNKS)
	var members: Array[StaffMember] = _tired(world, 2)
	world.step(1)
	var seeker: NeedSeeking = world.controller.seeker()
	assert_int(seeker.occupied(room.id)).is_equal(2)
	world.registry.remove_room(room.id)
	world.step(2)
	assert_int(seeker.occupied(room.id)).is_equal(0)
	assert_bool(seeker.is_busy(members[0].id) and seeker.reserved_cell(members[0].id).x >= 0).is_false()


func test_kitchen_seats_are_distinct_cells() -> void:
	var world: StaffWorld = _world()
	world.add_room(&"cellar_kitchen", KITCHEN)
	var members: Array[StaffMember] = world.hire(4)
	for m: StaffMember in members:
		m.food = 30.0
	world.step(1)
	var seeker: NeedSeeking = world.controller.seeker()
	var cells: Dictionary = {}
	for m: StaffMember in members:
		cells[seeker.reserved_cell(m.id)] = true
	assert_int(cells.size()).is_equal(4)
	world.step(60)
	cells.clear()
	for m: StaffMember in members:
		assert_bool(KITCHEN.has_point(m.cell)).is_true()
		cells[m.cell] = true
	assert_int(cells.size()).is_equal(4)


func test_food_before_rest() -> void:
	var world: StaffWorld = _world()
	world.add_room(&"cellar_kitchen", KITCHEN)
	world.add_room(&"bone_bunks", BUNKS)
	var a: StaffMember = world.hire(1)[0]
	a.food = 30.0
	a.rest = 20.0
	world.step(1)
	assert_str(String(a.state)).is_equal("seeking")
	var ticks: int = 0
	while a.food < 99.0 and ticks < 600:
		world.step(1)
		ticks += 1
	assert_float(a.rest).is_less(21.0)
	world.step(300)
	assert_bool(BUNKS.has_point(a.cell)).is_true()


func _dark_setup(world: StaffWorld) -> Array:
	var store := OilStore.new(world.economy, world.registry) # capacity 0 (no Cistern)
	var oil := LampOil.new(world.economy, world.registry, RoomCatalog.load_file(), store, world.wallet)
	return [store, oil]


func _meal_ticks(dark: bool) -> int:
	var world: StaffWorld = _world(Vector2i(10, 1))
	var kitchen: PlacedRoom = world.add_room(&"cellar_kitchen", KITCHEN)
	var parts: Array = _dark_setup(world)
	if dark:
		(parts[1] as LampOil).hourly_tick() # stock 0 < demand: darkens
		assert_bool(kitchen.is_dark).is_true()
	var a: StaffMember = world.hire(1)[0]
	a.food = 30.0
	var ticks: int = 0
	while a.food < 99.0 and ticks < 1000:
		world.step(1)
		ticks += 1
	return ticks


func test_meal_takes_twice_as_long_in_a_dark_kitchen() -> void:
	var lit: int = _meal_ticks(false)
	var dark: int = _meal_ticks(true)
	assert_int(lit).is_between(99, 102)
	assert_int(dark).is_between(2 * lit - 3, 2 * lit + 3)


func test_oil_drain_darkens_and_refill_relights_with_one_signal_per_change() -> void:
	var world: StaffWorld = _world()
	var kitchen: PlacedRoom = world.add_room(&"cellar_kitchen", KITCHEN)
	var parts: Array = _dark_setup(world)
	var store: OilStore = parts[0]
	var oil: LampOil = parts[1]
	var events: Array[String] = []
	oil.room_darkened.connect(func(r: PlacedRoom) -> void: events.append("dark:%d" % r.id))
	oil.room_relit.connect(func(r: PlacedRoom) -> void: events.append("lit:%d" % r.id))
	store.stock = 0.0
	oil.hourly_tick()
	oil.hourly_tick()
	assert_bool(kitchen.is_dark).is_true()
	store.stock = 100.0
	oil.hourly_tick()
	oil.hourly_tick()
	assert_bool(kitchen.is_dark).is_false()
	assert_array(events).is_equal(["dark:%d" % kitchen.id, "lit:%d" % kitchen.id])


func test_sleep_in_dark_bunks_is_half_as_fast() -> void:
	var gains: Array[float] = []
	for dark: bool in [false, true]:
		var world: StaffWorld = _world(Vector2i(14, 1))
		var bunks: PlacedRoom = world.add_room(&"bone_bunks", BUNKS)
		var parts: Array = _dark_setup(world)
		if dark:
			(parts[1] as LampOil).hourly_tick()
		assert_bool(bunks.is_dark).is_equal(dark)
		var a: StaffMember = world.hire(1)[0]
		a.rest = 20.0
		world.step(100)
		gains.append(a.rest - 20.0)
	assert_float(gains[1]).is_equal_approx(gains[0] * 0.5, 0.05)


func test_twenty_runners_mean_tick_under_two_ms() -> void:
	var world: StaffWorld = _world()
	world.add_room(&"cellar_kitchen", KITCHEN)
	world.add_room(&"bone_bunks", BUNKS)
	var members: Array[StaffMember] = world.hire(20)
	world.designate_rect(Rect2i(8, 4, 5, 1))
	for i: int in members.size():
		members[i].food = 30.0
		members[i].rest = 20.0 if i % 2 == 0 else 100.0
	var ticks: int = 1500
	var total_usec: int = 0
	for _i: int in ticks:
		for m: StaffMember in members:
			world.needs.tick(m, 1)
		var t0: int = Time.get_ticks_usec()
		world.controller.tick(1)
		total_usec += Time.get_ticks_usec() - t0
	var mean_ms: float = float(total_usec) / float(ticks) / 1000.0
	print("M4-S08 20 Runners: mean controller tick %.4f ms over %d ticks" % [mean_ms, ticks])
	assert_float(mean_ms).is_less(2.0)
