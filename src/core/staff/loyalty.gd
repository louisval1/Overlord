class_name Loyalty
extends RefCounted
## Loyalty daily rule and informer flag (spec: design/m4-economy-and-needs.md
## section 7). Runs at day change after wages: dL = pay_term + care_term,
## clamped; informer is set when Loyalty < informer_below and never cleared.
## All numbers from StaffConfig (staff.json "loyalty").

var _config: StaffConfig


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


## care_term from Food and Rest (both low terms can apply).
func care_term(member: StaffMember) -> int:
	var hungry: bool = member.food < _config.food_seek_below
	var tired: bool = member.rest < _config.rest_seek_below
	if not hungry and not tired:
		return _config.loyalty_care_ok
	var term: int = 0
	if hungry:
		term += _config.loyalty_hungry
	if tired:
		term += _config.loyalty_tired
	return term


## Applies one day to one member.
func apply_day(member: StaffMember) -> void:
	member.loyalty = clampi(member.loyalty + pay_term(member) + care_term(member), _config.loyalty_min, _config.loyalty_max)
	if member.loyalty < _config.informer_below:
		member.informer = true


## Applies one day to every member (call after Payroll.pay_day).
func apply_day_all(members: Array[StaffMember]) -> void:
	for member: StaffMember in members:
		apply_day(member)
