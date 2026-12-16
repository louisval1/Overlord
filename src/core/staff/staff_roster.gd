class_name StaffRoster
extends RefCounted
## The hired staff (M3 spec 4.1). Hiring charges the Wallet the hire fee,
## takes the candidate out of the pool and spawns a worker on the spawn cell.

## Emitted after a member joined the roster.
signal member_hired(member: StaffMember)

const REASON_FULL: StringName = &"roster_full"
const REASON_BROKE: StringName = &"cannot_afford"
const REASON_NO_TABLE: StringName = &"no_table"
const REASON_NO_CANDIDATE: StringName = &"no_such_candidate"
const REASON_NO_ROLE: StringName = &"role_not_hireable"

## Returns true when a complete Table zone has its map table BUILT (Z6,
## design/zones-and-furniture.md section 2). Unset = no Table rule.
var table_ready_source: Callable = Callable()

var _config: StaffConfig
var _wallet: Wallet
var _pool: CandidatePool
var _spawn_cell: Vector2i
var _members: Array[StaffMember] = []
var _next_id: int = 1


func _init(config: StaffConfig, wallet: Wallet, pool: CandidatePool, spawn_cell: Vector2i) -> void:
	_config = config
	_wallet = wallet
	_pool = pool
	_spawn_cell = spawn_cell


## Hires a candidate. Returns {ok, reason, text, member}; on failure nothing
## changes (no charge, candidate stays) and reason/text say why. `role` is the
## role to hire as (&"" = the default role); a non-live role is refused.
func hire(candidate: Candidate, role: StringName = &"") -> Dictionary:
	var hired_role: StringName = _config.default_role if role == &"" else role
	if not _pool.has_candidate(candidate):
		return _fail(REASON_NO_CANDIDATE)
	if not _config.is_live(hired_role):
		return _fail(REASON_NO_ROLE)
	if not _table_ready():
		return _fail(REASON_NO_TABLE)
	if is_full():
		return _fail(REASON_FULL)
	if not _wallet.spend(_config.hire_fee):
		return _fail(REASON_BROKE)
	_pool.take(candidate)
	var member := StaffMember.new()
	member.id = _next_id
	_next_id += 1
	member.name = candidate.name
	member.role = hired_role
	member.skill = candidate.skill
	member.cell = _spawn_cell
	member.loyalty = _config.loyalty_start
	_members.append(member)
	member_hired.emit(member)
	return {"ok": true, "reason": &"", "text": "", "member": member}


## Recruits a captive as a Runner: no hire fee and no candidate, but a built map table and a
## free roster slot are still needed. `loyalty` is the new member's Loyalty (holding.json).
## Returns {ok, reason, text, member}; nothing changes on failure.
func recruit(person_name: String, loyalty: int, role: StringName = &"runner") -> Dictionary:
	if not _table_ready():
		return _fail(REASON_NO_TABLE)
	if is_full():
		return _fail(REASON_FULL)
	var member := StaffMember.new()
	member.id = _next_id
	_next_id += 1
	member.name = person_name
	member.role = role
	member.skill = 1.0
	member.cell = _spawn_cell
	member.loyalty = loyalty
	_members.append(member)
	member_hired.emit(member)
	return {"ok": true, "reason": &"", "text": "", "member": member}


## Puts a saved member back (loading a save): no fee, no candidate; needs and Loyalty as saved.
func restore_member(data: Dictionary) -> StaffMember:
	var member := StaffMember.new()
	member.id = int(data["id"])
	_next_id = maxi(_next_id, member.id + 1)
	member.name = String(data["name"])
	member.role = StringName(data["role"])
	member.cell = Vector2i(int(data["x"]), int(data["y"]))
	member.skill = float(data.get("skill", 1.0))
	member.owed = int(data.get("owed", 0))
	member.days_late = int(data.get("days_late", 0))
	member.food = float(data.get("food", 100.0))
	member.rest = float(data.get("rest", 100.0))
	member.recreation = float(data.get("recreation", 100.0))
	member.loyalty = int(data.get("loyalty", 50))
	member.informer = bool(data.get("informer", false))
	_members.append(member)
	member_hired.emit(member)
	return member


## Why a recruit would fail right now, or &"" if it would work (no fee involved).
func recruit_block_reason() -> StringName:
	if not _table_ready():
		return REASON_NO_TABLE
	if is_full():
		return REASON_FULL
	return &""


## Why a hire would fail right now, or &"" if it would work.
func hire_block_reason() -> StringName:
	if not _table_ready():
		return REASON_NO_TABLE
	if is_full():
		return REASON_FULL
	if not _wallet.can_afford(_config.hire_fee):
		return REASON_BROKE
	return &""


## Player text for a block reason ("" for none).
func reason_text(reason: StringName) -> String:
	return "" if reason == &"" else _config.text(String(reason))


## True when the roster is at its cap.
func is_full() -> bool:
	return _members.size() >= cap()


## Roster cap: the hard roster_cap.
func cap() -> int:
	return _config.roster_cap


func _table_ready() -> bool:
	return not table_ready_source.is_valid() or bool(table_ready_source.call())


## Members in hire order (a copy).
func members() -> Array[StaffMember]:
	return _members.duplicate()


## Number of staff.
func count() -> int:
	return _members.size()


func _fail(reason: StringName) -> Dictionary:
	return {"ok": false, "reason": reason, "text": _config.text(String(reason)), "member": null}
