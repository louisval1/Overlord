class_name IntruderController
extends RefCounted
## Intruder brain (design/m45-intruders-and-command.md sections 3, 5, 6;
## design/walls-and-doors.md 4.1 to 4.3; stories M45-S05 and M45-S03k).
##
## Modes: entering (just spawned, plans), exploring (walks its route to the
## goal), breaching (works a barrier on the route, BreachRunner), at_goal
## (goal_seconds at the goal), leaving (walks back to the entrance),
## fleeing (Nerve at or under the flee threshold: same, but never turns back),
## and the engagement states downed, bound, carried, captive, dead, which the
## combat and bind stories drive through the public helpers below. Every mode
## change goes through TRANSITIONS.
##
## One tick moves every walking intruder `speed * dt` cells along its planned
## route (rubble edges at rubble_speed_mult). At an edge holding a barrier
## the intruder passes free if it is free for the type, if the intruder
## opened it itself, or if it tailgates an Auto door that crew just opened
## (BreachResolver.tailgate); otherwise it starts a breach. A plan with no
## route (or one over its give-up limit) makes it give up and leave. The
## route is re-planned every `repath_ticks` while the world changed.
## Knowledge of the map comes from a KnowledgeSource (S05b swaps it).

signal intruder_spawned(id: int)
signal mode_changed(id: int, old_mode: StringName, new_mode: StringName)
## A breach makes noise: barrier cell and Manhattan hearing radius.
signal breach_noise(cell: Vector2i, radius: int)
signal breach_started(id: int, barrier_id: int, method: StringName)
signal breach_finished(id: int, barrier_id: int, method: StringName)
signal tailgated(id: int, barrier_id: int)
signal gave_up(id: int)
## A spy's bribe worked: the bribed crew member lost Loyalty; the door is unsealed (silently).
signal bribed(id: int, barrier_id: int, crew_id: int)
## A spy's bribe failed (all tries): the cell it stands at and how long it stays seen. Main raises amber.
signal bribe_failed(id: int, cell: Vector2i, reveal_seconds: float)
signal loot_taken(id: int, cell: Vector2i)
signal intruder_left(id: int, reason: StringName)
## An intruder arrived on `cell` (M45-S04 traps listen here). Never fired for crew.
signal cell_entered(id: int, cell: Vector2i)
## An intruder became Netted for `seconds` / is free again.
signal netted(id: int, cell: Vector2i, seconds: float)
signal net_freed(id: int)
## A Watch search found hidden door `barrier_id` (cell = the searcher's cell); the patrol now leaves.
signal hidden_found(id: int, barrier_id: int, cell: Vector2i)

const ENTERING := &"entering"
const EXPLORING := &"exploring"
const BREACHING := &"breaching"
const AT_GOAL := &"at_goal"
const LEAVING := &"leaving"
const FLEEING := &"fleeing"
const DOWNED := &"downed"
const BOUND := &"bound"
const CARRIED := &"carried"
const CAPTIVE := &"captive"
const DEAD := &"dead"
## Modes in which an intruder walks by itself.
const WALKING_MODES: Array[StringName] = [EXPLORING, LEAVING, FLEEING]
## Explicit transition table (mode -> modes it may move to).
const TRANSITIONS: Dictionary = {
	ENTERING: [EXPLORING, LEAVING, FLEEING, DOWNED, DEAD],
	EXPLORING: [BREACHING, AT_GOAL, LEAVING, FLEEING, DOWNED, DEAD],
	BREACHING: [EXPLORING, LEAVING, FLEEING, DOWNED, DEAD],
	AT_GOAL: [LEAVING, FLEEING, DOWNED, DEAD],
	LEAVING: [BREACHING, FLEEING, DOWNED, DEAD],
	FLEEING: [BREACHING, DOWNED, DEAD],
	DOWNED: [BOUND, FLEEING, DEAD],
	BOUND: [CARRIED, CAPTIVE, DOWNED, DEAD],
	CARRIED: [BOUND, CAPTIVE, DEAD],
	CAPTIVE: [LEAVING, FLEEING, DEAD],
	DEAD: [],
}

