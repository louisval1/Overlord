class_name QaSoak
extends RefCounted
## Long headless soak: builds a working base through the services, hires a crew, then runs
## several game days with extra raids injected on a schedule, checking stability and balance
## the whole way (the sim invariants run every half game-second). Produces per-day metrics.

const ZONES: Array = [
	# [zone type, size, furniture to place after it is built: [piece id, count]]
	[&"bone_bunks", Vector2i(4, 3), [[&"bunk", 4]]],
	[&"cellar_kitchen", Vector2i(3, 4), [[&"trestle_table", 1], [&"bench", 1]]],
	[&"fences_hoard", Vector2i(2, 2), []],
	[&"crown_and_rat", Vector2i(3, 3), []],
	[&"cartographers_crypt", Vector2i(3, 3), []],
	[&"hallway", Vector2i(2, 4), [[&"hanging_lantern", 1], [&"hall_bench", 1], [&"banner", 2], [&"banner_guild", 1], [&"crate_stack", 1]]],
]
const RAID_UNRESOLVED_SECONDS := 900.0
const ALL_IDLE_SECONDS := 420.0
const STARVED_SECONDS := 300.0
const BORED_SECONDS := 600.0


static func run(bot: QaBot, days: int) -> void:
	bot.scenario = "soak"
	await bot.start_game()
	var main: Node = bot.main
	bot.begin("build a base through the services")
	var table: PlacedRoom = MainTableHelper.place_table_and_map_table(main)
	bot.expect(table != null, "place the Table zone and map table")
	var placed: Array[PlacedRoom] = [table]
	for spec: Array in ZONES:
		var room: PlacedRoom = _place_zone(main, spec[0], spec[1])
		if bot.expect(room != null, "place a %s zone" % spec[0], "no free dug floor fits it"):
			placed.append(room)
	_hire(main, 3)
	await bot.fast_forward(200.0) # the crew builds the zones
	for i: int in ZONES.size():
		var room: PlacedRoom = placed[i + 1] if i + 1 < placed.size() else null
		if room != null:
			_furnish(main, room, ZONES[i][2])
	await bot.fast_forward(120.0)
	await _paint_floors(main, bot, placed)

	# One Tinker works the Survey Desk; the bot keeps a project running (research feature check).
	var tinker: StaffMember = main._roster_service.roster.members()[0]
	tinker.role = &"tinker"
	_keep_research_running(main)
	var raids: Array = [[&"burglar", 1], [&"spy", 1], [&"watchman", 3], [&"burglar", 2]]
	var raid_index: int = 0
	var day_seconds: float = 600.0
	var total: float = day_seconds * float(days)
	var t: float = 0.0
	var next_raid: float = 240.0
	var born: Dictionary = {} # intruder id -> sim second first seen
	var idle_since: float = -1.0
	var starved_since: Dictionary = {}
	var bored_since: Dictionary = {}
	var spawned: int = 0
	var objects_start: int = -1
	var peak_funds: int = main._wallet.funds
	var lowest_funds: int = main._wallet.funds
	var daily: Array[String] = []
	bot.begin("soak %d days with raids" % days)
	while t < total:
		await bot.fast_forward(5.0)
		t += 5.0
		var now: float = float(main._clock.total_ticks()) / 10.0
		if t >= next_raid:
			var r: Array = raids[raid_index % raids.size()]
			raid_index += 1
			var made: Array[Intruder] = main._intruders.spawn_group(r[0], r[1])
			spawned += made.size()
			next_raid += 150.0
		for it: Intruder in main._intruders.roster.all():
			if not born.has(it.id):
				born[it.id] = now
			var active: bool = main._intruders.WALKING_MODES.has(it.mode) or it.mode == &"breaching" or it.mode == &"at_goal" or it.mode == &"entering"
			if active and now - float(born[it.id]) > RAID_UNRESOLVED_SECONDS:
				bot.report.add("major", "raid-soft-lock", "raid-soft-lock:%s" % it.type_id,
					"A %s has been on the map for over %d game-seconds without leaving or being stopped (mode %s)." % [it.type_id, int(RAID_UNRESOLVED_SECONDS), it.mode], bot.where())
		_balance_checks(bot, main, now, idle_since, starved_since)
		_bored_checks(bot, main, now, bored_since)
		_keep_research_running(main)
		var jobs_open: int = main._board.count(&"open")
		var all_idle: bool = jobs_open > 0 and not main._roster_service.roster.members().is_empty()
		for m: StaffMember in main._roster_service.roster.members():
			if m.state != StaffMember.IDLE:
				all_idle = false
		idle_since = (idle_since if idle_since >= 0.0 else now) if all_idle else -1.0
		if all_idle and now - idle_since > ALL_IDLE_SECONDS:
			bot.report.add("major", "work-stalled", "work-stalled:idle-with-open-jobs",
				"Every crew member has been idle for %d game-seconds while %d jobs are open (jobs unreachable or never claimed)." % [int(now - idle_since), jobs_open], bot.where())
			idle_since = now
		peak_funds = maxi(peak_funds, main._wallet.funds)
		lowest_funds = mini(lowest_funds, main._wallet.funds)
		if int(t) % int(day_seconds) == 0:
			_hire(main, 1)
			if objects_start < 0:
				objects_start = int(Performance.get_monitor(Performance.OBJECT_COUNT))
			daily.append(_day_line(main, int(t / day_seconds)))
			await bot.frames(1)
	var objects_end: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	if objects_start > 0 and objects_end > objects_start * 1.6 and objects_end - objects_start > 2000:
		bot.report.add("major", "leak", "leak:object-count",
			"Object count grew from %d (day 1) to %d after %d days: something is not being freed." % [objects_start, objects_end, days], bot.where())
	var members: Array[StaffMember] = main._roster_service.roster.members()
	var research: ResearchService = main._research
	bot.report.metrics["research done / points made"] = "%d / %d" % [research.done_ids().size(), int(research.total_made())]
	if days >= 3:
		bot.expect(research.total_made() > 0.0, "the Tinker made Research Points during the soak", "no points after %d days (crypt, desk or Tinker not working)" % days)
	for room: PlacedRoom in placed:
		if room.type_id == &"hallway" and room.is_complete():
			var catalog: RoomCatalog = main._service.room_catalog()
			bot.expect(catalog.data_sum(room, "loyalty_points") >= 4, "the Hallway's decor gives Loyalty points",
				"%d points" % catalog.data_sum(room, "loyalty_points"))
			bot.expect(LightQuery.new(main._registry, catalog).is_lit(room.rect.position), "the Hallway lantern lights its cells")
			bot.expect(catalog.furniture_sum(room, "supplies_cap") == 10, "the Hallway crate stack adds Supplies cap")
	bot.report.metrics["soak days"] = days
	bot.report.metrics["raids injected (intruders)"] = spawned
	bot.report.metrics["crew at end"] = members.size()
	bot.report.metrics["coin at end / low / peak"] = "%d / %d / %d" % [main._wallet.funds, lowest_funds, peak_funds]
	bot.report.metrics["supplies at end"] = main._wallet.supplies
	var zone_line: PackedStringArray = []
	for room: PlacedRoom in placed:
		zone_line.append("%s %s" % [room.type_id, "complete" if room.is_complete() else "unfinished"])
	bot.report.metrics["zones"] = ", ".join(zone_line)
	bot.report.metrics["intruders gone/caught (counter)"] = main._intruders_gone
	bot.report.metrics["objects day 1 -> end"] = "%d -> %d" % [objects_start, objects_end]
	for i: int in daily.size():
		bot.report.metrics["day %d" % (i + 1)] = daily[i]
	bot.expect(true, "soak ran %d days without the game stopping" % days)
	bot.watch.sim_check(main, bot.where())


