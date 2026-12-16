extends GdUnitTestSuite
## M4.5 batch 2: placement rules (design/walls-and-doors.md 5), build jobs,
## Auto door timing, door panel model and edge maths.

const ROOM := "bbbbbbb\nb.....b\nb.....b\nb.....b\nbbbbbbb\n"
const WALL := &"brick_wall"

var _catalog: BarrierCatalog
var _reg: BarrierRegistry
var _wallet: Wallet
var _placer: BarrierPlacer


func _setup(funds: int = 500, supplies: int = 50) -> void:
	var map: MapData = MapLoader.parse(ROOM, GridFixtures.catalog())["map"]
	_catalog = BarrierCatalog.load_file()
	_wallet = Wallet.new(funds, supplies)
	_reg = BarrierRegistry.new(_catalog, _wallet)
	_placer = BarrierPlacer.new(map, GridFixtures.catalog(), _reg, _catalog, _wallet)


func test_wall_is_paid_up_front_and_is_a_foundation() -> void:
	_setup()
	var res: Dictionary = _placer.place(&"wall", WALL, Vector2i(2, 1), Vector2i(3, 1))
	assert_bool(res["ok"]).is_true()
	assert_int(_wallet.funds).is_equal(500 - _catalog.cost_coin(&"wall", WALL))
	assert_str(res["record"].state).is_equal(BarrierRecord.STATE_FOUNDATION)


func test_refusal_reasons() -> void:
	_setup()
	assert_str(_placer.validate(&"wall", WALL, Vector2i(0, 1), Vector2i(1, 1))["reason"]).is_equal(&"rock")
	assert_str(_placer.validate(&"wall", WALL, Vector2i(6, 1), Vector2i(7, 1))["reason"]).is_equal(&"out_of_map")
	_placer.place(&"wall", WALL, Vector2i(2, 1), Vector2i(3, 1))
	assert_str(_placer.validate(&"wall", WALL, Vector2i(3, 1), Vector2i(2, 1))["reason"]).is_equal(&"occupied")
	assert_str(_placer.validate(&"door", &"double", Vector2i(2, 2), Vector2i(3, 2))["reason"]).is_equal(&"unknown_tier")


func test_not_enough_funds_refuses_and_spends_nothing() -> void:
	_setup(0, 0)
	var res: Dictionary = _placer.place(&"wall", WALL, Vector2i(2, 1), Vector2i(3, 1))
	assert_bool(res["ok"]).is_false()
	assert_str(res["reason"]).is_equal(&"no_funds")
	assert_int(_reg.count()).is_equal(0)


func test_double_door_needs_two_free_parallel_edges() -> void:
	_setup()
	var apart: Dictionary = _placer.validate_double(&"double", Vector2i(2, 1), Vector2i(3, 1), Vector2i(2, 3), Vector2i(3, 3))
	assert_str(apart["reason"]).is_equal(&"double_needs_two")
	_placer.place(&"wall", WALL, Vector2i(2, 2), Vector2i(3, 2))
	var taken: Dictionary = _placer.validate_double(&"double", Vector2i(2, 1), Vector2i(3, 1), Vector2i(2, 2), Vector2i(3, 2))
	assert_str(taken["reason"]).is_equal(&"occupied")
	var ok: Dictionary = _placer.place_double(&"double", Vector2i(4, 1), Vector2i(5, 1), Vector2i(4, 2), Vector2i(5, 2))
	assert_bool(ok["ok"]).is_true()
	assert_int(_reg.count()).is_equal(3)


func test_remove_refunds_full_unbuilt_and_half_built() -> void:
	_setup()
	var cost: int = _catalog.cost_coin(&"wall", WALL)
	_placer.place(&"wall", WALL, Vector2i(2, 1), Vector2i(3, 1))
	assert_bool(_placer.remove_at(Vector2i(2, 1), Vector2i(3, 1))["ok"]).is_true()
	assert_int(_wallet.funds).is_equal(500)
	var built: Dictionary = _placer.place(&"wall", WALL, Vector2i(2, 1), Vector2i(3, 1))
	_reg.finish_build(built["record"].id)
	_placer.remove_at(Vector2i(2, 1), Vector2i(3, 1))
	assert_int(_wallet.funds).is_equal(500 - cost + floori(cost * 0.5))
	assert_str(_placer.remove_at(Vector2i(2, 1), Vector2i(3, 1))["reason"]).is_equal(&"no_barrier")


