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


## Turns on need seeking with the real room, economy and staff data.
func enable_needs() -> void:
	var staff_config: StaffConfig = StaffConfig.load_file()
	economy = EconomyConfig.load_file()
	needs = Needs.new(staff_config, sim_config.ticks_per_day)
	controller.bind_needs(needs, registry, RoomCatalog.load_file(), staff_config, economy, sim_config)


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
