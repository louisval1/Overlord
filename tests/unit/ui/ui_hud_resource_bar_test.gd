extends GdUnitTestSuite
## M4-S10: the top bar labels follow the wallet, oil store and lamp-oil signals;
## dark rooms tint toward soot.

const TEXTS := {"texts": {"label_coin": "Coin  %d", "label_oil": "Lamp oil  %d / %d", "label_dark": "%d dark",
	"label_supplies": "Supplies  %d / %d", "controls_hint": "hint"}}
const ECONOMY_JSON := """{"start_funds": 100, "start_supplies": 5, "oil_start": 80,
	"oil_inflow_per_tile_per_day": 0, "oil_burn_per_lit_tile_per_day": 24, "oil_price": 1, "dark_work_mult": 0.5,
	"supplies_cap_base": 10}"""

var _registry: RoomRegistry
var _store: OilStore
var _lamp: LampOil
var _wallet: Wallet
var _hud: Hud
var _catalog: RoomCatalog
var _kit: RoomsFixtures.FurnitureKit


func before_test() -> void:
	_registry = RoomRegistry.new()
	_wallet = Wallet.new(100, 5)
	var config: EconomyConfig = EconomyConfig.load_file()
	_kit = RoomsFixtures.FurnitureKit.new()
	_catalog = _kit.rooms
	_store = OilStore.new(config, _registry, _catalog)
	_lamp = LampOil.new(config, _registry, _catalog, _store, _wallet)
	_hud = auto_free(Hud.new())
	add_child(_hud)
	_hud.setup(TEXTS)
	_hud.bind_wallet(_wallet)
	_hud.bind_oil(_store, _lamp)


func _room(type_id: StringName, rect: Rect2i) -> PlacedRoom:
	return _registry.add_room(type_id, rect, 0)


func test_coin_label_follows_funds_signal() -> void:
	assert_str(_hud.resource_text("funds")).is_equal("Coin  100")
	_wallet.spend(30)
	assert_str(_hud.resource_text("funds")).is_equal("Coin  70")


func test_supplies_label_follows_supplies_and_cap_changes() -> void:
	_wallet.set_supplies_cap(20)
	assert_str(_hud.resource_text("supplies")).is_equal("Supplies  5 / 20")
	_wallet.credit_supplies(100)
	assert_str(_hud.resource_text("supplies")).is_equal("Supplies  20 / 20")
	_wallet.spend_supplies(1)
	assert_str(_hud.resource_text("supplies")).is_equal("Supplies  19 / 20")


func test_oil_label_follows_store_and_shows_dark_count_in_red() -> void:
	_kit.place(_room(&"lamp_cistern", Rect2i(0, 0, 2, 2)), &"oil_tank", Vector2i(0, 0))
	var label: Label = _hud.get_node("Root/TopBar").find_child("Resource_oil", true, false)
	assert_str(_hud.resource_text("oil")).contains("/ 200")
	assert_str(_hud.resource_text("oil")).not_contains("dark")
	_wallet.spend(_wallet.funds) # no coin: no inflow
	_store.drain(_store.stock)
	var kitchen := _room(&"cellar_kitchen", Rect2i(4, 0, 3, 3))
	_lamp.hourly_tick()
	assert_bool(kitchen.is_dark).is_true()
	assert_str(_hud.resource_text("oil")).contains("dark")
	assert_object(label.get_theme_color("font_color")).is_equal(UiPalette.SIGNAL_RED)
	_store.add(200.0)
	_lamp.hourly_tick()
	assert_bool(kitchen.is_dark).is_false()
	assert_str(_hud.resource_text("oil")).not_contains("dark")
	assert_object(label.get_theme_color("font_color")).is_equal(UiPalette.TEXT)


func test_dark_rooms_tint_toward_soot_and_relight_restores() -> void:
	var view: MapView = auto_free(MapView.new())
	add_child(view)
	var tiles := TileCatalog.load_file("res://assets/data/tiles.json")
	view.build(MapLoader.parse("bbbbbbbbbb\nbbbbbbbbbb\n", tiles)["map"], tiles, UiPalette.TEAL, UiPalette.AMBER)
	view.bind_rooms(_registry, _catalog)
	view.bind_dark(_lamp, 0.85)
	var room := _room(&"cellar_kitchen", Rect2i(4, 0, 3, 3))
	var base: Color = _catalog.color_of(&"cellar_kitchen")
	assert_object(view.room_slab_color(room.id)).is_equal(base)
	room.is_dark = true
	_lamp.room_darkened.emit(room)
	assert_float(view.room_slab_color(room.id).get_luminance()).is_less(base.get_luminance() * 0.3)
	room.is_dark = false
	_lamp.room_relit.emit(room)
	assert_object(view.room_slab_color(room.id)).is_equal(base)