var roster: IntruderRoster = IntruderRoster.new()
var entrance: Vector2i = GridMath.INVALID_CELL
## Extra route cost of a cell where an intruder saw a net fire (traps.json avoid_cost).
var avoid_cost: float = 30.0:
	set(value):
		avoid_cost = value
		knowledge.avoid_cost = value
## Replaceable fog seam (S05b).
var knowledge: KnowledgeSource
## Fights and Nerve (M45-S08); null = no combat. Intruders next to a defender stand and fight.
var engagement: Engagement

var _nav: NavGrid
var _registry: BarrierRegistry
var _resolver: BreachResolver
var _catalog: BarrierCatalog
var _config: IntruderConfig
var _combat: CombatConfig
var _rng: CombatRng
var _runner: BreachRunner
var _hidden: HiddenSearch
var _groups: Array[PatrolGroup] = []
var _goals: IntruderGoals
var _schedule: IntruderSchedule
var _clock: SimClock
var _dt: float
var _stepping: Intruder # the intruder whose breach step is running (bribe signals)
var _tick_count: int = 0
## Bumped whenever a barrier edge changes; an intruder replans once it holds an older version.
var _world_version: int = 0


## `ticks_per_second` sets the step. `goals` may be null (then the burglar
## heads for no goal and gives up).
func _init(nav: NavGrid, registry: BarrierRegistry, resolver: BreachResolver, catalog: BarrierCatalog,
		config: IntruderConfig, combat: CombatConfig, rng: CombatRng, ticks_per_second: int = 10) -> void:
	_nav = nav
	_registry = registry
	_resolver = resolver
	_catalog = catalog
	_config = config
	_combat = combat
	_rng = rng
	_dt = 1.0 / float(maxi(ticks_per_second, 1))
	_runner = BreachRunner.new(resolver, registry, rng)
	_hidden = HiddenSearch.new(config, rng)
	_runner.bribed.connect(_on_bribed)
	_runner.bribe_failed.connect(func(_b: int, cell: Vector2i) -> void:
		if _stepping != null:
			bribe_failed.emit(_stepping.id, cell, _resolver.bribe_reveal_seconds()))
	_runner.noise.connect(func(cell: Vector2i, radius: int) -> void: breach_noise.emit(cell, radius))
	set_omniscient(config.omniscient)
	registry.edge_changed.connect(func(_a: Vector2i, _b: Vector2i) -> void: _world_version += 1)
	_schedule = IntruderSchedule.new(config.schedule())


## Swaps the knowledge seam: the whole map (true) or per-intruder fog (false).
func set_omniscient(on: bool) -> void:
	var route := IntruderRoute.new(_nav, _registry, _resolver)
	knowledge = KnowledgeSource.new(route) if on else IntruderKnowledge.new(route, _nav, _registry, _resolver, _config)
	knowledge.avoid_cost = avoid_cost


## Gives spies their bribe: the door control that unseals (source `bribe`) and a Callable returning
## the crew (objects with `cell`, `id`, `loyalty`).
func bind_bribe(doors: DoorControl, crew_source: Callable) -> void:
	_runner.bind_doors(doors)
	_resolver.crew_source = crew_source


func bind_goals(goals: IntruderGoals) -> void:
	_goals = goals


## Goal cells for a goal id, best first (empty before goals are bound). For previews and the barrier palette.
func goal_candidates(goal_id: StringName, from: Vector2i) -> Array[Vector2i]:
	return _goals.candidates(goal_id, from) if _goals != null else ([] as Array[Vector2i])


## Follows the sim clock: ticks the intruders and fires the schedule.
func bind_clock(clock: SimClock) -> void:
	_clock = clock
	clock.tick.connect(func(count: int) -> void:
		tick(count)
		poll_schedule())


## Fires every schedule row that is now due; returns the intruders spawned.
func poll_schedule() -> Array[Intruder]:
	var out: Array[Intruder] = []
	if _clock == null:
		return out
	for row: Dictionary in _schedule.poll(_clock.day(), _clock.hour_of_day()):
		out.append_array(spawn_group(row["type"], int(row["count"])))
	return out


