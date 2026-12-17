class_name CommandConfig
extends RefCounted
## Typed view of assets/data/command.json (design/m45-intruders-and-command.md
## sections 7, 9). Fallback to spec values with error log; never crashes.

const PATH := "res://assets/data/command.json"
const DEFAULTS := {
	"selection_max": 40, "seal_seconds": 3.0, "unseal_seconds": 1.0, "marker_fade_seconds": 1.0, "group_count": 5, "group_double_press_ms": 400,
	"stances": ["capture", "kill", "hold"], "default_stance": "hold",
	"engage_radius": 4, "leash": 8,
	"orders": ["move", "attack", "capture", "seal", "unseal", "guard", "patrol"],
	"feed": {"max_visible": 6, "fade_seconds": 12.0, "max_kept": 50},
	"sight": {"lookout_radius": 6, "crew_radius": 3, "lit_room_seen": true, "trap_reveal_seconds": 4.0},
	"alerts": {"heard_repeat_seconds": 5.0, "red_repeat_seconds": 10.0, "table_threat_radius": 2,
		"texts": {"seen": "Intruder spotted", "heard": "Noise heard", "table": "The Guildmaster's Office is threatened",
			"escape": "A captive is escaping", "no_slot": "No free cell for a captive", "trapped": "Crew trapped"}},
	"feed_text": {"door_barred": "Door barred", "door_unbarred": "A door was unbarred", "door_broken": "Door broken: repair queued"},
	"pings": {"amber": "#ffb000", "red": "#e02020"},
	"suspicion_deltas": {"watch_killed": 8, "watch_held_per_day": 2, "burglar_killed": 2,
		"spy_killed": 2, "ransom": 4, "release_watchman": -4},
	"kill_witness_radius": 6, "kill_witness_loyalty": -1,
	"patrol": {"enabled": true, "pause_seconds": 6.0, "roles": ["lookout"],
		"order": ["guildmasters_table", "fences_hoard", "holding_cells", "bone_bunks", "cellar_kitchen"]},
}

var selection_max: int
var group_count: int
var group_double_press_ms: int
var seal_seconds: float
var unseal_seconds: float
var marker_fade_seconds: float
var default_stance: StringName
var engage_radius: int
var leash: int
var feed_max_visible: int
var feed_fade_seconds: float
var feed_max_kept: int = 50
## Sight (command.json sight) and alerts (command.json alerts), M45-S06.
var sight_lookout_radius: int = 6
var sight_crew_radius: int = 3
var sight_lit_room_seen: bool = true
var sight_trap_reveal_seconds: float = 4.0
var sight_marker_fade_seconds: float = 30.0
var alert_heard_repeat_seconds: float = 5.0
var alert_red_repeat_seconds: float = 10.0
var alert_table_threat_radius: int = 2
var _alert_texts: Dictionary = {}
var _feed_texts: Dictionary = {}
var kill_witness_radius: int
var kill_witness_loyalty: int
## Idle guard autopilot (command.json patrol).
var patrol_enabled: bool = true
var patrol_pause_seconds: float = 6.0
var patrol_roles: Array[StringName] = []
var patrol_order: Array[StringName] = []
var _stances: Array[StringName] = []
var _orders: Array[StringName] = []
var _pings: Dictionary
var _suspicion: Dictionary


static func load_file(path: String = PATH) -> CommandConfig:
	return CommandConfig.new(ConfigMerge.load_over(path, DEFAULTS))


static func from_json_text(text: String) -> CommandConfig:
	return CommandConfig.new(ConfigMerge.from_text(text, DEFAULTS, "command.json"))


func _init(data: Dictionary = DEFAULTS) -> void:
	selection_max = int(data["selection_max"])
	group_count = int(data["group_count"])
	group_double_press_ms = int(data["group_double_press_ms"])
	seal_seconds = float(data["seal_seconds"])
	unseal_seconds = float(data["unseal_seconds"])
	marker_fade_seconds = float(data["marker_fade_seconds"])
	default_stance = StringName(String(data["default_stance"]))
	engage_radius = int(data["engage_radius"])
	leash = int(data["leash"])
	feed_max_visible = int(data["feed"].get("max_visible", 6))
	feed_fade_seconds = float(data["feed"].get("fade_seconds", 12.0))
	feed_max_kept = maxi(int(data["feed"].get("max_kept", 50)), 1)
	var sight: Dictionary = data["sight"] if data["sight"] is Dictionary else DEFAULTS["sight"]
	sight_lookout_radius = int(sight.get("lookout_radius", 6))
	sight_crew_radius = int(sight.get("crew_radius", 3))
	sight_lit_room_seen = bool(sight.get("lit_room_seen", true))
	sight_trap_reveal_seconds = float(sight.get("trap_reveal_seconds", 4.0))
	sight_marker_fade_seconds = float(sight.get("marker_fade_seconds", 30.0))
	var alerts: Dictionary = data["alerts"] if data["alerts"] is Dictionary else DEFAULTS["alerts"]
	alert_heard_repeat_seconds = float(alerts.get("heard_repeat_seconds", 5.0))
	alert_red_repeat_seconds = float(alerts.get("red_repeat_seconds", 10.0))
	alert_table_threat_radius = int(alerts.get("table_threat_radius", 2))
	_alert_texts = alerts.get("texts", {}) if alerts.get("texts", {}) is Dictionary else {}
	var feed_texts: Variant = data.get("feed_text", DEFAULTS["feed_text"])
	_feed_texts = feed_texts if feed_texts is Dictionary else DEFAULTS["feed_text"]
	kill_witness_radius = int(data["kill_witness_radius"])
	kill_witness_loyalty = int(data["kill_witness_loyalty"])
	var patrol: Dictionary = data["patrol"] if data["patrol"] is Dictionary else DEFAULTS["patrol"]
	patrol_enabled = bool(patrol.get("enabled", true))
	patrol_pause_seconds = maxf(float(patrol.get("pause_seconds", 6.0)), 0.0)
	for r: Variant in patrol.get("roles", ["lookout"]):
		patrol_roles.append(StringName(String(r)))
	for z: Variant in patrol.get("order", []):
		patrol_order.append(StringName(String(z)))
	for s: Variant in data["stances"]:
		_stances.append(StringName(String(s)))
	for o: Variant in data["orders"]:
		_orders.append(StringName(String(o)))
	_pings = data["pings"]
	_suspicion = data["suspicion_deltas"]


## Stance ids (capture, kill, hold).
func stances() -> Array[StringName]:
	return _stances.duplicate()


## Order ids.
func orders() -> Array[StringName]:
	return _orders.duplicate()


## Ping colour string for &"amber" or &"red".
func ping_color(level: StringName) -> String:
	return String(_pings.get(String(level), "#ffffff"))


## Intended Suspicion change for an event kind (0 if unknown).
func suspicion_delta(kind: StringName) -> int:
	return int(_suspicion.get(String(kind), 0))


## Feed line for an alert kind (seen, heard, table, escape, no_slot, trapped); the kind itself if unknown.
func alert_text(kind: StringName) -> String:
	return String(_alert_texts.get(String(kind), String(kind)))


## Feed line by key (door_barred, door_unbarred, door_broken); the key if unknown.
func feed_text(key: String) -> String:
	return String(_feed_texts.get(key, key))
