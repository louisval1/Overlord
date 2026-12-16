class_name PrisonerService
extends RefCounted
## Prisoner decisions (M45-S11, design/m45-intruders-and-command.md sections 8, 9).
## One decision per captive: Ransom (pays HoldingConfig.ransom(type) Coin; none for
## Watch types), Recruit (disabled until M45-S11b) or Release (walks out through the
## entrance, no payoff). Every decision writes a `suspicion_log` entry from
## command.json suspicion_deltas. Execute is not built: `witness_kill` is its hook
## (Loyalty kill_witness_loyalty for Runners and Lookouts within kill_witness_radius).

signal prisoner_decided(captive_id: int, option_id: StringName)

const RANSOM := &"ransom"
const RECRUIT := &"recruit"
const RELEASE := &"release"
const NOT_RECRUITABLE := "This one cannot be recruited"

var suspicion_log: SuspicionLog

var _holding: HoldingService
var _intruders: IntruderController
var _wallet: Wallet
var _config: HoldingConfig
var _command: CommandConfig
var _members: Callable # () -> Array[StaffMember]; empty = no crew
var _tick: Callable # () -> int, optional
var _decided: Dictionary = {} # captive id -> option id
var _roster: StaffRoster
var _recruitable: Callable # (type id) -> bool


func _init(holding: HoldingService, intruders: IntruderController, wallet: Wallet, config: HoldingConfig,
		command: CommandConfig, members: Callable = Callable(), tick_provider: Callable = Callable()) -> void:
	_holding = holding
	_intruders = intruders
	_wallet = wallet
	_config = config
	_command = command
	_members = members
	_tick = tick_provider
	suspicion_log = SuspicionLog.new(config.suspicion_log_max)


## Wires Recruit: the roster the recruit joins and `recruitable(type_id) -> bool`.
func bind_recruiting(roster: StaffRoster, recruitable: Callable) -> void:
	_roster = roster
	_recruitable = recruitable


## The three options of a captive: {id, label, enabled, reason}. Empty for an unknown captive.
func options_for(captive_id: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var c: Captive = _holding.captive(captive_id)
	if c == null:
		return out
	var done: bool = _decided.has(captive_id)
	var ransom: int = _config.ransom(c.type_id)
	var ransom_reason: String = ""
	if done:
		ransom_reason = "Already decided"
	elif not _config.has_ransom(c.type_id):
		ransom_reason = "The Watch pays no ransom"
	out.append({"id": RANSOM, "label": "Ransom (%d Coin)" % ransom, "enabled": ransom_reason == "", "reason": ransom_reason})
	var recruit_reason: String = ""
	if done:
		recruit_reason = "Already decided"
	elif _roster == null or (_recruitable.is_valid() and not bool(_recruitable.call(c.type_id))):
		recruit_reason = NOT_RECRUITABLE
	else:
		var block: StringName = _roster.recruit_block_reason()
		if block != &"":
			recruit_reason = _roster.reason_text(block)
	out.append({"id": RECRUIT, "label": "Recruit", "enabled": recruit_reason == "", "reason": recruit_reason})
	out.append({"id": RELEASE, "label": "Release", "enabled": not done, "reason": "Already decided" if done else ""})
	return out


## Applies one decision. Returns {ok, reason, text}; refused when the captive is
## unknown, already decided, or the option is disabled.
func decide(captive_id: int, option_id: StringName) -> Dictionary:
	var c: Captive = _holding.captive(captive_id)
	if c == null:
		return _result(false, "No such captive" if not _decided.has(captive_id) else "Already decided", "")
	for opt: Dictionary in options_for(captive_id):
		if opt["id"] == option_id:
			if not bool(opt["enabled"]):
				return _result(false, String(opt["reason"]), "")
			return _apply(c, option_id)
	return _result(false, "Unknown option", "")


## Execute hook (story M45-S11c): Runners and Lookouts within kill_witness_radius of
## `cell` lose kill_witness_loyalty Loyalty. Returns how many witnessed.
func witness_kill(cell: Vector2i) -> int:
	if not _members.is_valid():
		return 0
	var n: int = 0
	for m: StaffMember in (_members.call() as Array[StaffMember]):
		if (m.role == &"runner" or m.role == &"lookout") and Engagement.distance(m.cell, cell) <= _command.kill_witness_radius:
			m.loyalty = clampi(m.loyalty + _command.kill_witness_loyalty, 0, 100)
			n += 1
	return n


func _apply(c: Captive, option_id: StringName) -> Dictionary:
	var id: int = c.intruder_id
	var text: String = ""
	var watch: bool = not _config.has_ransom(c.type_id)
	_decided[id] = option_id
	if option_id == RANSOM:
		var coin: int = _config.ransom(c.type_id)
		_wallet.credit(coin)
		_holding.release(id)
		_intruders.release(id)
		_log(&"ransom", _command.suspicion_delta(&"ransom"))
		text = "Ransom paid: %d Coin" % coin
	elif option_id == RECRUIT:
		var res: Dictionary = _roster.recruit("Recruit %d" % id, _config.recruit_loyalty)
		if not bool(res["ok"]):
			_decided.erase(id)
			return _result(false, String(res["text"]), "")
		_holding.release(id)
		_intruders.release(id)
		_log(&"recruit", _command.suspicion_delta(&"recruit"))
		text = "Recruited as a Runner"
	else:
		_holding.release(id)
		_intruders.walk_out(id, IntruderController.LEAVING, &"released")
		var delta: int = _command.suspicion_delta(&"release_watchman") if watch else 0
		_log(&"release_watchman" if watch else &"release", delta)
		text = "Prisoner released"
	prisoner_decided.emit(id, option_id)
	return _result(true, "", text)


func _log(kind: StringName, amount: int) -> void:
	suspicion_log.add(kind, amount, int(_tick.call()) if _tick.is_valid() else 0)


func _result(ok: bool, reason: String, text: String) -> Dictionary:
	return {"ok": ok, "reason": reason, "text": text}
