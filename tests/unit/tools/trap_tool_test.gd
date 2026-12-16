extends GdUnitTestSuite
## TRAP tool (story M45-S04 player half): hotkey, placement, refusals, kind cycle, removal.

const MAP_TEXT := "bbbbbbbbbbbb\nb..........b\nb..........b\nbbbbbbbbbbbb\n"
const FREE := Vector2i(6, 1)
const IN_ZONE := Vector2i(2, 2)
const TEXTS := {"trap_refuse_in_zone": "Traps cannot go inside a zone", "trap_refuse_rock": "rock text"}

var _wallet: Wallet
var _traps: TrapRegistry
var _tools: ToolController
var _catalog: TrapCatalog


func before_test() -> void:
	var map: MapData = RoomsFixtures.map_of(MAP_TEXT)
	# Both kinds placeable here: the shipped data hides the bell for the thin slice.
	var data: Dictionary = DataFile.load_dict(TrapCatalog.PATH)
	for kind: Variant in (data["kinds"] as Dictionary):
		(data["kinds"][kind] as Dictionary).erase("placeable")
	_catalog = TrapCatalog.from_dict(data)
	_wallet = Wallet.new(500, 50)
	var rooms := RoomRegistry.new()
	rooms.add_room(&"bone_bunks", Rect2i(1, 2, 3, 1), 0, true)
	var rules := TrapRules.new(map, RoomsFixtures.tiles(), _catalog, rooms, null, null)
	_traps = TrapRegistry.new(_catalog, rules, map, _wallet)
	_tools = ToolController.new(map, RoomsFixtures.tiles())
	_tools.bind_traps(_traps, TEXTS)


func test_hotkey_action_is_i_and_enters_the_tool() -> void:
	InputSetup.ensure_actions()
	var keys: Array = []
	for ev: InputEvent in InputMap.action_get_events(&"tool_trap"):
		keys.append((ev as InputEventKey).physical_keycode)
	assert_array(keys).contains([KEY_I])
	_tools.set_tool(ToolController.Tool.TRAP)
	assert_int(_tools.current_tool()).is_equal(ToolController.Tool.TRAP)
	assert_str(_tools.trap_kind()).is_equal("bell")


func test_click_places_and_pays() -> void:
	_tools.set_tool(ToolController.Tool.TRAP)
	_tools.click(FREE)
	assert_bool(_traps.has_trap(FREE)).is_true()
	assert_int(_wallet.funds).is_equal(500 - _catalog.cost_coin(&"bell"))
	assert_int(_wallet.supplies).is_equal(50 - _catalog.cost_supplies(&"bell"))


func test_refusal_inside_a_zone_gives_text_and_pays_nothing() -> void:
	var seen: Array[String] = []
	_tools.action_failed.connect(func(t: String) -> void: seen.append(t))
	_tools.set_tool(ToolController.Tool.TRAP)
	_tools.click(IN_ZONE)
	assert_bool(_traps.has_trap(IN_ZONE)).is_false()
	assert_array(seen).is_equal(["Traps cannot go inside a zone"])
	assert_int(_wallet.funds).is_equal(500)


func test_hover_preview_reports_ok_and_refusal() -> void:
	var seen: Array = []
	_tools.trap_preview.connect(func(k: StringName, c: Vector2i, ok: bool, t: String) -> void: seen.append([k, c, ok, t]))
	_tools.set_tool(ToolController.Tool.TRAP)
	_tools.hover(FREE)
	assert_bool(seen.back()[2]).is_true()
	_tools.hover(IN_ZONE)
	assert_bool(seen.back()[2]).is_false()
	assert_str(seen.back()[3]).is_equal("Traps cannot go inside a zone")


func test_brackets_cycle_the_kind() -> void:
	_tools.set_tool(ToolController.Tool.TRAP)
	var first: StringName = _tools.trap_kind()
	_tools.cycle_tier(1)
	assert_str(_tools.trap_kind()).is_not_equal(first)
	_tools.cycle_tier(1)
	assert_str(_tools.trap_kind()).is_equal(first) # two kinds: wraps
	_tools.cycle_tier(-1)
	_tools.click(FREE)
	assert_str(_traps.kind_at(FREE)).is_equal(_tools.trap_kind())
	assert_str(_traps.kind_at(FREE)).is_equal("net")


func test_the_shipped_slice_offers_only_the_net_trap() -> void:
	var shipped: TrapCatalog = TrapCatalog.load_file()
	assert_array(shipped.placeable_kinds()).contains_exactly([&"net"])
	assert_int(shipped.kinds().size()).is_equal(2)
	var barriers: BarrierCatalog = BarrierCatalog.load_file()
	assert_array(barriers.placeable_tiers(&"door")).contains_exactly([&"normal"])
	assert_bool(barriers.has_tier(&"door", &"vault")).is_true()


func test_remove_tool_refunds_and_escape_leaves() -> void:
	_tools.set_tool(ToolController.Tool.TRAP)
	_tools.click(FREE)
	_tools.cancel()
	assert_int(_tools.current_tool()).is_equal(ToolController.Tool.SELECT)
	_tools.set_tool(ToolController.Tool.REMOVE)
	_tools.click(FREE)
	assert_bool(_traps.has_trap(FREE)).is_false()
	assert_int(_wallet.funds).is_equal(500) # unbuilt: 100 percent back