## The walkable cell farthest (by walking steps) from `from`, or INVALID_CELL.
## Used when no entrance_cell is configured. `size` is the map size in cells.
static func farthest_walkable(nav: NavGrid, size: Vector2i, from: Vector2i) -> Vector2i:
	if not nav.is_walkable(from):
		return GridMath.INVALID_CELL
	var dist: Dictionary = {from: 0}
	var queue: Array[Vector2i] = [from]
	var best: Vector2i = from
	var head: int = 0
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		if int(dist[cur]) > int(dist[best]):
			best = cur
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var nxt: Vector2i = cur + step
			if nxt.x < 0 or nxt.y < 0 or nxt.x >= size.x or nxt.y >= size.y or dist.has(nxt) or not nav.is_walkable(nxt):
				continue
			dist[nxt] = int(dist[cur]) + 1
			queue.append(nxt)
	return best


## Spawns an intruder of `type_id` at the entrance (null if the type or entrance is unknown).
func spawn(type_id: StringName) -> Intruder:
	if not _config.has_type(type_id) or entrance == GridMath.INVALID_CELL:
		return null
	var it: Intruder = roster.add(type_id, _config.type_def(type_id), entrance)
	it.born_tick = _tick_count
	intruder_spawned.emit(it.id)
	return it


## Spawns `count` intruders together; more than one move as a PatrolGroup (M45-S05d).
func spawn_group(type_id: StringName, count: int) -> Array[Intruder]:
	var out: Array[Intruder] = []
	var ids: Array[int] = []
	for _i: int in count:
		var it: Intruder = spawn(type_id)
		if it != null:
			out.append(it)
			ids.append(it.id)
	if ids.size() > 1:
		_groups.append(PatrolGroup.new(ids, _config.follow_cells()))
	return out


## The patrol group an intruder belongs to, or null.
func group_of(id: int) -> PatrolGroup:
	for g: PatrolGroup in _groups:
		if g.has_member(id):
			return g
	return null


## Runs `count` ticks of `dt` seconds each.
func tick(count: int = 1) -> void:
	for _i: int in count:
		_tick_count += 1
		for it: Intruder in roster.all():
			_step(it, _dt)
		if engagement != null:
			engagement.step_intruders()


## Current mode of an intruder (&"" if unknown).
func mode_of(id: int) -> StringName:
	var it: Intruder = roster.get_intruder(id)
	return it.mode if it != null else &""


## Fractional cell position (top-left of its cell is the integer value).
func position_of(id: int) -> Vector2:
	var it: Intruder = roster.get_intruder(id)
	return it.pos if it != null else Vector2.ZERO


## Lowers Nerve (engagement events); crossing the flee threshold makes it flee on the next tick.
func reduce_nerve(id: int, amount: int) -> void:
	var it: Intruder = roster.get_intruder(id)
	if it != null:
		it.combatant.nerve = maxi(it.combatant.nerve - amount, 0)


## Validated mode change through TRANSITIONS. False if not allowed.
func set_mode(id: int, new_mode: StringName) -> bool:
	var it: Intruder = roster.get_intruder(id)
	return it != null and _set_mode(it, new_mode)


## A net fired on intruder `id` at `cell`: it cannot move for `seconds` (it can still fight and be
## Downed, then 100 percent alive: Engagement uses source `net`). It and every intruder within
## its sight radius now avoid that cell when another route exists. True if it was netted.
func net(id: int, cell: Vector2i, seconds: float) -> bool:
	var it: Intruder = roster.get_intruder(id)
	if it == null or it.mode in [DOWNED, BOUND, CARRIED, CAPTIVE, DEAD]:
		return false
	it.netted_left = maxf(seconds, 0.0)
	var radius: int = maxi(int(_config.sight_value("intruder_radius")), 1)
	for other: Intruder in roster.all():
		if other.id == id or maxi(absi(other.cell.x - cell.x), absi(other.cell.y - cell.y)) <= radius:
			other.avoid_cells[cell] = true
	_world_version += 1 # everyone replans around the net
	netted.emit(id, cell, seconds)
	return true


## True while the intruder is Netted.
func is_netted(id: int) -> bool:
	var it: Intruder = roster.get_intruder(id)
	return it != null and it.netted_left > 0.0


## Combat result: Grit hit 0. `alive` false kills it. Stops all activity.
func down(id: int, alive: bool = true) -> bool:
	var it: Intruder = roster.get_intruder(id)
	if it == null:
		return false
	it.breach = {}
	_free_from_net(it)
	return _set_mode(it, DOWNED if alive else DEAD)


