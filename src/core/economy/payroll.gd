class_name Payroll
extends RefCounted
## Wages at payday (spec: design/m4-economy-and-needs.md section 3).
## Staff in id order: due = owed + wage; pay in full or carry, no partial pay.

## Emitted after a member was paid in full.
signal wage_paid(member_id: int, amount: int)
## Emitted after a member could not be paid (owed carries over).
signal wage_missed(member_id: int, owed: int, days_late: int)

var _config: StaffConfig
var _wallet: Wallet
var _roster: StaffRoster


## Binds the wage table (staff.json roles.<id>.wage), the wallet and the roster.
func _init(config: StaffConfig, wallet: Wallet, roster: StaffRoster) -> void:
	_config = config
	_wallet = wallet
	_roster = roster


## Runs one payday.
func pay_day() -> void:
	var members: Array[StaffMember] = _roster.members()
	members.sort_custom(func(a: StaffMember, b: StaffMember) -> bool: return a.id < b.id)
	for member: StaffMember in members:
		var due: int = member.owed + _config.wage_of(member.role)
		if _wallet.spend(due):
			member.owed = 0
			member.days_late = 0
			wage_paid.emit(member.id, due)
		else:
			member.owed = due
			member.days_late += 1
			wage_missed.emit(member.id, due, member.days_late)
