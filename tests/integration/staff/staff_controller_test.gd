extends GdUnitTestSuite
## M3-S07: StaffController on headless maps (spec 4.5 to 4.8, 6).

const BLOCK := "bbbbbbbb\nb..sssbb\nb..sssbb\nb..sssbb\nbbbbbbbb\n"
const ORE := "bbbbbbbbbb\nb........b\nbsbbbbbobb\nbbbbbbbbbb\n"
const ONE := "bbbbb\nb.sbb\nbbbbb\n"
const SEALED := "bbbbbbbb\nb.s..sbb\nbbbbbbbb\n"
const CORRIDOR := "bbbbbbbbbbb\nb........sb\nbbbbbbbbbbb\n"
const TWO_ROWS := "bbbbbbbbbbb\nb........sb\nb.........b\nbbbbbbbbbbb\n"


func _cells(list: Array) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for item: Vector2i in list:
		cells.append(item)
	return cells


func test_one_worker_digs_a_3x3_block_outside_in() -> void:
	var world := StaffWorld.new(BLOCK, Vector2i(1, 2))
	world.hire(1)
	world.designate_rect(Rect2i(3, 1, 3, 3))
	var order: Array[Vector2i] = []
	var exposed_ok: Array[bool] = []
	world.controller.job_finished.connect(func(_worker: int, job: Job) -> void:
		order.append(job.cell)
		var open_neighbours: int = 0
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if world.nav.is_walkable(job.cell + step):
				open_neighbours += 1
		exposed_ok.append(open_neighbours > 0))
	var ticks: int = world.run_until_done(3000)
	assert_int(world.board.count(Job.DONE)).is_equal(9)
	assert_int(order.size()).is_equal(9)
	assert_int(ticks).is_less(1500)
	assert_int(order[0].x).is_equal(3) # only the column next to the floor is exposed
	assert_array(exposed_ok).not_contains([false])
	assert_int(order.find(Vector2i(4, 2))).is_greater(order.find(Vector2i(3, 2)))
	assert_int(world.map.count_kind(&"soft_rock")).is_equal(0)
	for cell: Vector2i in order:
		assert_str(String(world.map.get_kind(cell))).is_equal("floor")


func test_ore_first_when_mine_high_and_dig_low_and_mine_pays_supplies() -> void:
	var world := StaffWorld.new(ORE, Vector2i(1, 1))
	world.hire(1)
	world.priorities.set_level(&"mine", &"High")
	world.priorities.set_level(&"dig", &"Low")
	world.designate(_cells([Vector2i(1, 2), Vector2i(7, 2)]))
	var types: Array[StringName] = []
	world.controller.job_finished.connect(func(_worker: int, job: Job) -> void: types.append(job.type_id))
	world.run_until_done(2000)
	assert_array(types).is_equal([&"mine", &"dig"])
	assert_int(world.wallet.supplies).is_equal(world.jobs_config.supplies_yield(&"mine"))


func test_pause_halts_everything() -> void:
	var world := StaffWorld.new(CORRIDOR, Vector2i(1, 1))
	var worker: StaffMember = world.hire(1)[0]
	world.designate(_cells([Vector2i(9, 1)]))
	world.clock.advance(0.3) # 3 ticks at 1x
	assert_str(String(worker.state)).is_equal("walking")
	var before: Vector2 = world.controller.position_of(worker.id)
	world.controller.tick(0)
	world.clock.set_speed(0)
	assert_int(world.clock.advance(50.0)).is_equal(0)
	assert_that(world.controller.position_of(worker.id)).is_equal(before)
	world.clock.set_speed(1)
	world.clock.advance(0.1)
	assert_that(world.controller.position_of(worker.id)).is_not_equal(before)


func test_triple_speed_gives_triple_progress() -> void:
	var frames: Array[int] = []
	for speed: int in [1, 3]:
		var world := StaffWorld.new(ONE, Vector2i(1, 1))
		world.hire(1)
		world.designate(_cells([Vector2i(2, 1)]))
		world.clock.set_speed(speed)
		var count: int = 0
		while world.board.count(Job.DONE) == 0 and count < 500:
			world.clock.advance(0.1)
			count += 1
		frames.append(count)
	assert_int(frames[1]).is_greater(0)
	assert_int(absi(frames[0] - 3 * frames[1])).is_less_equal(3)


