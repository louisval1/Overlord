class_name KnowledgeSource
extends RefCounted
## What an intruder knows of the map when it plans. This base class knows the
## whole map (it just asks IntruderRoute); IntruderKnowledge (M45-S05b) is the
## per-intruder fog version. The controller only talks to this seam.

var _route: IntruderRoute
## Extra route cost of a cell where the intruder saw a net fire (M45-S04).
var avoid_cost: float = 30.0


func _init(route: IntruderRoute) -> void:
	_route = route


## Route plan for the intruder (IntruderRoute.plan keys).
func plan(_intruder: Intruder, from: Vector2i, goal: Vector2i) -> Dictionary:
	return _route.plan(from, goal, _intruder.type_id)


## Called after each cell the intruder reaches (the fog version grows its known cells here).
func note_moved(_intruder: Intruder) -> void:
	pass


## Does the intruder know or sense where this goal is? (whole map: always)
func knows_goal(_intruder: Intruder, _goal_id: StringName, _goal_cell: Vector2i) -> bool:
	return true


## Exploration route to the nearest unexplored frontier, biased toward `toward`
## when valid. Plan keys plus partial = true. The whole map has nothing to explore.
func explore(_intruder: Intruder, _from: Vector2i, _toward: Vector2i = GridMath.INVALID_CELL) -> Dictionary:
	return no_plan()


## Forgets an intruder (it left or was removed).
func forget(_intruder_id: int) -> void:
	pass


## An empty "no route" plan.
static func no_plan() -> Dictionary:
	return {"found": false, "cells": [] as Array[Vector2i], "barriers": [] as Array[int],
		"seconds": 0.0, "noise_cost": 0.0}
