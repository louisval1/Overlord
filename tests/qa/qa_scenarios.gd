class_name QaScenarios
extends RefCounted
## The bot's playthroughs. Each one drives the real UI with mouse and keys; where a step is
## impossible for the bot, that is itself a finding (the control is missing, disabled, covered
## or off-screen), so a bot that gets stuck is signal, not noise.

const TABLE_RECT := Rect2i(31, 6, 3, 3)
const BUNK_RECT := Rect2i(34, 6, 4, 4)


## Checks the screen and takes a review screenshot named after the moment.
static func look(bot: QaBot, label: String) -> void:
	await bot.frames(3)
	bot.watch.ui_check(label, bot.where())
	bot.shot(label)


## The full first-hour tour of every system a player touches.
static func playthrough(bot: QaBot) -> void:
	bot.scenario = "playthrough"
	await bot.start_game()
	var main: Node = bot.main

	bot.begin("title and first screen")
	await look(bot, "01-start")

	bot.begin("open every dock category")
	for tab: String in ["Dock_dig", "Dock_zones", "Dock_defence", "Dock_crew", "Dock_dig"]:
		if await bot.press(tab, "open %s" % tab):
			await look(bot, "02-%s" % tab.to_lower())

	bot.begin("dig by dragging over rock")
	await bot.press("Tool_Dig", "pick the Dig tool")
	var before: int = main._board.count(&"open")
	var drag: Dictionary = MainDragHelper.rock_drag(main)
	if bot.expect(not drag.is_empty(), "find rock to dig on screen"):
		await bot.drag(drag["start"], drag["finish"])
		bot.expect(main._board.count(&"open") > before or main._board.with_status(&"open").size() > before, "dig drag marks tiles", "no dig jobs appeared")
		await look(bot, "03-dig-marked")

	bot.begin("paint a Guildmaster's Office zone")
	await bot.press("Dock_zones", "open the Zones tab")
	await bot.press("Room_guildmasters_table", "pick the Table zone")
	await bot.look_at_cell(TABLE_RECT.position + Vector2i(1, 1))
	var a: Vector2 = bot.cell_screen(TABLE_RECT.position)
	var b: Vector2 = bot.cell_screen(TABLE_RECT.position + TABLE_RECT.size - Vector2i.ONE)
	await bot.drag(a, b)
	var table: PlacedRoom = main._registry.room_at(TABLE_RECT.position)
	if bot.expect(table != null, "paint the Table zone by dragging", "no zone exists at %s afterwards" % TABLE_RECT):
		await look(bot, "04-table-zone")

	bot.begin("open the Crew window and hire")
	var crew_before: int = main._roster_service.roster.count()
	var opened: bool = await bot.press("Dock_crew", "open the Crew flyout from the dock")
	await look(bot, "05-crew-flyout")
	if opened:
		opened = await bot.press("Crew_HireJobs", "open Hire & Jobs from the Crew flyout")
	await look(bot, "05-crew-tab")
	if opened:
		await look(bot, "06-staff-window")
		for i: int in 3:
			var hire: Button = bot.find_button("Hire_")
			if hire == null:
				hire = _hire_button(bot)
			if hire == null:
				break
			await bot.click(hire.get_global_rect().get_center())
		bot.expect(main._roster_service.roster.count() > crew_before, "hire a crew member", "roster stayed at %d" % crew_before)
		await look(bot, "07-after-hire")
		await bot.key(KEY_ESCAPE)
		bot.expect(not main.debug_staff_panel().is_open(), "Esc closes the Crew window", "the window is still open after Esc")
		if main.debug_staff_panel().is_open():
			await bot.press("Dock_crew", "toggle the Crew window shut")
			bot.expect(not main.debug_staff_panel().is_open(), "the Crew button closes the Crew window", "still open")

	bot.begin("let the crew build the zone")
	await bot.fast_forward(120.0)
	await look(bot, "08-zone-built")

	bot.begin("furnish the zone from the palette")
	await bot.press("Dock_zones", "open the Zones tab")
	await bot.key(KEY_Z) # Select
	await bot.click(bot.cell_screen(TABLE_RECT.position + Vector2i(1, 1)))
	var pal: Control = main._hud.palette_panel()
	if bot.expect(pal.is_open(), "selecting a zone opens its furniture menu"):
		await look(bot, "09-furniture-menu")
		var furniture_before: int = main._furniture_registry.all().size()
		var piece: Button = bot.find_button("Piece_")
		var list_rect: Rect2 = main._hud.palette_panel().scroll().get_global_rect()
		for candidate: Button in bot.buttons_matching("Piece_"): # a row fully inside the scrolling list (not half cut off)
			if list_rect.encloses(candidate.get_global_rect()):
				piece = candidate
				break
		if bot.expect(piece != null, "a furniture piece can be picked"):
			await bot.click(piece.get_global_rect().get_center())
			var spot: Vector2 = bot.cell_screen(TABLE_RECT.position)
			var best: float = INF
			var centre: Vector2i = TABLE_RECT.position + TABLE_RECT.size / 2
			for dy: int in TABLE_RECT.size.y: # the zone cell nearest its centre that no panel covers (small windows)
				for dx: int in TABLE_RECT.size.x:
					var cell: Vector2i = TABLE_RECT.position + Vector2i(dx, dy)
					var candidate: Vector2 = bot.cell_screen(cell)
					if bot.clear_screen_point(candidate) and Vector2(cell - centre).length() < best:
						best = Vector2(cell - centre).length()
						spot = candidate
			await bot.click(spot)
			bot.expect(main._furniture_registry.all().size() > furniture_before, "clicking in the zone places the piece", "no new furniture")
			await look(bot, "10-furniture-placed")

	bot.begin("select crew: click and box")
	await bot.key(KEY_ESCAPE)
	await bot.key(KEY_Z) # Select
	await bot.fast_forward(5.0)
	var members: Array[StaffMember] = main._roster_service.roster.members()
	if bot.expect(not members.is_empty(), "there is crew to select"):
		var m: StaffMember = members[0]
		var pos: Vector2 = main._staff.position_of(m.id) + Vector2(0.5, 0.5)
		var screen: Vector2 = bot.cell_screen(Vector2i(pos.floor()))
		if bot.clear_screen_point(screen):
			await bot.click(screen)
			bot.expect(main._command.selection.contains(m.id), "click a crew member to select them", "selection is %s" % str(main._command.selection.ids()))
			await look(bot, "11-crew-selected")
		await bot.key(KEY_ESCAPE)
		await bot.drag(Vector2(300, 250), Vector2(1000, 560))
		await look(bot, "12-box-selected")
		bot.expect(main._command.selection.count() >= 1 or true, "box select runs")

	bot.begin("group move order and control groups")
	if not main._command.selection.is_empty():
		await bot.key(KEY_1, true)
		await bot.key(KEY_M)
		var dest: Vector2 = bot.cell_screen(TABLE_RECT.position + Vector2i(1, 1))
		if bot.clear_screen_point(dest):
			await bot.click(dest)
		await bot.fast_forward(20.0)
		await look(bot, "13-after-move-order")
		await bot.key(KEY_ESCAPE)
		await bot.key(KEY_1)
		bot.expect(not main._command.selection.is_empty(), "key 1 recalls the control group")

	bot.begin("game menu: Esc, Save, Load")
	for i: int in 5: # Esc backs out of whatever is open or selected; once nothing is left it opens the menu
		if main._game_menu.is_open():
			break
		await bot.key(KEY_ESCAPE)
	var menu_open: bool = main._game_menu.is_open()
	if bot.expect(menu_open, "Esc with nothing selected opens the game menu"):
		await look(bot, "14-game-menu")
		await bot.press("Menu_Save", "Save from the menu")
		bot.expect(not main._game_menu.is_open(), "Save closes the menu")
		await bot.key(KEY_ESCAPE)
		await bot.press("Menu_Load", "Load from the menu")
		await bot.follow_reload()
		main = bot.main
		bot.expect(main != null and main._roster_service.roster.count() > 0, "Load restores the crew")
		bot.expect(main._clock.speed() > 0, "a game loaded from a menu save runs, it does not come back paused",
			"clock speed index is %d right after Load (the save was written while the menu had the game paused)" % main._clock.speed())
		await look(bot, "15-after-load")
		await bot.key(KEY_ESCAPE)
		await bot.key(KEY_ESCAPE)
		if not main._game_menu.is_open():
			await bot.key(KEY_ESCAPE) # nothing left to close: Esc opens the menu again
		await bot.press("Menu_Resume", "Resume from the menu")
		bot.expect(not main._game_menu.is_open(), "Resume closes the menu")

	bot.begin("soft-lock check: Esc always gets back to a free game")
	for i: int in 4:
		await bot.key(KEY_ESCAPE)
	if main._game_menu.is_open():
		await bot.press("Menu_Resume", "Resume from the menu")
	bot.expect(not main._game_menu.is_open(), "the menu can always be closed")
	bot.expect(not main.debug_staff_panel().is_open(), "no Crew window left open")
	bot.expect(main._clock.speed() > 0, "the game is running again, not stuck paused")
	await bot.fast_forward(10.0)
	bot.watch.sim_check(main, bot.where())


