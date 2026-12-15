extends GdUnitTestSuite
## GT-02: the pure room-panel and tooltip text builder.

const TEXTS := {
	"room_state_lit": "State: Lit", "room_state_dark": "State: Dark (no oil)", "room_slots": "%s %d/%d in use",
	"room_oil_stock": "Oil stored: %d / %d", "room_oil_cap": "Holds %d oil per tile",
	"room_oil_inflow": "Refines %s oil per tile per day (%d Coin each)",
	"room_supplies_stock": "Supplies: %d / %d", "room_supplies_cap": "Raises the cap by %d per tile (+%d here)",
	"room_meal": "Each meal uses %d Supplies and takes %d s", "room_station_oil": "Tended by Runners: +%d oil per shift (costs %d Coin)",
	"room_station_supplies": "Sorted by Runners: +%d Supplies per shift (temporary)", "room_burn": "Burns %s oil per tile per day",
	"income_header": "Income", "income_dig": "Coin +%d per dug cell", "income_hour": "Coin +%d per hour",
	"income_wages": "Wages: %d per Runner at day change", "income_note": "note",
	"tip_coin": "In: +%d dug, +%d hour. Out: wages %d, oil %d",
	"room_cost": "Cost: %d Coin + %d Supplies per tile",
	"tip_oil": "In: %s, %d. Out: %s", "tip_supplies": "In: +%d. Out: %d. Cap %d + %d",
}

var _catalog: RoomCatalog
var _registry: RoomRegistry


func before_test() -> void:
	_catalog = RoomCatalog.load_file()
	_registry = RoomRegistry.new()


func _economy(overrides: Dictionary = {}) -> EconomyConfig:
	var data: Dictionary = DataFile.load_dict(EconomyConfig.PATH)
	data.merge(overrides, true)
	return EconomyConfig.from_dict(data)


func _panel(type_id: StringName, rect: Rect2i, ctx: Dictionary = {}, economy: EconomyConfig = null) -> Dictionary:
	var room: PlacedRoom = _registry.add_room(type_id, rect, 0)
	return RoomInfoText.room_panel(room, _catalog, economy if economy != null else _economy(), TEXTS, ctx)


func test_bunks_show_purpose_state_and_beds() -> void:
	var panel: Dictionary = _panel(&"bone_bunks", Rect2i(0, 0, 2, 3), {"occupied": 1, "slots": 3})
	var lines: PackedStringArray = panel["lines"]
	assert_str(panel["title"]).is_equal("Bone Bunks")
	assert_str(lines[0]).is_equal(_catalog.purpose(&"bone_bunks"))
	assert_array(lines).contains(["State: Lit", "Beds 1/3 in use"])


func test_dark_room_says_so() -> void:
	var room: PlacedRoom = _registry.add_room(&"bone_bunks", Rect2i(0, 0, 2, 3), 0)
	room.is_dark = true
	var panel: Dictionary = RoomInfoText.room_panel(room, _catalog, _economy(), TEXTS, {})
	assert_array(panel["lines"]).contains(["State: Dark (no oil)"])


func test_cistern_shows_stock_capacity_and_inflow() -> void:
	var panel: Dictionary = _panel(&"lamp_cistern", Rect2i(0, 0, 2, 2), {"oil_stock": 90.0, "oil_capacity": 200.0})
	assert_array(panel["lines"]).contains(["Oil stored: 90 / 200", "Holds 50 oil per tile"])


func test_cistern_inflow_line_hidden_at_zero_rate() -> void:
	var panel: Dictionary = _panel(&"lamp_cistern", Rect2i(0, 0, 2, 2), {}, _economy({"oil_inflow_per_tile_per_day": 0}))
	for line: String in panel["lines"]:
		assert_str(line).not_contains("Refines")


