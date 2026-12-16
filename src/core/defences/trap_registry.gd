class_name TrapRegistry
extends RefCounted
## All placed traps (design/m45-intruders-and-command.md section 5, story
## M45-S04). One trap per corridor cell; the trap id also sits in the cell's
## `fittings` (MapData). Placing pays up front (Wallet) and makes a foundation
## a Runner builds (TrapJobs); removal refunds 100 percent unbuilt, 50 percent
## built. Only intruders trigger traps: the controller calls
## on_cell_entered, crew never do.
##
## Bell: every crossing of a built bell rings (bell_rang) and then
## sleeps for rearm_seconds (advance()). Net: the first intruder to enter an
## armed built net fires it (net_fired); the trap is then sprung (harmless)
## until a Runner reset_trap job calls reset().

signal trap_added(cell: Vector2i, kind: StringName)
signal trap_removed(cell: Vector2i)
signal trap_built(cell: Vector2i)
## A bell rang for intruder `id`; `reveal_seconds` is how long it is marked seen.
signal bell_rang(cell: Vector2i, id: int, reveal_seconds: float)
## A net fired on intruder `id` (Netted for `netted_seconds`).
signal net_fired(cell: Vector2i, id: int, netted_seconds: float)
## A fired net now waits for a reset job.
signal trap_sprung(cell: Vector2i)
signal trap_reset(cell: Vector2i)

const FITTING_PREFIX := "trap_"

var _catalog: TrapCatalog
var _rules: TrapRules
var _map: MapData
var _wallet: Wallet
var _traps: Dictionary = {} # Vector2i -> {kind, built, sprung, rearm}


func _init(catalog: TrapCatalog, rules: TrapRules, map: MapData, wallet: Wallet = null) -> void:
	_catalog = catalog
	_rules = rules
	_map = map
	_wallet = wallet


func catalog() -> TrapCatalog:
	return _catalog


## Would a trap of `kind` fit on `cell`? {ok, reason}.
func validate(kind: StringName, cell: Vector2i) -> Dictionary:
	var reason: StringName = _rules.cell_reason(kind, cell)
	if reason == &"" and _traps.has(cell):
		reason = &"occupied"
	if reason == &"" and _wallet != null and not (_wallet.can_afford(_catalog.cost_coin(kind)) \
			and _wallet.can_afford_supplies(_catalog.cost_supplies(kind))):
		reason = &"no_funds"
	return {"ok": reason == &"", "reason": reason}


## Places a foundation of `kind` on `cell`, paying up front. {ok, reason}.
func place(kind: StringName, cell: Vector2i) -> Dictionary:
	var check: Dictionary = validate(kind, cell)
	if not bool(check["ok"]):
		return check
	if _wallet != null:
		_wallet.spend(_catalog.cost_coin(kind))
		_wallet.spend_supplies(_catalog.cost_supplies(kind))
	_traps[cell] = {"kind": kind, "built": false, "sprung": false, "rearm": 0.0}
	_write_fitting(cell, kind)
	trap_added.emit(cell, kind)
	return check


## Removes the trap on `cell` and refunds it. {ok, reason, refund}.
func remove(cell: Vector2i) -> Dictionary:
	if not _traps.has(cell):
		return {"ok": false, "reason": &"no_trap", "refund": {}}
	var t: Dictionary = _traps[cell]
	var fraction: float = _catalog.refund_fraction(bool(t["built"]))
	var refund := {"coin": floori(_catalog.cost_coin(t["kind"]) * fraction),
		"supplies": floori(_catalog.cost_supplies(t["kind"]) * fraction)}
	_traps.erase(cell)
	_write_fitting(cell, &"")
	if _wallet != null:
		_wallet.credit(refund["coin"])
		_wallet.credit_supplies(refund["supplies"])
	trap_removed.emit(cell)
	return {"ok": true, "reason": &"", "refund": refund}


## The build job finished: the trap becomes live. False if there is no unbuilt trap.
func finish_build(cell: Vector2i) -> bool:
	if not _traps.has(cell) or bool(_traps[cell]["built"]):
		return false
	_traps[cell]["built"] = true
	trap_built.emit(cell)
	return true


func has_trap(cell: Vector2i) -> bool:
	return _traps.has(cell)


func kind_at(cell: Vector2i) -> StringName:
	return _traps[cell]["kind"] if _traps.has(cell) else &""


func is_built(cell: Vector2i) -> bool:
	return _traps.has(cell) and bool(_traps[cell]["built"])


func is_sprung(cell: Vector2i) -> bool:
	return _traps.has(cell) and bool(_traps[cell]["sprung"])


## True when a built trap would fire for an intruder entering now.
func is_armed(cell: Vector2i) -> bool:
	if not is_built(cell):
		return false
	var t: Dictionary = _traps[cell]
	if t["kind"] == TrapCatalog.NET:
		return not bool(t["sprung"])
	return float(t["rearm"]) <= 0.0


## Cells of all traps.
func cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c: Vector2i in _traps:
		out.append(c)
	return out


## Ages bell re-arm timers by `delta` seconds.
func advance(delta: float) -> void:
	for t: Dictionary in _traps.values():
		if float(t["rearm"]) > 0.0:
			t["rearm"] = maxf(float(t["rearm"]) - delta, 0.0)


## An intruder `id` entered `cell`. Returns &"rang", &"netted" or &"" (nothing happened).
func on_cell_entered(id: int, cell: Vector2i) -> StringName:
	if not is_armed(cell):
		return &""
	var t: Dictionary = _traps[cell]
	if t["kind"] == TrapCatalog.BELL:
		t["rearm"] = _catalog.number(TrapCatalog.BELL, "rearm_seconds", 10.0)
		bell_rang.emit(cell, id, _catalog.number(TrapCatalog.BELL, "reveal_seconds", 30.0))
		return &"rang"
	t["sprung"] = true
	net_fired.emit(cell, id, _catalog.number(TrapCatalog.NET, "netted_seconds", 8.0))
	trap_sprung.emit(cell)
	return &"netted"


## A Runner finished the reset job: the net is armed again. False if not a sprung net.
func reset(cell: Vector2i) -> bool:
	if not is_sprung(cell):
		return false
	_traps[cell]["sprung"] = false
	trap_reset.emit(cell)
	return true


func _write_fitting(cell: Vector2i, kind: StringName) -> void:
	if _map == null:
		return
	var list: Array[StringName] = []
	for f: StringName in _map.get_fittings(cell):
		if not String(f).begins_with(FITTING_PREFIX):
			list.append(f)
	if kind != &"":
		list.append(StringName(FITTING_PREFIX + String(kind)))
	_map.set_fittings(cell, list)
