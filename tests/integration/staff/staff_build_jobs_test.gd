extends GdUnitTestSuite
## GT-03/GT-04: placing a room posts build jobs, Runners build it tile by tile,
## the room only works once complete; removing it mid-build frees the Runners.

const FLOOR := "bbbbbbbbbbbbbbbbbb\nb................b\nb................b\nb................b\nb................b\nbbbbbbbbbbbbbbbbbb\n"
const CISTERN := Rect2i(8, 1, 2, 2)
const BUILD_SECONDS := 3.0


class Rig:
	var world: StaffWorld
	var service: ConstructionService
	var oil: OilStore
	var jobs: BuildJobs


func _rig() -> Rig:
	var rig := Rig.new()
	rig.world = StaffWorld.new(FLOOR, Vector2i(6, 3))
	rig.world.enable_needs()
	rig.world.wallet.credit(100000)
	rig.world.wallet.credit_supplies(100000)
	rig.world.registry.add_room(&"guildmasters_table", Rect2i(1, 1, 3, 3), 0)
	rig.service = ConstructionService.new(rig.world.map, rig.world.tiles, RoomCatalog.load_file(),
		rig.world.registry, rig.world.wallet, 0.5, 1.0)
	rig.oil = OilStore.new(rig.world.economy, rig.world.registry, rig.world.room_catalog)
	rig.jobs = BuildJobs.new(rig.world.board, rig.world.registry, BUILD_SECONDS)
	return rig


func _build_jobs(world: StaffWorld) -> int:
	var n: int = 0
	for job: Job in world.board.with_status(Job.OPEN) + world.board.with_status(Job.CLAIMED):
		if job.type_id == BuildJobs.TYPE_ID:
			n += 1
	return n


func test_placing_posts_one_build_job_per_cell() -> void:
	var rig: Rig = _rig()
	assert_bool(rig.service.try_place(&"lamp_cistern", CISTERN).ok).is_true()
	assert_int(_build_jobs(rig.world)).is_equal(4)
	for cell: Vector2i in RoomCells.of(CISTERN):
		assert_str(String(rig.world.board.active_job_at(cell).type_id)).is_equal("build")
	assert_float(rig.world.board.active_job_at(CISTERN.position).work_seconds).is_equal(BUILD_SECONDS)


func test_two_runners_finish_2x2_cistern_and_oil_capacity_starts_at_completion() -> void:
	var rig: Rig = _rig()
	rig.world.hire(2)
	rig.service.try_place(&"lamp_cistern", CISTERN)
	rig.world.nav.refresh_rect(CISTERN)
	var room: PlacedRoom = rig.world.registry.room_at(CISTERN.position)
	var tps: int = rig.world.sim_config.ticks_per_second
	var ticks: int = 0
	var limit: int = 20 * tps
	while not room.is_complete() and ticks < limit:
		assert_float(rig.oil.capacity()).is_equal(0.0) # nothing until the last tile
		rig.world.step(1)
		ticks += 1
	assert_bool(room.is_complete()).is_true()
	# 4 tiles x 3 s / 2 Runners = 6 s of work, plus a short walk.
	assert_int(ticks).is_greater_equal(6 * tps)
	assert_int(ticks).is_less(10 * tps)
	assert_float(rig.oil.capacity()).is_equal(0.0) # a zone gives nothing by itself
	rig.world.place_furniture(room, &"oil_tank", CISTERN.position) # built furniture adds the capacity
	assert_float(rig.oil.capacity()).is_equal(200.0)
	assert_int(room.built_tiles).is_equal(4)
	assert_int(_build_jobs(rig.world)).is_equal(0)


func test_room_completed_fires_once() -> void:
	var rig: Rig = _rig()
	rig.world.hire(2)
	var fired: Array[int] = []
	rig.world.registry.room_completed.connect(func(r: PlacedRoom) -> void: fired.append(r.id))
	rig.service.try_place(&"lamp_cistern", CISTERN)
	rig.world.step(15 * rig.world.sim_config.ticks_per_second)
	assert_int(fired.size()).is_equal(1)


func test_removing_mid_build_cancels_jobs_and_frees_runners() -> void:
	var rig: Rig = _rig()
	var runners: Array[StaffMember] = rig.world.hire(2)
	rig.service.try_place(&"lamp_cistern", CISTERN)
	rig.world.nav.refresh_rect(CISTERN)
	var funds_after_place: int = rig.world.wallet.funds
	rig.world.step(2 * rig.world.sim_config.ticks_per_second)
	assert_int(rig.world.board.count(Job.CLAIMED)).is_greater(0)
	var room: PlacedRoom = rig.world.registry.room_at(CISTERN.position)
	assert_int(rig.service.try_remove(room.id)["refund"]).is_equal(room.price_paid)
	assert_int(rig.world.wallet.funds).is_equal(funds_after_place + room.price_paid)
	assert_int(_build_jobs(rig.world)).is_equal(0)
	for runner: StaffMember in runners:
		assert_int(rig.world.controller.job_of(runner.id)).is_equal(StaffMember.NO_JOB)
		assert_str(String(runner.state)).is_equal("idle")
	assert_float(rig.oil.capacity()).is_equal(0.0)


func test_foundation_gives_no_beds_until_complete() -> void:
	var rig: Rig = _rig()
	rig.service.try_place(&"bone_bunks", Rect2i(8, 1, 2, 3))
	var room: PlacedRoom = rig.world.registry.room_at(Vector2i(8, 1))
	var seeker: NeedSeeking = rig.world.controller.seeker()
	assert_bool(seeker._nearest(Vector2i(6, 3), &"bone_bunks").is_empty()).is_true()
	rig.world.nav.refresh_rect(room.rect)
	RoomsFixtures.complete(room)
	assert_bool(seeker._nearest(Vector2i(6, 3), &"bone_bunks").is_empty()).is_true() # complete but no bunk built yet
	rig.world.place_furniture(room, &"bunk", Vector2i(8, 1))
	assert_bool(seeker._nearest(Vector2i(6, 3), &"bone_bunks").is_empty()).is_false()