func test_hoard_and_kitchen_rates_come_from_data() -> void:
	var hoard: Dictionary = _panel(&"fences_hoard", Rect2i(0, 0, 2, 2), {"supplies": 30, "supplies_cap": 150})
	assert_array(hoard["lines"]).contains(["Supplies: 30 / 150", "Raises the cap by 25 per tile (+100 here)"])
	var kitchen: Dictionary = _panel(&"cellar_kitchen", Rect2i(5, 5, 3, 3), {"occupied": 0, "slots": 4, "eat_seconds": 10, "kitchen_room": &"cellar_kitchen"})
	assert_array(kitchen["lines"]).contains(["Seats 0/4 in use", "Each meal uses 1 Supplies and takes 10 s"])


func test_table_has_income_block_with_stub_numbers() -> void:
	var panel: Dictionary = _panel(&"guildmasters_table", Rect2i(0, 0, 3, 3), {"wage": 4},
		_economy({"stub_coin_per_dug_cell": 7, "stub_coin_per_hour": 9}))
	assert_array(panel["lines"]).contains(["Income", "Coin +7 per dug cell", "Coin +9 per hour", "Wages: 4 per Runner at day change"])


func test_non_table_has_no_income_block() -> void:
	assert_array(_panel(&"bone_bunks", Rect2i(0, 0, 2, 3))["lines"]).not_contains(["Income"])


func test_tooltips_use_the_economy_numbers() -> void:
	var economy: EconomyConfig = _economy({"stub_coin_per_dug_cell": 5, "stub_coin_per_hour": 6})
	var ctx := {"wage": 4, "mine_supplies": 10}
	assert_str(RoomInfoText.resource_tooltip("funds", economy, TEXTS, ctx)).is_equal("In: +5 dug, +6 hour. Out: wages 4, oil 1")
	assert_str(RoomInfoText.resource_tooltip("supplies", economy, TEXTS, ctx)).is_equal("In: +10. Out: 1. Cap 50 + 25")
	assert_str(RoomInfoText.resource_tooltip("oil", economy, TEXTS, ctx)).contains("Out: 0.5")
	assert_str(RoomInfoText.resource_tooltip("bogus", economy, TEXTS, ctx)).is_equal("")


func test_station_lines_come_from_station_data() -> void:
	var cistern: Dictionary = _panel(&"lamp_cistern", Rect2i(0, 0, 2, 2), {})
	assert_array(cistern["lines"]).contains(["Tended by Runners: +2 oil per shift (costs 1 Coin)"])
	var hoard: Dictionary = _panel(&"fences_hoard", Rect2i(0, 0, 2, 2), {})
	assert_array(hoard["lines"]).contains(["Sorted by Runners: +1 Supplies per shift (temporary)"])


func test_every_unlocked_room_has_a_size_rule_and_panel_shows_it() -> void:
	var texts: Dictionary = TEXTS.duplicate()
	texts["room_size_rule"] = "Bigger room: %s"
	for id: StringName in _catalog.unlocked_ids():
		var rule: String = RoomInfoText.size_rule(id, _catalog, _economy(), {"crew_per_table_tile": 3})
		assert_str(rule).is_not_empty()
		assert_bool("{" in rule).is_false()
		var room: PlacedRoom = _registry.add_room(id, Rect2i(0, 0, 3, 3), 0)
		var panel: Dictionary = RoomInfoText.room_panel(room, _catalog, _economy(), texts, {"crew_per_table_tile": 3})
		assert_array(panel["lines"]).contains(["Bigger room: " + rule])


func test_size_rule_numbers_come_from_data() -> void:
	var ctx := {"crew_per_table_tile": 3}
	assert_str(RoomInfoText.size_rule(&"bone_bunks", _catalog, _economy(), ctx)).is_equal("+1 bed per 2 tiles")
	assert_str(RoomInfoText.size_rule(&"guildmasters_table", _catalog, _economy(), ctx)).contains("Fixed size")
	assert_str(RoomInfoText.size_rule(&"lamp_cistern", _catalog, _economy(), ctx)).contains("+50 oil capacity per tile")
	assert_str(RoomInfoText.size_rule(&"fences_hoard", _catalog, _economy(), ctx)).contains("+25 Supplies cap per tile")
