class_name OrderHandler
extends RefCounted
## Executes one order type, one tick at a time (M45-S07). Subclass and register
## with OrderRunner.register(Order.Type.X, handler). `step` returns an
## Order.Result; the runner pops the order on DONE or FAILED.


func step(_runner: OrderRunner, _member: StaffMember, _queue: OrderQueue, _order: Order) -> int:
	return Order.Result.DONE


## Shared: plans queue.path from the member's cell to `goal` (role grid).
## False when there is no route.
func plan_path(runner: OrderRunner, member: StaffMember, queue: OrderQueue, goal: Vector2i) -> bool:
	var route: Array[Vector2i] = runner.nav.path(member.cell, goal, runner.role_of(member))
	if route.size() < 2:
		return false
	queue.goal = goal
	queue.path = route
	queue.path_index = 0
	queue.step_ticks = 0
	return true


## Shared: advances along queue.path one tick (whole-tick steps, same speed as
## job walking). RUNNING while moving, DONE on the last cell, FAILED if the
## route is gone and cannot be replanned.
func walk(runner: OrderRunner, member: StaffMember, queue: OrderQueue, speed_mult: float = 1.0) -> int:
	if queue.path_index + 1 >= queue.path.size():
		return Order.Result.DONE
	var next: Vector2i = queue.path[queue.path_index + 1]
	if not runner.nav.is_walkable(next):
		if queue.goal == GridMath.INVALID_CELL or not plan_path(runner, member, queue, queue.goal):
			return Order.Result.FAILED
		next = queue.path[1]
	member.state = StaffMember.WALKING
	queue.step_ticks += 1
	if queue.step_ticks == 1 and runner.crossing.is_valid():
		runner.crossing.call(member, member.cell, next)
	if queue.step_ticks < ceili(float(runner.ticks_per_cell) / maxf(speed_mult, 0.05)):
		return Order.Result.RUNNING
	queue.step_ticks = 0
	queue.path_index += 1
	member.cell = next
	return Order.Result.DONE if queue.path_index + 1 >= queue.path.size() else Order.Result.RUNNING
