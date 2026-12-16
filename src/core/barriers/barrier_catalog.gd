class_name BarrierCatalog
extends RefCounted
## Door and wall definitions from assets/data/defences.json
## (design/walls-and-doors.md sections 2, 3, 6). A bad or missing file logs an
## error and yields an empty catalog whose control numbers fall back to the
## spec defaults, so callers never crash. Unknown tiers return empty values.

const PATH := "res://assets/data/defences.json"
const KIND_DOOR := &"door"
const KIND_WALL := &"wall"

var _doors: Dictionary = {} # StringName -> Dictionary
var _walls: Dictionary = {}
var _defaults: Dictionary = {} # tier -> {mode, roles}
var _controls: Dictionary = {
	"auto_close_seconds": 2.0, "auto_lock_fraction": 0.5, "unlock_seconds": 1.0,
	"door_swing_delay_seconds": 0.3, "locked_open_window_seconds": 1.5,
	"tailgate_grace_seconds": 0.5, "trap_stuck_seconds": 10.0,
}
var _seal: Dictionary = {"seconds": 3.0, "unseal_seconds": 1.0, "bonus_hp": 10}
var _states: Dictionary = {"damaged_fraction": 0.5, "rubble_speed_mult": 0.5}
var _refunds: Dictionary = {"built": 0.5, "unbuilt": 1.0}
## Wall and door height in the 3D view, metres (defences.json `view_wall_height`;
## the real models are 2.6 m, shortened so the iso camera stays readable).
var view_wall_height: float = 1.4


## Builds a catalog from JSON text. Never null.
static func from_json_text(text: String) -> BarrierCatalog:
	var catalog := BarrierCatalog.new()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("BarrierCatalog: JSON is not an object")
		return catalog
	var data: Dictionary = parsed
	for pair: Array in [[&"doors", catalog._doors], [&"walls", catalog._walls]]:
		var section: Variant = data.get(String(pair[0]), {})
		if section is Dictionary:
			for tier: Variant in section:
				if section[tier] is Dictionary:
					(pair[1] as Dictionary)[StringName(String(tier))] = section[tier]
	for key: String in ["controls", "seal", "states", "refunds"]:
		var src: Variant = data.get(key, null)
		if src is Dictionary:
			var target: Dictionary = catalog.get("_" + key)
			for k: Variant in src:
				target[String(k)] = src[k]
	var defaults: Variant = data.get("control_defaults", {})
	catalog.view_wall_height = float(data.get("view_wall_height", catalog.view_wall_height))
	if defaults is Dictionary:
		for tier: Variant in defaults:
			if defaults[tier] is Dictionary:
				catalog._defaults[StringName(String(tier))] = defaults[tier]
	return catalog


## Loads from a res:// path; missing file gives an empty catalog.
static func load_file(path: String = PATH) -> BarrierCatalog:
	if not FileAccess.file_exists(path):
		push_error("BarrierCatalog: missing %s" % path)
		return BarrierCatalog.new()
	return from_json_text(FileAccess.get_file_as_string(path))


## True if `tier` exists for `kind` (&"door" or &"wall").
func has_tier(kind: StringName, tier: StringName) -> bool:
	return _table(kind).has(tier)


## Tier ids of a kind, in file order.
func tiers(kind: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for tier: StringName in _table(kind):
		out.append(tier)
	return out


## Tier ids the build tools offer: `tiers` minus any whose data says `placeable: false`
## (the thin slice offers one door tier; the others still exist for upgrades and saves).
func placeable_tiers(kind: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for tier: StringName in _table(kind):
		if bool((_table(kind)[tier] as Dictionary).get("placeable", true)):
			out.append(tier)
	return out


## Raw definition dictionary (empty if unknown).
func def(kind: StringName, tier: StringName) -> Dictionary:
	return _table(kind).get(tier, {})


## A numeric key of a tier, or `fallback`.
func number(kind: StringName, tier: StringName, key: String, fallback: float = 0.0) -> float:
	return float(def(kind, tier).get(key, fallback))


## Coin cost of the whole piece.
func cost_coin(kind: StringName, tier: StringName) -> int:
	return int(number(kind, tier, "cost_coin"))


## Supplies cost of the whole piece.
func cost_supplies(kind: StringName, tier: StringName) -> int:
	return int(number(kind, tier, "cost_supplies"))


## Starting HP of one leaf (a wall or single door is one leaf).
func hp(kind: StringName, tier: StringName) -> int:
	return int(number(kind, tier, "hp"))


## Leaves of a piece (2 for double doors, else 1).
func leaves(kind: StringName, tier: StringName) -> int:
	return maxi(1, int(number(kind, tier, "leaves", 1.0)))


## Multiplier on crew speed when the door must swing (1.0 if unknown).
func crew_speed_mult(kind: StringName, tier: StringName) -> float:
	var mult: float = number(kind, tier, "crew_speed_mult", 1.0)
	return mult if mult > 0.0 else 1.0


## Mode a new door of `tier` starts in (control_defaults, then the door row).
func default_mode(tier: StringName) -> StringName:
	var d: Dictionary = _defaults.get(tier, {})
	return StringName(String(d.get("mode", def(KIND_DOOR, tier).get("default_mode", "auto"))))


## Roles allowed through a new door of `tier` (default: every crew role).
func default_roles(tier: StringName) -> Array[StringName]:
	var d: Dictionary = _defaults.get(tier, {})
	var raw: Variant = d.get("roles", def(KIND_DOOR, tier).get("default_roles", []))
	return _names(raw)


## Modes a door tier accepts (sealed is absent for non-sealable tiers).
func allowed_modes(tier: StringName) -> Array[StringName]:
	var raw: Variant = def(KIND_DOOR, tier).get("allowed_modes", [])
	return _names(raw)


## Seconds-valued door control (controls.<key>).
func control(key: String) -> float:
	return float(_controls.get(key, 0.0))


## seal.<key>.
func seal_value(key: String) -> float:
	return float(_seal.get(key, 0.0))


## states.<key>.
func state_value(key: String) -> float:
	return float(_states.get(key, 0.0))


## Share of cost returned on removal: built or unbuilt.
func refund_fraction(built: bool) -> float:
	return float(_refunds.get("built" if built else "unbuilt", 0.0))


func _table(kind: StringName) -> Dictionary:
	return _doors if kind == KIND_DOOR else _walls


static func _names(raw: Variant) -> Array[StringName]:
	var out: Array[StringName] = []
	if raw is Array:
		for item: Variant in raw:
			out.append(StringName(String(item)))
	return out
