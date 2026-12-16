class_name IntruderConfig
extends RefCounted
## Typed view of assets/data/intruders.json (design/m45-intruders-and-command.md
## sections 3, 5, 6). Fallback to spec values with error log; never crashes.

const PATH := "res://assets/data/intruders.json"
const TYPE_DEFAULT := {"display_name": "", "grit": 6, "fight": 30, "nerve": 40, "speed": 2.0,
	"weapon": "knife", "goal": "", "goal_seconds": 0.0, "max_seconds": 0.0, "leaves_when": [], "recruitable": false}
const DEFAULTS := {
	"types": {
		"burglar": {"display_name": "Rival burglar", "grit": 8, "fight": 40, "nerve": 40, "speed": 2.0, "weapon": "knife", "goal": "hoard", "goal_seconds": 10.0, "max_seconds": 0.0, "recruitable": true},
		"spy": {"display_name": "Gilt-Hands spy", "grit": 6, "fight": 35, "nerve": 50, "speed": 2.4, "weapon": "knife", "goal": "table", "goal_seconds": 5.0, "max_seconds": 180.0, "recruitable": false},
		"watchman": {"display_name": "Watchman", "grit": 10, "fight": 55, "nerve": 60, "speed": 1.8, "weapon": "sword", "goal": "hidden_door", "goal_seconds": 0.0, "max_seconds": 240.0, "recruitable": true},
		"sergeant": {"display_name": "Watch sergeant", "grit": 12, "fight": 60, "nerve": 70, "speed": 1.8, "weapon": "sword", "goal": "hidden_door", "goal_seconds": 0.0, "max_seconds": 240.0, "recruitable": true},
	},
	"schedule": [
		{"day": 2, "hour": 8, "type": "burglar", "count": 1},
		{"day": 3, "hour": 14, "type": "spy", "count": 1},
		{"day": 5, "hour": 10, "type": "watchman", "count": 3},
	],
	"debug_spawn": {"F5": "burglar", "F6": "spy", "F7": "watchman"},
	"repath_ticks": 5,
	"sight": {"lookout_radius": 6, "crew_radius": 3, "lit_room_seen": true, "marker_fade_seconds": 30.0,
		"intruder_radius": 5, "hint_range_hoard": 8},
	"omniscient": false,
	"vault_hint": {"tiers": ["vault"], "goals": ["hoard"], "range": 8},
	"hidden_hint": {"range": 8, "search_seconds": 8.0, "p_found": 60.0, "follow_cells": 2},
	"debug_spawn_count": {"F7": 3},
}

var repath_ticks: int
## True: intruders know the whole map (old behaviour, tests); false: fog of knowledge (M45-S05b).
var omniscient: bool = false
var _vault: Dictionary = {}
var _hidden: Dictionary = {}
var _debug_count: Dictionary = {}
var _types: Dictionary
var _schedule: Array
var _debug: Dictionary
var _sight: Dictionary


static func load_file(path: String = PATH) -> IntruderConfig:
	return IntruderConfig.new(ConfigMerge.load_over(path, DEFAULTS))


static func from_json_text(text: String) -> IntruderConfig:
	return IntruderConfig.new(ConfigMerge.from_text(text, DEFAULTS, "intruders.json"))


func _init(data: Dictionary = DEFAULTS) -> void:
	_types = data["types"]
	_schedule = data["schedule"] if data["schedule"] is Array else []
	_debug = data["debug_spawn"]
	_sight = data["sight"]
	repath_ticks = int(data["repath_ticks"])
	omniscient = bool(data.get("omniscient", false))
	_hidden = data["hidden_hint"] if data.get("hidden_hint") is Dictionary else (DEFAULTS["hidden_hint"] as Dictionary)
	_debug_count = data["debug_spawn_count"] if data.get("debug_spawn_count") is Dictionary else (DEFAULTS["debug_spawn_count"] as Dictionary)
	_vault = data["vault_hint"] if data.get("vault_hint") is Dictionary else (DEFAULTS["vault_hint"] as Dictionary)


## Intruder type ids in file order.
func type_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: Variant in _types:
		out.append(StringName(String(id)))
	return out


func has_type(id: StringName) -> bool:
	return _types.has(String(id))


## Full row for a type ({} plus an error if unknown).
func type_def(id: StringName) -> Dictionary:
	if not has_type(id):
		push_error("IntruderConfig: unknown type '%s'" % id)
		return TYPE_DEFAULT.duplicate()
	var row: Dictionary = TYPE_DEFAULT.duplicate()
	row.merge(_types[String(id)], true)
	return row


## Stats {grit, fight, nerve} of a type.
func stats(id: StringName) -> Dictionary:
	var d: Dictionary = type_def(id)
	return {"grit": int(d["grit"]), "fight": int(d["fight"]), "nerve": int(d["nerve"])}


func speed(id: StringName) -> float:
	return float(type_def(id)["speed"])


func weapon(id: StringName) -> StringName:
	return StringName(String(type_def(id)["weapon"]))


func is_recruitable(id: StringName) -> bool:
	return bool(type_def(id)["recruitable"])


## Fixed arrivals: array of {day, hour, type: StringName, count}.
func schedule() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row: Variant in _schedule:
		if row is Dictionary:
			out.append({"day": int(row.get("day", 0)), "hour": int(row.get("hour", 0)),
				"type": StringName(String(row.get("type", ""))), "count": int(row.get("count", 1))})
	return out


## Debug key name (&"F5") to type id, or &"" if unbound.
func debug_spawn_type(key: StringName) -> StringName:
	return StringName(String(_debug.get(String(key), "")))


## sight.<key> as a number (lookout_radius, crew_radius, marker_fade_seconds).
func sight_value(key: String) -> float:
	return float(_sight.get(key, 0.0))


## Door tiers whose first sighting makes the room behind a probable goal (vault_hint.tiers).
func vault_hint_tiers() -> Array[StringName]:
	var out: Array[StringName] = []
	for t: Variant in _vault.get("tiers", []):
		out.append(StringName(String(t)))
	return out


## Goal ids the vault hint applies to (vault_hint.goals).
func vault_hint_goals() -> Array[StringName]:
	var out: Array[StringName] = []
	for g: Variant in _vault.get("goals", []):
		out.append(StringName(String(g)))
	return out


## Manhattan distance from the room behind a vault door within which a goal counts as probable.
func vault_hint_range() -> int:
	return int(_vault.get("range", 8))


## M45-S05d: Manhattan range from the Table within which a hidden door counts as a Watch goal.
func hidden_range() -> int:
	return int(_hidden.get("range", 8))


## Seconds of one hidden-door search attempt.
func search_seconds() -> float:
	return float(_hidden.get("search_seconds", 8.0))


## Percent chance one search attempt finds the door.
func search_percent() -> float:
	return float(_hidden.get("p_found", 60.0))


## Chebyshev distance within which patrol followers stay near their leader.
func follow_cells() -> int:
	return int(_hidden.get("follow_cells", 2))


## Intruders a debug key spawns (1 unless debug_spawn_count has it).
func debug_spawn_count(key: StringName) -> int:
	return maxi(int(_debug_count.get(String(key), 1)), 1)
