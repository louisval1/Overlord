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

## Returns the tile count of the complete Guildmaster's Table (0 when none).
## Unset = no Table rule (the hard roster_cap alone applies). Remove this and
## cap() to drop the Table size benefit.
var table_tiles_source: Callable = Callable()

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
## changes (no charge, candidate stays) and reason/text say why.
func hire(candidate: Candidate) -> Dictionary:
	if not _pool.has_candidate(candidate):
		return _fail(REASON_NO_CANDIDATE)
	if is_full():
		return _fail(REASON_FULL)
	if not _wallet.spend(_config.hire_fee):
		return _fail(REASON_BROKE)
	_pool.take(candidate)
	var member := StaffMember.new()
	member.id = _next_id
	_next_id += 1
	member.name = candidate.name
	member.role = _config.default_role
	member.skill = candidate.skill
	member.cell = _spawn_cell
	member.loyalty = _config.loyalty_start
	_members.append(member)
	member_hired.emit(member)
	return {"ok": true, "reason": &"", "text": "", "member": member}


## Why a hire would fail right now, or &"" if it would work.
func hire_block_reason() -> StringName:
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


## Current roster cap: crew_base + crew_per_table_tile x tiles of the complete
## Table, never above the hard roster_cap.
func cap() -> int:
	if not table_tiles_source.is_valid() or _config.crew_per_table_tile <= 0:
		return _config.roster_cap
	var tiles: int = maxi(int(table_tiles_source.call()), 0)
	return mini(_config.crew_base + _config.crew_per_table_tile * tiles, _config.roster_cap)


## Members in hire order (a copy).
func members() -> Array[StaffMember]:
	return _members.duplicate()


## Number of staff.
func count() -> int:
	return _members.size()


func _fail(reason: StringName) -> Dictionary:
	return {"ok": false, "reason": reason, "text": _config.text(String(reason)), "member": null}
