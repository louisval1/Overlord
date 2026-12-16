class_name IntruderKnowledge
extends KnowledgeSource
## Per-intruder fog of knowledge (story M45-S05b; design/m45-intruders-and-command.md
## sections 3 and 5, design/walls-and-doors.md "seen barriers" and vault hint).
##
## Each intruder keeps the cells it has seen and the barriers it has seen.
## Sight: every cell within `sight.intruder_radius` (intruders.json) that a
## straight grid line reaches. A non-walkable cell is seen but stops the line;
## a Closed barrier is seen but stops it too (the cell behind stays unknown),
## an Open, Broken or Rubble one lets sight through. A hidden door that is not
## Found looks like wall (never a seen barrier). Planning runs only over known
## walkable cells and seen barriers (Frontier.search); an unknown cell is
## entered only as the last step across a seen barrier. Goals are hinted per
## type (`sight.hint_range_<goal>`) and the first sighting of a door whose tier
## is in `vault_hint.tiers` makes the room behind it a probable goal.

var _nav: NavGrid
var _registry: BarrierRegistry
var _resolver: BreachResolver
var _config: IntruderConfig
var _walk: IntruderWalkability
## intruder id -> {known, seen, examined: Dictionary; vault: Array[Vector2i]; at: Vector2i; ver: int}
var _state: Dictionary = {}
var _version: int = 0


func _init(route: IntruderRoute, nav: NavGrid, registry: BarrierRegistry, resolver: BreachResolver, config: IntruderConfig) -> void:
	super(route)
	_nav = nav
	_registry = registry
	_resolver = resolver
	_config = config
	_walk = IntruderWalkability.new(resolver)
	registry.edge_changed.connect(func(_a: Vector2i, _b: Vector2i) -> void: _version += 1)


## True if the intruder has seen the cell.
func is_known(intruder: Intruder, cell: Vector2i) -> bool:
	return _st(intruder)["known"].has(cell)


## True if the intruder has seen the barrier (a hidden unfound door never counts).
func has_seen_barrier(intruder: Intruder, barrier_id: int) -> bool:
	return _st(intruder)["seen"].has(barrier_id)


## Number of known cells (diagnostics).
func known_count(intruder: Intruder) -> int:
	return (_st(intruder)["known"] as Dictionary).size()


## Room cells behind vault doors this intruder has seen and not yet entered.
func vault_cells(intruder: Intruder) -> Array[Vector2i]:
	var st: Dictionary = _st(intruder)
	var out: Array[Vector2i] = []
	for v: Vector2i in st["vault"]:
		if not st["known"].has(v):
			out.append(v)
	return out


func forget(intruder_id: int) -> void:
	_state.erase(intruder_id)


func note_moved(intruder: Intruder) -> void:
	reveal(intruder)


## Looks around from the intruder's cell. Skipped when nothing changed since the
## last look unless `force`.
func reveal(intruder: Intruder, force: bool = false) -> void:
	var st: Dictionary = _st(intruder)
	var origin: Vector2i = intruder.cell
	if not force and st["at"] == origin and int(st["ver"]) == _version:
		return
	st["at"] = origin
	st["ver"] = _version
	st["known"][origin] = true
	var r: int = maxi(int(_config.sight_value("intruder_radius")), 1)
	for dy: int in range(-r, r + 1):
		for dx: int in range(-r, r + 1):
			if dx * dx + dy * dy <= r * r and (dx != 0 or dy != 0):
				_see_line(st, origin, origin + Vector2i(dx, dy))


func plan(intruder: Intruder, from: Vector2i, goal: Vector2i) -> Dictionary:
	reveal(intruder)
	var st: Dictionary = _st(intruder)
	if not st["known"].has(goal) or not _nav.is_walkable(goal):
		return no_plan()
	var cells: Array[Vector2i] = Frontier.search(from, st["known"], _nav.is_walkable, _edge_cost_for(st, intruder.type_id, intruder),
		func(_a: Vector2i, _b: Vector2i) -> bool: return false,
		func(c: Vector2i) -> bool: return c == goal)
	return _priced(cells, intruder.type_id, false)


func knows_goal(intruder: Intruder, goal_id: StringName, goal_cell: Vector2i) -> bool:
	var st: Dictionary = _st(intruder)
	if st["known"].has(goal_cell):
		return true
	var hint: float = _config.sight_value("hint_range_" + String(goal_id))
	if hint > 0.0 and Vector2(intruder.cell - goal_cell).length() <= hint:
		return true
	if goal_id in _config.vault_hint_goals():
		for v: Vector2i in vault_cells(intruder):
			if absi(v.x - goal_cell.x) + absi(v.y - goal_cell.y) <= _config.vault_hint_range():
				return true
	return false


