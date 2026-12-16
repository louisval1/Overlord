class_name HoldingConfig
extends RefCounted
## Typed view of assets/data/holding.json (design/m45-intruders-and-command.md
## section 8). Fallback to spec values with error log; never crashes.

const PATH := "res://assets/data/holding.json"
const DEFAULTS := {
	"zone_id": "holding_cells", "min_size": [2, 2], "tile_cost": 5,
	"pieces": {
		"cell_door": {"slots": 0, "escape_per_hour": 0.0, "required": 1},
		"cot": {"slots": 1, "escape_per_hour": 0.0, "required": 0},
		"shackle_post": {"slots": 1, "escape_per_hour": 0.1, "required": 0},
		"interrogation_chair": {"slots": 0, "escape_per_hour": 0.0, "required": 0},
	},
	"unslotted_escape_per_hour": 0.1, "escape_roll_hours": 1.0,
	"ransom": {"burglar": 60, "spy": 120, "watchman": 0, "sergeant": 0},
	"recruit_loyalty": 30, "suspicion_log_max": 200,
}

var zone_id: StringName
var min_size: Vector2i
var tile_cost: int
var unslotted_escape_per_hour: float
var escape_roll_hours: float
var recruit_loyalty: int
var suspicion_log_max: int
var _pieces: Dictionary
var _ransom: Dictionary


static func load_file(path: String = PATH) -> HoldingConfig:
	return HoldingConfig.new(ConfigMerge.load_over(path, DEFAULTS))


static func from_json_text(text: String) -> HoldingConfig:
	return HoldingConfig.new(ConfigMerge.from_text(text, DEFAULTS, "holding.json"))


func _init(data: Dictionary = DEFAULTS) -> void:
	zone_id = StringName(String(data["zone_id"]))
	var size: Array = data["min_size"] if data["min_size"] is Array and (data["min_size"] as Array).size() == 2 else [2, 2]
	min_size = Vector2i(int(size[0]), int(size[1]))
	tile_cost = int(data["tile_cost"])
	unslotted_escape_per_hour = float(data["unslotted_escape_per_hour"])
	escape_roll_hours = maxf(0.001, float(data["escape_roll_hours"]))
	recruit_loyalty = int(data["recruit_loyalty"])
	suspicion_log_max = int(data["suspicion_log_max"])
	_pieces = data["pieces"]
	_ransom = data["ransom"]


## Captive slots a furniture id adds (0 if not a holding piece).
func slots(piece: StringName) -> int:
	return int((_pieces.get(String(piece), {}) as Dictionary).get("slots", 0))


## Escape chance per escape roll for a captive on this piece.
func escape_per_hour(piece: StringName) -> float:
	return float((_pieces.get(String(piece), {}) as Dictionary).get("escape_per_hour", 0.0))


## How many of this piece the zone needs to work (cell_door: 1).
func required_count(piece: StringName) -> int:
	return int((_pieces.get(String(piece), {}) as Dictionary).get("required", 0))


## Ransom in Coin for an intruder type; 0 means none (at war).
func ransom(type_id: StringName) -> int:
	return int(_ransom.get(String(type_id), 0))


func has_ransom(type_id: StringName) -> bool:
	return ransom(type_id) > 0
