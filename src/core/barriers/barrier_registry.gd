class_name BarrierRegistry
extends RefCounted
## All barriers by id and by edge (design/walls-and-doors.md sections 5, 6).
## Pays and refunds through an optional Wallet. Signals follow spec 6, plus
## `edge_changed` which the NavGrid listens to.

signal barrier_added(id: int)
signal barrier_removed(id: int)
signal barrier_state_changed(id: int, old_state: StringName, new_state: StringName)
signal door_mode_changed(id: int, old_mode: StringName, new_mode: StringName, source: StringName)
signal door_opened(id: int, by_kind: StringName)
signal door_closed(id: int)
signal barrier_damaged(id: int, hp: int)
signal barrier_broken(id: int)
## Any change that can alter passability of the edge a-b.
signal edge_changed(a: Vector2i, b: Vector2i)

var _catalog: BarrierCatalog
var _wallet: Wallet
var _records: Dictionary = {} # int -> BarrierRecord
var _by_edge: Dictionary = {} # Vector4i -> BarrierRecord
var _next_id: int = 1


func _init(catalog: BarrierCatalog, wallet: Wallet = null) -> void:
	_catalog = catalog
	_wallet = wallet


## Canonical key of an edge, independent of the argument order.
static func edge_key(a: Vector2i, b: Vector2i) -> Vector4i:
	if a.x > b.x or (a.x == b.x and a.y > b.y):
		return Vector4i(b.x, b.y, a.x, a.y)
	return Vector4i(a.x, a.y, b.x, b.y)


## The record with this id, or null.
func get_record(id: int) -> BarrierRecord:
	return _records.get(id, null)


## The barrier on the edge a-b, or null.
func at_edge(a: Vector2i, b: Vector2i) -> BarrierRecord:
	return _by_edge.get(edge_key(a, b), null)


## Every record (copy).
func all() -> Array[BarrierRecord]:
	var out: Array[BarrierRecord] = []
	for rec: BarrierRecord in _records.values():
		out.append(rec)
	return out


func count() -> int:
	return _records.size()


## All leaves of a piece (just the record itself for singles).
func members(rec: BarrierRecord) -> Array[BarrierRecord]:
	var out: Array[BarrierRecord] = []
	if rec.group_id < 0:
		out.append(rec)
		return out
	for other: BarrierRecord in _records.values():
		if other.group_id == rec.group_id:
			out.append(other)
	return out


## Places a barrier on the edge a-b and pays its cost up front (Foundation
## unless `built`). Null if the edge is not a neighbour pair, is taken, the
## tier is unknown or is a double door (use add_double), or it is unaffordable.
func add(a: Vector2i, b: Vector2i, kind: StringName, tier: StringName, built: bool = false) -> BarrierRecord:
	if not _catalog.has_tier(kind, tier) or _catalog.leaves(kind, tier) != 1:
		return null
	if not _edge_free(a, b) or not _pay(_catalog.cost_coin(kind, tier), _catalog.cost_supplies(kind, tier)):
		return null
	return _create(a, b, kind, tier, built, 0, -1)


## Places a double door over two parallel neighbouring edges (a1-b1, a2-b2),
## paying once. Two leaves with their own HP. Null if invalid.
func add_double(a1: Vector2i, b1: Vector2i, a2: Vector2i, b2: Vector2i, tier: StringName = &"double", built: bool = false) -> BarrierRecord:
	if not _catalog.has_tier(&"door", tier) or _catalog.leaves(&"door", tier) != 2:
		return null
	var dir1: Vector2i = b1 - a1
	var dir2: Vector2i = b2 - a2
	if dir1 != dir2 and dir1 != -dir2:
		return null
	var offset: Vector2i = a2 - a1
	if absi(offset.x) + absi(offset.y) != 1 or offset.x * dir1.x + offset.y * dir1.y != 0:
		return null
	if not _edge_free(a1, b1) or not _edge_free(a2, b2):
		return null
	if not _pay(_catalog.cost_coin(&"door", tier), _catalog.cost_supplies(&"door", tier)):
		return null
	var first: BarrierRecord = _create(a1, b1, &"door", tier, built, 0, -1)
	first.group_id = first.id
	_create(a2, b2, &"door", tier, built, 1, first.id)
	return first


