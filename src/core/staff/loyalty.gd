class_name Loyalty
extends RefCounted
## Loyalty daily rule and informer flag (spec: design/m4-economy-and-needs.md
## section 7). Runs at day change after wages: dL = pay_term + care_term,
## clamped; informer is set when Loyalty < informer_below and never cleared.
## All numbers from StaffConfig (staff.json "loyalty").

var _config: StaffConfig
## () -> int: total decor points of every built hallway (banners, benches, the statue). Optional.
var decor_points: Callable = Callable()


## Binds the loyalty numbers.
func _init(config: StaffConfig) -> void:
	_config = config


## pay_term from the member's days_late (0 = paid today).
func pay_term(member: StaffMember) -> int:
	match member.days_late:
		0:
			return _config.loyalty_paid
		1:
			return _config.loyalty_late_1
		2:
			return _config.loyalty_late_2
		_:
			return _config.loyalty_late_3_plus


## care_term from Food and Rest (both low terms can apply) plus the unmet-need
## flags (design/gate-tuning.md F: no_bed, no_meal, each counted once per day)
## and, with Recreation switched on, bored and no_unwind (recreation.md 2).
## care_ok needs Food, Rest and (when on) Recreation all fine and no flag set.
## The sum never goes below care_floor.
func care_term(member: StaffMember) -> int:
	var hungry: bool = member.food < _config.food_seek_below
	var tired: bool = member.rest < _config.rest_seek_below
	var rec_on: bool = _config.recreation_enabled
	var bored: bool = rec_on and member.recreation < _config.recreation_seek_below
	var flagged: bool = member.slept_in_place_today or member.meal_failed_today or (rec_on and member.no_unwind_today)
	if not hungry and not tired and not bored and not flagged:
		return _config.loyalty_care_ok
	var term: int = 0
	if hungry:
		term += _config.loyalty_hungry
	if tired:
		term += _config.loyalty_tired
	if bored:
		term += _config.loyalty_bored
	if member.slept_in_place_today:
		term += _config.loyalty_no_bed
	if member.meal_failed_today:
		term += _config.loyalty_no_meal
	if rec_on and member.no_unwind_today:
		term += _config.loyalty_no_unwind
	return maxi(term, _config.loyalty_care_floor)


## Social bonus: once per day, outside the care floor (recreation.md 2).
func social_term(member: StaffMember) -> int:
	return _config.loyalty_social if _config.recreation_enabled and member.social_today else 0


## Hallway decor bonus: one Loyalty per `loyalty_decor_points` points, at most `loyalty_decor_cap` a day.
func decor_term() -> int:
	if not decor_points.is_valid():
		return 0
	return mini(int(decor_points.call()) / _config.loyalty_decor_points, _config.loyalty_decor_cap)


## Applies one day to one member, then clears the daily flags.
func apply_day(member: StaffMember) -> void:
	var delta: int = pay_term(member) + care_term(member) + social_term(member) + decor_term()
	member.loyalty = clampi(member.loyalty + delta, _config.loyalty_min, _config.loyalty_max)
	if member.loyalty < _config.informer_below:
		member.informer = true
	member.slept_in_place_today = false
	member.meal_failed_today = false
	member.no_unwind_today = false
	member.social_today = false


## Applies one day to every member (call after Payroll.pay_day).
func apply_day_all(members: Array[StaffMember]) -> void:
	for member: StaffMember in members:
		apply_day(member)
