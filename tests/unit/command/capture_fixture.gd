class_name CaptureFixture
extends RefCounted
## Test helper (M45-S08b, S11): CommandWorld + IntruderController + Engagement +
## HoldingService (Holding Cells zone at 10,1 size 5x3 with a cell door) + CaptureFlow.

const ZONE := &"holding_cells"
const ENTRANCE := Vector2i(1, 1)

var world: CommandWorld
var combat: CombatConfig
var ctl: IntruderController
var eng: Engagement
var holding: HoldingService
var flow: CaptureFlow
var rooms: RoomRegistry
var furn: FurnitureRegistry
var room: PlacedRoom
var catalog: FurnitureCatalog
var tps: int


func _init(holding_config: HoldingConfig = null) -> void:
	world = CommandWorld.new()
	combat = CombatConfig.load_file()
	tps = world.sim_config.ticks_per_second
	var barrier_catalog: BarrierCatalog = BarrierCatalog.load_file()
	ctl = IntruderController.new(world.nav, world.barriers, BreachResolver.load_file(barrier_catalog), barrier_catalog,
		IntruderConfig.load_file(), combat, CombatRng.new(combat.rng_seed), tps)
	ctl.set_omniscient(true)
	ctl.entrance = ENTRANCE
	var crew: Callable = func() -> Array[StaffMember]: return world.roster.members()
	eng = Engagement.new(combat, world.command, CombatResolver.new(combat, CombatRng.new(combat.rng_seed)), ctl.roster,
		crew, Callable(ctl, "down"), tps)
	eng.recover = Callable(ctl, "recover")
	ctl.engagement = eng
	world.controller.bind_engagement(eng)
	catalog = FurnitureCatalog.load_file()
	rooms = RoomRegistry.new()
	furn = FurnitureRegistry.new()
	room = rooms.add_room(ZONE, Rect2i(10, 1, 5, 3), 0, true)
	holding = HoldingService.new(holding_config if holding_config != null else HoldingConfig.load_file(), rooms, furn, CombatRng.new(7))
	flow = CaptureFlow.new(eng, ctl, holding, combat, crew, Callable(world.controller, "give_order"), world.runner)
	put(&"cell_door", 10, 1)


func put(piece: StringName, x: int, y: int) -> void:
	furn.add(catalog.get_piece(piece), room.id, Vector2i(x, y), 0, true)


func lookout(cell: Vector2i) -> StaffMember:
	var m: StaffMember = world.hire(1)[0]
	m.role = &"lookout"
	m.cell = cell
	return m


func intruder(cell: Vector2i, type_id: StringName = &"burglar") -> Intruder:
	return ctl.roster.add(type_id, {"grit": 8, "fight": 40, "nerve": 40, "weapon": "knife"}, cell)


## Puts the intruder in the Downed state exactly as Engagement does (no event).
func down(it: Intruder) -> void:
	it.combatant.grit = 0
	it.combatant.health_state = Combatant.Health.DOWNED
	it.combatant.downed_fate = Combatant.FATE_ALIVE
	ctl.down(it.id, true)


## A held captive (bound, captive mode, registered in the holding service).
func captive(type_id: StringName, cell: Vector2i) -> Captive:
	var it: Intruder = intruder(cell, type_id)
	down(it)
	ctl.bind(it.id)
	ctl.capture(it.id)
	return holding.capture(it.id, type_id, cell)


func run(ticks: int) -> void:
	for _i: int in ticks:
		world.controller.tick(1)
		ctl.tick(1)


## Ticks until `until` is true (or `limit`); returns the ticks used.
func run_until(until: Callable, limit: int = 3000) -> int:
	var n: int = 0
	while n < limit and not until.call():
		run(1)
		n += 1
	return n


## Ticks between the carrier's successive cell changes (first `changes` of them).
func step_intervals(member: StaffMember, changes: int, limit: int = 3000) -> Array[int]:
	var out: Array[int] = []
	var last: Vector2i = member.cell
	var since: int = 0
	var n: int = 0
	while out.size() < changes and n < limit:
		run(1)
		n += 1
		since += 1
		if member.cell != last:
			last = member.cell
			out.append(since)
			since = 0
	return out
