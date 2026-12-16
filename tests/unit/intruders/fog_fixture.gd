class_name FogFixture
extends RefCounted
## Test helper for the fog-of-knowledge suites: a hand-built ASCII map
## ('b' = wall tile, '.' = floor) with navigation, barriers and intruder config.

const TPS := 10

## Goal source with one fixed cell.
class FixedGoals extends IntruderGoals:
	var cell: Vector2i = Vector2i.ZERO

	func _init(p_cell: Vector2i) -> void:
		super(RoomRegistry.new(), FurnitureRegistry.new(), &"", &"")
		cell = p_cell

	func candidates(_goal_id: StringName, _from: Vector2i) -> Array[Vector2i]:
		return [cell]


var nav: NavGrid
var reg: BarrierRegistry
var catalog: BarrierCatalog
var control: DoorControl
var resolver: BreachResolver
var config: IntruderConfig
var combat: CombatConfig


static func build(ascii: String) -> FogFixture:
	var f := FogFixture.new()
	var tiles: TileCatalog = GridFixtures.catalog()
	var map: MapData = MapLoader.parse(ascii, tiles)["map"]
	f.nav = NavGrid.new(map, Walkability.new(map, tiles, RoomRegistry.new(), RoomsFixtures.rooms()))
	f.catalog = BarrierCatalog.load_file()
	f.reg = BarrierRegistry.new(f.catalog)
	f.control = DoorControl.new(f.reg, f.catalog, TPS)
	f.resolver = BreachResolver.load_file(f.catalog)
	var pass_q := BarrierPassability.new(f.reg, f.catalog, f.control)
	pass_q.intruder = IntruderWalkability.new(f.resolver)
	f.nav.bind_barriers(pass_q)
	f.config = IntruderConfig.load_file()
	f.combat = CombatConfig.load_file()
	return f


func knowledge() -> IntruderKnowledge:
	return IntruderKnowledge.new(IntruderRoute.new(nav, reg, resolver), nav, reg, resolver, config)


func intruder(cell: Vector2i, id: int = 1, type_id: StringName = &"burglar") -> Intruder:
	var it := Intruder.new()
	it.id = id
	it.type_id = type_id
	it.cell = cell
	it.pos = Vector2(cell)
	return it


## A fog controller (omniscient false) with `goal` as the only goal candidate.
func controller(entrance: Vector2i, goal: Vector2i) -> IntruderController:
	var ctl := IntruderController.new(nav, reg, resolver, catalog, config, combat, CombatRng.new(combat.rng_seed), TPS)
	ctl.entrance = entrance
	ctl.bind_goals(FixedGoals.new(goal))
	return ctl
