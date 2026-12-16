class_name Engagement
extends RefCounted
## Crew and intruder engagement (M45-S08, design/m45-intruders-and-command.md
## sections 4 and 7). Owns a Combatant per crew unit (built from the staff.json
## combat block, default stance Lookout Capture, others Hold) and drives:
##  - crew auto-engage: a Capture or Kill unit with no orders that has an
##    intruder within `engage_radius` is given an auto Attack or Capture order
##    (anchor = where it stood; it never strays more than `leash` from the
##    anchor, then walks home). Hold never moves to engage but fights adjacent.
##  - adjacency fights through CombatResolver, one roll per second per fighter.
##  - the intruder fighting back (`step_intruders`) and freezing next to a
##    defender (`holds`), plus Nerve: ally downed and crowd (first hurt is in
##    the resolver).
##  - a Downed defender stands after downed_recover_seconds at 50 percent Grit
##    and resumes autopilot (its orders are cleared when it goes down).
## A Downed intruder is left in mode `downed` and `intruder_downed(id, source)`
## fires; binding it is M45-S08b (it calls IntruderController.bind/recover).
## Pure logic: no nodes, everything injected.

## An intruder's Grit hit 0 (Downed or Dead; read the combatant's downed_fate).
## `source` is the finishing-blow source (&"capture" or &"kill").
signal intruder_downed(id: int, source: StringName)
signal defender_downed(member_id: int)
## An unbound Downed intruder stood up (Grit 3, Nerve 10) and now flees (M45-S08b).
signal intruder_recovered(id: int)
signal defender_recovered(member_id: int)

const DOWNED_MODES: Array[StringName] = [&"downed", &"bound", &"carried", &"captive", &"dead"]

## Callable(worker_id, order, append) -> bool; StaffController.give_order (releases the job).
## Falls back to the runner directly when unset.
var order_giver: Callable
## Callable(intruder_id) -> bool: IntruderController.recover. Unset = Downed intruders never stand up.
var recover: Callable

var _combat: CombatConfig
var _command: CommandConfig
var _resolver: CombatResolver
var _roster: IntruderRoster
var _members: Callable # () -> Array[StaffMember]
var _down: Callable # (intruder_id, alive) -> bool
var _dt: float
var _runner: OrderRunner
var _combatants: Dictionary = {} # member id -> Combatant
var _crowd_peak: Dictionary = {} # intruder id -> hostiles counted so far


## `members` returns the crew list, `down` is IntruderController.down.
func _init(combat: CombatConfig, command: CommandConfig, resolver: CombatResolver, roster: IntruderRoster,
		members: Callable, down: Callable, ticks_per_second: int) -> void:
	_combat = combat
	_command = command
	_resolver = resolver
	_roster = roster
	_members = members
	_down = down
	_dt = 1.0 / float(maxi(ticks_per_second, 1))


## Registers the Attack and Capture handlers on the runner.
func bind_runner(runner: OrderRunner) -> void:
	_runner = runner
	runner.register(Order.Type.ATTACK, AttackOrderHandler.new(self))
	runner.register(Order.Type.CAPTURE, CaptureOrderHandler.new(self))


## The unit's Combatant (built on first use from its role's combat block).
func combatant_of(member: StaffMember) -> Combatant:
	var c: Combatant = _combatants.get(member.id, null)
	if c == null:
		var role: StringName = member.role if member.role != &"" else &"runner"
		c = Combatant.from_role(StringName("c%d" % member.id), _combat.role_combat(role))
		c.fight += member.pit_fight
		_combatants[member.id] = c
	return c


## Rebuilds a unit's combat sheet from its current role (after retraining); the stance resets
## to the role's default. Rat Pit Fight (`pit_fight`) is added to the role's Fight.
func refresh_role(member: StaffMember) -> void:
	_combatants.erase(member.id)
	combatant_of(member)


## Current stance of a unit.
func stance_of(member: StaffMember) -> StringName:
	return combatant_of(member).stance


## Sets a unit's stance. False for an unknown stance id.
func set_stance(member: StaffMember, stance: StringName) -> bool:
	if not Stance.is_valid(stance):
		return false
	combatant_of(member).stance = stance
	return true


## The intruder with this id (null if gone).
func intruder(id: int) -> Intruder:
	return _roster.get_intruder(id)


## True while the intruder can be fought (not Downed, bound, carried, captive or dead).
func targetable(it: Intruder) -> bool:
	return it != null and it.combatant.can_fight() and not DOWNED_MODES.has(it.mode)


## Manhattan distance between cells.
static func distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


## Fighting range: the same or a neighbouring cell.
static func adjacent(a: Vector2i, b: Vector2i) -> bool:
	return distance(a, b) <= 1


## Finishing-blow source for `member` on `order`: the unit's stance when the
## order came from a smart right-click, else the order's own default.
func source_for(member: StaffMember, order: Order, default_source: StringName) -> StringName:
	return Stance.source_of(combatant_of(member).stance) if order.by_stance else default_source


## Smart-order hook (SmartOrder.intruder_resolver): an Attack/Capture order on
## the targetable intruder standing on `cell`, executed by each unit's stance. Null if none.
func intruder_order_at(cell: Vector2i) -> Order:
	for it: Intruder in _roster.all():
		if it.cell == cell and targetable(it):
			var o: Order = Order.against(Order.Type.CAPTURE, it.id)
			o.by_stance = true
			return o
	return null


