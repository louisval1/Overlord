extends GdUnitTestSuite
## GT-06: station jobs follow room completion and store levels.

var _board: JobBoard
var _registry: RoomRegistry
var _catalog: RoomCatalog
var _kit: RoomsFixtures.FurnitureKit
var _economy: EconomyConfig
var _wallet: Wallet
var _oil: OilStore
var _stations: StationService


func before_test() -> void:
	_board = JobBoard.new()
	_registry = RoomRegistry.new()
	_kit = RoomsFixtures.FurnitureKit.new()
	_catalog = _kit.rooms
	_economy = EconomyConfig.load_file()
	_wallet = Wallet.new(100, 0)
	_oil = OilStore.new(_economy, _registry, _catalog)
	_stations = StationService.new(_board, _registry, _catalog, _economy, _oil, _wallet)


func _jobs(type_id: StringName) -> int:
	var n: int = 0
	for job: Job in _board.with_status(Job.OPEN) + _board.with_status(Job.CLAIMED):
		if job.type_id == type_id:
			n += 1
	return n


## Cistern with a built tank (+1 station) and a hand pump (+1 station): 2 stations.
func _cistern(rect: Rect2i = Rect2i(0, 0, 3, 3), built: bool = true) -> PlacedRoom:
	var room: PlacedRoom = _registry.add_room(&"lamp_cistern", rect, 0, built)
	_kit.place(room, &"oil_tank", rect.position)
	_kit.place(room, &"hand_pump", rect.position + Vector2i(2, 0))
	return room


## Hoard with a built chest (+1 station) and an appraisal cage (+1 station).
func _hoard(rect: Rect2i = Rect2i(10, 0, 3, 3)) -> PlacedRoom:
	var room: PlacedRoom = _registry.add_room(&"fences_hoard", rect, 0)
	_kit.place(room, &"chest_closed", rect.position)
	_kit.place(room, &"appraisal_cage", rect.position + Vector2i(1, 0))
	return room


func test_shipped_station_data() -> void:
	var cistern: Dictionary = _catalog.station_of(&"lamp_cistern")
	assert_str(String(cistern["job_type"])).is_equal("tend_cistern")
	assert_int(int(cistern["yield_per_shift"])).is_equal(2)
	assert_float(float(cistern["shift_seconds"])).is_equal(30.0)
	assert_str(String(_catalog.station_of(&"fences_hoard")["job_type"])).is_equal("sort_hoard")
	assert_bool(_catalog.station_of(&"bone_bunks").is_empty()).is_true()


func test_built_cistern_posts_one_job_per_station_at_the_piece_cell() -> void:
	_cistern()
	_oil.drain(_oil.stock)
	_stations.refresh()
	assert_int(_jobs(&"tend_cistern")).is_equal(2)
	var job: Job = _board.active_job_at(Vector2i(0, 0))
	assert_bool(job.floor_work).is_true()
	assert_float(job.work_seconds).is_equal(30.0)


func test_foundation_posts_nothing_until_completed() -> void:
	var room: PlacedRoom = _cistern(Rect2i(0, 0, 3, 3), false)
	assert_int(_jobs(&"tend_cistern")).is_equal(0)
	room.build_all()
	assert_int(_jobs(&"tend_cistern")).is_equal(2)


func test_no_jobs_at_oil_capacity() -> void:
	_cistern()
	_oil.add(1000.0)
	_stations.refresh()
	assert_int(_jobs(&"tend_cistern")).is_equal(0)


func test_no_jobs_when_coin_below_oil_cost_and_they_return_with_coin() -> void:
	_cistern()
	_oil.drain(_oil.stock)
	_wallet.spend(_wallet.funds)
	_stations.refresh()
	assert_int(_jobs(&"tend_cistern")).is_equal(0)
	_wallet.credit(100)
	assert_int(_jobs(&"tend_cistern")).is_equal(2)


func test_jobs_return_when_stock_drops() -> void:
	_cistern()
	_oil.add(1000.0)
	assert_int(_jobs(&"tend_cistern")).is_equal(0)
	_oil.drain(10.0)
	assert_int(_jobs(&"tend_cistern")).is_equal(2)


func test_zone_without_its_required_piece_posts_no_jobs() -> void:
	var room: PlacedRoom = _registry.add_room(&"lamp_cistern", Rect2i(0, 0, 3, 3), 0)
	_kit.place(room, &"hand_pump", Vector2i(2, 0)) # a pump needs a tank; zone does nothing
	_oil.drain(_oil.stock)
	_stations.refresh()
	assert_int(_jobs(&"tend_cistern")).is_equal(0)


func test_removing_a_station_piece_withdraws_its_job() -> void:
	_cistern()
	_oil.drain(_oil.stock)
	_stations.refresh()
	assert_int(_jobs(&"tend_cistern")).is_equal(2)
	var pump: PlacedFurniture = _kit.furniture.at_cell(Vector2i(2, 0))
	_kit.furniture.remove(pump.id)
	assert_int(_jobs(&"tend_cistern")).is_equal(1)
	assert_object(_board.active_job_at(Vector2i(2, 0))).is_null()


func test_hoard_posts_sort_jobs_below_cap_and_stops_at_cap() -> void:
	_hoard()
	_wallet.set_supplies_cap(10)
	assert_int(_jobs(&"sort_hoard")).is_equal(2)
	_wallet.credit_supplies(100)
	assert_int(_jobs(&"sort_hoard")).is_equal(0)
	_wallet.spend_supplies(1)
	assert_int(_jobs(&"sort_hoard")).is_equal(2)


func test_removing_room_cancels_station_jobs() -> void:
	var room: PlacedRoom = _cistern()
	_oil.drain(_oil.stock)
	_stations.refresh()
	_board.claim(_board.active_job_at(Vector2i(0, 0)).id, 1)
	_registry.remove_room(room.id)
	assert_int(_jobs(&"tend_cistern")).is_equal(0)


func test_apply_shift_buys_oil_with_coin_and_clamps() -> void:
	_cistern()
	_oil.drain(_oil.stock)
	var job: Job = _board.active_job_at(Vector2i(0, 0))
	_board.claim(job.id, 1)
	_board.complete(job.id)
	_stations.apply_shift(job)
	assert_float(_oil.stock).is_equal(2.0)
	assert_int(_wallet.funds).is_equal(100 - 2 * _economy.oil_price)
	assert_int(_jobs(&"tend_cistern")).is_equal(2) # reposted


func test_tending_has_low_priority_by_default() -> void:
	var config: JobsConfig = JobsConfig.load_file()
	var priorities := JobPriorities.new(config)
	assert_str(String(priorities.level_of(&"tend_cistern"))).is_equal("Low")
	assert_str(String(priorities.level_of(&"sort_hoard"))).is_equal("Low")
	assert_str(String(priorities.level_of(&"dig"))).is_equal("Normal")
