extends GdUnitTestSuite
## A Tinker at a Survey Desk makes Research Points only while a project runs.

const FLOOR := "bbbbbbbbbbbbbbbbbbbb\nb..................b\nb..................b\nb..................b\nb..................b\nbbbbbbbbbbbbbbbbbbbb\n"
const CRYPT := Rect2i(10, 1, 4, 3)

var _world: StaffWorld
var _research: ResearchService


func _rig() -> void:
	_world = StaffWorld.new(FLOOR, Vector2i(2, 2))
	_world.enable_needs()
	var catalog: RoomCatalog = _world.room_catalog
	var crypt: PlacedRoom = _world.add_room(&"cartographers_crypt", CRYPT)
	_world.place_furniture(crypt, &"survey_desk", CRYPT.position)
	_research = ResearchService.load_file(catalog)
	var stations := StationService.new(_world.board, _world.registry, catalog, _world.economy, _world.wallet)
	stations.bind_research(_research)
	_world.controller.bind_stations(stations)


func _run(seconds: int) -> void:
	_world.controller.tick(seconds * _world.sim_config.ticks_per_second)


func test_no_points_without_a_running_project() -> void:
	_rig()
	var tinker: StaffMember = _world.hire(1)[0]
	tinker.role = &"tinker"
	_run(120)
	assert_float(_research.total_made()).is_equal(0.0)


func test_tinker_makes_points_for_the_running_project() -> void:
	_rig()
	var tinker: StaffMember = _world.hire(1)[0]
	tinker.role = &"tinker"
	_research.start(&"better_picks") # 30 RP: six 30 s shifts
	_run(400)
	assert_bool(_research.is_done(&"better_picks")).is_true()


func test_a_runner_does_not_research() -> void:
	_rig()
	_world.hire(1)
	_research.start(&"better_picks")
	_run(200)
	assert_float(_research.total_made()).is_equal(0.0)