func test_work_time_is_ceil_of_seconds_over_skill() -> void:
	var world := StaffWorld.new(ONE, Vector2i(1, 1))
	var worker: StaffMember = world.hire(1)[0]
	worker.skill = 1.1 # 4 s / 1.1 * 10 = 36.36 -> 37 ticks
	world.designate(_cells([Vector2i(2, 1)]))
	world.controller.tick(1) # select, claim, already on the approach cell
	assert_int(world.controller.work_ticks_left(worker.id)).is_equal(37)


func test_sealed_designation_completes_after_the_seal_opens() -> void:
	var world := StaffWorld.new(SEALED, Vector2i(1, 1))
	var worker: StaffMember = world.hire(1)[0]
	var job: Job = world.designate(_cells([Vector2i(5, 1)]))[0]
	world.controller.tick(100)
	assert_str(String(job.status)).is_equal("open")
	assert_str(String(worker.state)).is_equal("idle")
	world.map.set_kind(Vector2i(2, 1), &"floor") # opens the seal: cell_changed wakes the job
	world.run_until_done(1000)
	assert_str(String(job.status)).is_equal("done")
	assert_str(String(world.map.get_kind(Vector2i(5, 1)))).is_equal("floor")


func test_cancelled_job_frees_the_worker_at_once() -> void:
	var world := StaffWorld.new(CORRIDOR, Vector2i(1, 1))
	var worker: StaffMember = world.hire(1)[0]
	var job: Job = world.designate(_cells([Vector2i(9, 1)]))[0]
	world.controller.tick(4)
	assert_str(String(worker.state)).is_equal("walking")
	world.board.cancel(job.id)
	assert_str(String(worker.state)).is_equal("idle")
	assert_int(worker.job_id).is_equal(StaffMember.NO_JOB)
	assert_str(String(world.map.get_kind(Vector2i(9, 1)))).is_equal("soft_rock")


func test_two_workers_never_claim_the_same_job() -> void:
	var world := StaffWorld.new(ONE, Vector2i(1, 1))
	var workers: Array[StaffMember] = world.hire(2)
	world.designate(_cells([Vector2i(2, 1)]))
	world.controller.tick(1)
	assert_int(world.board.count(Job.CLAIMED)).is_equal(1)
	assert_int(workers[0].job_id).is_not_equal(StaffMember.NO_JOB)
	assert_int(workers[1].job_id).is_equal(StaffMember.NO_JOB)
	world.run_until_done(500)
	assert_int(world.board.count(Job.DONE)).is_equal(1)


func test_two_workers_split_two_jobs() -> void:
	var world := StaffWorld.new("bbbbb\nb.sbb\nb.sbb\nbbbbb\n", Vector2i(1, 1))
	var workers: Array[StaffMember] = world.hire(2)
	world.designate(_cells([Vector2i(2, 1), Vector2i(2, 2)]))
	world.controller.tick(1)
	assert_int(workers[0].job_id).is_not_equal(workers[1].job_id)
	assert_int(world.board.count(Job.CLAIMED)).is_equal(2)


func test_room_on_the_approach_cell_releases_and_reselects() -> void:
	var world := StaffWorld.new(CORRIDOR, Vector2i(1, 1))
	var worker: StaffMember = world.hire(1)[0]
	var job: Job = world.designate(_cells([Vector2i(9, 1)]))[0]
	world.controller.tick(30)
	assert_str(String(worker.state)).is_equal("walking")
	var room: PlacedRoom = world.registry.add_room(&"vault", Rect2i(8, 1, 1, 1), 0)
	world.nav.refresh_rect(room.rect)
	world.controller.notify_nav_changed()
	world.controller.tick(1)
	assert_str(String(worker.state)).is_equal("idle") # no other way in: waits
	assert_str(String(job.status)).is_equal("open")
	assert_int(job.claimed_by).is_equal(Job.NO_WORKER)
	world.registry.remove_room(room.id)
	world.nav.refresh_rect(room.rect)
	world.controller.notify_nav_changed()
	world.run_until_done(1000)
	assert_str(String(job.status)).is_equal("done")


func test_room_on_the_approach_cell_picks_another_route() -> void:
	var world := StaffWorld.new(TWO_ROWS, Vector2i(1, 1))
	var worker: StaffMember = world.hire(1)[0]
	var job: Job = world.designate(_cells([Vector2i(9, 1)]))[0]
	world.controller.tick(30)
	var room: PlacedRoom = world.registry.add_room(&"vault", Rect2i(8, 1, 1, 1), 0)
	world.nav.refresh_rect(room.rect)
	world.controller.notify_nav_changed()
	world.controller.tick(1)
	assert_str(String(job.status)).is_equal("claimed") # released and re-selected via (9, 2)
	assert_int(job.claimed_by).is_equal(worker.id)
	world.run_until_done(1000)
	assert_str(String(job.status)).is_equal("done")
	assert_that(worker.cell).is_not_equal(Vector2i(8, 1))