func bind(id: int) -> bool:
	return set_mode(id, BOUND)


func carry(id: int, carrier_id: int = -1) -> bool:
	var it: Intruder = roster.get_intruder(id)
	if it != null:
		it.carrier = carrier_id
	return set_mode(id, CARRIED)


## A carried intruder follows its carrier: moves it to `cell`.
func move_to(id: int, cell: Vector2i) -> void:
	var it: Intruder = roster.get_intruder(id)
	if it != null:
		it.cell = cell
		it.pos = Vector2(cell)


func capture(id: int) -> bool:
	return set_mode(id, CAPTIVE)


## A downed intruder stands up and runs (combat recovery rule).
func recover(id: int) -> bool:
	var it: Intruder = roster.get_intruder(id)
	if it == null or not _set_mode(it, FLEEING):
		return false
	it.reason = &"fled"
	it.exit_planned = false
	_plan_exit(it)
	return true


## A captive leaves the holding cells: walks to the entrance (mode `leaving` for a
## release, `fleeing` for an escape) and is removed there (intruder_left).
func walk_out(id: int, new_mode: StringName = LEAVING, reason: StringName = &"released") -> bool:
	var it: Intruder = roster.get_intruder(id)
	if it == null or not _set_mode(it, new_mode):
		return false
	it.reason = reason
	it.carrier = -1
	it.helper = -1
	it.breach = {}
	it.edge_t = 0.0
	it.pos = Vector2(it.cell)
	it.combatant.health_state = Combatant.Health.HEALTHY
	it.combatant.downed_fate = Combatant.FATE_NONE
	it.combatant.downed_seconds = 0.0
	if it.combatant.grit <= 0:
		it.combatant.grit = mini(_combat.intruder_recover_grit, it.combatant.max_grit)
	it.exit_planned = false
	_plan_exit(it)
	return true


## Removes an intruder from play (recruited, executed, released).
func release(id: int) -> bool:
	return roster.remove(id)


func flee_threshold() -> float:
	return _combat.nerve_value("flee_at_or_below")


# ---------------------------------------------------------------- internals

func _set_mode(it: Intruder, new_mode: StringName) -> bool:
	if it.mode == new_mode:
		return true
	if not (TRANSITIONS[it.mode] as Array).has(new_mode):
		return false
	var old: StringName = it.mode
	it.mode = new_mode
	mode_changed.emit(it.id, old, new_mode)
	return true


func _free_from_net(it: Intruder) -> void:
	if it.netted_left != 0.0:
		it.netted_left = 0.0
		net_freed.emit(it.id)


func _step(it: Intruder, dt: float) -> void:
	if it.mode in [DOWNED, BOUND, CARRIED, CAPTIVE, DEAD]:
		return
	if it.netted_left > 0.0:
		it.netted_left -= dt
		if it.netted_left <= 0.0:
			_free_from_net(it)
		return # Netted: holds position (Engagement still fights it)
	if engagement != null and engagement.holds(it):
		return
	var max_s: float = float(_config.type_def(it.type_id)["max_seconds"])
	if max_s > 0.0 and it.mode in [EXPLORING, BREACHING, AT_GOAL] and float(_tick_count - it.born_tick) * _dt >= max_s:
		_leave_together(it, &"timeout")
		return
	if it.mode != FLEEING and it.combatant.is_fleeing(flee_threshold()):
		it.breach = {}
		it.reason = &"fled"
		_set_mode(it, FLEEING)
		_plan_exit(it)
	match it.mode:
		ENTERING:
			_begin(it)
		EXPLORING, LEAVING, FLEEING:
			_walk(it, dt)
		BREACHING:
			_breach(it, dt)
		AT_GOAL:
			if _goal_id(it) == &"hidden_door":
				_search(it, dt)
				return
			it.goal_left -= dt
			if it.goal_left <= 0.0 and _goal_id(it) == &"table":
				it.reason = &"spied" # the spy only looks: no loot
				_set_mode(it, LEAVING)
				_plan_exit(it)
			elif it.goal_left <= 0.0:
				it.has_loot = true
				it.reason = &"loot"
				loot_taken.emit(it.id, it.cell)
				_set_mode(it, LEAVING)
				_plan_exit(it)


