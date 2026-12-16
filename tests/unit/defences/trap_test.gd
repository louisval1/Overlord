extends GdUnitTestSuite
## M45-S04: trap placement rules, bell/net behaviour, refunds, crew immunity.

const MAP_TEXT := "bbbbbbbbbbbb\nb..........b\nbbbbbbbbbbbb\n"
const CORRIDOR := Vector2i(3, 1)

var _wallet: Wallet
var _rooms: RoomRegistry
var _traps: TrapRegistry
var _kit: Array = []


func _setup(funds: int = 500, supplies: int = 50) -> void:
	var map: MapData = RoomsFixtures.map_of(MAP_TEXT)
	var catalog := TrapCatalog.load_file()
	_wallet = Wallet.new(funds, supplies)
	_rooms = RoomRegistry.new()
	var rules := TrapRules.new(map, RoomsFixtures.tiles(), catalog, _rooms, null, null)
	_traps = TrapRegistry.new(catalog, rules, map, _wallet)


func _built(kind: StringName, cell: Vector2i) -> void:
	assert_bool(_traps.place(kind, cell)["ok"]).is_true()
	assert_bool(_traps.finish_build(cell)).is_true()


func test_bell_rings_per_crossing_with_rearm() -> void:
	_setup()
	_built(&"bell", CORRIDOR)
	var rings: Array[int] = []
	_traps.bell_rang.connect(func(_c: Vector2i, id: int, _s: float) -> void: rings.append(id))
	assert_str(_traps.on_cell_entered(1, CORRIDOR)).is_equal("rang")
	assert_str(_traps.on_cell_entered(2, CORRIDOR)).is_equal("") # re-arming
	_traps.advance(9.9)
	assert_str(_traps.on_cell_entered(2, CORRIDOR)).is_equal("")
	_traps.advance(0.2)
	assert_str(_traps.on_cell_entered(2, CORRIDOR)).is_equal("rang")
	assert_array(rings).is_equal([1, 2])


func test_unbuilt_trap_does_not_fire() -> void:
	_setup()
	assert_bool(_traps.place(&"net", CORRIDOR)["ok"]).is_true()
	assert_str(_traps.on_cell_entered(1, CORRIDOR)).is_equal("")


func test_net_fires_once_then_waits_for_reset() -> void:
	_setup()
	_built(&"net", CORRIDOR)
	var seconds: Array[float] = []
	_traps.net_fired.connect(func(_c: Vector2i, _id: int, s: float) -> void: seconds.append(s))
	assert_str(_traps.on_cell_entered(1, CORRIDOR)).is_equal("netted")
	assert_array(seconds).is_equal([8.0])
	assert_bool(_traps.is_sprung(CORRIDOR)).is_true()
	assert_str(_traps.on_cell_entered(2, CORRIDOR)).is_equal("")
	assert_bool(_traps.reset(CORRIDOR)).is_true()
	assert_str(_traps.on_cell_entered(2, CORRIDOR)).is_equal("netted")


func test_net_holds_eight_seconds_then_frees() -> void:
	var nav_map := "bbbbbbb\nb.....b\nbbbbbbb\n"
	var map: MapData = RoomsFixtures.map_of(nav_map)
	var nav := NavGrid.new(map, Walkability.new(map, GridFixtures.catalog(), RoomRegistry.new(), RoomsFixtures.rooms()))
	var barrier_catalog: BarrierCatalog = BarrierCatalog.load_file()
	var barriers := BarrierRegistry.new(barrier_catalog, null)
	var config := IntruderConfig.load_file()
	var combat := CombatConfig.load_file()
	var ctl := IntruderController.new(nav, barriers, BreachResolver.load_file(barrier_catalog), barrier_catalog, config, combat, CombatRng.new(1), 10)
	ctl.entrance = Vector2i(1, 1)
	var it: Intruder = ctl.spawn(&"burglar")
	assert_bool(ctl.net(it.id, Vector2i(2, 1), 8.0)).is_true()
	assert_bool(ctl.is_netted(it.id)).is_true()
	ctl.tick(79)
	assert_bool(ctl.is_netted(it.id)).is_true()
	ctl.tick(3)
	assert_bool(ctl.is_netted(it.id)).is_false()


func test_refunds_full_unbuilt_half_built() -> void:
	_setup(500, 50)
	assert_bool(_traps.place(&"net", CORRIDOR)["ok"]).is_true()
	assert_int(_wallet.funds).is_equal(460)
	assert_int(_wallet.supplies).is_equal(48)
	var r: Dictionary = _traps.remove(CORRIDOR)
	assert_int(_wallet.funds).is_equal(500)
	assert_int(_wallet.supplies).is_equal(50)
	assert_bool(r["ok"]).is_true()
	_built(&"net", CORRIDOR)
	_traps.remove(CORRIDOR)
	assert_int(_wallet.funds).is_equal(480)
	assert_int(_wallet.supplies).is_equal(49)


func test_refusals() -> void:
	_setup()
	assert_str(_traps.validate(&"bell", Vector2i(0, 0))["reason"]).is_equal("rock")
	assert_str(_traps.validate(&"bell", Vector2i(-1, 1))["reason"]).is_equal("out_of_map")
	assert_str(_traps.validate(&"bell", Vector2i(2, 0))["reason"]).is_equal("rock")
	assert_str(_traps.validate(&"spikes", CORRIDOR)["reason"]).is_equal("unknown_kind")
	var cc: StringName = RoomsFixtures.rooms().command_center_id()
	var map: MapData = RoomsFixtures.map_of(RoomsFixtures.OPEN_MAP)
	var service := ConstructionService.new(map, RoomsFixtures.tiles(), RoomsFixtures.rooms(), _rooms, Wallet.new(5000, 100), 0.5, 1.0)
	var rules := TrapRules.new(map, RoomsFixtures.tiles(), TrapCatalog.load_file(), _rooms)
	assert_bool(service.try_place(cc, RoomsFixtures.CC_RECT).ok).is_true()
	assert_str(rules.cell_reason(&"bell", Vector2i(1, 1))).is_equal("in_zone")
	assert_bool(_traps.place(&"bell", CORRIDOR)["ok"]).is_true()
	assert_str(_traps.place(&"net", CORRIDOR)["reason"]).is_equal("occupied")
	assert_int(_traps.cells().size()).is_equal(1)


func test_no_funds_refused_and_nothing_spent() -> void:
	_setup(10, 50)
	assert_str(_traps.place(&"net", CORRIDOR)["reason"]).is_equal("no_funds")
	assert_int(_wallet.funds).is_equal(10)


func test_crew_never_trigger() -> void:
	# Only IntruderController.cell_entered feeds on_cell_entered; crew movement has no path to it.
	var src: String = FileAccess.get_file_as_string("res://src/core/staff/staff_controller.gd")
	assert_bool(src.contains("on_cell_entered")).is_false()
	assert_bool(src.contains("TrapRegistry")).is_false()
