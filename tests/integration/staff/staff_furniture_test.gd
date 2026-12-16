extends GdUnitTestSuite
## Z3 and Z4 (design/zones-and-furniture.md): furniture build jobs, zone removal
## refunds, and beds/seats from BUILT furniture.

const FLOOR := "bbbbbbbbbbbbbbbbbb\nb................b\nb................b\nb................b\nb................b\nb................b\nb................b\nb................b\nbbbbbbbbbbbbbbbbbb\n"
const BUNKS := Rect2i(10, 1, 3, 2)
const KITCHEN := Rect2i(10, 1, 5, 6)

var _built_events: int = 0


func _world() -> StaffWorld:
	var world := StaffWorld.new(FLOOR, Vector2i(2, 2))
	world.enable_needs()
	world.wallet.credit(1000)
	world.wallet.credit_supplies(100)
	_built_events = 0
	world.furniture.furniture_built.connect(func(_i: PlacedFurniture) -> void: _built_events += 1)
	return world


func _service(world: StaffWorld) -> FurnitureService:
	var service := FurnitureService.new(world.furniture_catalog, world.furniture, world.registry, world.wallet, 0.5, 1.0)
	service.removal_blocker = Callable(world.controller.seeker(), "is_in_use")
	return service


func _build_jobs(world: StaffWorld) -> int:
	var n: int = 0
	for job: Job in world.board.with_status(Job.OPEN) + world.board.with_status(Job.CLAIMED):
		n += 1 if job.type_id == BuildJobs.TYPE_ID else 0
	return n


# --- Z3: build job lifecycle ---

func test_placing_posts_one_build_job_and_a_runner_builds_it_once() -> void:
	var world: StaffWorld = _world()
	var room: PlacedRoom = world.add_room(&"bone_bunks", BUNKS)
	var service: FurnitureService = _service(world)
	var res: FurnitureResult = service.try_place(&"bunk", room.id, Vector2i(10, 1), 0)
	assert_bool(res.ok).is_true()
	assert_int(_build_jobs(world)).is_equal(1)
	assert_float(world.board.active_job_at(Vector2i(10, 1)).work_seconds).is_equal(6.0)
	world.hire(1)
	world.step(1)
	assert_int(world.board.count(Job.CLAIMED)).is_equal(1)
	assert_bool(res.item.built).is_false()
	world.step(600)
	assert_bool(res.item.built).is_true()
	assert_int(_built_events).is_equal(1)
	assert_int(_build_jobs(world)).is_equal(0)
	assert_int(world.controller.seeker().slots(room)).is_equal(2) # a bunk gives 2 beds


func test_removing_unbuilt_furniture_cancels_job_frees_runner_and_refunds_fully() -> void:
	var world: StaffWorld = _world()
	var room: PlacedRoom = world.add_room(&"bone_bunks", BUNKS)
	var service: FurnitureService = _service(world)
	var before: int = world.wallet.funds
	var res: FurnitureResult = service.try_place(&"bunk", room.id, Vector2i(10, 1), 0)
	var runner: StaffMember = world.hire(1)[0]
	world.step(5)
	assert_int(world.controller.job_of(runner.id)).is_not_equal(StaffMember.NO_JOB)
	assert_bool(bool(service.try_remove(res.item.id)["ok"])).is_true()
	assert_int(_build_jobs(world)).is_equal(0)
	assert_int(world.controller.job_of(runner.id)).is_equal(StaffMember.NO_JOB)
	assert_str(String(runner.state)).is_equal("idle")
	assert_int(world.wallet.funds).is_equal(before)
	world.step(600)
	assert_int(_built_events).is_equal(0)


func test_removing_a_zone_removes_its_furniture_with_refunds() -> void:
	var world: StaffWorld = _world()
	var rooms := RoomCatalog.load_file()
	var construction := ConstructionService.new(world.map, world.tiles, rooms, world.registry, world.wallet, 0.5, 1.0)
	var room: PlacedRoom = world.add_room(&"bone_bunks", BUNKS)
	var service: FurnitureService = _service(world)
	construction.room_removal_hook = Callable(service, "remove_room_furniture")
	var built: FurnitureResult = service.try_place(&"bunk", room.id, Vector2i(10, 1), 0)
	world.furniture.mark_built(built.item.id)
	service.try_place(&"bunk", room.id, Vector2i(11, 1), 0) # unbuilt: full refund
	var coin: int = world.wallet.funds
	assert_bool(bool(construction.try_remove(room.id)["ok"])).is_true()
	assert_int(world.furniture.all().size()).is_equal(0)
	assert_int(_build_jobs(world)).is_equal(0)
	assert_int(world.wallet.funds).is_equal(coin + 10 + 20) # built 50% of 20, unbuilt 100% of 20


# --- Z4: beds and seats from built furniture ---

