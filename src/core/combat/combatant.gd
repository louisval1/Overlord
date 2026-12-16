class_name Combatant
extends RefCounted
## One fighter, crew or intruder (design/m45 section 3). Plain data; the
## CombatResolver mutates it. Defenders are never killed in M4.5.

enum Health { HEALTHY, HURT, DOWNED, CAPTURED, DEAD }
const FATE_NONE := &""
const FATE_ALIVE := &"alive"
const FATE_DEAD := &"dead"

var id: StringName = &""
var is_intruder: bool = false
var grit: int = 1
var max_grit: int = 1
var fight: int = 30
## Intruders only; defenders ignore it.
var nerve: int = 0
var max_nerve: int = 0
var weapon: StringName = &"cudgel"
## &"capture", &"kill" or &"hold" (defender stance, the finishing-blow source).
var stance: StringName = &"hold"
var health_state: Health = Health.HEALTHY
## Set when Grit hits 0: FATE_ALIVE or FATE_DEAD (intruders can die).
var downed_fate: StringName = FATE_NONE
var downed_seconds: float = 0.0
var _was_hurt: bool = false
var _roll_timer: float = 0.0


static func make(p_id: StringName, p_grit: int, p_fight: int, p_weapon: StringName, p_nerve: int = 0, p_intruder: bool = false) -> Combatant:
	var c := Combatant.new()
	c.id = p_id
	c.grit = p_grit
	c.max_grit = p_grit
	c.fight = p_fight
	c.weapon = p_weapon
	c.nerve = p_nerve
	c.max_nerve = p_nerve
	c.is_intruder = p_intruder
	return c


## Builds a defender from a `staff.json roles.<id>.combat` block.
static func from_role(p_id: StringName, block: Dictionary) -> Combatant:
	var c := make(p_id, int(block.get("grit", 6)), int(block.get("fight", 30)), StringName(String(block.get("weapon", "cudgel"))))
	c.stance = StringName(String(block.get("stance", "hold")))
	return c


## Builds an intruder from IntruderConfig.type_def().
static func from_intruder(p_id: StringName, type_def: Dictionary) -> Combatant:
	return make(p_id, int(type_def.get("grit", 6)), int(type_def.get("fight", 30)),
		StringName(String(type_def.get("weapon", "knife"))), int(type_def.get("nerve", 40)), true)


## True while it can fight (Healthy or Hurt).
func can_fight() -> bool:
	return health_state == Health.HEALTHY or health_state == Health.HURT


## Nerve at or under the flee threshold (intruders only).
func is_fleeing(flee_at: float) -> bool:
	return is_intruder and nerve <= flee_at
