extends GdUnitTestSuite
## GT-07: Runners tend the Cistern and sort the Hoard when nothing else is
## open, then go idle at cap; dig outranks tending.

const FLOOR := "bbbbbbbbbbbbbbbbbbbb\nb..................b\nb..................b\nb..................b\nb...............s..b\nbbbbbbbbbbbbbbbbbbbb\n"
const CISTERN := Rect2i(8, 1, 3, 2)
const HOARD := Rect2i(12, 1, 3, 2)

var _world: StaffWorld
var _oil: OilStore
var _stations: StationService


func _rig() -> void:
	_world = StaffWorld.new(FLOOR, Vector2i(2, 2))
	_world.wallet.credit(1000)
	var catalog: RoomCatalog = RoomCatalog.load_file()
	catalog.bind_furniture(_world.furniture, _world.furniture_catalog)
	var cistern: PlacedRoom = _world.add_room(&"lamp_cistern", CISTERN)
	_world.place_furniture(cistern, &"oil_tank", CISTERN.position) # +200 oil, 1 station
	_world.place_furniture(cistern, &"hand_pump", CISTERN.position + Vector2i(2, 0)) # +1 station
	var hoard: PlacedRoom = _world.add_room(&"fences_hoard", HOARD)
	_world.place_furniture(hoard, &"chest_closed", HOARD.position) # 1 station
	_world.place_furniture(hoard, &"appraisal_cage", HOARD.position + Vector2i(1, 0)) # +1 station
	var economy: EconomyConfig = EconomyConfig.load_file()
	_oil = OilStore.new(economy, _world.registry, catalog)
	_oil.drain(_oil.stock)
	_oil.add(_oil.capacity() - 6.0) # 3 shifts from full
	_world.wallet.set_supplies_cap(3)
	_world.wallet.supplies = 1 # 2 shifts from the cap
	_stations = StationService.new(_world.board, _world.registry, catalog, economy, _oil, _world.wallet)
	_world.controller.bind_stations(_stations)


func _run(seconds: int) -> void:
	_world.controller.tick(seconds * _world.sim_config.ticks_per_second)


func test_two_runners_fill_oil_and_supplies_then_go_idle() -> void:
	_rig()
	_world.hire(2)
	var funds_before: int = _world.wallet.funds
	_run(200)
	assert_float(_oil.stock).is_equal(_oil.capacity())
	assert_int(_world.wallet.supplies).is_equal(3)
	assert_int(_world.wallet.funds).is_equal(funds_before - 6) # 6 oil at 1 Coin
	assert_int(_world.board.count(Job.OPEN) + _world.board.count(Job.CLAIMED)).is_equal(0)
	for member: StaffMember in _world.roster.members():
		assert_str(String(member.state)).is_equal("idle")


func test_dig_job_outranks_tending() -> void:
	_rig()
	_world.hire(1)
	var digs: Array[Job] = _world.designate([Vector2i(16, 4)] as Array[Vector2i])
	assert_int(digs.size()).is_equal(1)
	_run(1)
	var runner: StaffMember = _world.roster.members()[0]
	assert_int(runner.job_id).is_equal(digs[0].id)
	_run(60)
	assert_str(String(_world.map.get_kind(Vector2i(16, 4)))).is_equal("floor")
