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
## Room type whose tiles raise the Supplies cap.
var hoard_room: StringName = &"fences_hoard"
## Supplies one meal costs.
var meal_supplies: int = 1
## Speed bonus (fraction) each lamp unit (furniture `adds.lamps`) gives its zone.
var lamp_bonus_per_piece: float = 0.05
## Largest total lamp bonus of one zone (0.25 = "lit +25%").
var lamp_bonus_cap: float = 0.25

## Supplies credited when a Runner finishes digging soft rock.
var supplies_per_soft_rock: int = 1
## Supplies credited when a Runner finishes digging hard rock.
var supplies_per_hard_rock: int = 2

## TEMPORARY (removed when M7 supply runs land): Coin paid per cell a Runner digs.
var stub_coin_per_dug_cell: int = 3
## TEMPORARY (removed when M7 supply runs land): guild tithe in Coin per in-game hour.
var stub_coin_per_hour: int = 4
## Fence visits (design review, 2026-12-16): at these hours of the day a fence buys goods from a
## finished Fence's Hoard zone and pays `fence_visit_coin`. 0 coin or no hours turns it off.
var fence_visit_hours: Array[int] = []
var fence_visit_coin: int = 0
var fence_visit_text: String = "A fence paid %d Coin"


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
	c.hoard_room = _id(data, "hoard_room", c.hoard_room, source)
	c.meal_supplies = _int(data, "meal_supplies", c.meal_supplies, 0, source)
	c.lamp_bonus_per_piece = _num(data, "lamp_bonus_per_piece", c.lamp_bonus_per_piece, 0.0, source)
	c.lamp_bonus_cap = _num(data, "lamp_bonus_cap", c.lamp_bonus_cap, 0.0, source)
	c.supplies_per_soft_rock = _int(data, "supplies_per_soft_rock", c.supplies_per_soft_rock, 0, source)
	c.supplies_per_hard_rock = _int(data, "supplies_per_hard_rock", c.supplies_per_hard_rock, 0, source)
	c.stub_coin_per_dug_cell = _int(data, "stub_coin_per_dug_cell", c.stub_coin_per_dug_cell, 0, source)
	c.stub_coin_per_hour = _int(data, "stub_coin_per_hour", c.stub_coin_per_hour, 0, source)
	var fence: Variant = data.get("fence_visit", null)
	if fence is Dictionary:
		for h: Variant in (fence as Dictionary).get("hours", []):
			c.fence_visit_hours.append(clampi(int(h), 0, 23))
		c.fence_visit_coin = maxi(int((fence as Dictionary).get("coin", 0)), 0)
		c.fence_visit_text = String((fence as Dictionary).get("text", c.fence_visit_text))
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