## Picks the goal and plans to it (or explores); otherwise gives up.
func _goal_id(it: Intruder) -> StringName:
	return StringName(String(_config.type_def(it.type_id)["goal"]))


## Watch at a candidate hidden-door cell (only the patrol leader searches): attempts every
## search_seconds; a find marks the door Found and the whole patrol leaves (found_door).
func _search(it: Intruder, dt: float) -> void:
	var g: PatrolGroup = group_of(it.id)
	if g != null and g.leader(roster).id != it.id:
		return
	if it.search.is_empty():
		var rec: BarrierRecord = _adjacent_hidden(it.cell)
		if rec == null:
			_give_up(it)
			return
		it.search = _hidden.begin(rec.id)
	if _hidden.step(it.search, dt) != HiddenSearch.FOUND:
		return
	var id: int = int(it.search["barrier_id"])
	it.search = {}
	_registry.set_found(id)
	hidden_found.emit(it.id, id, it.cell)
	_leave_together(it, &"found_door")


func _adjacent_hidden(cell: Vector2i) -> BarrierRecord:
	for rec: BarrierRecord in _registry.all():
		if rec.is_door() and rec.tier == &"hidden" and not rec.found and rec.state != BarrierRecord.STATE_FOUNDATION \
				and (rec.cell_a == cell or rec.cell_b == cell):
			return rec
	return null


## The whole patrol (or the lone intruder) heads for the entrance with `reason`.
func _leave_together(it: Intruder, reason: StringName) -> void:
	var g: PatrolGroup = group_of(it.id)
	var members: Array[Intruder] = g.active(roster) if g != null else ([it] as Array[Intruder])
	for m: Intruder in members:
		if m.mode == FLEEING or not (TRANSITIONS[m.mode] as Array).has(LEAVING) and m.mode != LEAVING:
			continue
		m.breach = {}
		m.search = {}
		m.reason = reason
		_set_mode(m, LEAVING)
		m.exit_planned = false
		_plan_exit(m)


func _begin(it: Intruder) -> void:
	_pick_goal(it)


## First goal the intruder knows or senses and can plan to over what it knows;
## else the nearest frontier (biased toward a hinted goal); else it gives up.
func _pick_goal(it: Intruder) -> void:
	var goal_id: StringName = StringName(String(_config.type_def(it.type_id)["goal"]))
	var cands: Array[Vector2i] = _goals.candidates(goal_id, it.cell) if _goals != null else ([] as Array[Vector2i])
	var hinted: Vector2i = GridMath.INVALID_CELL
	for goal: Vector2i in cands:
		# The Watch has the hint from the Table (candidates are already limited to it).
		if goal_id != &"hidden_door" and not knowledge.knows_goal(it, goal_id, goal):
			continue
		if hinted == GridMath.INVALID_CELL:
			hinted = goal
		for target: Vector2i in (([goal] as Array[Vector2i]) if goal_id == &"hidden_door" else _reachable_targets(goal)):
			var plan: Dictionary = knowledge.plan(it, it.cell, target)
			if bool(plan["found"]):
				it.goal = goal
				it.target = target
				it.goal_left = float(_config.type_def(it.type_id)["goal_seconds"])
				_apply_plan(it, plan)
				_set_mode(it, EXPLORING)
				return
	_explore_or_give_up(it, hinted)


func _explore_or_give_up(it: Intruder, hinted: Vector2i) -> void:
	var ex: Dictionary = knowledge.explore(it, it.cell, hinted)
	if not bool(ex["found"]):
		_give_up(it)
		return
	it.goal = hinted
	it.target = GridMath.INVALID_CELL
	it.goal_left = float(_config.type_def(it.type_id)["goal_seconds"])
	_apply_plan(it, ex)
	_set_mode(it, EXPLORING)


