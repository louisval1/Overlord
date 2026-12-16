class_name PostRegistry
extends RefCounted
## Guard posts and patrol routes placed on the map (unit-control rework). A post is a
## record {id, kind, cells}: kind `guard` has one cell (the flag), kind `patrol` has two
## or more ordered waypoints. Each post lists the units assigned to it. Pure data: the
## PostAssigner gives the orders, the markers draw the flags. Posts stay until removed.

signal changed

const GUARD := &"guard"
const PATROL := &"patrol"

var _posts: Dictionary = {} # id -> {"id", "kind", "cells", "units"}
var _next_id: int = 1


## Adds a guard post at `cell` (the existing one when a flag is already there). Returns its id.
func add_guard(cell: Vector2i) -> int:
	var existing: int = guard_at(cell)
	if existing != -1:
		return existing
	return _add(GUARD, [cell] as Array[Vector2i])


## Adds a patrol route through `cells` (at least two). Returns its id, or -1 when too short.
func add_patrol(cells: Array[Vector2i]) -> int:
	if cells.size() < 2:
		return -1
	return _add(PATROL, cells)


## Removes a post. Its units are simply unassigned.
func remove(id: int) -> void:
	if _posts.erase(id):
		changed.emit()


## Ids of every post, in creation order.
func ids() -> Array[int]:
	var out: Array[int] = []
	for id: Variant in _posts:
		out.append(int(id))
	return out


func has_post(id: int) -> bool:
	return _posts.has(id)


## `guard` or `patrol` ("" for an unknown id).
func kind_of(id: int) -> StringName:
	return StringName(_posts[id]["kind"]) if _posts.has(id) else &""


## The cells of a post: one for a guard post, the waypoints for a patrol.
func cells_of(id: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if _posts.has(id):
		out.assign(_posts[id]["cells"])
	return out


## The guard post standing on `cell` (-1 when none).
func guard_at(cell: Vector2i) -> int:
	for id: int in ids():
		if kind_of(id) == GUARD and (_posts[id]["cells"] as Array)[0] == cell:
			return id
	return -1


## Units assigned to the post.
func units_of(id: int) -> Array[int]:
	var out: Array[int] = []
	if _posts.has(id):
		out.assign(_posts[id]["units"])
	return out


## The post a unit is assigned to (-1 when none).
func post_of(unit_id: int) -> int:
	for id: int in ids():
		if (_posts[id]["units"] as Array).has(unit_id):
			return id
	return -1


## Assigns a unit to a post; a unit holds one post at a time. False for an unknown post.
func assign(unit_id: int, id: int) -> bool:
	if not _posts.has(id):
		return false
	unassign(unit_id)
	(_posts[id]["units"] as Array).append(unit_id)
	changed.emit()
	return true


## Drops a unit's assignment (no effect when it has none).
func unassign(unit_id: int) -> void:
	var was: int = post_of(unit_id)
	if was != -1:
		(_posts[was]["units"] as Array).erase(unit_id)
		changed.emit()


## Posts nobody is assigned to, in creation order.
func unfilled() -> Array[int]:
	var out: Array[int] = []
	for id: int in ids():
		if (_posts[id]["units"] as Array).is_empty():
			out.append(id)
	return out


## The order that makes a unit work the post (null for an unknown post).
func order_for(id: int) -> Order:
	if not _posts.has(id):
		return null
	var cells: Array[Vector2i] = cells_of(id)
	return Order.guard(cells[0], id) if kind_of(id) == GUARD else Order.patrol(cells, id)


func _add(kind: StringName, cells: Array[Vector2i]) -> int:
	var id: int = _next_id
	_next_id += 1
	_posts[id] = {"id": id, "kind": kind, "cells": cells.duplicate(), "units": []}
	changed.emit()
	return id
