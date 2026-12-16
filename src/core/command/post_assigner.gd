class_name PostAssigner
extends RefCounted
## Keeps guard posts and patrol routes manned (unit-control rework). Call `update()` about
## once a second of game time. It does two things:
##  1. drops assignments whose unit no longer works the post (a manual order replaced it,
##     the unit left the roster), so the post counts as unfilled again;
##  2. gives every unfilled post to an idle Lookout: no orders, not assigned elsewhere.
## It only ever gives GUARD or PATROL orders for posts the player placed.

const LOOKOUT := &"lookout"

var _posts: PostRegistry
var _staff: StaffController
var _roster: StaffRoster
var _exempt: Dictionary = {} # unit id -> true: the player released it, so posts leave it alone


func _init(posts: PostRegistry, staff: StaffController, roster: StaffRoster) -> void:
	_posts = posts
	_staff = staff
	_roster = roster


## Runs one pass. Returns how many units were put on a post.
func update() -> int:
	var runner: OrderRunner = _staff.orders()
	if runner == null:
		return 0
	_drop_stale(runner)
	var filled: int = 0
	for post_id: int in _posts.unfilled():
		var unit: StaffMember = _idle_lookout(runner)
		if unit == null:
			break
		if assign_unit(unit.id, post_id):
			filled += 1
	return filled


## The player released this unit (Esc or Auto): it goes back to autopilot and is not given
## a post by itself until it is assigned one by hand.
func exempt(unit_id: int) -> void:
	_exempt[unit_id] = true
	_posts.unassign(unit_id)


func is_exempt(unit_id: int) -> bool:
	return _exempt.has(unit_id)


## Puts one unit on a post now (manual assignment). False when the order was refused.
func assign_unit(unit_id: int, post_id: int) -> bool:
	var order: Order = _posts.order_for(post_id)
	if order == null or not _staff.give_order(unit_id, order, false):
		return false
	_exempt.erase(unit_id)
	_posts.assign(unit_id, post_id)
	return true


func _drop_stale(runner: OrderRunner) -> void:
	for post_id: int in _posts.ids():
		for unit_id: int in _posts.units_of(post_id):
			var queue: OrderQueue = runner.queue_of(unit_id)
			if queue == null or not _works_post(queue, post_id):
				_posts.unassign(unit_id)


func _works_post(queue: OrderQueue, post_id: int) -> bool:
	for order: Order in queue.orders:
		if order.post_id == post_id and (order.type == Order.Type.GUARD or order.type == Order.Type.PATROL):
			return true
	return false


func _idle_lookout(runner: OrderRunner) -> StaffMember:
	for member: StaffMember in _roster.members():
		if member.role == LOOKOUT and not runner.is_ordered(member.id) and _posts.post_of(member.id) == -1 and not _exempt.has(member.id):
			return member
	return null
