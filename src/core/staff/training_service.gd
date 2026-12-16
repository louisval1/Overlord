class_name TrainingService
extends RefCounted
## Retrain job (M45-T1): a Runner trains into another live role in the matching job room.
## The fee is paid up front, the trainee is off duty until the timer ends, cancelling
## refunds half. Pure logic over the roster, wallet and config; the job site comes from
## `site_source`, a Callable (role: StringName) -> {ok, mult, reason, via} supplied by main.

signal started(member_id: int, role: StringName)
signal finished(member_id: int, role: StringName)
signal cancelled(member_id: int)

const REASON_NO_MEMBER := &"no_member"
const REASON_NOT_RUNNER := &"not_runner"
const REASON_NOT_TRAINABLE := &"not_trainable"
const REASON_NOT_LIVE := &"not_live"
const REASON_BUSY := &"already_training"
const REASON_NO_SITE := &"no_site"
const REASON_BROKE := &"broke"
const REASON_NO_SUPPLIES := &"no_supplies"

## Called as (role) -> {ok: bool, mult: float, reason: StringName, via: StringName}.
var site_source: Callable = Callable()

var _config: StaffConfig
var _roster: StaffRoster
var _wallet: Wallet
var _ticks_per_minute: float
var _ticks_per_second: float = 1.0
var _sessions: Dictionary = {} # member id -> {role, left, total, coin, supplies}


## `ticks_per_second` converts the data's game minutes to ticks (60 s per minute).
func _init(config: StaffConfig, roster: StaffRoster, wallet: Wallet, ticks_per_second: int) -> void:
	_config = config
	_roster = roster
	_wallet = wallet
	_ticks_per_second = maxf(float(ticks_per_second), 1.0)
	_ticks_per_minute = 60.0 * _ticks_per_second


## Simulation ticks per second (for turning ticks into minutes on screen).
func ticks_per_second() -> float:
	return _ticks_per_second


## What training `role` costs: {ok, coin, supplies, ticks, reason}. Checks only the role and the
## job site, not a member or funds, so the panel can label its button.
func quote(role: StringName) -> Dictionary:
	var out: Dictionary = {"ok": false, "coin": 0, "supplies": 0, "ticks": 0, "reason": REASON_NOT_TRAINABLE}
	var block: Dictionary = _config.training_of(role)
	if block.is_empty():
		return out
	if not _config.is_live(role):
		out["reason"] = REASON_NOT_LIVE
		return out
	var site: Dictionary = site_source.call(role) if site_source.is_valid() else {"ok": true, "mult": 1.0}
	out["coin"] = int(block.get("coin", 0))
	out["supplies"] = int(block.get("supplies", 0))
	out["ticks"] = maxi(int(round(float(block.get("minutes", 1)) * float(site.get("mult", 1.0)) * _ticks_per_minute)), 1)
	if not bool(site.get("ok", false)):
		out["reason"] = StringName(site.get("reason", REASON_NO_SITE))
		return out
	out["ok"] = true
	out["reason"] = &""
	return out


## Starts retraining a Runner. Nothing changes on failure. Returns {ok, reason}.
func start(member_id: int, role: StringName) -> Dictionary:
	var member: StaffMember = _member(member_id)
	if member == null:
		return {"ok": false, "reason": REASON_NO_MEMBER}
	if member.role != _config.default_role:
		return {"ok": false, "reason": REASON_NOT_RUNNER}
	if _sessions.has(member_id):
		return {"ok": false, "reason": REASON_BUSY}
	var q: Dictionary = quote(role)
	if not bool(q["ok"]):
		return {"ok": false, "reason": q["reason"]}
	if not _wallet.can_afford(int(q["coin"])):
		return {"ok": false, "reason": REASON_BROKE}
	if not _wallet.can_afford_supplies(int(q["supplies"])):
		return {"ok": false, "reason": REASON_NO_SUPPLIES}
	_wallet.spend(int(q["coin"]))
	_wallet.spend_supplies(int(q["supplies"]))
	var site: Dictionary = site_source.call(role) if site_source.is_valid() else {}
	_sessions[member_id] = {"role": role, "left": int(q["ticks"]), "total": int(q["ticks"]),
		"coin": int(q["coin"]), "supplies": int(q["supplies"]), "via": StringName(site.get("via", &""))}
	started.emit(member_id, role)
	return {"ok": true, "reason": &""}


## Cancels a running session and refunds half the fee (rounded down). False if none runs.
func cancel(member_id: int) -> bool:
	if not _sessions.has(member_id):
		return false
	var s: Dictionary = _sessions[member_id]
	_sessions.erase(member_id)
	_wallet.credit(int(s["coin"]) / 2)
	_wallet.credit_supplies(int(s["supplies"]) / 2)
	cancelled.emit(member_id)
	return true


## True while the member is training (off duty).
func is_training(member_id: int) -> bool:
	return _sessions.has(member_id)


## {role, left, total} ticks of a running session, {} when none.
func progress_of(member_id: int) -> Dictionary:
	if not _sessions.has(member_id):
		return {}
	var s: Dictionary = _sessions[member_id]
	return {"role": s["role"], "left": int(ceil(float(s["left"]))), "total": s["total"]}


## Advances every session by `ticks`; the role changes when a timer ends.
func advance(ticks: int) -> void:
	for member_id: int in _sessions.keys():
		var s: Dictionary = _sessions[member_id]
		s["left"] = float(s["left"]) - float(ticks) * _pace(s)
		if float(s["left"]) > 0.0:
			continue
		_sessions.erase(member_id)
		var member: StaffMember = _member(member_id)
		if member != null:
			member.role = s["role"]
			var block: Dictionary = _config.training_of(s["role"])
			if StringName(String(block.get("piece", ""))) != &"" and s.get("via", &"") == StringName(String(block.get("piece", ""))):
				member.pit_fight = int(block.get("pit_fight_on_finish", 0)) # the Rat Pit toughens them
			finished.emit(member_id, s["role"])


## Training speed of a session: two trainees for the same role at the same site learn faster (partner_mult).
func _pace(s: Dictionary) -> float:
	var block: Dictionary = _config.training_of(s["role"])
	var partner: float = float(block.get("partner_mult", 1.0))
	if partner <= 1.0:
		return 1.0
	var same: int = 0
	for other: Variant in _sessions.values():
		if (other as Dictionary)["role"] == s["role"]:
			same += 1
	return partner if same > 1 else 1.0


func _member(member_id: int) -> StaffMember:
	for m: StaffMember in _roster.members():
		if m.id == member_id:
			return m
	return null
