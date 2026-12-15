extends GdUnitTestSuite
## FURNITURE tool and REMOVE-furniture-first logic
## (design/zones-and-furniture.md sections 2-3).

const BUNKS := &"bone_bunks"

var _rooms: RoomRegistry
var _reg: FurnitureRegistry
var _wallet: Wallet
var _tools: ToolController
var _room: PlacedRoom


func before_test() -> void:
	var map: MapData = RoomsFixtures.map_of("......\n......\n......\n......\n......\n")
	_rooms = RoomRegistry.new()
	_reg = FurnitureRegistry.new()
	_wallet = Wallet.new(1000, 100)
	var cons := ConstructionService.new(map, RoomsFixtures.tiles(), RoomsFixtures.rooms(), _rooms, _wallet, 0.5)
	var fcat: FurnitureCatalog = FurnitureCatalog.load_file()
	var fsvc := FurnitureService.new(fcat, _reg, _rooms, _wallet, 0.5, 1.0)
	_tools = ToolController.new(map, RoomsFixtures.tiles(), null, cons, fsvc, _reg)
	_room = _rooms.add_room(BUNKS, Rect2i(1, 1, 3, 3), 0, true)


func _previews() -> Array:
	var seen: Array = []
	_tools.furniture_preview.connect(func(id: StringName, o: Vector2i, r: int, res: FurnitureResult) -> void: seen.append([id, o, r, res]))
	return seen


func test_preview_ok_and_rotation_footprint() -> void:
	var seen: Array = _previews()
	_tools.select_piece(&"bunk")
	_tools.hover(Vector2i(1, 1))
	assert_bool((seen.back()[3] as FurnitureResult).ok).is_true()
	# 1x2 at (3,3) leaves the 3x3 zone; rotated it is 2x1 and still leaves (x 3..4)
	_tools.hover(Vector2i(3, 2))
	assert_bool((seen.back()[3] as FurnitureResult).ok).is_true()
	_tools.rotate_piece()
	assert_int(_tools.rotation()).is_equal(1)
	assert_str(String((seen.back()[3] as FurnitureResult).reason)).is_equal("out_of_zone")
	_tools.hover(Vector2i(2, 3))
	assert_bool((seen.back()[3] as FurnitureResult).ok).is_true()
	for i: int in 3:
		_tools.rotate_piece()
	assert_int(_tools.rotation()).is_equal(0)


func test_preview_reasons() -> void:
	var seen: Array = _previews()
	_tools.select_piece(&"bunk")
	_tools.hover(Vector2i(5, 4))
	assert_str(String((seen.back()[3] as FurnitureResult).reason)).is_equal("not_in_zone_type")
	_tools.hover(Vector2i(3, 3))
	assert_str(String((seen.back()[3] as FurnitureResult).reason)).is_equal("out_of_zone")
	_tools.click(Vector2i(1, 1))
	_tools.hover(Vector2i(1, 2))
	assert_str(String((seen.back()[3] as FurnitureResult).reason)).is_equal("overlap")


func test_click_places_spends_and_emits() -> void:
	var placed: Array = []
	_tools.furniture_placed.connect(func(p: PlacedFurniture) -> void: placed.append(p))
	_tools.select_piece(&"bunk")
	var before_coin: int = _wallet.funds
	_tools.click(Vector2i(1, 1))
	assert_int(placed.size()).is_equal(1)
	assert_int(_wallet.funds).is_equal(before_coin - 20)
	assert_object(_reg.at_cell(Vector2i(1, 2))).is_not_null()


func test_click_refused_outside_zone() -> void:
	var texts: Array = []
	_tools.placement_refused.connect(func(t: String) -> void: texts.append(t))
	_tools.select_piece(&"bunk")
	_tools.click(Vector2i(5, 4))
	assert_int(texts.size()).is_equal(1)
	assert_str(texts[0]).is_equal(FurnitureCatalog.load_file().reason_text(&"not_in_zone_type"))
	assert_int(_reg.all().size()).is_equal(0)


func test_cancel_and_tool_change_clear_preview() -> void:
	var cleared: Array = []
	_tools.furniture_preview_cleared.connect(func() -> void: cleared.append(true))
	_tools.select_piece(&"bunk")
	var n: int = cleared.size()
	_tools.cancel()
	assert_str(String(_tools.piece())).is_equal("")
	assert_int(cleared.size()).is_greater(n)
	_tools.select_piece(&"bunk")
	n = cleared.size()
	_tools.set_tool(ToolController.Tool.SELECT)
	assert_int(cleared.size()).is_greater(n)


func test_inert_without_furniture_wiring() -> void:
	var map: MapData = RoomsFixtures.map_of("..\n..\n")
	var tools := ToolController.new(map, RoomsFixtures.tiles())
	tools.select_piece(&"bunk")
	assert_int(tools.current_tool()).is_equal(ToolController.Tool.SELECT)


func test_remove_tool_removes_furniture_before_room() -> void:
	_tools.select_piece(&"bunk")
	_tools.click(Vector2i(1, 1))
	_tools.set_tool(ToolController.Tool.REMOVE)
	_tools.click(Vector2i(1, 1))
	assert_int(_reg.all().size()).is_equal(0)
	assert_object(_rooms.room_at(Vector2i(1, 1))).is_not_null()
	_tools.click(Vector2i(1, 1))
	assert_object(_rooms.room_at(Vector2i(1, 1))).is_null()


func test_remove_blocked_piece_reports_reason() -> void:
	_tools.select_piece(&"bunk")
	_tools.click(Vector2i(1, 1))
	_tools._furniture_service.removal_blocker = func(_i: PlacedFurniture) -> bool: return true
	var texts: Array = []
	_tools.action_failed.connect(func(t: String) -> void: texts.append(t))
	_tools.set_tool(ToolController.Tool.REMOVE)
	_tools.click(Vector2i(1, 1))
	assert_int(texts.size()).is_equal(1)
	assert_int(_reg.all().size()).is_equal(1)