func explore(intruder: Intruder, from: Vector2i, toward: Vector2i = GridMath.INVALID_CELL) -> Dictionary:
	reveal(intruder)
	var st: Dictionary = _st(intruder)
	var known: Dictionary = st["known"]
	var cost: Callable = _edge_cost_for(st, intruder.type_id, intruder)
	var enter: Callable = func(a: Vector2i, b: Vector2i) -> bool:
		var rec: BarrierRecord = _registry.at_edge(a, b)
		return rec != null and st["seen"].has(rec.id)
	var cells: Array[Vector2i] = []
	var goal_id: StringName = StringName(String(_config.type_def(intruder.type_id)["goal"]))
	if goal_id in _config.vault_hint_goals():
		var vaults: Array[Vector2i] = vault_cells(intruder)
		if not vaults.is_empty():
			cells = Frontier.search(from, known, _nav.is_walkable, cost, enter,
				func(c: Vector2i) -> bool: return c != from and vaults.has(c))
	if cells.size() < 2:
		var bias: Callable = Callable()
		if toward != GridMath.INVALID_CELL:
			bias = func(c: Vector2i) -> float: return float(absi(c.x - toward.x) + absi(c.y - toward.y))
		cells = Frontier.search(from, known, _nav.is_walkable, cost, enter,
			func(c: Vector2i) -> bool: return c != from and (not known.has(c) or _has_open_unknown(st, c)), bias)
	if cells.size() < 2:
		return no_plan()
	return _priced(cells, intruder.type_id, true)


# ---------------------------------------------------------------- internals

func _st(intruder: Intruder) -> Dictionary:
	if not _state.has(intruder.id):
		_state[intruder.id] = {"known": {}, "seen": {}, "examined": {}, "vault": [] as Array[Vector2i],
			"at": GridMath.INVALID_CELL, "ver": -1}
	return _state[intruder.id]


## A known walkable cell with a neighbour it has not seen and whose edge it has not looked at.
func _has_open_unknown(st: Dictionary, cell: Vector2i) -> bool:
	for step: Vector2i in Frontier.STEPS:
		var n: Vector2i = cell + step
		if not st["known"].has(n) and not st["examined"].has(BarrierRegistry.edge_key(cell, n)):
			return true
	return false


func _edge_cost_for(st: Dictionary, type_id: StringName, intruder: Intruder = null) -> Callable:
	return func(a: Vector2i, b: Vector2i) -> float:
		var extra: float = avoid_cost if intruder != null and intruder.avoid_cells.has(b) else 0.0
		var rec: BarrierRecord = _registry.at_edge(a, b)
		if rec == null:
			return 1.0 + extra
		if not st["seen"].has(rec.id):
			return INF
		return _walk.pass_cost(type_id, rec) + extra


## Walks the 4-connected grid line origin -> target, revealing cells until sight is blocked.
func _see_line(st: Dictionary, origin: Vector2i, target: Vector2i) -> void:
	var dx: int = absi(target.x - origin.x)
	var dy: int = absi(target.y - origin.y)
	var sx: int = signi(target.x - origin.x)
	var sy: int = signi(target.y - origin.y)
	var ix: int = 0
	var iy: int = 0
	var cur: Vector2i = origin
	while ix < dx or iy < dy:
		var nxt: Vector2i = cur
		if iy >= dy or (ix < dx and (1 + 2 * ix) * dy < (1 + 2 * iy) * dx):
			nxt.x += sx
			ix += 1
		else:
			nxt.y += sy
			iy += 1
		st["examined"][BarrierRegistry.edge_key(cur, nxt)] = true
		var rec: BarrierRecord = _registry.at_edge(cur, nxt)
		if rec != null:
			if not (rec.tier == &"hidden" and not rec.found):
				st["seen"][rec.id] = true
				if rec.is_door() and rec.tier in _config.vault_hint_tiers() and not (st["vault"] as Array).has(nxt):
					(st["vault"] as Array).append(nxt)
			if rec.state == BarrierRecord.STATE_CLOSED:
				return # seen, but the cell behind it stays unknown
		st["known"][nxt] = true
		if not _nav.is_walkable(nxt):
			return
		for step: Vector2i in Frontier.STEPS: # solid cells beside a seen floor cell are seen too
			if not _nav.is_walkable(nxt + step):
				st["known"][nxt + step] = true
		cur = nxt


## Plan dictionary (IntruderRoute.plan keys) for a cell route.
func _priced(cells: Array[Vector2i], type_id: StringName, partial: bool) -> Dictionary:
	if cells.is_empty():
		return no_plan()
	var ids: Array[int] = []
	var seconds: float = float(cells.size() - 1) / _resolver.intruder_speed()
	var cost: float = 0.0
	for i: int in range(1, cells.size()):
		var rec: BarrierRecord = _registry.at_edge(cells[i - 1], cells[i])
		var p: Dictionary = _resolver.price(type_id, rec)
		if rec != null and not bool(p["free"]):
			ids.append(rec.id)
			seconds += float(p["seconds"])
			cost += float(p["cost"])
	return {"found": true, "cells": cells, "barriers": ids, "seconds": seconds, "noise_cost": cost, "partial": partial}