func test_two_bunks_four_beds_four_sleepers_on_distinct_beds_and_a_fifth_cannot_sleep_there() -> void:
	var world: StaffWorld = _world()
	var room: PlacedRoom = world.add_bunks(BUNKS, 2)
	var runners: Array[StaffMember] = world.hire(5)
	for r: StaffMember in runners:
		r.rest = 20.0
	world.step(1)
	var seeker: NeedSeeking = world.controller.seeker()
	assert_int(seeker.slots(room)).is_equal(4)
	assert_int(seeker.occupied(room.id)).is_equal(4)
	var cells: Dictionary = {}
	for i: int in 4:
		cells[seeker.reserved_cell(runners[i].id)] = true
	assert_int(cells.size()).is_equal(4)
	for bed: Vector2i in world.room_catalog.slot_cells(room):
		assert_bool(cells.has(bed)).is_true() # beds are each bunk's first cell
	assert_int(seeker.reserved_cell(runners[4].id).x).is_equal(-1) # sleeps in place instead
	world.step(300)
	assert_bool(BUNKS.has_point(runners[4].cell)).is_false()


func test_unbuilt_bunks_and_incomplete_zones_give_no_beds() -> void:
	var world: StaffWorld = _world()
	var room: PlacedRoom = world.add_room(&"bone_bunks", BUNKS)
	world.place_furniture(room, &"bunk", Vector2i(10, 1), 0, false)
	assert_int(world.controller.seeker().slots(room)).is_equal(0)
	var foundation: PlacedRoom = world.registry.add_room(&"bone_bunks", Rect2i(1, 3, 3, 2), 0, false)
	world.place_furniture(foundation, &"bunk", Vector2i(1, 3))
	assert_int(world.controller.seeker().slots(foundation)).is_equal(0)


func test_removing_a_table_is_blocked_while_a_runner_eats_beside_it() -> void:
	var world: StaffWorld = _world()
	var room: PlacedRoom = world.add_kitchen(KITCHEN, 1)
	var service: FurnitureService = _service(world)
	var table: PlacedFurniture = null
	for item: PlacedFurniture in world.furniture.by_room(room.id):
		if item.piece_id == &"trestle_table":
			table = item
	var runner: StaffMember = world.hire(1)[0]
	runner.food = 20.0
	world.step(1)
	assert_int(world.controller.seeker().occupied(room.id)).is_equal(1)
	var res: Dictionary = service.try_remove(table.id)
	assert_bool(bool(res["ok"])).is_false()
	assert_str(String(res["reason"])).is_equal("in_use")


func test_kitchen_seats_need_hearth_and_come_two_per_table_or_bench() -> void:
	var world: StaffWorld = _world()
	var room: PlacedRoom = world.add_room(&"cellar_kitchen", KITCHEN)
	var seeker: NeedSeeking = world.controller.seeker()
	world.place_furniture(room, &"trestle_table", Vector2i(10, 3))
	assert_int(seeker.slots(room)).is_equal(0) # no hearth built: zone does nothing
	world.place_furniture(room, &"hearth", Vector2i(10, 1))
	assert_int(seeker.slots(room)).is_equal(2)
	world.place_furniture(room, &"bench", Vector2i(10, 5))
	assert_int(seeker.slots(room)).is_equal(4)
	# The solid table is never sat in: its two seats are the free tiles beside it; the bench seats sit on it.
	assert_array(world.room_catalog.slot_cells(room)).contains_exactly([Vector2i(10, 4), Vector2i(10, 2), Vector2i(10, 5), Vector2i(11, 5)])


func test_removing_an_occupied_bed_is_blocked_until_the_runner_leaves() -> void:
	var world: StaffWorld = _world()
	var room: PlacedRoom = world.add_bunks(BUNKS, 1)
	var service: FurnitureService = _service(world)
	var bunk: PlacedFurniture = world.furniture.by_room(room.id)[0]
	var runner: StaffMember = world.hire(1)[0]
	runner.rest = 20.0
	world.step(1)
	assert_int(world.controller.seeker().occupied(room.id)).is_equal(1)
	var res: Dictionary = service.try_remove(bunk.id)
	assert_bool(bool(res["ok"])).is_false()
	assert_str(String(res["reason"])).is_equal("in_use")
	assert_object(world.furniture.get_item(bunk.id)).is_not_null()
	world.step(2000) # rested: Runner leaves the bed
	assert_int(world.controller.seeker().occupied(room.id)).is_equal(0)
	assert_bool(bool(service.try_remove(bunk.id)["ok"])).is_true()


func test_a_zone_with_two_bunks_has_four_beds_and_bunk_data_says_two() -> void:
	var world: StaffWorld = _world()
	var room: PlacedRoom = world.add_bunks(BUNKS, 2)
	assert_int(int(world.furniture_catalog.get_piece(&"bunk").adds["beds"])).is_equal(2)
	assert_int(world.controller.seeker().slots(room)).is_equal(4)
