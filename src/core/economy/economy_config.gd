class_name EconomyConfig
extends RefCounted
## Typed view of assets/data/economy.json (spec: design/m4-economy-and-needs.md
## sections 3-5). A missing or malformed value logs an error and keeps its
## default below, so a bad file never leaves the economy unusable.

const PATH := "res://assets/data/economy.json"

## Funds (Coin) the player starts with.
var start_funds: int = 0
## Fraction of a room's cost refunded on removal (0..1).
var refund_rate: float = 0.0
## Fraction of the price refunded when an unfinished room (foundation) is removed.
var unfinished_refund_rate: float = 1.0
## Supplies the player starts with.
var start_supplies: int = 30
## Supplies cap with no Hoard.
var supplies_cap_base: int = 50
## Extra Supplies cap per Hoard tile.
var supplies_cap_per_hoard_tile: int = 25
## Room type whose tiles raise the Supplies cap.
var hoard_room: StringName = &"fences_hoard"
## Supplies one meal costs.
var meal_supplies: int = 1
## Room type whose tiles hold lamp oil.
var cistern_room: StringName = &"lamp_cistern"
## Lamp oil stock at the start (clamped to capacity).
var oil_start: float = 100.0
## Oil capacity per Cistern tile.
var oil_capacity_per_tile: float = 50.0
## Oil bought per Cistern tile per day.
var oil_inflow_per_tile_per_day: float = 20.0
## Oil burned per lit room tile per day.
var oil_burn_per_lit_tile_per_day: float = 0.5
## Coin per oil bought.
var oil_price: int = 1
## Work speed multiplier in a dark room.
var dark_work_mult: float = 0.5

## Supplies credited when a Runner finishes digging soft rock.
var supplies_per_soft_rock: int = 1
## Supplies credited when a Runner finishes digging hard rock.
var supplies_per_hard_rock: int = 2

## TEMPORARY (removed when M7 supply runs land): Coin paid per cell a Runner digs.
var stub_coin_per_dug_cell: int = 3
## TEMPORARY (removed when M7 supply runs land): guild tithe in Coin per in-game hour.
var stub_coin_per_hour: int = 4


## Loads the config; bad or missing data falls back to defaults with an error.
static func load_file(path: String = PATH) -> EconomyConfig:
	return from_dict(DataFile.load_dict(path), path)


## Builds a config from a parsed dictionary (used by load_file and tests).
static func from_dict(data: Dictionary, source: String = PATH) -> EconomyConfig:
	var c := EconomyConfig.new()
	c.start_funds = _int(data, "start_funds", 0, 0, source)
	c.refund_rate = clampf(_num(data, "refund_rate", 0.0, 0.0, source), 0.0, 1.0)
	var unfinished: Variant = data.get("unfinished_refund_rate", null)
	if typeof(unfinished) == TYPE_INT or typeof(unfinished) == TYPE_FLOAT:
		c.unfinished_refund_rate = clampf(float(unfinished), 0.0, 1.0)
	c.start_supplies = _int(data, "start_supplies", c.start_supplies, 0, source)
	c.supplies_cap_base = _int(data, "supplies_cap_base", c.supplies_cap_base, 0, source)
	c.supplies_cap_per_hoard_tile = _int(data, "supplies_cap_per_hoard_tile", c.supplies_cap_per_hoard_tile, 0, source)
	c.hoard_room = _id(data, "hoard_room", c.hoard_room, source)
	c.meal_supplies = _int(data, "meal_supplies", c.meal_supplies, 0, source)
	c.cistern_room = _id(data, "cistern_room", c.cistern_room, source)
	c.oil_start = _num(data, "oil_start", c.oil_start, 0.0, source)
	c.oil_capacity_per_tile = _num(data, "oil_capacity_per_tile", c.oil_capacity_per_tile, 0.0, source)
	c.oil_inflow_per_tile_per_day = _num(data, "oil_inflow_per_tile_per_day", c.oil_inflow_per_tile_per_day, 0.0, source)
	c.oil_burn_per_lit_tile_per_day = _num(data, "oil_burn_per_lit_tile_per_day", c.oil_burn_per_lit_tile_per_day, 0.0, source)
	c.oil_price = _int(data, "oil_price", c.oil_price, 0, source)
	c.dark_work_mult = _num(data, "dark_work_mult", c.dark_work_mult, 0.0, source)
	c.supplies_per_soft_rock = _int(data, "supplies_per_soft_rock", c.supplies_per_soft_rock, 0, source)
	c.supplies_per_hard_rock = _int(data, "supplies_per_hard_rock", c.supplies_per_hard_rock, 0, source)
	c.stub_coin_per_dug_cell = _int(data, "stub_coin_per_dug_cell", c.stub_coin_per_dug_cell, 0, source)
	c.stub_coin_per_hour = _int(data, "stub_coin_per_hour", c.stub_coin_per_hour, 0, source)
	return c


## Supplies for finishing a dig of this kind (0 for kinds that give none).
func supplies_for_dug(kind: StringName) -> int:
	match kind:
		&"soft_rock":
			return supplies_per_soft_rock
		&"hard_rock":
			return supplies_per_hard_rock
	return 0


static func _num(data: Dictionary, key: String, fallback: float, min_value: float, source: String) -> float:
	var value: Variant = data.get(key, null)
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT or float(value) < min_value:
		push_error("EconomyConfig: %s has a missing or invalid '%s'; using %s" % [source, key, fallback])
		return fallback
	return float(value)


static func _int(data: Dictionary, key: String, fallback: int, min_value: int, source: String) -> int:
	return int(_num(data, key, float(fallback), float(min_value), source))


static func _id(data: Dictionary, key: String, fallback: StringName, source: String) -> StringName:
	var value: Variant = data.get(key, null)
	if typeof(value) != TYPE_STRING or (value as String).is_empty():
		push_error("EconomyConfig: %s has a missing or invalid '%s'; using %s" % [source, key, fallback])
		return fallback
	return StringName(value as String)
