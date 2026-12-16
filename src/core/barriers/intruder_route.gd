class_name IntruderRoute
extends RefCounted
## Route planning for the burglar AI: the cheapest path to a goal for an
## intruder type, the barriers it must breach in order and the expected time.

var _nav: NavGrid
var _registry: BarrierRegistry
var _resolver: BreachResolver


## `nav` must have barriers bound with a BarrierPassability whose `intruder` is set.
func _init(nav: NavGrid, registry: BarrierRegistry, resolver: BreachResolver) -> void:
	_nav = nav
	_registry = registry
	_resolver = resolver


## Keys: found (false = no route or over the give-up limit: the intruder
## gives up), cells, barriers (Array[int] ids to breach in order), seconds
## (walk time + breach times, no noise weighting), noise_cost (sum of route
## costs incl. noise).
func plan(from: Vector2i, goal: Vector2i, type_id: StringName) -> Dictionary:
	var out: Dictionary = {"found": false, "cells": [] as Array[Vector2i], "barriers": [] as Array[int],
		"seconds": 0.0, "noise_cost": 0.0}
	var cells: Array[Vector2i] = _nav.path(from, goal, IntruderWalkability.role_for(type_id))
	if cells.is_empty():
		return out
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
	out["found"] = true
	out["cells"] = cells
	out["barriers"] = ids
	out["seconds"] = seconds
	out["noise_cost"] = cost
	return out