## Marks a Foundation as built (Closed, full HP). All leaves of a piece.
func finish_build(id: int) -> bool:
	var rec: BarrierRecord = get_record(id)
	if rec == null or rec.built:
		return false
	for leaf: BarrierRecord in members(rec):
		leaf.built = true
		leaf.hp = _catalog.hp(leaf.kind, leaf.tier)
		set_state(leaf.id, BarrierRecord.STATE_OPEN if leaf.mode == BarrierRecord.MODE_OPEN else BarrierRecord.STATE_CLOSED)
	return true


## Removes a piece (all leaves) and refunds 100 percent if unbuilt, 50 percent
## if built (rounded down). Returns {coin, supplies}; empty if unknown id.
func remove(id: int) -> Dictionary:
	var rec: BarrierRecord = get_record(id)
	if rec == null:
		return {}
	var refund: Dictionary = _refund_of(rec)
	for leaf: BarrierRecord in members(rec):
		_drop(leaf)
	_credit(refund["coin"], refund["supplies"])
	return refund


## Upgrade or replace in place (spec 5.4). A dearer tier of the same kind
## pays new minus old and keeps mode and roles (Foundation state kept, so the
## old piece keeps working; the tier numbers switch at once). Anything else
## (cheaper tier, other kind) pays full price and refunds the old piece
## (100 percent unbuilt, 50 percent built). Null if refused (unknown tier, same
## tier, multi-leaf, unaffordable).
func change(id: int, kind: StringName, tier: StringName) -> BarrierRecord:
	var rec: BarrierRecord = get_record(id)
	if rec == null or not _catalog.has_tier(kind, tier) or (kind == rec.kind and tier == rec.tier):
		return null
	if _catalog.leaves(kind, tier) != 1 or rec.group_id >= 0:
		return null
	var new_coin: int = _catalog.cost_coin(kind, tier)
	var new_sup: int = _catalog.cost_supplies(kind, tier)
	var old_coin: int = _catalog.cost_coin(rec.kind, rec.tier)
	if kind == rec.kind and new_coin > old_coin:
		if not _pay(new_coin - old_coin, maxi(0, new_sup - _catalog.cost_supplies(rec.kind, rec.tier))):
			return null
		rec.tier = tier
		rec.hp = _catalog.hp(kind, tier) if rec.built else rec.hp
		if kind == &"door" and not _catalog.allowed_modes(tier).has(rec.mode):
			rec.mode = _catalog.default_mode(tier)
		edge_changed.emit(rec.cell_a, rec.cell_b)
		return rec
	var refund: Dictionary = _refund_of(rec)
	if _wallet != null and (not _wallet.can_afford(new_coin - refund["coin"]) or not _wallet.can_afford_supplies(new_sup - refund["supplies"])):
		return null
	var a: Vector2i = rec.cell_a
	var b: Vector2i = rec.cell_b
	_drop(rec)
	_credit(refund["coin"], refund["supplies"])
	_pay(new_coin, new_sup)
	return _create(a, b, kind, tier, false, 0, -1)


## Sets a state, emitting barrier_state_changed and edge_changed.
func set_state(id: int, new_state: StringName) -> void:
	var rec: BarrierRecord = get_record(id)
	if rec == null or rec.state == new_state:
		return
	var old: StringName = rec.state
	rec.state = new_state
	barrier_state_changed.emit(id, old, new_state)
	edge_changed.emit(rec.cell_a, rec.cell_b)


## Marks a hidden door Found (or not) and refreshes its edge.
func set_found(id: int, value: bool = true) -> void:
	var rec: BarrierRecord = get_record(id)
	if rec == null or rec.found == value:
		return
	rec.found = value
	edge_changed.emit(rec.cell_a, rec.cell_b)


## Reduces HP; at 0 a door becomes Broken, a wall Rubble.
func apply_damage(id: int, amount: int) -> void:
	var rec: BarrierRecord = get_record(id)
	if rec == null or rec.state == BarrierRecord.STATE_BROKEN or rec.state == BarrierRecord.STATE_RUBBLE:
		return
	rec.hp = maxi(0, rec.hp - amount)
	barrier_damaged.emit(id, rec.hp)
	edge_changed.emit(rec.cell_a, rec.cell_b) # breach cost depends on current HP
	if rec.hp == 0:
		set_state(id, BarrierRecord.STATE_BROKEN if rec.is_door() else BarrierRecord.STATE_RUBBLE)
		barrier_broken.emit(id)