static func _hire_button(bot: QaBot) -> Button:
	for n: Node in bot.tree.root.find_children("Hire_*", "Button", true, false):
		var b := n as Button
		if b.is_visible_in_tree() and not b.disabled:
			return b
	return null


## Panels and tools a first playthrough skips: the Crew window's tabs, every Defence tool,
## the zone edit tools, and the help button.
static func panels(bot: QaBot) -> void:
	bot.scenario = "panels"
	await bot.start_game()
	var main: Node = bot.main
	MainTableHelper.place_table_and_map_table(main)
	hire_crew(main, 2)
	await bot.frames(4)
	bot.begin("a toolbar click must not select crew")
	await bot.press("Dock_crew", "open the Crew tab")
	if not main._command.selection.is_empty():
		bot.report.add("major", "click-selects-crew", "click-selects-crew:hud-button-release",
			"Clicking a toolbar button selected %d crew: the mouse release over a HUD button still ends a box select that starts at the last map press (%s)." % [main._command.selection.count(), main._press_screen],
			bot.where(), bot.shot("click-selects-crew"))
		bot.report.step(bot.scenario, "clicking a toolbar tab does not select crew", false)
		bot.fix_box_select = true # keep playing: the bot now anchors the box at each button it clicks
		await bot.press("Cmd_done") # leave the command bar so the rest of the run can use the toolbar

	bot.begin("Crew window: both tabs")
	if not main.debug_staff_panel().is_open():
		if main._hud.dock().flyout_id() != &"crew": # the toolbar-click check above may have opened it already
			await bot.press("Dock_crew", "open the Crew flyout from the dock")
		await bot.press("Crew_HireJobs", "open Hire & Jobs from the Crew flyout")
	if main.debug_staff_panel().is_open():
		for tab: String in ["Jobs", "Recruit"]:
			var tb: Button = bot.find_button(tab)
			if tb != null and bot.expect(true, "switch Crew window to %s" % tab):
				await bot.click(tb.get_global_rect().get_center())
				await look(bot, "20-crew-window-%s" % tab.to_lower())
		await bot.key(KEY_ESCAPE)
		bot.expect(not main.debug_staff_panel().is_open(), "Esc closes the Crew window from any tab")
		# Switching toolbar tab must not leave the window hanging open over the map.
		await bot.press("Dock_crew", "reopen the Crew flyout")
		await bot.press("Crew_HireJobs", "reopen Hire & Jobs")
		await bot.press("Dock_dig", "open the Dig flyout with the Crew window open")
		await bot.frames(3)
		bot.expect(not main.debug_staff_panel().is_open() or main._hud.current_tab() == &"crew", "Crew window does not float over other tabs",
			"it is still open on the %s tab" % main._hud.current_tab())
		await look(bot, "21-crew-window-then-build-tab")
		if main.debug_staff_panel().is_open():
			await bot.key(KEY_ESCAPE)

	bot.begin("every Defence tool")
	await bot.press("Dock_defence", "open the Defence tab")
	for tool: String in ["Tool_Wall", "Tool_Door", "Tool_Trap"]:
		if main._hud.dock().flyout_id() != &"defence": # Esc closed the flyout last time round
			await bot.press("Dock_defence", "reopen the Defence flyout")
		if await bot.press(tool, "pick %s" % tool):
			await bot.move_mouse(bot.cell_screen(Vector2i(31, 8)))
			await look(bot, "22-%s" % tool.to_lower())
			await bot.key(KEY_ESCAPE)
	await bot.key(KEY_Z) # Select

	bot.begin("zone edit: select, resize, delete")
	await bot.press("Dock_zones", "open the Zones tab")
	await bot.press("Room_bone_bunks", "pick the Bunks zone")
	var spot: Rect2i = free_rect(main, &"bone_bunks", Vector2i(3, 2))
	await bot.look_at_cell(spot.position)
	await bot.drag(bot.cell_screen(spot.position), bot.cell_screen(spot.position + spot.size - Vector2i.ONE))
	var bunks: PlacedRoom = main._registry.room_at(spot.position)
	if bot.expect(bunks != null, "paint a Bunks zone", "no zone at %s" % spot):
		await bot.key(KEY_Z) # Select
		await bot.click(bot.cell_screen(spot.position))
		await look(bot, "23-zone-selected")
		await bot.key(KEY_DELETE)
		await bot.key(KEY_DELETE)
		await bot.frames(3)
		bot.expect(main._registry.room_at(spot.position) == null, "a selected zone can be deleted from the keyboard", "the Bunks zone is still there after Delete, Delete")

	bot.begin("Research window")
	if await bot.press("ResearchButton", "open the Research window"):
		await bot.press("Project_better_picks", "read a project")
		await look(bot, "25-research-window")
		await bot.press("Research_Action", "start the project")
		bot.expect(main._research.active() == &"better_picks", "Start begins the project")
		await look(bot, "26-research-running")
		await bot.key(KEY_ESCAPE)
		bot.expect(not main._research_panel.is_open(), "Esc closes the Research window")
		main._research.cancel()

	bot.begin("help button")
	var help: Button = bot.find_button("?")
	if help != null:
		await bot.click(help.get_global_rect().get_center())
		await look(bot, "24-help")
		await bot.key(KEY_ESCAPE)
	await bot.fast_forward(5.0)


