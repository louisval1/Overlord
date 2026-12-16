class_name LampLight
extends RefCounted
## Lit-zone speed bonus from lamp furniture (design/zones-and-furniture.md,
## lamps). Each BUILT lamp unit (furniture `adds.lamps`) in a working zone adds
## economy.lamp_bonus_per_piece, capped at economy.lamp_bonus_cap ("lit +25%").
## No upkeep and no failure state: a zone without lamps simply gets no bonus,
## and nothing is ever slowed below normal speed. The bonus speeds station
## shifts, eating and sleeping in the zone.

var _config: EconomyConfig
var _registry: RoomRegistry
var _catalog: RoomCatalog


## Binds the economy numbers, the rooms and the catalog (which sums furniture adds).
func _init(config: EconomyConfig, registry: RoomRegistry, catalog: RoomCatalog) -> void:
	_config = config
	_registry = registry
	_catalog = catalog


## Bonus fraction for a lamp-unit count: units * per piece, clamped to the cap.
static func bonus_for_units(units: int, per_piece: float, cap: float) -> float:
	return clampf(float(maxi(units, 0)) * per_piece, 0.0, maxf(cap, 0.0))


## Bonus fraction of a room (0.0 when it has no built lamps or does not work).
func bonus(room: PlacedRoom) -> float:
	if room == null:
		return 0.0
	var base: float = bonus_for_units(_catalog.furniture_sum(room, "lamps"), _config.lamp_bonus_per_piece, _config.lamp_bonus_cap)
	return base * (1.0 + ResearchService.bonus(&"lamp_bonus")) # Lamp Oil Blends


## Speed multiplier (1.0 + bonus) of the room with this id; 1.0 when unknown.
func multiplier(room_id: int) -> float:
	return 1.0 + bonus(_registry.get_room(room_id))


## Speed multiplier of the room covering a cell; 1.0 outside rooms.
func multiplier_at(cell: Vector2i) -> float:
	return 1.0 + bonus(_registry.room_at(cell))
