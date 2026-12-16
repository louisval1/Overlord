class_name KnowledgeSource
extends RefCounted
## What an intruder knows of the map when it plans. This base class knows the
## whole map (it just asks IntruderRoute). M45-S05b replaces it with a
## per-intruder fog of knowledge by overriding `plan` and `note_moved`; the
## controller only talks to this seam.

var _route: IntruderRoute


func _init(route: IntruderRoute) -> void:
	_route = route


## Route plan for the intruder (IntruderRoute.plan keys).
func plan(_intruder: Intruder, from: Vector2i, goal: Vector2i) -> Dictionary:
	return _route.plan(from, goal, _intruder.type_id)


## Called after each cell the intruder reaches (S05b grows its known cells here).
func note_moved(_intruder: Intruder) -> void:
	pass