## The goal cell, then its neighbours (furniture may sit on the goal itself).
func _reachable_targets(goal: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = [goal]
	for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
		out.append(goal + step)
	return out


func _apply_plan(it: Intruder, plan: Dictionary, exiting: bool = false) -> void:
	it.exit_planned = exiting
	it.route = plan["cells"]
	it.partial = bool(plan.get("partial", false))
	it.route_i = 0
	it.known_route = plan
	it.seen_version = _world_version
	it.last_plan_tick = _tick_count


func _give_up(it: Intruder) -> void:
	it.reason = &"gave_up"
	it.breach = {}
	gave_up.emit(it.id)
	_set_mode(it, LEAVING)
	_plan_exit(it)


func _plan_exit(it: Intruder) -> void:
	if it.edge_t > 0.0:
		return # finish the edge first, replanned on arrival
	if it.cell == entrance:
		_leave(it)
		return
	var plan: Dictionary = knowledge.plan(it, it.cell, entrance)
	if bool(plan["found"]):
		_apply_plan(it, plan, true)
	else:
		it.route = [] as Array[Vector2i]
		it.route_i = 0
		it.exit_planned = false


func _leave(it: Intruder) -> void:
	var reason: StringName = it.reason if it.reason != &"" else &"left"
	if roster.remove(it.id):
		intruder_left.emit(it.id, reason)


func _walk(it: Intruder, dt: float) -> void:
	if it.edge_t <= 0.0:
		# On a cell: arrival checks, then the replan window, then the next edge.
		if it.mode == EXPLORING and it.cell == _goal_target(it):
			_set_mode(it, AT_GOAL)
			return
		if it.mode != EXPLORING and it.cell == entrance:
			_leave(it)
			return
		var grp: PatrolGroup = group_of(it.id)
		if grp != null and it.mode == EXPLORING and grp.should_wait(it, roster):
			return
		var due: bool = _tick_count - it.last_plan_tick >= maxi(_config.repath_ticks, 1)
		if it.mode != EXPLORING and not it.exit_planned and due:
			it.last_plan_tick = _tick_count
			_plan_exit(it)
		elif it.seen_version != _world_version and due:
			it.seen_version = _world_version
			it.last_plan_tick = _tick_count
			_replan(it)
			if not roster.has(it.id):
				return
		if it.route_i + 1 >= it.route.size():
			if it.mode == EXPLORING and it.cell != _goal_target(it):
				_replan(it)
			return
		var next: Vector2i = it.route[it.route_i + 1]
		if not _may_cross(it, it.cell, next):
			return
	var next_cell: Vector2i = it.route[it.route_i + 1]
	var rec: BarrierRecord = _registry.at_edge(it.cell, next_cell)
	var mult: float = 1.0
	if rec != null and rec.state == BarrierRecord.STATE_RUBBLE:
		mult = maxf(_catalog.state_value("rubble_speed_mult"), 0.05)
	it.edge_t += _config.speed(it.type_id) * dt * mult
	if it.edge_t >= 1.0:
		_arrive(it, rec, next_cell)
	else:
		it.pos = Vector2(it.cell).lerp(Vector2(next_cell), it.edge_t)
	_look_ahead(it)


## The cell the walk to the goal ends on (the route's last cell).
func _goal_target(it: Intruder) -> Vector2i:
	if it.partial and it.mode == EXPLORING:
		return GridMath.INVALID_CELL # an exploration walk has no goal cell yet
	return it.route[it.route.size() - 1] if not it.route.is_empty() else GridMath.INVALID_CELL


func _arrive(it: Intruder, rec: BarrierRecord, next_cell: Vector2i) -> void:
	if rec != null and it.cleared.has(BarrierRegistry.edge_key(it.cell, next_cell)):
		it.cleared.erase(BarrierRegistry.edge_key(it.cell, next_cell))
		if rec.is_door() and rec.state == BarrierRecord.STATE_OPEN and rec.mode != BarrierRecord.MODE_OPEN:
			_registry.set_state(rec.id, BarrierRecord.STATE_CLOSED)
	if rec != null:
		it.tailgate_ok.erase(rec.id)
	it.cell = next_cell
	it.pos = Vector2(next_cell)
	it.route_i += 1
	it.edge_t = 0.0
	knowledge.note_moved(it)
	cell_entered.emit(it.id, next_cell)
	if it.netted_left > 0.0:
		return # a net just fired on it: stay put
	if it.partial and it.mode == EXPLORING:
		_pick_goal(it) # new cells may reveal the goal


## Re-plans from the current cell towards the goal (exploring) or the entrance.
func _replan(it: Intruder) -> void:
	if it.mode == EXPLORING:
		if it.partial or _goal_target(it) == GridMath.INVALID_CELL:
			_pick_goal(it)
			return
		var plan: Dictionary = knowledge.plan(it, it.cell, _goal_target(it))
		if bool(plan["found"]):
			_apply_plan(it, plan)
		else:
			_explore_or_give_up(it, it.goal)
	else:
		_plan_exit(it)


## Is the edge a-b open to this intruder right now? Starts a breach when not.
func _may_cross(it: Intruder, a: Vector2i, b: Vector2i) -> bool:
	var rec: BarrierRecord = _registry.at_edge(a, b)
	if rec == null or bool(_resolver.price(it.type_id, rec)["free"]) or it.cleared.has(BarrierRegistry.edge_key(a, b)):
		return true
	if it.tailgate_ok.has(rec.id) and rec.state == BarrierRecord.STATE_OPEN:
		tailgated.emit(it.id, rec.id)
		it.tailgate_ok.erase(rec.id)
		it.cleared[BarrierRegistry.edge_key(a, b)] = true
		return true
	var grp: PatrolGroup = group_of(it.id)
	var units: int = -1
	if grp != null:
		var lead: Intruder = grp.leader(roster)
		if lead != null and lead.id != it.id and maxi(absi(lead.cell.x - a.x), absi(lead.cell.y - a.y)) <= grp.follow_cells + 1:
			return false # a follower waits while the leader works the barrier
		units = grp.units_near(it, roster)
	var attempt: Dictionary = _runner.begin(it.type_id, rec, units, a)
	if attempt.is_empty():
		_replan(it)
		return false
	it.breach = attempt
	it.resume = it.mode
	_set_mode(it, BREACHING)
	breach_started.emit(it.id, rec.id, attempt["method"])
	return false


## An Auto door that crew just opened on the route ahead: if the intruder can
## arrive within the open window plus grace, it tailgates through it.
func _look_ahead(it: Intruder) -> void:
	for i: int in range(it.route_i, mini(it.route_i + 7, it.route.size() - 1)):
		var rec: BarrierRecord = _registry.at_edge(it.route[i], it.route[i + 1])
		if rec == null or not rec.is_door() or rec.state != BarrierRecord.STATE_OPEN or rec.mode == BarrierRecord.MODE_OPEN:
			continue
		if _resolver.tailgate(rec.mode, float(i - it.route_i), _config.speed(it.type_id)):
			it.tailgate_ok[rec.id] = true


func _breach(it: Intruder, dt: float) -> void:
	if it.breach.is_empty():
		_set_mode(it, it.resume)
		return
	var attempt: Dictionary = it.breach
	_stepping = it
	var result: StringName = _runner.step(attempt, dt)
	_stepping = null
	if result == BreachRunner.WORKING:
		return
	if result == BreachRunner.FAILED and attempt["method"] == BreachResolver.METHOD_BRIBE and int(attempt["tries_left"]) <= 0:
		it.breach = {}
		_set_mode(it, it.resume)
		_give_up(it) # a failed bribe: seen, and the spy leaves
		return
	it.breach = {}
	_set_mode(it, it.resume)
	if result == BreachRunner.DONE:
		var id: int = int(attempt["barrier_id"])
		var rec: BarrierRecord = _registry.get_record(id)
		if rec != null and it.route_i + 1 < it.route.size():
			var key: Vector4i = BarrierRegistry.edge_key(it.cell, it.route[it.route_i + 1])
			it.cleared[key] = true
			var grp: PatrolGroup = group_of(it.id)
			if grp != null:
				for m: Intruder in grp.active(roster):
					m.cleared[key] = true
		breach_finished.emit(it.id, id, attempt["method"])
	else:
		_replan(it)


func _on_bribed(barrier_id: int, crew: Object) -> void:
	var crew_id: int = int(crew.get("id"))
	crew.set("loyalty", clampi(int(crew.get("loyalty")) - _resolver.bribe_loyalty_cost(), 0, 100))
	if _stepping != null:
		bribed.emit(_stepping.id, barrier_id, crew_id)
