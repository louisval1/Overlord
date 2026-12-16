class_name CommandWorld
extends StaffWorld
## Test helper (M45-S07): a StaffWorld with the order runner, real barrier
## registry, door control and command.json. Needs are on (they decay in step()).

const CORRIDOR := "bbbbbbbbbbbbbbbbbb\nb................b\nb................b\nb................b\nb.......sssss....b\nbbbbbbbbbbbbbbbbbb\n"

var barriers: BarrierRegistry
var door_control: DoorControl
var command: CommandConfig
var runner: OrderRunner


func _init(map_text: String = CORRIDOR, spawn: Vector2i = Vector2i(1, 1)) -> void:
	super(map_text, spawn)
	enable_needs()
	wallet.supplies = 30
	var catalog: BarrierCatalog = BarrierCatalog.load_file()
	barriers = BarrierRegistry.new(catalog)
	door_control = DoorControl.new(barriers, catalog, sim_config.ticks_per_second)
	nav.bind_barriers(BarrierPassability.new(barriers, catalog, door_control))
	command = CommandConfig.load_file()
	runner = OrderRunner.new(nav, barriers, door_control, command, sim_config.ticks_per_second, controller.ticks_per_cell())
	controller.bind_orders(runner)


## Adds a built Normal door on the edge between two cells.
func add_door(a: Vector2i, b: Vector2i) -> BarrierRecord:
	return barriers.add(a, b, &"door", &"normal", true)
