class_name BarrierPlacer
extends RefCounted
## Placement rules for walls and doors (design/walls-and-doors.md section 5).
## Validates, then places through the BarrierRegistry (which pays up front and
## creates a Foundation that blocks nobody). Refusals are data keys; the HUD
## text for each is `barrier_refuse_<reason>` in assets/data/hud.json.
## Reasons: out_of_map, rock, occupied, no_route, no_funds, unknown_tier,
## double_needs_two, no_barrier.

var _map: MapData
var _tiles: TileCatalog
var _registry: BarrierRegistry
var _catalog: BarrierCatalog
var _wallet: Wallet
var _nav: NavGrid
var _spawn: Vector2i


## `nav` and `spawn_cell` are optional: without a nav the builder-route check is skipped.
func _init(map: MapData, tiles: TileCatalog, registry: BarrierRegistry, catalog: BarrierCatalog,
		wallet: Wallet = null, nav: NavGrid = null, spawn_cell: Vector2i = Vector2i(-1, -1)) -> void:
	_map = map
	_tiles = tiles
	_registry = registry
	_catalog = catalog
	_wallet = wallet
	_nav = nav
	_spawn = spawn_cell


## The barrier catalog (tier lists for the tools).
func catalog() -> BarrierCatalog:
	return _catalog


## The barrier registry.
func registry() -> BarrierRegistry:
	return _registry


## Would a single wall or door of `tier` fit on the edge a-b? {ok, reason, coin, supplies}.
func validate(kind: StringName, tier: StringName, a: Vector2i, b: Vector2i) -> Dictionary:
	if not _catalog.has_tier(kind, tier) or _catalog.leaves(kind, tier) != 1:
		return _result(false, &"unknown_tier", kind, tier)
	var reason: StringName = _edge_reason(a, b)
	if reason == &"" and not _has_route(a, b):
		reason = &"no_route"
	if reason == &"" and not _affordable(kind, tier):
		reason = &"no_funds"
	return _result(reason == &"", reason, kind, tier)


## Would a double door fit over the two parallel edges a1-b1 and a2-b2?
func validate_double(tier: StringName, a1: Vector2i, b1: Vector2i, a2: Vector2i, b2: Vector2i) -> Dictionary:
	if not _catalog.has_tier(&"door", tier) or _catalog.leaves(&"door", tier) != 2:
		return _result(false, &"unknown_tier", &"door", tier)
	var reason: StringName = _edge_reason(a1, b1)
	if reason == &"":
		reason = _edge_reason(a2, b2)
	if reason == &"":
		var d1: Vector2i = b1 - a1
		var d2: Vector2i = b2 - a2
		var off: Vector2i = a2 - a1
		if (d1 != d2 and d1 != -d2) or absi(off.x) + absi(off.y) != 1 or off.x * d1.x + off.y * d1.y != 0:
			reason = &"double_needs_two"
	if reason == &"" and not _has_route(a1, b1):
		reason = &"no_route"
	if reason == &"" and not _affordable(&"door", tier):
		reason = &"no_funds"
	return _result(reason == &"", reason, &"door", tier)


## Places a Foundation (pays now). {ok, reason, record}.
func place(kind: StringName, tier: StringName, a: Vector2i, b: Vector2i) -> Dictionary:
	var check: Dictionary = validate(kind, tier, a, b)
	if not bool(check["ok"]):
		return check
	var rec: BarrierRecord = _registry.add(a, b, kind, tier)
	check["ok"] = rec != null
	check["reason"] = &"" if rec != null else &"no_funds"
	check["record"] = rec
	return check


## Places a double door Foundation over two parallel edges (pays once).
func place_double(tier: StringName, a1: Vector2i, b1: Vector2i, a2: Vector2i, b2: Vector2i) -> Dictionary:
	var check: Dictionary = validate_double(tier, a1, b1, a2, b2)
	if not bool(check["ok"]):
		return check
	var rec: BarrierRecord = _registry.add_double(a1, b1, a2, b2, tier)
	check["ok"] = rec != null
	check["reason"] = &"" if rec != null else &"double_needs_two"
	check["record"] = rec
	return check


## Removes the barrier (whole piece) on the edge a-b with the refund rules.
## {ok, reason, refund}.
func remove_at(a: Vector2i, b: Vector2i) -> Dictionary:
	var rec: BarrierRecord = _registry.at_edge(a, b)
	if rec == null:
		return {"ok": false, "reason": &"no_barrier", "refund": {}}
	return {"ok": true, "reason": &"", "refund": _registry.remove(rec.id)}


func _result(ok: bool, reason: StringName, kind: StringName, tier: StringName) -> Dictionary:
	return {
		"ok": ok, "reason": reason,
		"coin": _catalog.cost_coin(kind, tier), "supplies": _catalog.cost_supplies(kind, tier),
	}


func _edge_reason(a: Vector2i, b: Vector2i) -> StringName:
	var step: Vector2i = b - a
	if absi(step.x) + absi(step.y) != 1 or not _map.in_bounds(a) or not _map.in_bounds(b):
		return &"out_of_map"
	if _tiles.is_solid(_map.get_kind(a)) or _tiles.is_solid(_map.get_kind(b)):
		return &"rock"
	if _registry.at_edge(a, b) != null:
		return &"occupied"
	return &""


func _affordable(kind: StringName, tier: StringName) -> bool:
	if _wallet == null:
		return true
	return _wallet.can_afford(_catalog.cost_coin(kind, tier)) and _wallet.can_afford_supplies(_catalog.cost_supplies(kind, tier))


## A builder must be able to walk to one of the two cells (spec 5.3).
func _has_route(a: Vector2i, b: Vector2i) -> bool:
	if _nav == null:
		return true
	for cell: Vector2i in [a, b]:
		if _nav.is_walkable(cell) and not _nav.path(_spawn, cell).is_empty():
			return true
	return false
