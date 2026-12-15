class_name OilStore
extends RefCounted
## Lamp oil stock. Capacity is oil_capacity_per_tile times the tiles of all
## Lamp Cistern rooms in the registry, and follows room add/remove.
## Spec: design/m4-economy-and-needs.md section 5. Pure data (no nodes).

## Emitted after stock or capacity changed.
signal oil_changed(stock: float, capacity: float)

## Current stock, always within 0..capacity.
var stock: float = 0.0

var _config: EconomyConfig
var _registry: RoomRegistry
var _capacity: float = 0.0


## Binds to a registry; start stock is config.oil_start clamped to capacity.
func _init(config: EconomyConfig, registry: RoomRegistry) -> void:
	_config = config
	_registry = registry
	_capacity = _compute_capacity()
	stock = minf(config.oil_start, _capacity)
	registry.room_added.connect(_on_rooms_changed)
	registry.room_removed.connect(_on_rooms_changed)
	registry.room_completed.connect(_on_rooms_changed)


## Total oil capacity.
func capacity() -> float:
	return _capacity


## Adds oil; returns the amount actually stored (excess is not stored).
func add(amount: float) -> float:
	var stored: float = clampf(amount, 0.0, _capacity - stock)
	if stored > 0.0:
		stock += stored
		oil_changed.emit(stock, _capacity)
	return stored


## Removes oil; returns the amount actually removed (never below zero stock).
func drain(amount: float) -> float:
	var removed: float = clampf(amount, 0.0, stock)
	if removed > 0.0:
		stock -= removed
		oil_changed.emit(stock, _capacity)
	return removed


func _compute_capacity() -> float:
	var tiles: int = 0
	for room: PlacedRoom in _registry.complete_rooms_of_type(_config.cistern_room):
		tiles += room.rect.get_area()
	return tiles * _config.oil_capacity_per_tile


func _on_rooms_changed(_room: PlacedRoom) -> void:
	var new_capacity: float = _compute_capacity()
	if is_equal_approx(new_capacity, _capacity):
		return
	_capacity = new_capacity
	stock = minf(stock, _capacity)
	oil_changed.emit(stock, _capacity)
