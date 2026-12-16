class_name PatrolBehaviour
extends OrderHandler
## Default autopilot of an idle guard (Lookout) with no order: walk the patrol
## route from PatrolPlanner point to point through the NavGrid (role pathing),
## pause patrol_pause_seconds at each, loop. Called from StaffController once per
## member per tick (one hook, after need seeking). Units start at different route
## offsets. Unreachable points are skipped. Auto-engage works as usual because a
## patrolling unit has no orders: the anchor is the cell it engages from.

class _State:
	var queue := OrderQueue.new()
	var index: int = -1
	var pause_left: int = 0
	var active: bool = false

## Callable() -> Array[PlacedRoom]: every zone.
var rooms_source: Callable
## Callable() -> Vector2i: the entrance cell (INVALID_CELL when unknown).
var entrance_source: Callable

var _runner: OrderRunner
var _config: CommandConfig
var _planner: PatrolPlanner
var _states: Dictionary = {} # member id -> _State


func _init(runner: OrderRunner, config: CommandConfig, planner: PatrolPlanner) -> void:
	_runner = runner
	_config = config
	_planner = planner


## True if the role patrols when idle.
func is_guard_role(role: StringName) -> bool:
	return _config.patrol_roles.has(role if role != &"" else NavGrid.DEFAULT_ROLE)


## True while the unit was patrolling at its last step.
func is_patrolling(member_id: int) -> bool:
	var s: _State = _states.get(member_id, null)
	return s != null and s.active


## Fractional cell offset toward the next path cell, for smooth drawing.
func walk_offset(member_id: int) -> Vector2:
	var s: _State = _states.get(member_id, null)
	if s == null or s.queue.path_index + 1 >= s.queue.path.size():
		return Vector2.ZERO
	var from: Vector2 = Vector2(s.queue.path[s.queue.path_index])
	return (Vector2(s.queue.path[s.queue.path_index + 1]) - from) * (float(s.queue.step_ticks) / float(_runner.ticks_per_cell))


## One tick for one unit. True when patrol handled the unit this tick.
func patrol_step(member: StaffMember) -> bool:
	var s: _State = _states.get(member.id, null)
	if not _config.patrol_enabled or not is_guard_role(member.role):
		if s != null:
			s.active = false
		return false
	if s == null:
		s = _State.new()
		_states[member.id] = s
	s.active = true
	var q: OrderQueue = s.queue
	if not q.path.is_empty() and q.path[q.path_index] != member.cell:
		q.clear() # moved by something else (orders, a need trip): replan
	if s.pause_left > 0:
		s.pause_left -= 1
		member.state = StaffMember.IDLE
		return true
	if q.path.is_empty():
		return _begin_leg(member, s)
	return _walk_leg(member, s)


func _begin_leg(member: StaffMember, s: _State) -> bool:
	var rooms: Array[PlacedRoom] = _rooms()
	var entrance: Vector2i = entrance_source.call() if entrance_source.is_valid() else GridMath.INVALID_CELL
	var route: Array[Vector2i] = _planner.route(rooms, entrance)
	if route.is_empty():
		var post: Vector2i = _planner.idle_post(rooms)
		if post != GridMath.INVALID_CELL and post != member.cell and plan_path(_runner, member, s.queue, post):
			return _walk_leg(member, s)
		member.state = StaffMember.IDLE
		return true
	if s.index < 0:
		s.index = _planner.start_index(member.id, route.size())
	for _try: int in route.size():
		var target: Vector2i = route[posmod(s.index, route.size())]
		if member.cell == target:
			_arrive(member, s)
			return true
		if plan_path(_runner, member, s.queue, target):
			return _walk_leg(member, s)
		s.index += 1 # unreachable point: skip it
	member.state = StaffMember.IDLE
	return true


func _walk_leg(member: StaffMember, s: _State) -> bool:
	var goal: Vector2i = s.queue.goal
	var result: int = walk(_runner, member, s.queue)
	if result == Order.Result.RUNNING:
		return true
	s.queue.clear()
	if result == Order.Result.DONE and member.cell == goal and s.index >= 0:
		_arrive(member, s)
	else:
		if s.index >= 0:
			s.index += 1
		member.state = StaffMember.IDLE
	return true


func _arrive(member: StaffMember, s: _State) -> void:
	s.pause_left = ceili(_config.patrol_pause_seconds * float(_runner.ticks_per_second))
	s.index += 1
	member.state = StaffMember.IDLE


func _rooms() -> Array[PlacedRoom]:
	var rooms: Array[PlacedRoom] = []
	if rooms_source.is_valid():
		rooms.assign(rooms_source.call())
	return rooms
