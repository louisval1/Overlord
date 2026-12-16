class_name DoorOrderHandler
extends OrderHandler
## Seal and Unseal orders: walk next to the door, then work there (3 s / 1 s
## from command.json) before DoorControl.set_mode changes it. Never instant
## (stories gap G2). Phases: 0 plan, 1 walk, 2 work.

var _seal: bool


func _init(seal: bool) -> void:
	_seal = seal


func step(runner: OrderRunner, member: StaffMember, queue: OrderQueue, order: Order) -> int:
	var rec: BarrierRecord = runner.barriers.at_edge(order.cell, order.cell_b)
	if rec == null or not rec.is_door():
		return Order.Result.FAILED
	if queue.phase == 0:
		if member.cell == order.cell or member.cell == order.cell_b:
			queue.phase = 1
			queue.path = [member.cell]
		else:
			var best: Vector2i = GridMath.INVALID_CELL
			var best_len: int = 1 << 30
			for side: Vector2i in [order.cell, order.cell_b]:
				var route: Array[Vector2i] = runner.nav.path(member.cell, side, runner.role_of(member))
				if route.size() >= 2 and route.size() < best_len:
					best = side
					best_len = route.size()
			if best == GridMath.INVALID_CELL or not plan_path(runner, member, queue, best):
				return Order.Result.FAILED
			queue.phase = 1
	if queue.phase == 1:
		var walked: int = walk(runner, member, queue)
		if walked != Order.Result.DONE:
			return walked
		queue.phase = 2
		var seconds: float = runner.config.seal_seconds if _seal else runner.config.unseal_seconds
		queue.work_left = maxi(ceili(seconds * float(runner.ticks_per_second) - 1e-6), 0)
	member.state = StaffMember.WORKING
	queue.work_left -= 1
	if queue.work_left > 0:
		return Order.Result.RUNNING
	var mode: StringName = BarrierRecord.MODE_SEALED if _seal else BarrierRecord.MODE_AUTO
	return Order.Result.DONE if runner.door_control.set_mode(rec.id, mode, &"crew") else Order.Result.FAILED
