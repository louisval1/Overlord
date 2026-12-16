extends GdUnitTestSuite
## M4-S10: the top bar labels follow the wallet signals.

const TEXTS := {"texts": {"label_coin": "Coin  %d",
	"label_supplies": "Supplies  %d / %d", "controls_hint": "hint"}}

var _registry: RoomRegistry
var _wallet: Wallet
var _hud: Hud
var _catalog: RoomCatalog
var _kit: RoomsFixtures.FurnitureKit


func before_test() -> void:
	_registry = RoomRegistry.new()
	_wallet = Wallet.new(100, 5)
	_kit = RoomsFixtures.FurnitureKit.new()
	_catalog = _kit.rooms
	_hud = auto_free(Hud.new())
	add_child(_hud)
	_hud.setup(TEXTS)
	_hud.bind_wallet(_wallet)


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
