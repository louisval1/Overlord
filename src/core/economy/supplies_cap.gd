class_name SuppliesCap
extends RefCounted
## Keeps Wallet.supplies_cap equal to supplies_cap_base + the "supplies_cap" adds of
## BUILT furniture in complete Fence's Hoard zones with their required pieces built (Z5).
## Spec: design/m4-economy-and-needs.md section 4.

var _config: EconomyConfig
var _registry: RoomRegistry
var _wallet: Wallet
var _catalog: RoomCatalog


## Binds the wallet to the registry and applies the cap immediately.
func _init(config: EconomyConfig, registry: RoomRegistry, wallet: Wallet, catalog: RoomCatalog = null) -> void:
	_catalog = catalog
	_config = config
	_registry = registry
	_wallet = wallet
	registry.room_added.connect(_on_rooms_changed)
	registry.room_removed.connect(_on_rooms_changed)
	registry.room_completed.connect(_on_rooms_changed)
	registry.room_resized.connect(func(r: PlacedRoom, _old: Rect2i) -> void: _on_rooms_changed(r))
	if catalog != null:
		catalog.furniture_changed.connect(_apply)
	_apply()


## Current cap: base plus the Hoard furniture's supplies_cap.
func compute() -> int:
	var total: int = _config.supplies_cap_base
	if _catalog != null:
		for room: PlacedRoom in _registry.rooms():
			if room.is_complete() and (room.type_id == _config.hoard_room or room.type_id == &"hallway"):
				total += _catalog.furniture_sum(room, "supplies_cap") # chests in the Hoard, crates in a hallway
	return total


func _apply() -> void:
	_wallet.set_supplies_cap(compute())


func _on_rooms_changed(_room: PlacedRoom) -> void:
	_apply()
