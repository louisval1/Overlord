extends GdUnitTestSuite
## GT-06: station jobs follow room completion and the Supplies cap.

var _board: JobBoard
var _registry: RoomRegistry
var _catalog: RoomCatalog
var _kit: RoomsFixtures.FurnitureKit
var _economy: EconomyConfig
var _wallet: Wallet
var _stations: StationService


func before_test() -> void:
	_board = JobBoard.new()
	_registry = RoomRegistry.new()
	_kit = RoomsFixtures.FurnitureKit.new()
	_catalog = _kit.rooms
	_economy = EconomyConfig.load_file()
	_wallet = Wallet.new(100, 0)
	_stations = StationService.new(_board, _registry, _catalog, _economy, _wallet)


func _jobs(type_id: StringName) -> int:
	var n: int = 0
	for job: Job in _board.with_status(Job.OPEN) + _board.with_status(Job.CLAIMED):
		if job.type_id == type_id:
			n += 1
	return n


## Hoard with a built chest (+1 station) and an appraisal cage (+1 station).
func _hoard(rect: Rect2i = Rect2i(10, 0, 3, 3)) -> PlacedRoom:
	var room: PlacedRoom = _registry.add_room(&"fences_hoard", rect, 0)
	_kit.place(room, &"chest_closed", rect.position)
	_kit.place(room, &"appraisal_cage", rect.position + Vector2i(1, 0))
	return room


func test_shipped_station_data() -> void:
	assert_str(String(_catalog.station_of(&"fences_hoard")["job_type"])).is_equal("sort_hoard")
	assert_bool(_catalog.station_of(&"bone_bunks").is_empty()).is_true()


func test_hoard_posts_sort_jobs_below_cap_and_stops_at_cap() -> void:
	_hoard()
	_wallet.set_supplies_cap(10)
	assert_int(_jobs(&"sort_hoard")).is_equal(2)
	_wallet.credit_supplies(100)
	assert_int(_jobs(&"sort_hoard")).is_equal(0)
	_wallet.spend_supplies(1)
	assert_int(_jobs(&"sort_hoard")).is_equal(2)


func test_sorting_has_low_priority_by_default() -> void:
	var config: JobsConfig = JobsConfig.load_file()
	var priorities := JobPriorities.new(config)
	assert_str(String(priorities.level_of(&"sort_hoard"))).is_equal("Low")
	assert_str(String(priorities.level_of(&"dig"))).is_equal("Normal")
