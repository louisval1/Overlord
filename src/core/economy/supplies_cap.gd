class_name SuppliesCap
extends RefCounted
## Keeps Wallet.supplies_cap equal to base + per-tile * Fence's Hoard tiles.
## Spec: design/m4-economy-and-needs.md section 4.

var _config: EconomyConfig
var _registry: RoomRegistry
var _wallet: Wallet


## Binds the wallet to the registry and applies the cap immediately.
func _init(config: EconomyConfig, registry: RoomRegistry, wallet: Wallet) -> void:
	_config = config
	_registry = registry
	_wallet = wallet
	registry.room_added.connect(_on_rooms_changed)
	registry.room_removed.connect(_on_rooms_changed)
	registry.room_completed.connect(_on_rooms_changed)
	_apply()


## Current cap from the registry's Hoard tiles.
func compute() -> int:
	var tiles: int = 0
	for room: PlacedRoom in _registry.complete_rooms_of_type(_config.hoard_room):
		tiles += room.rect.get_area()
	return _config.supplies_cap_base + _config.supplies_cap_per_hoard_tile * tiles


func _apply() -> void:
	_wallet.set_supplies_cap(compute())


func _on_rooms_changed(_room: PlacedRoom) -> void:
	_apply()
