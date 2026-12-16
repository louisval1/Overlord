extends GdUnitTestSuite
## Player-ordered repair of broken walls and doors (panel model + RepairJobs).

var _catalog: BarrierCatalog
var _wallet: Wallet
var _reg: BarrierRegistry
var _board: JobBoard
var _repairs: RepairJobs
var _model: DoorPanelModel


func _setup(coin: int) -> void:
	_catalog = BarrierCatalog.load_file()
	_wallet = Wallet.new(coin, 50)
	_reg = BarrierRegistry.new(_catalog, _wallet)
	_board = JobBoard.new()
	_repairs = RepairJobs.new(_board, _reg, _catalog, _wallet)
	_model = DoorPanelModel.new(_reg, DoorControl.new(_reg, _catalog, 10), _catalog,
		{"wall_tier_brick_wall": "Brick wall"})
	_model.bind_repairs(_repairs)


func _break(rec: BarrierRecord) -> void:
	_reg.apply_damage(rec.id, 100000)


func test_a_wall_can_be_selected_and_repaired_by_order() -> void:
	_setup(1000)
	var wall: BarrierRecord = _reg.add(Vector2i(2, 1), Vector2i(3, 1), &"wall", &"brick_wall", true)
	_wallet.spend(_wallet.funds)
	_wallet.spend_supplies(_wallet.supplies) # nothing left, so the automatic repair waits
	_model.select(wall.id)
	assert_bool(_model.is_valid()).is_true()
	assert_bool(_model.is_door()).is_false()
	assert_bool(_model.needs_repair()).is_false()
	_break(wall)
	assert_bool(_model.needs_repair()).is_true()
	assert_str(_repairs.status_of(wall.id)).is_equal("waiting")
	assert_str(_model.repair_status_text()).is_not_empty()
	_wallet.credit(1000)
	assert_bool(_model.request_repair()).is_true()
	assert_str(_repairs.status_of(wall.id)).is_equal("queued")
	assert_int(_board.with_status(Job.OPEN).size()).is_equal(1)


func test_a_broken_door_repair_can_be_ordered_and_finishes() -> void:
	_setup(1000)
	var door: BarrierRecord = _reg.add(Vector2i(2, 1), Vector2i(3, 1), &"door", &"normal", true)
	_model.select(door.id)
	_break(door)
	assert_bool(_model.needs_repair()).is_true()
	assert_str(_model.repair_text()).contains("Coin")
	var job: Job = _board.with_status(Job.OPEN)[0]
	_board.claim(job.id, 1)
	_board.complete(job.id)
	assert_bool(_model.needs_repair()).is_false()
	assert_int(door.hp).is_greater(0)


func test_a_healthy_barrier_has_nothing_to_repair() -> void:
	_setup(1000)
	var wall: BarrierRecord = _reg.add(Vector2i(2, 1), Vector2i(3, 1), &"wall", &"brick_wall", true)
	_model.select(wall.id)
	assert_bool(_model.request_repair()).is_false()
