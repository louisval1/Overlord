class_name CombatResolver
extends RefCounted
## Real-time combat rolls (design/m45-intruders-and-command.md section 4).
## Each attacker rolls once per `roll_interval_seconds`; hit chance
## clamp(base + (my_fight - their_fight) / divisor, min, max) percent; a hit
## removes weapon damage from Grit. Hurt at or under hurt_fraction of max Grit;
## Grit 0 is Downed and the alive roll is made once, by source. Pure logic:
## the RNG is injected so a seed replays a fight.

var _config: CombatConfig
var _rng: CombatRng


func _init(config: CombatConfig, rng: CombatRng = null) -> void:
	_config = config
	_rng = rng if rng != null else CombatRng.new(config.rng_seed)


## Hit chance in percent for an attacker fight vs a target fight.
func hit_chance(my_fight: float, their_fight: float) -> float:
	return clampf(_config.hit_chance_base + (my_fight - their_fight) / _config.hit_chance_divisor,
		_config.hit_chance_min, _config.hit_chance_max)


## One attack roll now. Returns {hit, damage, downed, fate, became_hurt}.
## `source` is the finishing-blow source (&"capture", &"kill", &"net"); the
## default is the attacker's stance. Does nothing if either side cannot be hit.
func roll_attack(attacker: Combatant, target: Combatant, source: StringName = &"") -> Dictionary:
	var result := {"hit": false, "damage": 0, "downed": false, "fate": Combatant.FATE_NONE, "became_hurt": false}
	if not attacker.can_fight() or not target.can_fight():
		return result
	if not _rng.percent_roll(hit_chance(attacker.fight, target.fight)):
		return result
	var dmg: int = _config.weapon_damage(attacker.weapon)
	result["hit"] = true
	result["damage"] = dmg
	var src: StringName = source if source != &"" else attacker.stance
	var before: Combatant.Health = target.health_state
	damage(target, dmg, src)
	result["downed"] = target.health_state == Combatant.Health.DOWNED
	result["fate"] = target.downed_fate
	result["became_hurt"] = before == Combatant.Health.HEALTHY and target.health_state != Combatant.Health.HEALTHY
	return result


## Advances the attacker's roll timer by `delta` and rolls once per interval
## owed. Returns the roll results (usually 0 or 1 entries).
func step(attacker: Combatant, target: Combatant, delta: float, source: StringName = &"") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	attacker._roll_timer += delta
	while attacker._roll_timer >= _config.roll_interval_seconds:
		attacker._roll_timer -= _config.roll_interval_seconds
		out.append(roll_attack(attacker, target, source))
	return out


## Applies damage: Hurt at or under hurt_fraction of max Grit (-15 Nerve the
## first time, intruders), Downed at 0 with the alive roll made once.
func damage(target: Combatant, amount: int, source: StringName = &"capture") -> void:
	if not target.can_fight():
		return
	target.grit = maxi(0, target.grit - amount)
	if target.grit <= 0:
		target.health_state = Combatant.Health.DOWNED
		target.downed_seconds = 0.0
		if target.is_intruder:
			target.downed_fate = Combatant.FATE_ALIVE if _rng.chance(_config.alive_chance(source)) else Combatant.FATE_DEAD
		else:
			target.downed_fate = Combatant.FATE_ALIVE
		return
	if float(target.grit) <= float(target.max_grit) * _config.hurt_fraction:
		target.health_state = Combatant.Health.HURT
		if not target._was_hurt:
			target._was_hurt = true
			if target.is_intruder:
				add_nerve(target, int(_config.nerve_value("first_hurt")))


## Adds `delta` to an intruder's Nerve, clamped to 0..max. No-op for defenders.
func add_nerve(c: Combatant, delta: int) -> void:
	if c.is_intruder:
		c.nerve = clampi(c.nerve + delta, 0, maxi(c.max_nerve, c.nerve))


## An ally of `c` went Downed (-10).
func on_ally_downed(c: Combatant) -> void:
	add_nerve(c, int(_config.nerve_value("ally_downed")))


## A trap fired on `c` (-10).
func on_trap_fired(c: Combatant) -> void:
	add_nerve(c, int(_config.nerve_value("trap_fired")))


## `hostile_count` hostiles within crowd_radius of `c`: -5 per hostile beyond the first.
func on_crowd(c: Combatant, hostile_count: int) -> void:
	add_nerve(c, int(_config.nerve_value("crowd_per_extra_hostile")) * maxi(0, hostile_count - 1))


## True if Nerve is at or under the flee threshold.
func is_fleeing(c: Combatant) -> bool:
	return c.is_fleeing(_config.nerve_value("flee_at_or_below"))


## Advances a Downed unit's timer; at downed_recover_seconds it stands up
## (defenders at 50 percent Grit; intruders Grit 3, Nerve 10, to flee). True on recovery.
## A bound/captured or dead unit does not recover.
func tick_downed(c: Combatant, delta: float) -> bool:
	if c.health_state != Combatant.Health.DOWNED or c.downed_fate == Combatant.FATE_DEAD:
		return false
	var heal: float = 1.0 if c.is_intruder else 1.0 + ResearchService.bonus(&"heal_speed")
	c.downed_seconds += delta * heal
	if c.downed_seconds < _config.downed_recover_seconds:
		return false
	if c.is_intruder:
		c.grit = mini(_config.intruder_recover_grit, c.max_grit)
		c.nerve = _config.intruder_recover_nerve
	else:
		c.grit = maxi(1, int(ceil(float(c.max_grit) * _config.defender_recover_grit_fraction)))
	c.health_state = Combatant.Health.HURT if float(c.grit) <= float(c.max_grit) * _config.hurt_fraction else Combatant.Health.HEALTHY
	c.downed_fate = Combatant.FATE_NONE
	c.downed_seconds = 0.0
	return true
