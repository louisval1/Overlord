class_name CommandMode
extends RefCounted
## The armed command of the bottom command bar (unit-control rework). The player presses
## Move, Attack, Guard or Patrol; the next map click carries it out. Esc cancels. Patrol
## collects numbered waypoints (one per click) and ends when the player presses Patrol
## again, Enter or right-click. Guard and Patrol also work with nothing selected: the flag
## or route is placed and Lookouts fill it. Pure logic, no nodes.

signal changed
## A click was refused; `reason` is a hud.json text key.
signal refused(reason: String)

enum Kind { NONE, MOVE, ATTACK, GUARD, PATROL }

var _command: CommandController
var _posts: PostRegistry
var _assigner: PostAssigner
var _nav: NavGrid
var _kind: Kind = Kind.NONE
var _waypoints: Array[Vector2i] = []


func _init(command: CommandController, posts: PostRegistry, assigner: PostAssigner, nav: NavGrid) -> void:
	_command = command
	_posts = posts
	_assigner = assigner
	_nav = nav


func kind() -> Kind:
	return _kind


func is_armed() -> bool:
	return _kind != Kind.NONE


## Waypoints collected so far while Patrol is armed.
func waypoints() -> Array[Vector2i]:
	return _waypoints.duplicate()


## Arms a command. Pressing Patrol again finishes the route. False when the command needs a
## selection and none is selected.
func arm(kind_to_arm: Kind) -> bool:
	if _kind == Kind.PATROL and kind_to_arm == Kind.PATROL:
		return finish_patrol()
	if (kind_to_arm == Kind.MOVE or kind_to_arm == Kind.ATTACK) and _command.selection.is_empty():
		refused.emit("armed_need_units")
		return false
	_kind = kind_to_arm
	_waypoints.clear()
	changed.emit()
	return true


## Esc: disarms (and drops a half-made route). True when something was armed.
func cancel() -> bool:
	if _kind == Kind.NONE:
		return false
	_kind = Kind.NONE
	_waypoints.clear()
	changed.emit()
	return true


## The armed command acts on a map cell. `keep_armed` (Shift) leaves Move and Attack armed.
## Returns true when the click was used (a refusal counts as used).
func click(cell: Vector2i, keep_armed: bool = false) -> bool:
	match _kind:
		Kind.NONE:
			return false
		Kind.MOVE:
			if cell == GridMath.INVALID_CELL or not _nav.is_walkable(cell):
				refused.emit("armed_bad_cell")
				return true
			_command.order_selected(Order.move(cell), false)
		Kind.ATTACK:
			var order: Order = _command.smart.resolve(cell, null)
			if order == null or (order.type != Order.Type.ATTACK and order.type != Order.Type.CAPTURE):
				refused.emit("armed_no_target")
				return true
			_command.order_selected(order, false)
		Kind.GUARD:
			if cell == GridMath.INVALID_CELL or not _nav.is_walkable(cell):
				refused.emit("armed_bad_cell")
				return true
			_man_post(_posts.add_guard(cell))
		Kind.PATROL:
			if cell == GridMath.INVALID_CELL or not _nav.is_walkable(cell):
				refused.emit("armed_bad_cell")
				return true
			if _waypoints.is_empty() or _waypoints[_waypoints.size() - 1] != cell:
				_waypoints.append(cell)
			changed.emit()
			return true
	if not (keep_armed and (_kind == Kind.MOVE or _kind == Kind.ATTACK)):
		_kind = Kind.NONE
	changed.emit()
	return true


## Ends the route being drawn. False (route kept) while it has fewer than two waypoints.
func finish_patrol() -> bool:
	if _kind != Kind.PATROL:
		return false
	if _waypoints.size() < 2:
		refused.emit("armed_patrol_short")
		return false
	var id: int = _posts.add_patrol(_waypoints)
	_kind = Kind.NONE
	_waypoints.clear()
	_man_post(id)
	changed.emit()
	return true


## Esc or Auto: clears the selected units' orders so they return to autopilot, and keeps
## posts from taking them back by themselves. Returns how many had orders.
func release_selected() -> int:
	for unit_id: int in _command.selection.ids():
		_assigner.exempt(unit_id)
	return _command.cancel_selected_orders()


## Sends the selected units to a post; with nothing selected it stays open for Lookouts.
func _man_post(post_id: int) -> void:
	for unit_id: int in _command.selected_defenders():
		_assigner.assign_unit(unit_id, post_id)
