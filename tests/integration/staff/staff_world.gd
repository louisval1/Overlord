class_name StaffWorld
extends RefCounted
## Headless world for staff tests: map, nav, board, priorities, roster and
## controller built directly (no scene). Workers are hired at `spawn`.

const STAFF_JSON := """{
	"default_role": "runner",
	"roles": {"runner": {"display_name": "Runner", "live": true}},
	"roster_cap": 30, "hire_fee": 0, "move_speed": 2.0, "candidate_count": 30,
	"skill_min": 1.0, "skill_max": 1.0, "rng_seed": 7,
	"names": ["A", "B", "C"],
	"texts": {"roster_full": "Full", "cannot_afford": "Poor", "no_such_candidate": "Gone", "no_candidates": "None"}
}"""
const ROOMS_JSON := """{"types": {"vault": {"walkable": false}}}"""

var map: MapData
var tiles: TileCatalog
var registry := RoomRegistry.new()
var nav: NavGrid
var board := JobBoard.new()
var jobs_config: JobsConfig
var priorities: JobPriorities
var wallet := Wallet.new(1000, 0)
var clock: SimClock
var sim_config: SimConfig
var roster: StaffRoster
var controller: StaffController


func _init(map_text: String, spawn: Vector2i) -> void:
	tiles = JobsFixtures.tiles()
	map = MapLoader.parse(map_text, tiles)["map"]
	nav = NavGrid.new(map, Walkability.new(map, tiles, registry, RoomCatalog.from_json_text(ROOMS_JSON)))
	jobs_config = JobsFixtures.config_with_build()
	priorities = JobPriorities.new(jobs_config)
	sim_config = SimConfig.load_file()
	clock = SimClock.new(sim_config)
	var staff_config: StaffConfig = StaffConfig.from_json_text(STAFF_JSON)
	roster = StaffRoster.new(staff_config, wallet, CandidatePool.new(staff_config), spawn)
	controller = StaffController.new(roster, board, priorities, nav, map, tiles, jobs_config, wallet,
		staff_config, sim_config, &"floor")
	controller.bind_clock(clock)


## Hires `count` workers (all skill 1.0) and returns them.
func hire(count: int) -> Array[StaffMember]:
	var hired: Array[StaffMember] = []
	for _i: int in count:
		var result: Dictionary = roster.hire(roster._pool.candidates()[0])
		hired.append(result["member"])
	return hired


## Designates the cells as jobs; returns them.
func designate(cells: Array[Vector2i]) -> Array[Job]:
	return JobDesignation.designate(board, map, tiles, jobs_config, cells)


func designate_rect(rect: Rect2i) -> Array[Job]:
	return designate(DigRules.diggable_cells(map, tiles, rect))


## Ticks until no active job is left or `limit` ticks passed. Returns ticks run.
func run_until_done(limit: int) -> int:
	var ticks: int = 0
	while ticks < limit and board.count(Job.OPEN) + board.count(Job.CLAIMED) > 0:
		controller.tick(1)
		ticks += 1
	return ticks


# --- M4 needs seeking helpers ---
var needs: Needs
var economy: EconomyConfig
var room_catalog: RoomCatalog
var furniture := FurnitureRegistry.new()
var furniture_catalog := FurnitureCatalog.load_file()
var furniture_jobs: FurnitureBuildJobs


## Turns on need seeking with the real room, economy and staff data.
func enable_needs() -> void:
	var staff_config: StaffConfig = StaffConfig.load_file()
	economy = EconomyConfig.load_file()
	needs = Needs.new(staff_config, sim_config.ticks_per_day)
	room_catalog = RoomCatalog.load_file()
	room_catalog.bind_furniture(furniture, furniture_catalog)
	controller.bind_needs(needs, registry, room_catalog, staff_config, economy, sim_config)
	controller.bind_furniture(furniture)
	furniture_jobs = FurnitureBuildJobs.new(board, furniture, furniture_catalog)


## Places a room straight into the registry (no purchase).
func add_room(type_id: StringName, rect: Rect2i) -> PlacedRoom:
	var room: PlacedRoom = registry.add_room(type_id, rect, 0)
	nav.refresh_rect(rect)
	return room


## Runs `count` ticks: needs decay first (as EconomyController does), then the controller.
func step(count: int) -> void:
	for _i: int in count:
		for member: StaffMember in roster.members():
			needs.tick(member, 1)
		controller.tick(1)


## Places a piece straight into the furniture registry (no purchase) and
## returns it; built = true makes it count at once (test helper).
func place_furniture(room: PlacedRoom, piece_id: StringName, origin: Vector2i, rotation: int = 0, built: bool = true) -> PlacedFurniture:
	return furniture.add(furniture_catalog.get_piece(piece_id), room.id, origin, rotation, built)


## Bunks zone with `beds` built bunks (1x2, side by side from the top-left).
func add_bunks(rect: Rect2i, beds: int) -> PlacedRoom:
	var room: PlacedRoom = add_room(&"bone_bunks", rect)
	for i: int in beds:
		place_furniture(room, &"bunk", rect.position + Vector2i(i, 0))
	return room


## Crown and Rat zone with a built Crowns and Rats table (4 places, seats beside it).
func add_crown(rect: Rect2i) -> PlacedRoom:
	var room: PlacedRoom = add_room(&"crown_and_rat", rect)
	place_furniture(room, &"dice_table", rect.position + Vector2i(0, 2))
	return room


## Kitchen zone with a built hearth and `tables` built trestle tables (2 seats each),
## stacked in rows below the hearth.
func add_kitchen(rect: Rect2i, tables: int) -> PlacedRoom:
	var room: PlacedRoom = add_room(&"cellar_kitchen", rect)
	place_furniture(room, &"hearth", rect.position)
	for i: int in tables:
		place_furniture(room, &"trestle_table", rect.position + Vector2i(0, 2 + 2 * i)) # a free row above each table: seats stand there
	return room