static func _keep_research_running(main: Node) -> void:
	var research: ResearchService = main._research
	if research.has_active():
		return
	for id: StringName in research.project_ids():
		if research.is_available(id):
			research.start(id)
			return


static func _bored_checks(bot: QaBot, main: Node, now: float, bored_since: Dictionary) -> void:
	for m: StaffMember in main._roster_service.roster.members():
		if m.recreation <= 0.0:
			if not bored_since.has(m.id):
				bored_since[m.id] = now
			elif now - float(bored_since[m.id]) > BORED_SECONDS:
				bot.report.add("minor", "balance", "balance:crew-bored",
					"%s has had no Recreation for %d game-seconds (no Crown and Rat reachable or no free place)." % [m.name, int(now - float(bored_since[m.id]))], bot.where())
				bored_since[m.id] = now
		else:
			bored_since.erase(m.id)


static func _balance_checks(bot: QaBot, main: Node, now: float, _idle: float, starved_since: Dictionary) -> void:
	for m: StaffMember in main._roster_service.roster.members():
		if m.food <= 0.0:
			if not starved_since.has(m.id):
				starved_since[m.id] = now
			elif now - float(starved_since[m.id]) > STARVED_SECONDS:
				bot.report.add("minor", "balance", "balance:crew-starving",
					"%s has had no food for %d game-seconds (no kitchen reachable, meals too slow, or Supplies at 0: the soak bot does not dig)." % [m.name, int(now - float(starved_since[m.id]))], bot.where())
				starved_since[m.id] = now
		else:
			starved_since.erase(m.id)