func test_target_dug_by_someone_else_completes_without_work() -> void:
	var world := StaffWorld.new(CORRIDOR, Vector2i(1, 1))
	var worker: StaffMember = world.hire(1)[0]
	var job: Job = world.designate(_cells([Vector2i(9, 1)]))[0]
	world.controller.tick(5)
	world.map.set_kind(Vector2i(9, 1), &"floor") # instant tool or another source
	world.controller.tick(1)
	assert_str(String(job.status)).is_equal("done")
	assert_str(String(worker.state)).is_equal("idle")
	assert_int(world.wallet.supplies).is_equal(0)


func test_all_types_off_leaves_workers_idle() -> void:
	var world := StaffWorld.new(BLOCK, Vector2i(1, 2))
	var workers: Array[StaffMember] = world.hire(3)
	world.priorities.set_level(&"dig", &"Off")
	world.priorities.set_level(&"mine", &"Off")
	world.designate_rect(Rect2i(3, 1, 3, 3))
	world.controller.tick(200)
	for worker: StaffMember in workers:
		assert_str(String(worker.state)).is_equal("idle")
	assert_int(world.board.count(Job.OPEN)).is_equal(9)
	world.priorities.set_level(&"dig", &"Normal")
	world.run_until_done(3000)
	assert_int(world.board.count(Job.DONE)).is_equal(9)


func test_at_most_four_workers_select_per_tick_round_robin() -> void:
	var world := StaffWorld.new("bbbbbbbbbbb\nbbssssssssb\nb.........b\nbbbbbbbbbbb\n", Vector2i(1, 2))
	world.hire(8)
	for x: int in range(2, 10):
		world.board.add(&"dig", Vector2i(x, 1), &"soft_rock", 4.0)
	world.controller.tick(1)
	assert_int(world.board.count(Job.CLAIMED)).is_equal(StaffController.MAX_SELECTIONS_PER_TICK)
	var first_ids: Array[int] = []
	for job: Job in world.board.with_status(Job.CLAIMED):
		first_ids.append(job.claimed_by)
	first_ids.sort()
	assert_array(first_ids).is_equal([1, 2, 3, 4])
	world.controller.tick(1)
	assert_int(world.board.count(Job.CLAIMED)).is_equal(8) # the other four had their turn


func test_twenty_workers_and_100_cells_never_idle_long_and_tick_time_logged() -> void:
	var rows: PackedStringArray = []
	for y: int in 16:
		var line := ""
		for x: int in 24:
			if x == 0 or y == 0 or x == 23 or y == 15:
				line += "b"
			elif x >= 8 and x <= 17 and y >= 3 and y <= 12:
				line += "s"
			else:
				line += "."
		rows.append(line)
	var world := StaffWorld.new("\n".join(rows) + "\n", Vector2i(2, 8))
	var workers: Array[StaffMember] = world.hire(20)
	assert_int(world.designate_rect(Rect2i(8, 3, 10, 10)).size()).is_equal(100)
	var idle_run: Dictionary = {}
	var longest_idle: int = 0
	var total_usec: int = 0
	var ticks: int = 0
	while world.board.count(Job.OPEN) + world.board.count(Job.CLAIMED) > 0 and ticks < 6000:
		var began: int = Time.get_ticks_usec()
		world.controller.tick(1)
		total_usec += Time.get_ticks_usec() - began
		ticks += 1
		var exposed_open: bool = false
		for job: Job in world.board.with_status(Job.OPEN):
			if world.nav.is_frontier(job.cell):
				exposed_open = true
				break
		for worker: StaffMember in workers:
			if worker.state == StaffMember.IDLE and exposed_open:
				idle_run[worker.id] = int(idle_run.get(worker.id, 0)) + 1
				longest_idle = maxi(longest_idle, int(idle_run[worker.id]))
			else:
				idle_run[worker.id] = 0
	var mean_ms: float = float(total_usec) / 1000.0 / float(maxi(ticks, 1))
	print("STAFF_PERF mean ms per tick: %.3f over %d ticks, longest idle with work: %d ticks" % [mean_ms, ticks, longest_idle])
	assert_int(world.board.count(Job.DONE)).is_equal(100)
	assert_int(longest_idle).is_less(5 * world.sim_config.ticks_per_second)
	assert_float(mean_ms).is_less(50.0)