func test_foundation_posts_a_build_job_that_finishes_it() -> void:
	_setup()
	var board := JobBoard.new()
	var jobs := BarrierBuildJobs.new(board, _reg, _catalog)
	var rec: BarrierRecord = _placer.place(&"wall", WALL, Vector2i(2, 1), Vector2i(3, 1))["record"]
	assert_int(board.count(Job.OPEN)).is_equal(1)
	assert_that(board.with_status(Job.OPEN)[0].cell).is_equal(Vector2i(2, 1))
	assert_bool(jobs.complete_at(Vector2i(2, 1))).is_true()
	assert_bool(rec.built).is_true()
	assert_str(rec.state).is_equal(BarrierRecord.STATE_CLOSED)
	assert_bool(jobs.complete_at(Vector2i(2, 1))).is_false()


func test_removing_a_foundation_cancels_its_job() -> void:
	_setup()
	var board := JobBoard.new()
	BarrierBuildJobs.new(board, _reg, _catalog)
	var rec: BarrierRecord = _placer.place(&"wall", WALL, Vector2i(2, 1), Vector2i(3, 1))["record"]
	_reg.remove(rec.id)
	assert_int(board.count(Job.OPEN)).is_equal(0)


func test_auto_door_opens_on_passage_and_closes_after_the_delay() -> void:
	_setup()
	var control := DoorControl.new(_reg, _catalog, 10)
	var door: BarrierRecord = _reg.add(Vector2i(2, 1), Vector2i(3, 1), &"door", &"normal", true)
	assert_str(door.state).is_equal(BarrierRecord.STATE_CLOSED)
	assert_bool(control.notify_passage(door.id, &"runner")).is_true()
	assert_str(door.state).is_equal(BarrierRecord.STATE_OPEN)
	var ticks: int = ceili(_catalog.control("auto_close_seconds") * 10.0)
	control.advance_ticks(ticks - 1)
	assert_str(door.state).is_equal(BarrierRecord.STATE_OPEN)
	control.advance_ticks(1)
	assert_str(door.state).is_equal(BarrierRecord.STATE_CLOSED)


func test_door_panel_model_actions() -> void:
	_setup()
	var control := DoorControl.new(_reg, _catalog, 10)
	var door: BarrierRecord = _reg.add(Vector2i(2, 1), Vector2i(3, 1), &"door", &"normal", true)
	var model := DoorPanelModel.new(_reg, control, _catalog, {"door_tier_normal": "Normal door"})
	assert_bool(model.is_valid()).is_false()
	model.select(door.id)
	assert_str(model.title()).is_equal("Normal door")
	assert_int(model.modes().size()).is_equal(_catalog.allowed_modes(&"normal").size())
	assert_bool(model.set_mode(BarrierRecord.MODE_LOCKED)).is_true()
	assert_str(door.mode).is_equal(BarrierRecord.MODE_LOCKED)
	assert_bool(model.cycle_to_auto()).is_true()
	assert_str(door.mode).is_equal(BarrierRecord.MODE_AUTO)
	assert_bool(model.set_role(&"runner", false)).is_true()
	assert_bool(door.roles.has(&"runner")).is_false()
	model.set_role(&"runner", true)
	assert_bool(door.roles.has(&"runner")).is_true()
	model.set_crew_may_unbar(true)
	assert_bool(model.crew_may_unbar()).is_true()
	_reg.apply_damage(door.id, 9999)
	assert_bool(model.set_mode(BarrierRecord.MODE_LOCKED)).is_false()
	var refund: Dictionary = model.remove()
	assert_int(_reg.count()).is_equal(0)
	assert_bool(refund.has("coin")).is_true()
	assert_bool(model.is_valid()).is_false()


func test_edge_math_lines_and_picking() -> void:
	assert_that(EdgeMath.cell_b(Vector3i(3, 4, 0))).is_equal(Vector2i(4, 4))
	assert_that(EdgeMath.cell_b(Vector3i(3, 4, 1))).is_equal(Vector2i(3, 5))
	assert_that(EdgeMath.from_cells(Vector2i(4, 4), Vector2i(3, 4))).is_equal(Vector3i(3, 4, 0))
	assert_int(EdgeMath.line(Vector3i(3, 2, 0), Vector3i(9, 5, 0)).size()).is_equal(4)
	assert_that(EdgeMath.nearest(3.95, 4.5)["edge"]).is_equal(Vector3i(3, 4, 0))
	assert_that(EdgeMath.nearest(3.5, 4.02)["edge"]).is_equal(Vector3i(3, 3, 1))