static func _day_line(main: Node, day: int) -> String:
	var members: Array[StaffMember] = main._roster_service.roster.members()
	var food: float = 0.0
	var rest: float = 0.0
	var loyalty: float = 0.0
	for m: StaffMember in members:
		food += m.food
		rest += m.rest
		loyalty += float(m.loyalty)
	var n: float = maxf(float(members.size()), 1.0)
	return "crew %d, avg food %d, rest %d, loyalty %d; coin %d, supplies %d; intruders on map %d" % [
		members.size(), int(food / n), int(rest / n), int(loyalty / n), main._wallet.funds, main._wallet.supplies, main._intruders.roster.count()]


static func _hire(main: Node, count: int) -> void:
	var roster: StaffRoster = main._roster_service.roster
	for i: int in count:
		var pool: Array[Candidate] = main._roster_service.pool.candidates()
		if pool.is_empty() or roster.is_full():
			return
		roster.hire(pool[0])


## Tries rectangles over the start cavern until one is accepted.
static func _place_zone(main: Node, type_id: StringName, size: Vector2i) -> PlacedRoom:
	for y: int in range(2, 16):
		for x: int in range(20, 48):
			var rect := Rect2i(Vector2i(x, y), size)
			if bool(main._service.try_place(type_id, rect).ok):
				return main._registry.room_at(rect.position)
	return null


static func _furnish(main: Node, room: PlacedRoom, wanted: Array) -> void:
	var piece_ids: Array[StringName] = []
	for p: FurniturePiece in main._furniture_catalog.required_for_zone(room.type_id):
		piece_ids.append(p.id)
	for w: Array in wanted:
		for i: int in int(w[1]):
			piece_ids.append(w[0])
	for pid: StringName in piece_ids:
		var done: bool = false
		for c: Vector2i in RoomCells.of(room.rect):
			if main._furniture_service.try_place(pid, room.id, c, 0).ok:
				done = true
				break


## Floors feature check: drag the Floor tool over a finished zone and expect the tiles to change and be charged.
static func _paint_floors(main: Node, bot: QaBot, placed: Array[PlacedRoom]) -> void:
	var target: PlacedRoom = null
	for room: PlacedRoom in placed:
		if room.is_complete() and room.type_id == &"bone_bunks":
			target = room
	if target == null:
		return
	var funds: int = main._wallet.funds
	main._tools.set_tool(ToolController.Tool.FLOOR)
	main._tools.select_floor(&"barge_plank")
	var a: Vector2i = target.rect.position
	var b: Vector2i = target.rect.end - Vector2i.ONE
	main._tools.press(a)
	main._tools.drag_to(b)
	main._tools.release(b)
	main._tools.set_tool(ToolController.Tool.SELECT)
	bot.expect(target.pending_floors.size() + target.floors.size() == target.total_tiles(), "paint a plank floor over the whole Bunks zone",
		"%d of %d tiles ordered" % [target.pending_floors.size() + target.floors.size(), target.total_tiles()])
	bot.expect(main._wallet.funds < funds, "painting a floor costs Coin")
	await bot.fast_forward(150.0)
	bot.expect(target.floors.size() == target.total_tiles(), "Runners repaint the whole Bunks zone",
		"%d of %d tiles painted, %d still waiting" % [target.floors.size(), target.total_tiles(), target.pending_floors.size()])