## Restores a Broken door or Rubble wall (all leaves of the piece) to full HP,
## Closed (Open for an Open-mode door). False if nothing needed repair.
func repair(id: int) -> bool:
	var rec: BarrierRecord = get_record(id)
	if rec == null:
		return false
	var done: bool = false
	for leaf: BarrierRecord in members(rec):
		if leaf.state != BarrierRecord.STATE_BROKEN and leaf.state != BarrierRecord.STATE_RUBBLE:
			continue
		leaf.hp = _catalog.hp(leaf.kind, leaf.tier)
		set_state(leaf.id, BarrierRecord.STATE_OPEN if leaf.is_door() and leaf.mode == BarrierRecord.MODE_OPEN else BarrierRecord.STATE_CLOSED)
		done = true
	return done


## Puts a saved barrier back (loading a save): same id, group, leaf and state; nothing is charged.
func restore(data: Dictionary) -> BarrierRecord:
	var a := Vector2i(int(data["ax"]), int(data["ay"]))
	var b := Vector2i(int(data["bx"]), int(data["by"]))
	var kind := StringName(data["kind"])
	var tier := StringName(data["tier"])
	if not _catalog.has_tier(kind, tier) or not _edge_free(a, b):
		return null
	_next_id = maxi(_next_id, int(data["id"]))
	var rec: BarrierRecord = _create(a, b, kind, tier, bool(data["built"]), int(data.get("leaf", 0)), int(data.get("group", -1)))
	if rec.id != int(data["id"]):
		_records.erase(rec.id)
		rec.id = int(data["id"])
		_records[rec.id] = rec
		_next_id = maxi(_next_id, rec.id + 1)
	rec.state = StringName(data.get("state", rec.state))
	rec.hp = int(data.get("hp", rec.hp))
	rec.found = bool(data.get("found", false))
	if kind == &"door":
		rec.mode = StringName(data.get("mode", rec.mode))
		var roles: Array[StringName] = []
		for r: Variant in data.get("roles", []):
			roles.append(StringName(r))
		rec.roles = roles
		rec.crew_may_unbar = bool(data.get("crew_may_unbar", false))
	return rec


func _edge_free(a: Vector2i, b: Vector2i) -> bool:
	var step: Vector2i = b - a
	return absi(step.x) + absi(step.y) == 1 and not _by_edge.has(edge_key(a, b))


func _create(a: Vector2i, b: Vector2i, kind: StringName, tier: StringName, built: bool, leaf: int, group: int) -> BarrierRecord:
	var rec := BarrierRecord.new()
	rec.id = _next_id
	_next_id += 1
	rec.cell_a = a
	rec.cell_b = b
	rec.kind = kind
	rec.tier = tier
	rec.leaf = leaf
	rec.group_id = group
	rec.built = built
	rec.hp = _catalog.hp(kind, tier)
	rec.state = BarrierRecord.STATE_CLOSED if built else BarrierRecord.STATE_FOUNDATION
	if kind == &"door":
		rec.mode = _catalog.default_mode(tier)
		rec.roles = _catalog.default_roles(tier)
		if built and rec.mode == BarrierRecord.MODE_OPEN:
			rec.state = BarrierRecord.STATE_OPEN
	_records[rec.id] = rec
	_by_edge[edge_key(a, b)] = rec
	barrier_added.emit(rec.id)
	edge_changed.emit(a, b)
	return rec


func _drop(rec: BarrierRecord) -> void:
	_records.erase(rec.id)
	_by_edge.erase(edge_key(rec.cell_a, rec.cell_b))
	barrier_removed.emit(rec.id)
	edge_changed.emit(rec.cell_a, rec.cell_b)


func _refund_of(rec: BarrierRecord) -> Dictionary:
	var fraction: float = _catalog.refund_fraction(rec.built)
	return {
		"coin": floori(_catalog.cost_coin(rec.kind, rec.tier) * fraction),
		"supplies": floori(_catalog.cost_supplies(rec.kind, rec.tier) * fraction),
	}


func _pay(coin: int, supplies: int) -> bool:
	if _wallet == null:
		return true
	if not _wallet.can_afford(coin) or not _wallet.can_afford_supplies(supplies):
		return false
	_wallet.spend(coin)
	_wallet.spend_supplies(supplies)
	return true


func _credit(coin: int, supplies: int) -> void:
	if _wallet != null:
		_wallet.credit(coin)
		_wallet.credit_supplies(supplies)