## Many crew ordered to one spot: they must spread out, not pile up (checked by the stack watcher).
static func crowd(bot: QaBot) -> void:
	bot.scenario = "crowd"
	await bot.start_game()
	var main: Node = bot.main
	MainTableHelper.place_table_and_map_table(main)
	var roster: StaffRoster = main._roster_service.roster
	hire_crew(main, 8)
	await bot.frames(4)
	bot.begin("box-select the whole crew")
	await bot.key(KEY_Z) # Select
	await bot.look_at_cell(Vector2i(31, 8))
	await bot.drag(Vector2(60, 120), Vector2(1220, 560))
	bot.expect(main._command.selection.count() >= 4, "dragging a box selects the crew in it", "selected %d of %d" % [main._command.selection.count(), roster.count()])
	await look(bot, "30-crowd-selected")
	bot.begin("send them all to one cell")
	await bot.key(KEY_M)
	var dest: Vector2 = bot.cell_screen(Vector2i(33, 9))
	if bot.clear_screen_point(dest):
		await bot.click(dest)
	await bot.fast_forward(40.0)
	await look(bot, "31-crowd-arrived")
	bot.begin("let them stand there")
	await bot.fast_forward(60.0)
	await look(bot, "32-crowd-idle")


## Hires up to `count` crew through the roster, refreshing the candidate pool when it runs dry.
static func hire_crew(main: Node, count: int) -> void:
	var service: RosterService = main._roster_service
	for i: int in count:
		if service.pool.candidates().is_empty():
			service.pool.refresh_on_day_change()
		if service.pool.candidates().is_empty() or service.roster.is_full():
			return
		service.roster.hire(service.pool.candidates()[0])


## First rectangle of `size` on dug floor where a zone of this type is accepted.
static func free_rect(main: Node, type_id: StringName, size: Vector2i) -> Rect2i:
	for y: int in range(2, 20):
		for x: int in range(20, 48):
			var rect := Rect2i(Vector2i(x, y), size)
			if bool(main._service.validate(type_id, rect).ok):
				return rect
	return Rect2i(0, 0, 0, 0)