## One tick for one crew unit (call before the order runner). True when the
## unit is busy this tick (Downed, or fighting in place under Hold) and must
## skip its normal step. Capture/Kill units get an auto order issued here.
func step(member: StaffMember) -> bool:
	var c: Combatant = combatant_of(member)
	if c.health_state == Combatant.Health.DOWNED:
		if _runner != null and _runner.is_ordered(member.id):
			_runner.cancel(member)
		member.state = StaffMember.IDLE
		if _resolver.tick_downed(c, _dt):
			defender_recovered.emit(member.id)
		return true
	if _runner != null and _runner.is_ordered(member.id):
		return _guard_step(member, c)
	if not Stance.engages(c.stance):
		var adj: Intruder = _nearest(member.cell, 1)
		if adj == null:
			return false
		member.state = StaffMember.IDLE
		fight(member, c, adj, Stance.source_of(c.stance))
		return true
	var target: Intruder = _nearest(member.cell, _command.engage_radius)
	if target == null:
		return false
	var kind: Order.Type = Order.Type.ATTACK if c.stance == Stance.KILL else Order.Type.CAPTURE
	var order: Order = Order.against(kind, target.id)
	order.auto = true
	order.anchor = member.cell
	if order_giver.is_valid():
		order_giver.call(member.id, order, false)
	elif _runner != null:
		_runner.issue(member.id, order, false, member.job_id)
	return false


## A unit under a Guard or Patrol order engages from its guard cell: the auto order goes in
## front of the Guard (anchor = guard cell); Hold units fight adjacent only.
## Other orders are left alone. True when the unit fought in place.
func _guard_step(member: StaffMember, c: Combatant) -> bool:
	var queue: OrderQueue = _runner.queue_of(member.id)
	var front: Order = queue.front() if queue != null else null
	if front == null or (front.type != Order.Type.GUARD and front.type != Order.Type.PATROL):
		return false
	if not Stance.engages(c.stance):
		var adj: Intruder = _nearest(member.cell, 1)
		if adj == null:
			return false
		member.state = StaffMember.IDLE
		fight(member, c, adj, Stance.source_of(c.stance))
		return true
	var target: Intruder = _nearest(member.cell, _command.engage_radius)
	if target == null:
		return false
	var order: Order = Order.against(Order.Type.ATTACK if c.stance == Stance.KILL else Order.Type.CAPTURE, target.id)
	order.auto = true
	order.anchor = front.cell if front.type == Order.Type.GUARD else member.cell
	queue.push_front(order)
	return false


## One fight tick of `member` against `it` (rolls once per roll interval).
func fight(member: StaffMember, c: Combatant, it: Intruder, source: StringName) -> void:
	if not targetable(it) or not c.can_fight():
		return
	var finishing: StringName = &"net" if it.netted_left > 0.0 else source # Netted: 100 percent alive
	for r: Dictionary in _resolver.step(c, it.combatant, _dt, finishing):
		if bool(r["downed"]):
			_intruder_downed(it, source)
			break
	if member.state != StaffMember.IDLE:
		member.state = StaffMember.IDLE


## True when an intruder is next to a defender that can fight and should stand
## and fight (everything but a fleeing intruder).
func holds(it: Intruder) -> bool:
	return it.mode != &"fleeing" and targetable(it) and _adjacent_defender(it) != null


## The intruders fight back (call once per intruder tick): each rolls at an
## adjacent defender; Nerve crowd penalty for hostiles within crowd_radius.
func step_intruders() -> void:
	_recover_downed()
	var radius: int = int(_combat.nerve_value("crowd_radius"))
	for it: Intruder in _roster.all():
		if not targetable(it):
			continue
		var crowd: int = 0
		for member: StaffMember in _crew():
			if combatant_of(member).can_fight() and distance(member.cell, it.cell) <= radius:
				crowd += 1
		var peak: int = int(_crowd_peak.get(it.id, 0))
		if crowd - 1 > peak:
			_resolver.on_crowd(it.combatant, crowd - peak)
			_crowd_peak[it.id] = crowd - 1
		elif crowd == 0:
			_crowd_peak[it.id] = 0
		var foe: StaffMember = _adjacent_defender(it)
		if foe == null:
			continue
		var dc: Combatant = combatant_of(foe)
		for r: Dictionary in _resolver.step(it.combatant, dc, _dt):
			if bool(r["downed"]):
				defender_downed.emit(foe.id)
				break


func _recover_downed() -> void:
	if not recover.is_valid():
		return
	for it: Intruder in _roster.in_mode(&"downed"):
		if it.combatant.downed_fate == Combatant.FATE_ALIVE and _resolver.tick_downed(it.combatant, _dt):
			recover.call(it.id)
			intruder_recovered.emit(it.id)


func _crew() -> Array[StaffMember]:
	var out: Array[StaffMember] = []
	out.assign(_members.call())
	return out


func _adjacent_defender(it: Intruder) -> StaffMember:
	for member: StaffMember in _crew():
		if combatant_of(member).can_fight() and adjacent(member.cell, it.cell):
			return member
	return null


## Nearest targetable intruder within Manhattan `radius` of `cell` (lowest id on ties).
func _nearest(cell: Vector2i, radius: int) -> Intruder:
	var best: Intruder = null
	var best_d: int = radius + 1
	for it: Intruder in _roster.all():
		if not targetable(it):
			continue
		var d: int = distance(cell, it.cell)
		if d < best_d:
			best_d = d
			best = it
	return best


func _intruder_downed(it: Intruder, source: StringName) -> void:
	var alive: bool = it.combatant.downed_fate == Combatant.FATE_ALIVE
	if _down.is_valid():
		_down.call(it.id, alive)
	for other: Intruder in _roster.all():
		if other.id != it.id and targetable(other):
			_resolver.on_ally_downed(other.combatant)
	intruder_downed.emit(it.id, source)
