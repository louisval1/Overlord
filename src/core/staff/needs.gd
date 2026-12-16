class_name Needs
extends RefCounted
## Food and Rest of a Runner (spec: design/m4-economy-and-needs.md section 6).
## Pure logic; all numbers come from StaffConfig (staff.json "needs").
## Seeking behaviour is a later story (M4-S08).

var _config: StaffConfig
var _ticks_per_day: int


## Binds the needs numbers and the day length in ticks (sim.ticks_per_day).
func _init(config: StaffConfig, ticks_per_day: int) -> void:
	_config = config
	_ticks_per_day = maxi(ticks_per_day, 1)


## Sets a member's needs to the start value.
func reset(member: StaffMember) -> void:
	member.food = _config.need_start
	member.rest = _config.need_start
	member.recreation = _config.need_start


## Decays Food (always) and Rest (only while awake) over `ticks` ticks.
## Recreation (design/recreation.md section 1) decays only while awake, only
## when the master switch is on and only from `recreation_grace_days` on;
## `day` is the sim day (the default counts as past the grace).
func tick(member: StaffMember, ticks: int = 1, day: int = 1 << 30) -> void:
	var days: float = float(ticks) / float(_ticks_per_day)
	member.food = clampf(member.food - _config.food_decay_per_day * days, 0.0, _config.need_max)
	if not member.asleep:
		member.rest = clampf(member.rest - _config.rest_decay_per_awake_day * days, 0.0, _config.need_max)
		if _config.recreation_enabled and day >= _config.recreation_grace_days:
			member.recreation = clampf(member.recreation - _config.recreation_decay_per_awake_day * days, 0.0, _config.need_max)


## Sleeping recovery over `ticks` ticks at `rate_mult` (1 in Bunks, 0.5 in place).
## Wakes the member when Rest is full.
func sleep_tick(member: StaffMember, ticks: int = 1, rate_mult: float = 1.0) -> void:
	var days: float = float(ticks) / float(_ticks_per_day)
	member.rest = clampf(member.rest + _config.rest_recover_per_day * days * rate_mult, 0.0, _config.need_max)
	if member.rest >= _config.need_max:
		member.asleep = false


## Eating restores Food to the maximum.
func eat(member: StaffMember) -> void:
	member.food = _config.need_max


## True if Food is low enough to seek the Kitchen.
func is_hungry(member: StaffMember) -> bool:
	return member.food < _config.food_seek_below


## Food level under which a Runner seeks the Kitchen.
func food_seek_below() -> float:
	return _config.food_seek_below


## True if Rest is low enough to seek a bed.
func is_tired(member: StaffMember) -> bool:
	return member.rest < _config.rest_seek_below


## True if the Recreation rules are switched on (staff.json needs.recreation_enabled).
func recreation_enabled() -> bool:
	return _config.recreation_enabled


## True if Recreation is under the forced-break line (bored at day change).
## Always false while the switch is off.
func is_bored(member: StaffMember) -> bool:
	return _config.recreation_enabled and member.recreation < _config.recreation_seek_below


## Work speed multiplier (product): Rest low x0.8, Rest critical x0.5 (replaces
## the low one), Food empty x0.5.
func work_multiplier(member: StaffMember) -> float:
	var mult: float = 1.0
	if member.rest < _config.rest_critical_below:
		mult *= _config.rest_critical_mult
	elif member.rest < _config.rest_low_below:
		mult *= _config.rest_low_mult
	if member.food <= 0.0:
		mult *= _config.food_empty_mult
	if _config.recreation_enabled and member.recreation < _config.recreation_low_below:
		mult *= _config.recreation_low_mult
	return mult
