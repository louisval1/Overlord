class_name CombatConfig
extends RefCounted
## Typed view of assets/data/combat.json plus staff.json roles.<id>.combat
## (design/m45-intruders-and-command.md sections 3, 4). Missing keys fall back
## to the spec value with an error log; a broken file never crashes.

const PATH := "res://assets/data/combat.json"
const STAFF_PATH := "res://assets/data/staff.json"
const DEFAULTS := {
	"rng_seed": 20260415, "roll_interval_seconds": 1.0,
	"hit_chance_base": 50.0, "hit_chance_divisor": 2.0, "hit_chance_min": 10.0, "hit_chance_max": 90.0,
	"damage": {"cudgel": 2, "knife": 2, "sword": 3},
	"alive_chance": {"capture": 0.9, "kill": 0.15, "net": 1.0},
	"hurt_fraction": 0.5, "downed_recover_seconds": 60.0, "defender_recover_grit_fraction": 0.5,
	"intruder_recover_grit": 3, "intruder_recover_nerve": 10,
	"bind_seconds": 3.0, "carry_speed_mult": 0.5, "two_carrier_speed_mult": 1.0,
	"nerve": {"first_hurt": -15, "ally_downed": -10, "trap_fired": -10,
		"crowd_per_extra_hostile": -5, "crowd_radius": 3, "flee_at_or_below": 20},
}
const ROLE_DEFAULT := {"grit": 6, "fight": 30, "weapon": "cudgel", "stance": "hold"}

var rng_seed: int
var roll_interval_seconds: float
var hit_chance_base: float
var hit_chance_divisor: float
var hit_chance_min: float
var hit_chance_max: float
var hurt_fraction: float
var downed_recover_seconds: float
var defender_recover_grit_fraction: float
var intruder_recover_grit: int
var intruder_recover_nerve: int
var bind_seconds: float
var carry_speed_mult: float
var two_carrier_speed_mult: float
var _damage: Dictionary
var _alive: Dictionary
var _nerve: Dictionary
var _roles: Dictionary = {}


## Loads combat.json (and staff.json role blocks). Never null.
static func load_file(path: String = PATH, staff_path: String = STAFF_PATH) -> CombatConfig:
	var cfg := CombatConfig.new(ConfigMerge.load_over(path, DEFAULTS))
	var staff: Dictionary = DataFile.load_dict(staff_path)
	cfg._read_roles(staff)
	return cfg


## Builds from JSON text (tests). Never null.
static func from_json_text(text: String, staff_text: String = "") -> CombatConfig:
	var cfg := CombatConfig.new(ConfigMerge.from_text(text, DEFAULTS, "combat.json"))
	var parsed: Variant = JSON.parse_string(staff_text)
	if parsed is Dictionary:
		cfg._read_roles(parsed)
	return cfg


func _init(data: Dictionary = DEFAULTS) -> void:
	rng_seed = int(data["rng_seed"])
	roll_interval_seconds = maxf(0.01, float(data["roll_interval_seconds"]))
	hit_chance_base = float(data["hit_chance_base"])
	hit_chance_divisor = maxf(0.001, float(data["hit_chance_divisor"]))
	hit_chance_min = float(data["hit_chance_min"])
	hit_chance_max = float(data["hit_chance_max"])
	hurt_fraction = float(data["hurt_fraction"])
	downed_recover_seconds = float(data["downed_recover_seconds"])
	defender_recover_grit_fraction = float(data["defender_recover_grit_fraction"])
	intruder_recover_grit = int(data["intruder_recover_grit"])
	intruder_recover_nerve = int(data["intruder_recover_nerve"])
	bind_seconds = float(data["bind_seconds"])
	carry_speed_mult = float(data["carry_speed_mult"])
	two_carrier_speed_mult = float(data["two_carrier_speed_mult"])
	_damage = data["damage"]
	_alive = data["alive_chance"]
	_nerve = data["nerve"]


## Grit lost per hit by weapon id (unknown weapon: 0 and an error).
func weapon_damage(weapon: StringName) -> int:
	if not _damage.has(String(weapon)):
		push_error("CombatConfig: unknown weapon '%s'" % weapon)
		return 0
	return int(_damage[String(weapon)])


## Chance (0..1) a Downed intruder lives for a finishing-blow source
## (&"capture", &"kill", &"net"); unknown sources count as capture.
func alive_chance(source: StringName) -> float:
	return float(_alive.get(String(source), _alive.get("capture", 0.9)))


## nerve.<key> as a number (first_hurt, ally_downed, trap_fired,
## crowd_per_extra_hostile, crowd_radius, flee_at_or_below).
func nerve_value(key: String) -> float:
	return float(_nerve.get(key, 0.0))


## Combat block of a staff role: {grit, fight, weapon, stance}. Unknown role: runner-like default.
func role_combat(role: StringName) -> Dictionary:
	if not _roles.has(role):
		push_error("CombatConfig: no combat block for role '%s'" % role)
		return ROLE_DEFAULT.duplicate()
	return (_roles[role] as Dictionary).duplicate()


func _read_roles(staff: Dictionary) -> void:
	var roles: Variant = staff.get("roles", {})
	if not roles is Dictionary:
		return
	for id: Variant in roles:
		var row: Variant = roles[id]
		if row is Dictionary and (row as Dictionary).get("combat") is Dictionary:
			var block: Dictionary = ROLE_DEFAULT.duplicate()
			block.merge(row["combat"], true)
			block["grit"] = int(block["grit"])
			block["fight"] = int(block["fight"])
			_roles[StringName(String(id))] = block
