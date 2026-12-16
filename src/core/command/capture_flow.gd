class_name CaptureFlow
extends RefCounted
## Downed, bind and carry (M45-S08b, design/m45-intruders-and-command.md sections
## 4, 8). Listens to Engagement.intruder_downed: when the intruder is alive
## (Downed), the nearest able Capture-stance unit that carries no captive gets a
## Bind order followed by a Carry order (one carrier per captive; `add_helper`
## adds the second). The carrier resumes its job afterwards (OrderRunner reclaim).
## An intruder nobody binds stands up after 60 s (Engagement.step_intruders).
## A captive that escapes (HoldingService.captive_escaped) flees again.

signal assigned(intruder_id: int, member_id: int)

var _engagement: Engagement
var _intruders: IntruderController
var _holding: HoldingService
var _members: Callable
var _giver: Callable # (worker_id, order, append) -> bool; StaffController.give_order
var _assigned: Dictionary = {} # intruder id -> carrier member id


## `members` returns the crew, `order_giver` is StaffController.give_order.
func _init(engagement: Engagement, intruders: IntruderController, holding: HoldingService, combat: CombatConfig,
		members: Callable, order_giver: Callable, runner: OrderRunner) -> void:
	_engagement = engagement
	_intruders = intruders
	_holding = holding
	_members = members
	_giver = order_giver
	runner.register(Order.Type.BIND, BindOrderHandler.new(engagement, intruders, combat))
	runner.register(Order.Type.CARRY, CarryOrderHandler.new(engagement, intruders, holding, combat, members))
	engagement.intruder_downed.connect(func(id: int, _source: StringName) -> void: assign(id))
	runner.order_finished.connect(_on_order_finished)
	holding.captive_escaped.connect(func(c: Captive) -> void:
		_assigned.erase(c.intruder_id)
		_intruders.walk_out(c.intruder_id, IntruderController.FLEEING, &"escaped"))


## Assigns the nearest free Capture-stance unit to bind and carry the intruder.
## Returns the carrier's id, or -1 (none free, not bindable, already assigned).
func assign(intruder_id: int) -> int:
	if _assigned.has(intruder_id):
		return -1
	var it: Intruder = _intruders.roster.get_intruder(intruder_id)
	if it == null or (it.mode != IntruderController.DOWNED and it.mode != IntruderController.BOUND):
		return -1
	var best: StaffMember = null
	var best_d: int = 1 << 30
	for m: StaffMember in _free_units():
		var d: int = Engagement.distance(m.cell, it.cell)
		if d < best_d:
			best_d = d
			best = m
	if best == null:
		return -1
	if not _giver.call(best.id, Order.against(Order.Type.BIND, intruder_id), false):
		return -1
	_giver.call(best.id, Order.against(Order.Type.CARRY, intruder_id), true)
	_assigned[intruder_id] = best.id
	assigned.emit(intruder_id, best.id)
	return best.id


## Adds a second carrier to an assigned captive (carry speed becomes 1.0 while adjacent).
func add_helper(intruder_id: int, member_id: int) -> bool:
	var it: Intruder = _intruders.roster.get_intruder(intruder_id)
	if it == null or not _assigned.has(intruder_id) or it.helper >= 0 or member_id == int(_assigned[intruder_id]):
		return false
	var order: Order = Order.against(Order.Type.CARRY, intruder_id)
	order.helper = true
	if not _giver.call(member_id, order, false):
		return false
	it.helper = member_id
	return true


## The carrier assigned to an intruder, or -1.
func carrier_of(intruder_id: int) -> int:
	return int(_assigned.get(intruder_id, -1))


func _free_units() -> Array[StaffMember]:
	var busy: Dictionary = {}
	for id: Variant in _assigned:
		busy[_assigned[id]] = true
	var out: Array[StaffMember] = []
	for m: StaffMember in (_members.call() as Array[StaffMember]):
		if _engagement.stance_of(m) == Stance.CAPTURE and _engagement.combatant_of(m).can_fight() and not busy.has(m.id):
			out.append(m)
	return out


func _on_order_finished(member_id: int, order: Order, result: int) -> void:
	if order.type != Order.Type.BIND and order.type != Order.Type.CARRY:
		return
	var id: int = order.target_id
	if order.helper:
		var it: Intruder = _intruders.roster.get_intruder(id)
		if it != null and it.helper == member_id:
			it.helper = -1
		return
	if order.type == Order.Type.CARRY and result == Order.Result.DONE:
		_assigned.erase(id)
		return
	if result == Order.Result.FAILED and int(_assigned.get(id, -1)) == member_id:
		_assigned.erase(id)
		var failed: Intruder = _intruders.roster.get_intruder(id)
		if failed != null and failed.mode == IntruderController.CARRIED:
			_intruders.set_mode(id, IntruderController.BOUND)
		if failed != null and failed.mode == IntruderController.BOUND:
			_intruders.set_mode(id, IntruderController.DOWNED) # stands up on its own timer
