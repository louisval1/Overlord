extends Node3D
## Milestone 1 entry scene: loads the starting map and wires the map view,
## camera, lighting and HUD together. Data paths are the only constants here.

const TILES_PATH := "res://assets/data/tiles.json"
const MAP_PATH := "res://assets/data/maps/start_map.txt"
const CAMERA_PATH := "res://assets/data/camera.json"
## Windows at least this wide keep the side panels beside the narrow Crew window.
const CREW_KEEPS_DOCKS_PX := 1500.0
const CREW_PICK_PX := 32.0 # screen pixels: a press this close to a crew member picks them under any tool
const HUD_PATH := "res://assets/data/hud.json"
## How close (metres) a click must be to a cell edge to pick a door or barrier on it.
const EDGE_PICK_METRES := 0.25

var _catalog: TileCatalog
var _map: MapData
var _map_view: MapView
var _camera_rig: CameraRig
var _hud: Hud
var _wallet: Wallet
var _supplies_cap: SuppliesCap
var _tools: ToolController
var _construction: ConstructionConfig
var _registry: RoomRegistry
var _build_jobs: BuildJobs
var _furniture_registry: FurnitureRegistry
var _furniture_service: FurnitureService
var _furniture_jobs: FurnitureBuildJobs
var _service: ConstructionService
var _room_service: RoomService
var _clock: SimClock
var _economy: EconomyController
var _roster_service: RosterService
var _nav: NavGrid
var _barriers: BarrierRegistry
var _door_control: DoorControl
var _board: JobBoard
var _priorities: JobPriorities
var _jobs_config: JobsConfig
var _staff: StaffController
var _stations: StationService
var _research: ResearchService
var _floor_painter: FloorPainter
var _repaint_jobs: RepaintJobs
var _research_panel: ResearchPanel
var _staff_panel: StaffPanel
var _furniture_catalog: FurnitureCatalog
var _staff_view: StaffView
var _overlay: DesignationOverlay
var _placer: BarrierPlacer
var _barrier_jobs: BarrierBuildJobs
var _barrier_view: BarrierView
var _door_model: DoorPanelModel
var _door_panel: DoorPanel
var _intruders: IntruderController
var _barrier_palette: BarrierPalette
var _training: TrainingService
var _clarity: ClarityOverlay
var _hoard_cell: Vector2i = Vector2i.ZERO # a finished Hoard's corner, for the fence-visit feed line
var _intruder_config: IntruderConfig
var _intruder_view: IntruderView
var _repair_jobs: RepairJobs
var _floor_top: float = 0.0
var _selected_room_cell: Vector2i = GridMath.INVALID_CELL # room cell whose panel is shown
var _selected_worker: int = -1 # worker whose info the panel shows, or -1
var _last_shift: bool = false # Shift state of the last mouse press (a pushed event has no Input state)
var _command: CommandController # crew selection and orders (M45-S07, S09)
var _command_markers: CommandMarkers
var _posts: PostRegistry # guard flags and patrol routes
var _post_assigner: PostAssigner
var _command_mode: CommandMode # the armed command of the bottom command bar
var _post_ticks: int = 0
var _ticks_per_second_for_posts: int = 10
var _sight: SightService # who is seen (M45-S06)
var _alerts: AlertService
var _traps: TrapRegistry # M45-S04
var _directive_tracker: DirectiveTracker
var _intruders_gone: int = 0 # intruders that left, were netted or were caught (Directive D08)
var _trap_jobs: TrapJobs
var _trap_view: TrapView
var _feed: EventFeed
var _door_feed: DoorFeed
var _feed_panel: EventFeedPanel
var _ping_view: PingView
var _holding: HoldingService # captive slots and escape rolls (M45-S10)
var _engagement: Engagement # crew fights (M45-S08)
var _capture_flow: CaptureFlow # bind and carry (M45-S08b)
var _prisoners: PrisonerService # ransom and release (M45-S11)
var _holding_ticks: int = 0
var _map_pressed := false # a left press went down on the map (not on a HUD button), so a release may end a box
var _crew_drag := false # a left press under a build tool that started on crew (or Shift): box/click-select crew
var _game_menu: GameMenu
var _press_screen := Vector2.ZERO # where the primary button went down (box select)


func _ready() -> void:
	InputSetup.ensure_actions()
	InputSetup.apply_overrides(GameSettings.key_overrides)
	_catalog = TileCatalog.load_file(TILES_PATH)
	if _catalog == null or not _catalog.has_kind(MapData.OUTSIDE_KIND):
		push_error("Main: %s must load and define '%s'" % [TILES_PATH, MapData.OUTSIDE_KIND])
		return
	var result: Dictionary = MapLoader.load_file(MAP_PATH, _catalog)
	if result["map"] == null:
		push_error("Main: could not load map: %s" % result["error"])
		return
	_map = result["map"]
	_add_environment()
	_map_view = MapView.new()
	_map_view.name = "MapView"
	add_child(_map_view)
	_map_view.build(_map, _catalog, UiPalette.TEAL, UiPalette.AMBER)
	_camera_rig = CameraRig.new()
	_camera_rig.name = "CameraRig"
	add_child(_camera_rig)
	_camera_rig.configure(DataFile.load_dict(CAMERA_PATH), _map.size(), _start_focus())
	_camera_rig.camera.make_current()
	_add_work_light(_start_focus())
	_hud = Hud.new()
	_hud.name = "Hud"
	add_child(_hud)
	_hud.setup(DataFile.load_dict(HUD_PATH))
	_wallet = Wallet.new(EconomyConfig.load_file().start_funds, EconomyConfig.load_file().start_supplies)
	_hud.bind_wallet(_wallet)
	_construction = ConstructionConfig.load_file()
	_registry = RoomRegistry.new()
	var room_catalog: RoomCatalog = RoomCatalog.load_file()
	_service = ConstructionService.new(_map, _catalog, room_catalog, _registry, _wallet, EconomyConfig.load_file().refund_rate, EconomyConfig.load_file().unfinished_refund_rate)
	_supplies_cap = SuppliesCap.new(EconomyConfig.load_file(), _registry, _wallet, room_catalog)
	_map_view.bind_rooms(_registry, room_catalog)
	var hud_values: Dictionary = DataFile.load_dict(HUD_PATH)
	var sim_config: SimConfig = SimConfig.load_file()
	_clock = SimClock.new(sim_config)
	_hud.bind_clock(_clock, sim_config.speed_labels)
	var staff_config: StaffConfig = StaffConfig.load_file()
	_roster_service = RosterService.new(staff_config, _wallet, _clock, _construction.spawn_cell)
	_roster_service.roster.table_ready_source = _table_ready
	var walk_rule := Walkability.new(_map, _catalog, _registry, room_catalog)
	_nav = NavGrid.new(_map, walk_rule)
	var barrier_catalog: BarrierCatalog = BarrierCatalog.load_file()
	_barriers = BarrierRegistry.new(barrier_catalog, _wallet)
	_door_control = DoorControl.new(_barriers, barrier_catalog, sim_config.ticks_per_second)
	_door_control.bind_clock(_clock)
	var passability := BarrierPassability.new(_barriers, barrier_catalog, _door_control)
	var breach_resolver: BreachResolver = BreachResolver.load_file(barrier_catalog)
	passability.intruder = IntruderWalkability.new(breach_resolver)
	_nav.bind_barriers(passability)
	_jobs_config = JobsConfig.load_file()
	_board = JobBoard.new()
	_priorities = JobPriorities.new(_jobs_config)
	_barrier_jobs = BarrierBuildJobs.new(_board, _barriers, barrier_catalog)
	_build_jobs = BuildJobs.new(_board, _registry, _construction.build_seconds_per_tile)
	_staff = StaffController.new(_roster_service.roster, _board, _priorities, _nav, _map, _catalog,
		_jobs_config, _wallet, staff_config, sim_config, _construction.dug_kind)
	_staff.bind_clock(_clock)
	_staff.bind_barriers(_barriers, _door_control, _barrier_jobs)
	_barriers.edge_changed.connect(func(_a: Vector2i, _b: Vector2i) -> void: _staff.notify_nav_changed())
	var economy_config: EconomyConfig = EconomyConfig.load_file()
	var needs := Needs.new(staff_config, sim_config.ticks_per_day)
	_staff.bind_needs(needs, _registry, room_catalog, staff_config, economy_config, sim_config)
	var furniture_catalog: FurnitureCatalog = FurnitureCatalog.load_file()
	_furniture_catalog = furniture_catalog
	_furniture_registry = FurnitureRegistry.new()
	_furniture_service = FurnitureService.new(furniture_catalog, _furniture_registry, _registry, _wallet,
		economy_config.refund_rate, economy_config.unfinished_refund_rate)
	_furniture_service.removal_blocker = Callable(_staff.seeker(), "is_in_use")
	_furniture_jobs = FurnitureBuildJobs.new(_board, _furniture_registry, furniture_catalog)
	_staff.bind_furniture(_furniture_registry)
	walk_rule.bind_furniture(_furniture_registry, furniture_catalog)
	_furniture_registry.furniture_built.connect(func(item: PlacedFurniture) -> void: _staff.furniture_changed(item.cells()))
	_furniture_registry.furniture_removed.connect(func(item: PlacedFurniture) -> void: _staff.furniture_changed(item.cells()))
	room_catalog.bind_furniture(_furniture_registry, furniture_catalog)
	_map_view.bind_furniture(_furniture_registry, furniture_catalog)
	_service.room_removal_hook = Callable(_furniture_service, "remove_room_furniture")
	_stations = StationService.new(_board, _registry, room_catalog, economy_config, _wallet)
	_staff.bind_stations(_stations)
	_floor_painter = FloorPainter.new(FloorCatalog.load_file(), room_catalog, _registry, _wallet)
	_staff.seeker().floor_painter = _floor_painter
	_repaint_jobs = RepaintJobs.new(_board, _floor_painter, _registry, func(c: Vector2i) -> bool: return _nav.is_walkable(c))
	_map_view.bind_floors(_floor_painter)
	_research = ResearchService.load_file(room_catalog)
	ResearchService.shared = _research
	_stations.bind_research(_research)
	_research.project_done.connect(func(id: StringName) -> void:
		_hud.refresh_zone_buttons()
		_hud.show_status("Research finished: %s" % _research.name_of(id)))
	var loyalty := Loyalty.new(staff_config)
	loyalty.decor_points = func() -> int:
		var points: int = 0
		for hall: PlacedRoom in _registry.rooms_of_type(&"hallway"):
			points += room_catalog.data_sum(hall, "loyalty_points")
		return points
	_economy = EconomyController.new(Payroll.new(staff_config, _wallet, _roster_service.roster),
		needs, _roster_service.roster, _clock, sim_config.ticks_per_day, loyalty,
		_wallet, economy_config.stub_coin_per_hour)
	_hud.bind_loyalty_warn(staff_config.loyalty_warn_below)
	_economy.bind_fence_visits(economy_config.fence_visit_hours, economy_config.fence_visit_coin, economy_config.fence_visit_text,
		func() -> bool:
			for room: PlacedRoom in _registry.rooms_of_type(economy_config.hoard_room):
				if room.is_complete():
					_hoard_cell = room.rect.position
					return true
			return false,
		func(text: String) -> void:
			if _feed != null:
				_feed.record(_clock.total_ticks(), &"fence", _hoard_cell, text))
	_hud.bind_room_info(room_catalog, economy_config, _staff.seeker(), {
		"wage": staff_config.wage_of(&"runner"),
		"eat_seconds": staff_config.eat_seconds,
		"mine_supplies": _jobs_config.supplies_yield(&"mine"),
		"kitchen_room": staff_config.kitchen_room,
	})
	_overlay = DesignationOverlay.new()
	_overlay.name = "DesignationOverlay"
	add_child(_overlay)
	_overlay.bind(_board, _staff, _map, _catalog)
	_staff_view = StaffView.new()
	_staff_view.name = "StaffView"
	add_child(_staff_view)
	_staff_view.bind(_roster_service.roster, _staff, _catalog.height_of(_construction.dug_kind),
		staff_config.loyalty_warn_below, String(hud_values.get("loyalty_icon", "!")), hud_values.get("status_icons", {}), UnitPose.load_file())
	var bark_data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/barks.json"))
	_staff_view.set_barks(CrewBarks.new(bark_data if bark_data is Dictionary else {}, {
		"food_below": staff_config.food_seek_below, "rest_below": staff_config.rest_seek_below,
		"loyalty_below": staff_config.loyalty_warn_below}))
	_service.worker_cells_source = Callable(_staff, "worker_cells")
	_service.room_placed.connect(_on_room_changed_placed)
	_service.room_removed.connect(_on_room_changed_removed)
	_tools = ToolController.new(_map, _catalog, _construction, _service, _furniture_service, _furniture_registry)
	var cursor_skin := CursorSkin.new()
	add_child(cursor_skin)
	cursor_skin.bind(_tools)
	_room_service = RoomService.new(_map, _catalog, room_catalog, _registry, _wallet, _furniture_registry,
		_furniture_service, _board, EconomyConfig.load_file().refund_rate, EconomyConfig.load_file().unfinished_refund_rate)
	_room_service.worker_cells_source = Callable(_staff, "worker_cells")
	_room_service.reservation_release = Callable(needs, "release_room")
	_room_service.room_resized.connect(func(room: PlacedRoom, old: Rect2i, _d: int) -> void: _refresh_nav(room.rect.merge(old)))
	_room_service.room_deleted.connect(func(room: PlacedRoom, _c: int, _s: int) -> void: _refresh_nav(room.rect))
	_tools.bind_rooms(_room_service)
	_hud.bind_tools(_tools, _construction.status_seconds)
	_tools.bind_floors(_floor_painter)
	_hud.bind_floors(_floor_painter)
	_hud.bind_construction(_service)
	_hud.bind_furniture_palette(FurniturePalette.new(furniture_catalog, _furniture_registry, _wallet))
	_staff_panel = StaffPanel.new()
	_hud.add_overlay(_staff_panel)
	_staff_panel.visibility_changed.connect(func() -> void: _hud.set_left_dock_visible(not _staff_panel.visible or get_viewport().get_visible_rect().size.x >= CREW_KEEPS_DOCKS_PX))
	var panel_values: Dictionary = DataFile.load_dict(StaffPanel.PATH)
	_staff_panel.bind(panel_values, _roster_service.roster, _roster_service.pool, staff_config,
		_jobs_config, _priorities, _wallet)
	_hud.tab_changed.connect(func(tab: StringName) -> void:
		if tab != &"crew":
			_staff_panel.close()) # the Staff window belongs to the Crew tab
	_staff_panel.visibility_changed.connect(func() -> void:
		_hud.set_window_active(&"crew", _staff_panel.visible)
		if _staff_panel.visible:
			_hud.dock().close_flyout()) # a centre window and a flyout never share the screen
	_hud.window_requested.connect(_on_dock_window)
	_placer = BarrierPlacer.new(_map, _catalog, _barriers, barrier_catalog, _wallet, _nav, _construction.spawn_cell)
	var barrier_texts: Dictionary = hud_values.get("texts", {})
	_tools.bind_barriers(_placer, barrier_texts)
	_floor_top = _catalog.height_of(_construction.dug_kind)
	_barrier_view = BarrierView.new()
	_barrier_view.name = "BarrierView"
	add_child(_barrier_view)
	_barrier_view.bind(_barriers, barrier_catalog, _floor_top, {
		"locked": barrier_texts.get("badge_locked", "L"), "sealed": barrier_texts.get("badge_sealed", "X")})
	_tools.barrier_preview.connect(_barrier_view.show_preview)
	_tools.barrier_preview_cleared.connect(_barrier_view.hide_preview)
	_door_model = DoorPanelModel.new(_barriers, _door_control, barrier_catalog, barrier_texts)
	_door_panel = DoorPanel.new()
	_hud.dock_right(_door_panel)
	_door_model.bind_wallet(_wallet)
	_door_model.bind_defenders(staff_config.defender_roles())
	_door_model.bind_zones(_registry, room_catalog, DoorGroups.new(_barriers, _door_control))
	_door_panel.bind(_door_model, _barriers, barrier_texts)
	_bind_zone_edit_ui(barrier_texts)
	_tools.designated.connect(_on_designated)
	_tools.clear_requested.connect(_on_clear_requested)
	_tools.clear_drag_changed.connect(_map_view.show_clear_preview)
	_tools.place_preview.connect(_map_view.show_place_preview)
	_tools.drag_ended.connect(_map_view.hide_place_preview)
	_tools.furniture_preview.connect(_map_view.show_furniture_preview)
	_tools.furniture_preview_cleared.connect(_map_view.hide_furniture_preview)
	_tools.drag_changed.connect(_on_drag_changed)
	_tools.drag_ended.connect(_map_view.hide_drag_preview)
	_tools.hover_changed.connect(_map_view.show_hover)
	_tools.cell_selected.connect(_on_cell_selected)
	_tools.selection_cleared.connect(_on_selection_cleared)
	var command_config: CommandConfig = CommandConfig.load_file()
	_staff.bind_orders(OrderRunner.new(_nav, _barriers, _door_control, command_config, sim_config.ticks_per_second, _staff.ticks_per_cell()))
	_command = CommandController.new(_staff, _roster_service.roster, _nav, command_config)
	_command.defender_roles = staff_config.defender_roles()
	_roster_service.roster.member_hired.connect(_staff.spread_new_member)
	_map_view.has_builders = func() -> bool: return not _roster_service.roster.members().is_empty()
	_command.selection.changed.connect(func() -> void:
		if not _command.selection.is_empty():
			_staff_panel.close()) # the unit command bar takes the bottom of the screen
	_command_markers = CommandMarkers.new()
	_command_markers.name = "CommandMarkers"
	add_child(_command_markers)
	_command_markers.bind(_command, _staff, _floor_top, command_config)
	_posts = PostRegistry.new()
	_post_assigner = PostAssigner.new(_posts, _staff, _roster_service.roster)
	_command_mode = CommandMode.new(_command, _posts, _post_assigner, _nav)
	_command_markers.bind_posts(_posts, _command_mode)
	(get_node("CursorSkin") as CursorSkin).set_command_mode(_command_mode) # armed commands change the cursor
	_ticks_per_second_for_posts = maxi(sim_config.ticks_per_second, 1)
	_clock.tick.connect(_on_post_tick)
	_wire_intruders(breach_resolver, barrier_catalog, sim_config, economy_config, room_catalog, hud_values)
	_wire_barrier_palette(breach_resolver, barrier_catalog)
	_wire_training(staff_config, sim_config)
	_wire_clarity(hud_values, room_catalog)
	_holding = HoldingService.new(HoldingConfig.load_file(), _registry, _furniture_registry, CombatRng.new())
	_hud.bind_holding(_holding.captives_in_room)
	_wire_sight_and_alerts(sim_config)
	_wire_capture(sim_config)
	_wire_traps(sim_config, breach_resolver)
	_wire_save_load()
	_apply_pending_load()
	_apply_evidence_args(OS.get_cmdline_user_args())


## Hiring rule: a Guildmaster's Office zone exists (a foundation counts, because
## Runners must be hired to build it; requiring a finished Table would deadlock).
func _table_ready() -> bool:
	return _registry.count_of_type(_service.room_catalog().command_center_id()) > 0


## Drives the sim clock; ticks go out as the clock's `tick` signal.
func _process(delta: float) -> void:
	if _clock != null:
		_clock.advance(delta)
		_hud.refresh_clock()
		_refresh_worker_panel()
		_refresh_room_panel()


## Runs before the GUI so a drag released over a HUD panel still ends.
func _input(event: InputEvent) -> void:
	if _map == null or not event is InputEventMouseButton:
		return
	var button: InputEventMouseButton = event
	if event.is_action_released(&"select"):
		var map_press: bool = _map_pressed
		_map_pressed = false
		if _crew_drag:
			_crew_drag = false
			_crew_release(button.position)
			return
		if map_press:
			_command_box_release(button.position)
		if _is_barrier_tool():
			_tools.release_edge(_edge_under_mouse(button.position)["edge"])
		_tools.release(_cell_under_mouse(button.position))
	elif button.button_index == MOUSE_BUTTON_RIGHT and not button.pressed:
		_tools.release_secondary(_cell_under_mouse(button.position))


func _unhandled_input(event: InputEvent) -> void:
	if _map == null:
		return
	if event is InputEventMouseButton:
		_last_shift = (event as InputEventMouseButton).shift_pressed
	if event.is_action_pressed(&"debug_spawn_f5") and _intruders != null:
		_intruders.spawn(_intruder_config.debug_spawn_type(&"F5"))
		return
	if event.is_action_pressed(&"debug_spawn_f6") and _intruders != null:
		_intruders.spawn_group(_intruder_config.debug_spawn_type(&"F6"), _intruder_config.debug_spawn_count(&"F6"))
		return
	if event.is_action_pressed(&"debug_spawn_f7") and _intruders != null:
		_intruders.spawn_group(_intruder_config.debug_spawn_type(&"F7"), _intruder_config.debug_spawn_count(&"F7"))
		return
	if event is InputEventKey and _handle_command_key(event as InputEventKey):
		return
	if event is InputEventKey and _handle_barrier_key(event as InputEventKey):
		return
	if event is InputEventKey and _handle_group_key(event as InputEventKey):
		return
	if event is InputEventMouseMotion:
		if _is_barrier_tool():
			var edge: Vector3i = _edge_under_mouse((event as InputEventMouseMotion).position)["edge"]
			_tools.hover_edge(edge)
			_tools.drag_edge(edge)
		var cell: Vector2i = _cell_under_mouse((event as InputEventMouseMotion).position)
		_tools.hover(cell)
		_tools.drag_to(cell)
		_update_command_cursor((event as InputEventMouseMotion).position)
	elif event.is_action_pressed(&"select") and event is InputEventMouseButton:
		_press_screen = (event as InputEventMouseButton).position
		_map_pressed = true
		if _command_mode != null and _command_mode.is_armed():
			_command_mode.click(_cell_under_mouse(_press_screen), Input.is_key_pressed(KEY_SHIFT))
			return
		if _crew_press_wanted(_press_screen):
			_crew_drag = true # selects crew without leaving the active build tool
			return
		if not _handle_edge_press((event as InputEventMouseButton).position):
			_tools.press(_cell_under_mouse((event as InputEventMouseButton).position))
	elif event.is_action_pressed(&"sim_pause"):
		_clock.toggle_pause()
	elif event.is_action_pressed(&"sim_speed_1"):
		_clock.set_speed(1)
	elif event.is_action_pressed(&"sim_speed_2"):
		_clock.set_speed(2)
	elif event.is_action_pressed(&"sim_speed_3"):
		_clock.set_speed(3)
	elif event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
		# Right button: starts a clear drag with the Dig tool, else cancels as before.
		if _command_mode != null and _command_mode.is_armed():
			if _command_mode.kind() == CommandMode.Kind.PATROL and _command_mode.waypoints().size() >= 2:
				_command_mode.finish_patrol()
			else:
				_command_mode.cancel()
			return
		if not _command_right_click((event as InputEventMouseButton).position):
			_tools.press_secondary(_cell_under_mouse((event as InputEventMouseButton).position))
	elif event.is_action_pressed(&"open_research") and _research_panel != null:
		if _research_panel.is_open():
			_research_panel.close()
		else:
			_staff_panel.close()
			_research_panel.open()
	elif event.is_action_pressed(&"order_guard"):
		_command_mode.arm(CommandMode.Kind.GUARD) # Y: the same armed Guard as the bar's button
	elif event.is_action_pressed(&"cancel"):
		_handle_cancel()
	elif _handle_dock_key(event):
		return
	elif event.is_action_pressed(&"tool_select"):
		_tools.set_tool(ToolController.Tool.SELECT)
		_hud.dock().close_flyout() # Z goes back to plain selecting: the map is clear again
	elif event.is_action_pressed(&"tool_dig"):
		_tools.set_tool(ToolController.Tool.DIG)
	elif event.is_action_pressed(&"tool_place"):
		_tools.set_tool(ToolController.Tool.PLACE_ROOM)
	elif event.is_action_pressed(&"tool_furniture"):
		_tools.set_tool(ToolController.Tool.FURNITURE)
	elif event.is_action_pressed(&"rotate_piece"):
		_tools.rotate_piece()
	elif event.is_action_pressed(&"tool_floor"):
		_tools.set_tool(ToolController.Tool.FLOOR)
	elif event.is_action_pressed(&"tool_trap"):
		_tools.set_tool(ToolController.Tool.TRAP)
	elif event.is_action_pressed(&"tool_wall"):
		_tools.set_tool(ToolController.Tool.WALL)
	elif event.is_action_pressed(&"tool_resize"):
		_tools.set_tool(ToolController.Tool.RESIZE)
	elif event.is_action_pressed(&"zone_delete"):
		if _tools.has_zone_target():
			_tools.request_delete_zone() # a zone is selected: delete it (two presses)
		else:
			_tools.set_tool(ToolController.Tool.REMOVE) # nothing selected: Remove tool
	elif event.is_action_pressed(&"tool_door"):
		_tools.set_tool(ToolController.Tool.DOOR)
	elif event.is_action_pressed(&"door_auto"):
		if _door_model.is_valid() and _door_model.is_door():
			_door_model.cycle_to_auto()
			_door_panel.refresh()


## Esc, top first: armed command, armed tool / placement ghost, open flyout, selection (crew, zone,
## cell), centre window (Research, Crew), then the game menu.
func _handle_cancel() -> void:
	if _game_menu.is_open():
		_game_menu.close()
		return
	if _command_mode != null and _command_mode.cancel():
		return # a command waiting for its click
	# Leaving a menu (window or flyout) also drops back to the Select tool, so no build tool stays armed.
	if _research_panel != null and _research_panel.is_open():
		_research_panel.close()
		_tools.set_tool(ToolController.Tool.SELECT)
		return
	if _staff_panel.is_open():
		_staff_panel.close()
		_tools.set_tool(ToolController.Tool.SELECT)
		return
	if _hud.dock().is_flyout_open():
		_hud.dock().close_flyout()
		_tools.set_tool(ToolController.Tool.SELECT)
		return
	if _tools.current_tool() != ToolController.Tool.SELECT:
		_tools.cancel() # drops the ghost / piece, or leaves the tool
		return
	if not _command.selection.is_empty() or _tools.selected_cell != GridMath.INVALID_CELL or _hud.palette_panel().is_open():
		_command_mode.release_selected() # clears the selected crew's orders (back to autopilot)
		_tools.cancel()
		return
	_game_menu.open() # nothing left to cancel: Esc opens the menu


## Dock category keys (Alt+1..5). True when one was used.
func _handle_dock_key(event: InputEvent) -> bool:
	for id: StringName in _hud.dock().category_ids():
		if event.is_action_pressed(StringName("dock_%s" % id)):
			_hud.activate_category(id)
			return true
	return false


## The dock's Crew and Research buttons toggle their centre windows.
func _on_dock_window(id: StringName) -> void:
	if id == &"crew":
		if _research_panel != null and _research_panel.is_open():
			_research_panel.close()
		_staff_panel.toggle()
	elif id == &"research" and _research_panel != null:
		if _research_panel.is_open():
			_research_panel.close()
		else:
			_staff_panel.close()
			_research_panel.open()


## Command-bar keys while crew are selected with the Select tool: M move, K attack, G guard
## flag, P patrol, H hold, C stance, Enter finishes a patrol route. True when used.
## Ctrl+1..5 saves the selection as a control group, 1..5 recalls it (a quick second
## press jumps the camera there). Crew keys only: ignored when the crew bar is hidden.
func _handle_group_key(key: InputEventKey) -> bool:
	if _command == null or not key.pressed or key.echo or key.shift_pressed or key.alt_pressed:
		return false
	for n: int in range(1, 6):
		var action: StringName = StringName(("group_save_%d" if key.ctrl_pressed else "group_recall_%d") % n)
		if key.is_action_pressed(action):
			if key.ctrl_pressed:
				_command.save_group(n)
			else:
				_command.recall_group(n, Time.get_ticks_msec())
			get_viewport().set_input_as_handled()
			return true
	return false


func _handle_command_key(key: InputEventKey) -> bool:
	if _command_mode == null or not key.pressed or key.echo:
		return false
	if _command_mode.kind() == CommandMode.Kind.PATROL and (key.physical_keycode == KEY_ENTER or key.physical_keycode == KEY_KP_ENTER):
		_command_mode.finish_patrol()
		return true
	if not _hud.shows_unit_commands():
		return false
	var bar: CommandBar = _hud.command_bar()
	if key.is_action_pressed(&"cmd_move"):
		_command_mode.arm(CommandMode.Kind.MOVE)
	elif key.is_action_pressed(&"cmd_attack"):
		_command_mode.arm(CommandMode.Kind.ATTACK)
	elif key.is_action_pressed(&"cmd_guard"):
		_command_mode.arm(CommandMode.Kind.GUARD)
	elif key.is_action_pressed(&"cmd_patrol"):
		_command_mode.arm(CommandMode.Kind.PATROL)
	elif key.is_action_pressed(&"cmd_hold"):
		bar.command_button(&"hold").pressed.emit()
	elif key.is_action_pressed(&"cmd_stance"):
		bar.cycle_stance()
	else:
		return false
	return true


## Every second of game time: Lookouts man any unmanned guard flag or patrol route.
func _on_post_tick(count: int) -> void:
	_post_ticks += count
	if _post_ticks >= _ticks_per_second_for_posts:
		_post_ticks = 0
		_post_assigner.update()


## Right-click with crew selected and the Select tool: the smart order (floor
## Move, door Seal or Unseal; unit hook for S08). True when the click was used.
func _command_right_click(screen_position: Vector2) -> bool:
	if _command.selection.is_empty() or _tools.current_tool() != ToolController.Tool.SELECT:
		return false
	var pick: Dictionary = _edge_under_mouse(screen_position)
	var edge: Vector3i = pick["edge"]
	var door: BarrierRecord = null
	if edge != EdgeMath.NONE and float(pick["dist"]) < EDGE_PICK_METRES:
		door = _barriers.at_edge(EdgeMath.cell_a(edge), EdgeMath.cell_b(edge))
	var order: Order = _command.smart.resolve(_cell_under_mouse(screen_position), door)
	if order != null:
		_command.order_selected(order, Input.is_key_pressed(KEY_SHIFT) or _last_shift)
	return true


## Screen position of a crew member's body (for picking).
func _member_screen_point(member_id: int) -> Vector2:
	var at: Vector2 = _staff.position_of(member_id)
	return _camera_rig.camera.unproject_position(Vector3(at.x + 0.5, _floor_top + 0.4, at.y + 0.5))


## Under a build tool, a left press on a crew member (or with Shift held) selects
## crew instead of using the tool, so the Select tool is never needed first.
func _crew_press_wanted(screen_position: Vector2) -> bool:
	if _tools.current_tool() == ToolController.Tool.SELECT or _roster_service == null:
		return false
	if Input.is_key_pressed(KEY_SHIFT):
		return true
	return _crew_near(screen_position) >= 0


## Id of the crew member drawn within CREW_PICK_PX of the point, or -1.
func _crew_near(screen_position: Vector2) -> int:
	var best := -1
	var best_d := CREW_PICK_PX
	for member: StaffMember in _roster_service.roster.members():
		var d: float = _member_screen_point(member.id).distance_to(screen_position)
		if d < best_d:
			best_d = d
			best = member.id
	return best


## Release of a crew press made under a build tool: click selects one, drag boxes.
func _crew_release(screen_position: Vector2) -> void:
	if _hud.selection_card() != null:
		_hud.selection_card().show_box(Vector2.ZERO, Vector2.ZERO, false)
	if _press_screen.distance_to(screen_position) < 8.0:
		var id: int = _crew_near(screen_position)
		if id >= 0:
			_command.selection.select_one(id)
		return
	var rect: Rect2 = Rect2(_press_screen, Vector2.ZERO).expand(screen_position)
	var points: Dictionary = {}
	for member: StaffMember in _roster_service.roster.members():
		points[member.id] = _member_screen_point(member.id)
	_command.selection.box_select(rect, points)


## Left button released after a drag with the Select tool: box-select crew.
func _command_box_release(screen_position: Vector2) -> void:
	if _hud.selection_card() != null:
		_hud.selection_card().show_box(Vector2.ZERO, Vector2.ZERO, false)
	if _tools.current_tool() != ToolController.Tool.SELECT or _press_screen.distance_to(screen_position) < 8.0:
		return
	var rect: Rect2 = Rect2(_press_screen, Vector2.ZERO).expand(screen_position)
	var points: Dictionary = {}
	for member: StaffMember in _roster_service.roster.members():
		var at: Vector2 = _staff.position_of(member.id)
		points[member.id] = _camera_rig.camera.unproject_position(Vector3(at.x + 0.5, _floor_top + 0.4, at.y + 0.5))
	_command.selection.box_select(rect, points)


## The roster member with this id (null when none).
func _member_by_id(id: int) -> StaffMember:
	for m: StaffMember in _roster_service.roster.members():
		if m.id == id:
			return m
	return null


## Grit of a held captive for the prisoner screen ({} when unknown).
func _captive_info(intruder_id: int) -> Dictionary:
	var it: Intruder = _intruders.roster.get_intruder(intruder_id) if _intruders != null else null
	if it == null or it.combatant == null:
		return {}
	return {"grit": it.combatant.grit, "max_grit": it.combatant.max_grit}


## Box-select frame while dragging and the smart-order cursor text under the mouse.
func _update_command_cursor(screen_position: Vector2) -> void:
	var card: SelectionCard = _hud.selection_card()
	if card == null:
		return
	var select_tool: bool = _tools.current_tool() == ToolController.Tool.SELECT
	card.show_box(_press_screen, screen_position, (select_tool or _crew_drag) and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _press_screen.distance_to(screen_position) >= 8.0)
	if _command.selection.is_empty() or not select_tool:
		card.set_hover("", screen_position)
		return
	var pick: Dictionary = _edge_under_mouse(screen_position)
	var edge: Vector3i = pick["edge"]
	var door: BarrierRecord = null
	if edge != EdgeMath.NONE and float(pick["dist"]) < EDGE_PICK_METRES:
		door = _barriers.at_edge(EdgeMath.cell_a(edge), EdgeMath.cell_b(edge))
	card.show_hover_for(_command.smart.resolve(_cell_under_mouse(screen_position), door), screen_position)


## TEMPORARY, tests only: the combat engagement (stances).
func debug_engagement() -> Engagement:
	return _engagement


## TEMPORARY, tests only: guard flags and patrol routes.
func debug_posts() -> PostRegistry:
	return _posts


## TEMPORARY, tests only: the armed command.
func debug_command_mode() -> CommandMode:
	return _command_mode


## TEMPORARY, tests only: selection and order controller.
func debug_command() -> CommandController:
	return _command


func _is_barrier_tool() -> bool:
	return _tools.current_tool() == ToolController.Tool.WALL or _tools.current_tool() == ToolController.Tool.DOOR


## With the wall or door tool, keys 1-5 pick the tier and [ ] cycle it (they
## override the 1-4 tool keys while the tool is active).
func _handle_barrier_key(key: InputEventKey) -> bool:
	if not key.pressed or key.echo or not (_is_barrier_tool() or _tools.current_tool() == ToolController.Tool.TRAP):
		return false
	var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	var index: int = int(code) - int(KEY_1)
	if index >= 0 and index < 5:
		_tools.set_tier_index(index)
	elif code == KEY_BRACKETLEFT:
		_tools.cycle_tier(-1)
	elif code == KEY_BRACKETRIGHT:
		_tools.cycle_tier(1)
	else:
		return false
	get_viewport().set_input_as_handled()
	return true


## Nearest cell edge under the mouse: {"edge": Vector3i, "dist": metres}.
func _edge_under_mouse(screen_position: Vector2) -> Dictionary:
	var camera: Camera3D = _camera_rig.camera
	var hit: Variant = Plane(Vector3.UP, _floor_top).intersects_ray(camera.project_ray_origin(screen_position), camera.project_ray_normal(screen_position))
	if hit == null:
		return {"edge": EdgeMath.NONE, "dist": INF}
	var point: Vector3 = hit
	return EdgeMath.nearest(point.x, point.z)


## Edge clicks: wall/door tools start a line; Remove takes a barrier on the
## edge; Select opens the door panel. True when the click was used.
func _handle_edge_press(screen_position: Vector2) -> bool:
	var pick: Dictionary = _edge_under_mouse(screen_position)
	var edge: Vector3i = pick["edge"]
	if edge == EdgeMath.NONE:
		return false
	match _tools.current_tool():
		ToolController.Tool.WALL, ToolController.Tool.DOOR:
			_tools.press_edge(edge)
			return true
		ToolController.Tool.REMOVE:
			if float(pick["dist"]) < EDGE_PICK_METRES and _barriers.at_edge(EdgeMath.cell_a(edge), EdgeMath.cell_b(edge)) != null:
				_tools.remove_edge(edge)
				return true
		ToolController.Tool.SELECT:
			var rec: BarrierRecord = _barriers.at_edge(EdgeMath.cell_a(edge), EdgeMath.cell_b(edge))
			if float(pick["dist"]) < EDGE_PICK_METRES and rec != null:
				_tools.cancel() # clears any tile selection first
				_door_panel.show_door(rec.id)
				return true
	return false


## Dig drag in designate mode: one job per diggable cell (M3 spec 4.3).
func _on_designated(cells: Array[Vector2i]) -> void:
	JobDesignation.designate(_board, _map, _catalog, _jobs_config, cells)


## Right-drag with the Dig tool: cancel every designation in the rectangle.
func _on_clear_requested(rect: Rect2i) -> void:
	JobDesignation.clear(_board, rect)


## Zone editing UI: toolbar buttons, preview and status lines (strings in hud.json).
func _bind_zone_edit_ui(texts: Dictionary) -> void:
	var resize_button: Button = _hud.add_toolbar_button("ResizeButton", String(texts.get("resize_button", "Resize [G]")), &"zone")
	resize_button.pressed.connect(func() -> void: _tools.set_tool(ToolController.Tool.RESIZE))
	var delete_button: Button = _hud.add_toolbar_button("DeleteZoneButton", String(texts.get("delete_button", "Delete room")), &"zone")
	delete_button.pressed.connect(func() -> void:
		if not _tools.request_delete_zone() and _tools.picked_zone() == -1 and _registry.room_at(_tools.selected_cell) == null:
			_hud.show_status(String(texts.get("delete_none", ""))))
	var view_button: Button = _hud.add_topbar_button("TopDownButton", String(texts.get("top_down_button", "Top-down [V]")), PlaceholderIcons.top_down())
	view_button.pressed.connect(func() -> void: _camera_rig.toggle_top_down())
	_tools.resize_preview.connect(_map_view.show_place_preview)
	_tools.zone_picked.connect(func(id: int) -> void:
		var room: PlacedRoom = _registry.get_room(id)
		if room != null:
			_hud.show_status(String(texts.get("zone_picked", "%s")) % _service.room_catalog().display_name(room.type_id)))
	_tools.zone_resized.connect(func(_r: PlacedRoom, _o: Rect2i, delta: int) -> void:
		_hud.show_status(String(texts.get("zone_resized", "")) % delta))
	_tools.delete_confirm_requested.connect(func(room: PlacedRoom, coin: int, supplies: int) -> void:
		_hud.show_status(String(texts.get("delete_confirm", "")) % [_service.room_catalog().display_name(room.type_id), coin, supplies]))
	_tools.zone_deleted.connect(func(room: PlacedRoom, coin: int, _s: int) -> void:
		_hud.show_status(String(texts.get("zone_deleted", "")) % [_service.room_catalog().display_name(room.type_id), coin]))


func _on_room_changed_placed(room: PlacedRoom) -> void:
	_refresh_nav(room.rect)


func _on_room_changed_removed(room: PlacedRoom, _refund: int) -> void:
	_refresh_nav(room.rect)


func _refresh_nav(rect: Rect2i) -> void:
	_nav.refresh_rect(rect)
	_staff.notify_nav_changed()


## TEMPORARY, tests only: the roster, so a test can hire without the staff panel (M3-S09).
## Furniture registry (placed pieces).
func furniture_registry() -> FurnitureRegistry:
	return _furniture_registry


## Furniture service (place and remove pieces; no UI yet).
func furniture_service() -> FurnitureService:
	return _furniture_service


func debug_roster_service() -> RosterService:
	return _roster_service


## TEMPORARY, tests only: the staff controller and job board.
func debug_staff() -> StaffController:
	return _staff


func debug_staff_panel() -> StaffPanel:
	return _staff_panel


func debug_wallet() -> Wallet:
	return _wallet


func debug_board() -> JobBoard:
	return _board


func debug_staff_view() -> StaffView:
	return _staff_view


func debug_overlay() -> DesignationOverlay:
	return _overlay


func debug_hud() -> Hud:
	return _hud


## TEMPORARY, tests only: barrier registry, door control, door panel, view and nav.
func debug_barriers() -> BarrierRegistry:
	return _barriers


func debug_door_control() -> DoorControl:
	return _door_control


func debug_door_panel() -> DoorPanel:
	return _door_panel


func debug_barrier_view() -> BarrierView:
	return _barrier_view


func debug_intruders() -> IntruderController:
	return _intruders


func debug_intruder_view() -> IntruderView:
	return _intruder_view


func debug_repair_jobs() -> RepairJobs:
	return _repair_jobs


## The barrier palette panel, for tests.
func debug_barrier_palette() -> BarrierPalette:
	return _barrier_palette


## Design review clarity pass: PAUSED banner, first-three-steps checklist and the help panel.
## M8: Save and Load buttons. Load restarts the scene and the new game applies the file (SaveStore.pending).
func _wire_save_load() -> void:
	_game_menu = GameMenu.new()
	_hud.add_overlay(_game_menu)
	_game_menu.setup(_clock, _hud.panel_style_for_menu(), Callable(_hud, "style_button"))
	_game_menu.save_requested.connect(save_game)
	_game_menu.load_requested.connect(load_game)
	_research_panel = ResearchPanel.new()
	_hud.add_overlay(_research_panel)
	_research_panel.setup(_research, _hud.panel_style_for_menu(), Callable(_hud, "style_button"),
		func() -> bool: return not _registry.complete_rooms_of_type(&"cartographers_crypt").is_empty(),
		func() -> bool:
			for m: StaffMember in _roster_service.roster.members():
				if m.role == &"tinker":
					return true
			return false)
	_research_panel.visibility_changed.connect(func() -> void:
		_hud.set_window_active(&"research", _research_panel.visible)
		_hud.set_left_dock_visible(not _research_panel.visible)
		_hud.set_toolbar_visible(not _research_panel.visible))
	var research_button: Button = _hud.add_topbar_button("ResearchButton", "Research [J]")
	research_button.pressed.connect(func() -> void:
		_staff_panel.close()
		_research_panel.open())
	var menu_button: Button = _hud.add_topbar_button("MenuButton", "Menu [Esc]")
	menu_button.pressed.connect(_game_menu.open)


func _save_context() -> Dictionary:
	return {"map": _map, "rooms": _registry, "furniture": _furniture_registry, "furniture_catalog": _furniture_catalog,
		"barriers": _barriers, "research": _research, "floor_painter": _floor_painter, "wallet": _wallet, "clock": _clock, "roster": _roster_service.roster, "board": _board,
		"jobs_config": _jobs_config, "tile_catalog": _catalog}


## Writes the save file. Refused while an intruder is on the map (raids are not saved).
func save_game() -> bool:
	if _intruders != null and not _intruders.roster.all().is_empty():
		_hud.show_status("Can't save during a raid.")
		return false
	var ok: bool = SaveStore.write(SaveGame.new(_save_context()).capture())
	_hud.show_status("Game saved." if ok else "Couldn't write the save file.")
	return ok


## Restarts the game from the save file.
func load_game() -> void:
	var data: Dictionary = SaveStore.read()
	if data.is_empty():
		_hud.show_status("No saved game yet.")
		return
	SaveStore.pending = data
	get_tree().reload_current_scene()


func _apply_pending_load() -> void:
	if SaveStore.pending.is_empty():
		return
	var data: Dictionary = SaveStore.pending
	SaveStore.pending = {}
	var result: Dictionary = SaveGame.new(_save_context()).apply(data)
	_hud.show_status(String(result["text"]))


func _wire_clarity(hud_values: Dictionary, room_catalog: RoomCatalog) -> void:
	var floors_at_start: int = _map.count_kind(StringName(_construction.dug_kind))
	var tests: Array[Callable] = [
		func() -> bool: return _map.count_kind(StringName(_construction.dug_kind)) > floors_at_start,
		func() -> bool: return _registry.count_of_type(room_catalog.command_center_id()) > 0,
		func() -> bool: return _roster_service.roster.count() > 0,
	]
	_clarity = ClarityOverlay.new()
	_clarity.setup(hud_values, _clock, tests)
	_clarity.covered_by = func() -> bool: return _staff_panel != null and _staff_panel.is_open()
	_hud.add_overlay(_clarity)
	_hud.dock_left(_clarity.header(), 0)
	_wire_directives()


## Opening Directives (design/theme-undercroft/opening-directives.md): shown under the First
## steps list, each one waiting for the one before it.
func _wire_directives() -> void:
	var config: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/directives.json"))
	if not config is Dictionary:
		return
	var floors_at_start: int = _map.count_kind(StringName(_construction.dug_kind))
	_directive_tracker = DirectiveTracker.new(config, func(probe: String, arg: String) -> int:
		return _directive_probe(probe, arg, floors_at_start))
	_directive_tracker.update(0.0, false)
	var panel := DirectivePanel.new()
	panel.setup(_directive_tracker, String((config as Dictionary).get("title", "Directive")))
	_hud.dock_left(panel, 1)


func _directive_probe(probe: String, arg: String, floors_at_start: int) -> int:
	match probe:
		"dug_cells":
			return _map.count_kind(StringName(_construction.dug_kind)) - floors_at_start
		"rooms":
			return _registry.complete_rooms_of_type(StringName(arg)).size()
		"furniture":
			var n: int = 0
			for item: PlacedFurniture in _furniture_registry.all():
				if item.built and String(item.piece_id) == arg:
					n += 1
			return n
		"crew":
			var n: int = 0
			for m: StaffMember in _roster_service.roster.members():
				if arg.is_empty() or String(m.role) == arg:
					n += 1
			return n
		"doors":
			var n: int = 0
			for rec: BarrierRecord in _barriers.all():
				if rec.kind == &"door" and rec.state != BarrierRecord.STATE_FOUNDATION:
					n += 1
			return n
		"traps":
			var n: int = 0
			if _traps != null:
				for cell: Vector2i in _traps.cells():
					if _traps.is_built(cell):
						n += 1
			return n
		"intruders_gone":
			return _intruders_gone
		"posts":
			return _posts.ids().size() if _posts != null else 0
	return 0


## The clarity overlay, for tests.
func debug_clarity() -> ClarityOverlay:
	return _clarity


## M45-T1: retraining. The job site is a finished zone of the role's room type; a Lookout may
## also train at a hallway Guard post (slower) while the Crown and Rat is not built.
func _wire_training(staff_config: StaffConfig, sim_config: SimConfig) -> void:
	_training = TrainingService.new(staff_config, _roster_service.roster, _wallet, sim_config.ticks_per_second)
	_training.site_source = func(role: StringName) -> Dictionary:
		var block: Dictionary = staff_config.training_of(role)
		var piece: String = String(block.get("piece", ""))
		for room: PlacedRoom in _registry.rooms_of_type(StringName(String(block.get("room", "")))):
			if not room.is_complete():
				continue
			if piece == "":
				return {"ok": true, "mult": 1.0, "reason": &""}
			for item: PlacedFurniture in _furniture_registry.by_room(room.id):
				if item.built and String(item.piece_id) == piece:
					return {"ok": true, "mult": 1.0, "reason": &"", "via": StringName(piece)}
		if String(block.get("fallback_site", "")) == "guard_post":
			for id: int in _posts.ids():
				if _posts.kind_of(id) == PostRegistry.GUARD:
					return {"ok": true, "mult": float(block.get("fallback_minutes_mult", 1.5)), "reason": &""}
		return {"ok": false, "mult": 1.0, "reason": TrainingService.REASON_NO_SITE}
	_staff.bind_training(_training)
	_training.finished.connect(func(member_id: int, _role: StringName) -> void:
		var member: StaffMember = _member_by_id(member_id)
		if member != null and _engagement != null:
			_engagement.refresh_role(member))
	_clock.tick.connect(func(count: int) -> void: _training.advance(count))
	_staff_panel.bind_training(_training, staff_config)


## The retrain service, for tests.
func debug_training() -> TrainingService:
	return _training


## M45-S03c: the barrier palette. Its weakest-link line plans the burglar's cheapest route
## from the entrance to the first hoard goal and names the piece it breaches fastest.
func _wire_barrier_palette(resolver: BreachResolver, barrier_catalog: BarrierCatalog) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(UiPalette.NAVY, 0.92)
	style.border_color = UiPalette.TEAL
	style.set_border_width_all(1)
	style.set_content_margin_all(10)
	style.set_corner_radius_all(3)
	var route_source: Callable = func() -> Dictionary:
		var goals: Array[Vector2i] = _intruders.goal_candidates(&"hoard", _intruders.entrance)
		if goals.is_empty():
			return {}
		return IntruderRoute.new(_nav, _barriers, resolver).plan(_intruders.entrance, goals[0], &"burglar")
	_barrier_palette = BarrierPalette.new()
	_barrier_palette.setup(_tools, barrier_catalog, resolver, _barriers, route_source, style)
	_barrier_palette.embed()
	_hud.dock_detail(&"defence", _barrier_palette) # the Defence flyout's detail area


## M45-S05/S03k: intruder controller, repair jobs, entrance and the intruder view.
## The entrance is construction.json entrance_cell, else the walkable cell
## farthest from the Table (or the spawn cell before a Table exists).
func _wire_intruders(resolver: BreachResolver, barrier_catalog: BarrierCatalog, sim_config: SimConfig,
		economy_config: EconomyConfig, room_catalog: RoomCatalog, hud_values: Dictionary) -> void:
	_intruder_config = IntruderConfig.load_file()
	_repair_jobs = RepairJobs.new(_board, _barriers, barrier_catalog, _wallet)
	_repair_jobs.bind_clock(_clock)
	_door_model.bind_repairs(_repair_jobs)
	_repair_jobs.repair_queued.connect(func(_i: int) -> void: _door_panel.refresh())
	_repair_jobs.repaired.connect(func(_i: int) -> void: _door_panel.refresh())
	var combat: CombatConfig = CombatConfig.load_file()
	_intruders = IntruderController.new(_nav, _barriers, resolver, barrier_catalog, _intruder_config, combat,
		CombatRng.new(combat.rng_seed), sim_config.ticks_per_second)
	var goals := IntruderGoals.new(_registry, _furniture_registry, economy_config.hoard_room, room_catalog.command_center_id())
	goals.bind_barriers(_barriers, _intruder_config.hidden_range())
	_intruders.bind_goals(goals)
	_intruders.netted.connect(func(_id: int, _cell: Vector2i, _secs: float) -> void: _intruders_gone += 1)
	_intruders.intruder_left.connect(func(_id: int, _reason: StringName) -> void: _intruders_gone += 1)
	var entrance: Vector2i = _construction.entrance_cell
	if entrance == GridMath.INVALID_CELL or not _nav.is_walkable(entrance):
		entrance = IntruderController.farthest_walkable(_nav, _map.size(), _construction.spawn_cell)
	_intruders.entrance = entrance
	_intruders.bind_clock(_clock)
	_intruders.bind_bribe(_door_control, func() -> Array: return _roster_service.roster.members())
	# M45-S08: stances, engagement, Attack and Capture orders.
	var engagement := Engagement.new(combat, CommandConfig.load_file(), CombatResolver.new(combat, CombatRng.new(combat.rng_seed)),
		_intruders.roster, func() -> Array[StaffMember]: return _roster_service.roster.members(),
		Callable(_intruders, "down"), sim_config.ticks_per_second)
	_staff.bind_engagement(engagement)
	_hud.bind_selection_card(_command, Callable(self, "_member_by_id"), engagement, Callable(_staff, "behaviour_of"))
	_hud.bind_command_bar(_command_mode, _command)
	_intruders.engagement = engagement
	engagement.recover = Callable(_intruders, "recover")
	_engagement = engagement
	var patrol_config: CommandConfig = CommandConfig.load_file()
	var patrol := PatrolBehaviour.new(_staff.orders(), patrol_config, PatrolPlanner.new(patrol_config.patrol_order))
	patrol.rooms_source = func() -> Array[PlacedRoom]: return _registry.rooms()
	patrol.entrance_source = func() -> Vector2i: return _intruders.entrance
	_staff.bind_patrol(patrol)
	var guard_texts: Dictionary = hud_values.get("texts", {})
	_command.camera_focus_requested.connect(func(cell: Vector2i) -> void: _camera_rig.focus_cell(cell))
	_command.guard_armed_changed.connect(func(armed: bool) -> void:
		_hud.show_status(String(guard_texts.get("guard_armed_status", "")) if armed else ""))
	_command.smart.intruder_resolver = Callable(engagement, "intruder_order_at")
	_intruder_view = IntruderView.new()
	_intruder_view.name = "IntruderView"
	add_child(_intruder_view)
	_intruder_view.bind(_intruders, _intruder_config, _floor_top)
	_intruder_view.sight_check = func(it: Intruder) -> bool: return _sight == null or _sight.is_seen(it.id, it.cell)


## M45-S08b and S11: bind and carry flow, prisoner decisions, hourly holding time.
func _wire_capture(sim_config: SimConfig) -> void:
	var members := Callable(_roster_service.roster, "members")
	_capture_flow = CaptureFlow.new(_engagement, _intruders, _holding, CombatConfig.load_file(), members,
		Callable(_staff, "give_order"), _staff.orders())
	_prisoners = PrisonerService.new(_holding, _intruders, _wallet, HoldingConfig.load_file(), CommandConfig.load_file(), members,
		func() -> int: return _clock.day() * sim_config.ticks_per_day + int(_clock.hour_of_day() * float(sim_config.ticks_per_day) / 24.0))
	var intruder_cfg := IntruderConfig.load_file()
	_prisoners.bind_recruiting(_roster_service.roster, func(type_id: StringName) -> bool: return intruder_cfg.is_recruitable(type_id))
	var per_hour: int = maxi(int(sim_config.ticks_per_day / 24), 1)
	_clock.tick.connect(func(count: int) -> void:
		_holding_ticks += count
		while _holding_ticks >= per_hour:
			_holding_ticks -= per_hour
			_holding.advance_hours(1.0))
	if _prisoners != null:
		_hud.bind_prisoners(_prisoners, Callable(_holding, "captives"), Callable(self, "_captive_info"))


## M45-S06: sight, alerts and the event feed, fed by the intruder, engagement,
## breach and holding signals. The feed has no UI yet.
func _wire_sight_and_alerts(sim_config: SimConfig) -> void:
	var cfg: CommandConfig = CommandConfig.load_file()
	var crew := func() -> Array:
		var out: Array = []
		for m: StaffMember in _roster_service.roster.members():
			out.append({"id": m.id, "cell": m.cell, "role": m.role, "awake": not m.asleep})
		return out
	_sight = SightService.new(cfg, crew, Callable(LightQuery.new(_registry, _service.room_catalog()), "is_lit"))
	_sight.hear_cells_per_point = _floor_painter.catalog().hear_cells_per_point()
	_sight.noise_source = func(cell: Vector2i) -> int:
		var zone: PlacedRoom = _registry.room_at(cell)
		if zone == null or not zone.is_complete():
			return _floor_painter.catalog().step_noise(&"dug_flagstone")
		var noise: int = _floor_painter.catalog().step_noise(_floor_painter.floor_of(zone, cell))
		return maxi(noise + _service.room_catalog().step_noise_delta_at(zone, cell), 0) # a rug hushes the floor
	_feed = EventFeed.new(cfg.feed_max_kept)
	_door_feed = DoorFeed.new(_barriers, cfg, _feed, func() -> int: return _clock.total_ticks())
	_alerts = AlertService.new(cfg, _feed, func() -> int: return _clock.total_ticks(), sim_config.ticks_per_second)
	_intruders.bribe_failed.connect(func(id: int, cell: Vector2i, seconds: float) -> void:
		_alerts.on_bribe_failed(cell)
		_sight.reveal_trap(id, seconds))
	var tps: float = float(maxi(sim_config.ticks_per_second, 1))
	_clock.tick.connect(func(count: int) -> void:
		_sight.advance(float(count) / tps)
		_scan_sight())
	_intruders.roster.intruder_removed.connect(Callable(_alerts, "forget"))
	_feed_panel = EventFeedPanel.new()
	_feed_panel.bind(_feed, cfg)
	_hud.add_overlay(_feed_panel)
	_feed_panel.cell_focus_requested.connect(func(cell: Vector2i) -> void: _camera_rig.focus_cell(cell))
	_ping_view = PingView.new()
	_ping_view.name = "PingView"
	add_child(_ping_view)
	_ping_view.bind(_feed, cfg, _floor_top)
	_intruders.roster.intruder_removed.connect(Callable(_ping_view, "forget"))
	_clock.tick.connect(func(count: int) -> void:
		_feed_panel.advance(float(count) / tps)
		_ping_view.advance(float(count) / tps))
	_intruders.breach_noise.connect(func(cell: Vector2i, radius: int) -> void:
		var cells: Array[Vector2i] = []
		for m: StaffMember in _roster_service.roster.members():
			cells.append(m.cell)
		_alerts.on_noise(cell, radius, cells))
	_intruders.hidden_found.connect(func(_id: int, _barrier: int, cell: Vector2i) -> void: _alerts.red(&"found_door", cell))
	_holding.captive_escaped.connect(func(c: Captive) -> void: _alerts.red(&"escape", c.cell))
	_holding.red_alert.connect(func(c: Captive) -> void: _alerts.red(&"no_slot", c.cell))
	for source: Object in [_barriers, _engagement, _staff]:
		if source.has_signal(&"crew_trapped"):
			source.connect(&"crew_trapped", func(cell: Vector2i) -> void: _alerts.red(&"trapped", cell))


## Per tick: first sights raise amber, intruders near the Table raise red.
func _scan_sight() -> void:
	var near_table: Array[Vector2i] = []
	for it: Intruder in _intruders.roster.all():
		if it.mode == IntruderController.DEAD:
			continue
		var seen: bool = _sight.is_seen(it.id, it.cell)
		_ping_view.note_intruder(it.id, it.cell, seen)
		if seen:
			_alerts.on_seen(it.id, it.cell)
		if it.mode != IntruderController.CAPTIVE and it.mode != IntruderController.BOUND and it.mode != IntruderController.DOWNED:
			near_table.append(it.cell)
	if near_table.is_empty():
		return
	for room: PlacedRoom in _registry.rooms_of_type(_service.room_catalog().command_center_id()):
		_alerts.scan_table(room.rect, near_table)


## M45-S04: bell and net traps. Crossings come from the intruder controller;
## a ring raises an amber alert and marks the intruder seen, a net holds the
## intruder, drops its Nerve and reveals it. Runners build and reset them.
func _wire_traps(sim_config: SimConfig, _breach: BreachResolver) -> void:
	var catalog: TrapCatalog = TrapCatalog.load_file()
	var rules := TrapRules.new(_map, _catalog, catalog, _registry, _barriers, _nav)
	_traps = TrapRegistry.new(catalog, rules, _map, _wallet)
	_trap_jobs = TrapJobs.new(_board, _traps)
	_staff.bind_traps(_trap_jobs)
	_intruders.avoid_cost = catalog.avoid_cost
	_intruders.cell_entered.connect(func(id: int, cell: Vector2i) -> void: _traps.on_cell_entered(id, cell))
	var resolver := CombatResolver.new(CombatConfig.load_file(), CombatRng.new())
	_traps.net_fired.connect(func(cell: Vector2i, id: int, seconds: float) -> void:
		var it: Intruder = _intruders.roster.get_intruder(id)
		if it != null and _intruders.net(id, cell, seconds):
			resolver.on_trap_fired(it.combatant)
		if _sight != null:
			_sight.reveal_trap(id))
	_traps.bell_rang.connect(func(cell: Vector2i, id: int, _reveal: float) -> void:
		if _alerts != null:
			_alerts.on_bell(cell)
		if _sight != null:
			_sight.reveal_trap(id))
	var tps: float = float(maxi(sim_config.ticks_per_second, 1))
	_clock.tick.connect(func(count: int) -> void: _traps.advance(float(count) / tps))
	var texts: Dictionary = DataFile.load_dict("res://assets/data/hud.json").get("texts", {})
	_tools.bind_traps(_traps, texts)
	_trap_view = TrapView.new()
	_trap_view.name = "TrapView"
	add_child(_trap_view)
	_trap_view.bind(_traps, _floor_top)
	_tools.trap_preview.connect(_trap_view.show_preview)
	_tools.trap_preview_cleared.connect(_trap_view.hide_preview)
	_tools.trap_kind_changed.connect(func(_k: StringName, text: String) -> void: _hud.show_status(text))
	_tools.trap_removed_refund.connect(func(_c: Vector2i, coin: int, supplies: int) -> void:
		_hud.show_status(String(texts.get("trap_removed", "")) % [coin, supplies]))


## Places a trap foundation (no tool yet). {ok, reason}.
func place_trap(kind: StringName, cell: Vector2i) -> Dictionary:
	return _traps.place(kind, cell)


## TEMPORARY, tests only: the trap view.
func debug_trap_view() -> TrapView:
	return _trap_view


## TEMPORARY, tests only: the trap registry.
func debug_traps() -> TrapRegistry:
	return _traps


## TEMPORARY, tests only: sight, alerts and the event feed.
func debug_sight() -> SightService:
	return _sight


func debug_alerts() -> AlertService:
	return _alerts


func debug_feed_panel() -> EventFeedPanel:
	return _feed_panel


func debug_ping_view() -> PingView:
	return _ping_view


func debug_camera() -> CameraRig:
	return _camera_rig


func debug_feed() -> EventFeed:
	return _feed


func debug_prisoners() -> PrisonerService:
	return _prisoners


func debug_nav() -> NavGrid:
	return _nav


func debug_tools() -> ToolController:
	return _tools


func _on_drag_changed(rect: Rect2i, diggable_count: int) -> void:
	_map_view.show_drag_preview(rect, diggable_count > 0)


func _on_cell_selected(info: CellInfo) -> void:
	_door_panel.hide_panel()
	_selected_worker = _staff.worker_at(info.cell)
	if _command != null:
		_command.click_cell(info.cell)
	info.worker = _staff.worker_info(_selected_worker) if _selected_worker >= 0 else null
	info.room = _registry.room_at(info.cell)
	_selected_room_cell = info.cell if info.room != null and info.worker == null else GridMath.INVALID_CELL
	_map_view.show_selection(info.cell)
	_map_view.select_room(_registry.room_at(_selected_room_cell).id if _selected_room_cell != GridMath.INVALID_CELL else -1)
	_hud.show_cell(info)


## Keeps the info panel (and the selection marker) on a selected worker as it
## walks and changes state.
func _refresh_worker_panel() -> void:
	if _selected_worker < 0:
		return
	var cell: Vector2i = _staff.visible_cell_of(_selected_worker)
	var info: CellInfo = CellInfo.from_map(cell, _map, _catalog)
	info.worker = _staff.worker_info(_selected_worker)
	_map_view.show_selection(cell)
	_hud.show_cell(info)


## Keeps a shown room panel live (slots in use).
func _refresh_room_panel() -> void:
	if _selected_room_cell == GridMath.INVALID_CELL or _selected_worker >= 0:
		return
	var room: PlacedRoom = _registry.room_at(_selected_room_cell)
	if room == null:
		_selected_room_cell = GridMath.INVALID_CELL
		_map_view.select_room(-1)
		return
	var info: CellInfo = CellInfo.from_map(_selected_room_cell, _map, _catalog)
	info.room = room
	_hud.show_cell(info)


func _on_selection_cleared() -> void:
	if _command != null:
		_command.selection.clear()
	_door_panel.hide_panel()
	_selected_room_cell = GridMath.INVALID_CELL
	_selected_worker = -1
	_map_view.show_selection(GridMath.INVALID_CELL)
	_map_view.select_room(-1)
	_hud.clear_selection()


func _cell_under_mouse(screen_position: Vector2) -> Vector2i:
	var camera: Camera3D = _camera_rig.camera
	return CellPicker.pick(camera.project_ray_origin(screen_position), camera.project_ray_normal(screen_position), _map, _catalog)


## Focus on the centre of the dug-out starting area (falls back to map centre).
func _start_focus() -> Vector3:
	var total := Vector2.ZERO
	var count: int = 0
	for y: int in _map.height:
		for x: int in _map.width:
			if not _catalog.is_solid(_map.get_kind(Vector2i(x, y))):
				total += Vector2(x + 0.5, y + 0.5)
				count += 1
	if count == 0:
		return GridMath.map_center(_map.size())
	return Vector3(total.x / count, 0.0, total.y / count)


## Teal light pool over the starting cavern (art direction: teal = light).
func _add_work_light(focus: Vector3) -> void:
	var light := OmniLight3D.new()
	light.light_color = UiPalette.TEAL
	light.light_energy = 2.0
	light.omni_range = 9.0
	light.position = focus + Vector3(0.0, 3.0, 0.0)
	add_child(light)


func _add_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#0B0F1A")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#9A7FA6") # S2: warm violet fill so shadows stay colourful, not navy
	environment.ambient_light_energy = 0.85
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, 30.0, 0.0)
	sun.light_color = Color("#FFD9A8") # S2: warm key light
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)


## Screenshot helpers for QA evidence runs (args after `--`):
## --evidence-room=X,Y selects the room at that cell (its panel shows);
## --evidence-alert=kind,x,y records an alert (seen, bell, table, escape, no_slot, trapped);
## --evidence-zoom=S sets the camera size (metres); --evidence-rotate=N turns the view N steps; --evidence-select=X,Y selects
## and hovers that cell; --evidence-tool=select|dig picks the tool;
## --evidence-drag=x1,y1,x2,y2 leaves a dig drag in progress (preview shown);
## --evidence-dig=x1,y1,x2,y2 digs that rectangle;
## --evidence-place=type,x1,y1,x2,y2 places a room through the service;
## --evidence-preview=type,x1,y1,x2,y2 leaves a placement preview showing;
## --evidence-furniture=piece_id,x,y,rot places a BUILT piece without purchase (the zone must exist; use after
## --evidence-place and --evidence-complete); --evidence-furniture-preview=piece_id,x,y,rot shows the placement ghost;
## --evidence-palette=zone_type opens the furniture palette for that zone type (the zone's room is used when one exists);
## --evidence-remove=x,y removes the room at that cell;
## --evidence-group=N saves the selection as control group N (after --evidence-select-units=1,2,3);
## --evidence-hire=N[,role] hires N workers (optionally as that role); --evidence-designate=x1,y1,x2,y2 marks
## that rectangle for digging; --evidence-pocket=x,y makes an isolated floor
## cell and marks the rock beside it (an unreachable job); --evidence-ticks=N
## advances the staff N sim ticks; --evidence-staff-panel=recruit|jobs opens
## the staff panel on that tab; --evidence-funds=N sets Funds to N (spends the
## difference, so it only lowers); --evidence-priority=type,level sets a level; --evidence-select-worker=ID selects that
## worker; --evidence-coin=N / --evidence-supplies=N set the
## stores (set coin 0 first to stop inflow); --evidence-needs=food,rest,loyalty sets the selected Runner (use
## after --evidence-select-worker); --evidence-complete finishes every placed room; --evidence-build=N builds N tiles of the
## most recently placed room (never the last one, so it stays a foundation). Applied in order. Ignored in normal play.
func _apply_evidence_args(args: PackedStringArray) -> void:
	for arg: String in args:
		if arg == "--evidence-topdown":
			_camera_rig.set_top_down(true, false)
		elif arg.begins_with("--evidence-alert="):
			var parts: PackedStringArray = arg.get_slice("=", 1).split(",")
			if parts.size() >= 3 and _alerts != null:
				var at := Vector2i(int(parts[1]), int(parts[2]))
				var alert_kind := StringName(parts[0])
				if parts.size() >= 4 and parts[3] == "focus":
					_camera_rig.focus_cell(at)
				if AlertService.level_of(alert_kind) == AlertService.RED:
					_alerts.red(alert_kind, at)
				elif alert_kind == &"bell":
					_alerts.on_bell(at)
				else:
					_alerts.on_seen(900 + at.x * 100 + at.y, at)
		elif arg.begins_with("--evidence-rotate="):
			for _i: int in int(arg.get_slice("=", 1)):
				_camera_rig.rotate_step(1)
		elif arg.begins_with("--evidence-select="):
			var parts: PackedStringArray = arg.get_slice("=", 1).split(",")
			if parts.size() == 2:
				var cell := Vector2i(int(parts[0]), int(parts[1]))
				_tools.click(cell)
				_tools.hover(cell)
		elif arg.begins_with("--evidence-room="):
			var rp: PackedStringArray = arg.get_slice("=", 1).split(",")
			if rp.size() == 2:
				_tools.set_tool(ToolController.Tool.SELECT)
				_tools.click(Vector2i(int(rp[0]), int(rp[1])))
		elif arg.begins_with("--evidence-tab="):
			_hud.show_tab(StringName(arg.get_slice("=", 1)))
		elif arg.begins_with("--evidence-tool="):
			match arg.get_slice("=", 1):
				"dig": _tools.set_tool(ToolController.Tool.DIG)
				"wall": _tools.set_tool(ToolController.Tool.WALL)
				"door": _tools.set_tool(ToolController.Tool.DOOR)
				_: _tools.set_tool(ToolController.Tool.SELECT)
		elif arg.begins_with("--evidence-drag="):
			_evidence_drag(arg.get_slice("=", 1), false)
		elif arg.begins_with("--evidence-dig="):
			_evidence_drag(arg.get_slice("=", 1), true)
		elif arg.begins_with("--evidence-place="):
			_evidence_room(arg.get_slice("=", 1), true)
		elif arg.begins_with("--evidence-furniture="):
			_evidence_furniture(arg.get_slice("=", 1), true)
		elif arg.begins_with("--evidence-furniture-preview="):
			_evidence_furniture(arg.get_slice("=", 1), false)
		elif arg.begins_with("--evidence-palette="):
			var zone := StringName(arg.get_slice("=", 1))
			var zone_rooms: Array[PlacedRoom] = _registry.rooms_of_type(zone)
			_hud.open_palette_for(zone, zone_rooms[0].id if not zone_rooms.is_empty() else -1)
		elif arg.begins_with("--evidence-preview="):
			_evidence_room(arg.get_slice("=", 1), false)
		elif arg.begins_with("--evidence-hire=") or arg.begins_with("--evidence-hire-role=") or arg.begins_with("--evidence-designate=") \
				or arg.begins_with("--evidence-pocket=") or arg.begins_with("--evidence-ticks=") \
				or arg.begins_with("--evidence-select-worker=") or arg.begins_with("--evidence-captive="):
			_evidence_staff(arg)
		elif arg.begins_with("--evidence-select-units="):
			var wanted: Array[int] = []
			for part: String in arg.get_slice("=", 1).split(","):
				wanted.append(int(part))
			_command.selection.set_ids(wanted)
		elif arg.begins_with("--evidence-group="): # saves the current selection as that control group
			_command.save_group(int(arg.get_slice("=", 1)))
		elif arg.begins_with("--evidence-order-move="):
			var mp: PackedStringArray = arg.get_slice("=", 1).split(",")
			if mp.size() == 3:
				_staff.give_order(int(mp[0]), Order.move(Vector2i(int(mp[1]), int(mp[2]))))
		elif arg == "--evidence-menu":
			_game_menu.open()
		elif arg == "--evidence-settings":
			_game_menu.open()
			_game_menu.find_child("Menu_Settings", true, false).pressed.emit()
		elif arg.begins_with("--evidence-order-group="): # smart group Move of the selection: x,y
			var gp: PackedStringArray = arg.get_slice("=", 1).split(",")
			if gp.size() == 2:
				_command.order_selected(Order.move(Vector2i(int(gp[0]), int(gp[1]))))
		elif arg.begins_with("--evidence-coin="):
			var target: int = int(arg.get_slice("=", 1))
			if target < _wallet.funds:
				_wallet.spend(_wallet.funds - target)
			else:
				_wallet.credit(target - _wallet.funds)
		elif arg.begins_with("--evidence-supplies="):
			var want: int = int(arg.get_slice("=", 1))
			_wallet.spend_supplies(maxi(_wallet.supplies - want, 0))
			_wallet.credit_supplies(maxi(want - _wallet.supplies, 0))
		elif arg.begins_with("--evidence-wall=") or arg.begins_with("--evidence-door=") or arg.begins_with("--evidence-door-panel=") or arg.begins_with("--evidence-break="):
			_evidence_barrier(arg)
		elif arg.begins_with("--evidence-spawn-intruder="):
			# type[,ticks]: spawns an intruder at the entrance and runs the intruders that many ticks (default 40).
			var sp: PackedStringArray = arg.get_slice("=", 1).split(",")
			_intruders.spawn(StringName(sp[0]))
			_intruders.tick(int(sp[1]) if sp.size() > 1 else 40)
			_intruder_view.refresh(-1.0)
			if not _intruders.roster.all().is_empty():
				_camera_rig.focus_cell(_intruders.roster.all()[0].cell)
		elif arg.begins_with("--evidence-trap="):
			_evidence_trap(arg.get_slice("=", 1))
		elif arg.begins_with("--evidence-zoom="):
			_camera_rig.camera.size = float(arg.get_slice("=", 1))
		elif arg.begins_with("--evidence-needs="):
			var nv: PackedStringArray = arg.get_slice("=", 1).split(",")
			var member: StaffMember = null
			for m: StaffMember in _roster_service.roster.members():
				if m.id == _selected_worker:
					member = m
			if member != null and nv.size() == 3:
				member.food = float(nv[0])
				member.rest = float(nv[1])
				member.loyalty = int(nv[2])
		elif arg.begins_with("--evidence-staff-panel="):
			if not _staff_panel.is_open():
				_staff_panel.toggle()
			_staff_panel.show_tab(StaffPanel.JOBS if arg.get_slice("=", 1) == "jobs" else StaffPanel.RECRUITMENT)
		elif arg == "--evidence-help":
			_clarity.toggle_help()
		elif arg == "--evidence-pause":
			_clock.set_speed(0)
		elif arg.begins_with("--evidence-guard-post="):
			var gp: PackedStringArray = arg.get_slice("=", 1).split(",")
			_posts.add_guard(Vector2i(int(gp[0]), int(gp[1])))
		elif arg.begins_with("--evidence-train="):
			# role[,ticks]: trains the first crew member into that role, then advances that many ticks (default 0).
			var tp: PackedStringArray = arg.get_slice("=", 1).split(",")
			var first: Array[StaffMember] = _roster_service.roster.members()
			if not first.is_empty():
				_training.start(first[0].id, StringName(tp[0]))
				_training.advance(int(tp[1]) if tp.size() > 1 else 0)
		elif arg.begins_with("--evidence-funds="):
			_wallet.spend(maxi(_wallet.funds - int(arg.get_slice("=", 1)), 0))
		elif arg.begins_with("--evidence-priority="):
			var pp: PackedStringArray = arg.get_slice("=", 1).split(",")
			if pp.size() == 2:
				_priorities.set_level(StringName(pp[0]), StringName(pp[1]))
		elif arg.begins_with("--evidence-build="):
			var placed: Array[PlacedRoom] = _registry.rooms()
			if not placed.is_empty():
				var last: PlacedRoom = placed[placed.size() - 1]
				for _i: int in mini(int(arg.get_slice("=", 1)), last.total_tiles() - 1):
					last.build_tile()
		elif arg.begins_with("--evidence-floor="):
			# floor_id,x1,y1,x2,y2[,done]: paints that rectangle through the Floor tool a moment after start-up
			# (the zone must be complete: use with --evidence-complete); `done` skips the Runner work.
			var fp: PackedStringArray = arg.get_slice("=", 1).split(",")
			if fp.size() >= 5:
				get_tree().create_timer(0.5).timeout.connect(func() -> void:
					_tools.select_floor(StringName(fp[0]))
					_tools.press(Vector2i(int(fp[1]), int(fp[2])))
					_tools.drag_to(Vector2i(int(fp[3]), int(fp[4])))
					_tools.release(Vector2i(int(fp[3]), int(fp[4])))
					_tools.set_tool(ToolController.Tool.SELECT)
					if fp.size() >= 6 and fp[5] == "done":
						for painted: PlacedRoom in _registry.rooms():
							var left: Array[Vector2i] = []
							left.assign(painted.pending_floors.keys())
							_floor_painter.apply_pending(painted, left))
		elif arg == "--evidence-complete":
			for done: PlacedRoom in _registry.rooms():
				done.build_all()
		elif arg.begins_with("--evidence-resize="):
			# x,y,x2,y2: picks the zone at x,y and leaves a resize drag to x2,y2 in progress
			# (preview shown); x,y must be an edge or corner cell of the zone. Add `,apply` to release it.
			var rp: PackedStringArray = arg.get_slice("=", 1).split(",")
			if rp.size() >= 4:
				_tools.set_tool(ToolController.Tool.RESIZE)
				_tools.press(Vector2i(int(rp[0]), int(rp[1])))
				_tools.press(Vector2i(int(rp[0]), int(rp[1])))
				_tools.drag_to(Vector2i(int(rp[2]), int(rp[3])))
				if rp.size() >= 5 and rp[4] == "apply":
					_tools.release(Vector2i(int(rp[2]), int(rp[3])))
		elif arg.begins_with("--evidence-remove="):
			var cell_parts: PackedStringArray = arg.get_slice("=", 1).split(",")
			if cell_parts.size() == 2:
				_tools.set_tool(ToolController.Tool.REMOVE)
				_tools.click(Vector2i(int(cell_parts[0]), int(cell_parts[1])))


## --evidence-trap=kind,x,y[,sprung] places a BUILT trap without purchase (sprung nets show the sprung model)
## and centres the camera on it.
func _evidence_trap(spec: String) -> void:
	var p: PackedStringArray = spec.split(",")
	if p.size() < 3:
		return
	var cell := Vector2i(int(p[1]), int(p[2]))
	var kind := StringName(p[0])
	var paid: Dictionary = _traps.place(kind, cell) if _traps.validate(kind, cell)["ok"] else {}
	if paid.is_empty():
		push_warning("evidence-trap: cannot place %s at %s" % [kind, cell])
		return
	var cat: TrapCatalog = _traps.catalog()
	_wallet.credit(cat.cost_coin(kind)) # evidence traps are free
	_wallet.credit_supplies(cat.cost_supplies(kind))
	_traps.finish_build(cell)
	_camera_rig.position = Vector3(cell.x + 0.5, _floor_top, cell.y + 0.5) # frame the trap
	if p.size() > 3 and p[3] == "sprung":
		_traps.on_cell_entered(-1, cell)


func _evidence_furniture(spec: String, apply: bool) -> void:
	print("DBG ", spec, " rooms=", _registry.rooms().size())
	var p: PackedStringArray = spec.split(",")
	if p.size() != 4:
		return
	var piece: FurniturePiece = FurnitureCatalog.load_file().get_piece(StringName(p[0]))
	var origin := Vector2i(int(p[1]), int(p[2]))
	var rot: int = int(p[3])
	if piece == null:
		return
	var room: PlacedRoom = _registry.room_at(origin)
	if room == null:
		return
	if apply:
		_furniture_registry.add(piece, room.id, origin, rot, true)
	else:
		_map_view.show_furniture_preview(piece.id, origin, rot, _furniture_service.validate(piece.id, room.id, origin, rot))


func _evidence_staff(arg: String) -> void:
	var value: String = arg.get_slice("=", 1)
	if arg.begins_with("--evidence-hire-role="):
		_evidence_staff("--evidence-hire=1,%s" % value)
	elif arg.begins_with("--evidence-hire="):
		var hire_role: StringName = StringName(value.get_slice(",", 1)) if value.contains(",") else &""
		for _i: int in int(value.get_slice(",", 0)):
			var pool: Array = _roster_service.pool.candidates()
			if pool.is_empty() or not bool(_roster_service.roster.hire(pool[0], hire_role)["ok"]):
				break
	elif arg.begins_with("--evidence-designate="):
		var p: PackedStringArray = value.split(",")
		if p.size() == 4:
			var rect: Rect2i = CellRect.from_cells(Vector2i(int(p[0]), int(p[1])), Vector2i(int(p[2]), int(p[3])), _map.size())
			_on_designated(DigRules.diggable_cells(_map, _catalog, rect))
	elif arg.begins_with("--evidence-pocket="):
		var q: PackedStringArray = value.split(",")
		if q.size() == 2:
			var pocket := Vector2i(int(q[0]), int(q[1]))
			_map.set_kind(pocket, _construction.dug_kind)
			_on_designated([pocket + Vector2i.RIGHT] as Array[Vector2i])
	elif arg.begins_with("--evidence-ticks="):
		_staff.tick(int(value))
	elif arg.begins_with("--evidence-select-worker="):
		var cell: Vector2i = _staff.visible_cell_of(int(value))
		if cell != GridMath.INVALID_CELL:
			_camera_rig.focus_cell(cell)
			_tools.set_tool(ToolController.Tool.SELECT)
			_tools.click(cell)

	elif arg.begins_with("--evidence-captive="): # type,grit: holds a captive and opens the prisoner screen
		var cp: PackedStringArray = value.split(",")
		var held: Intruder = _intruders.roster.add(StringName(cp[0]), {}, Vector2i.ZERO)
		held.combatant.max_grit = 6
		held.combatant.grit = int(cp[1]) if cp.size() > 1 else 3
		_holding.capture(held.id, StringName(cp[0]), Vector2i.ZERO)
		_hud.open_prisoner_screen()


func _evidence_drag(spec: String, apply: bool) -> void:
	var p: PackedStringArray = spec.split(",")
	if p.size() != 4:
		return
	_tools.set_tool(ToolController.Tool.DIG)
	var end := Vector2i(int(p[2]), int(p[3]))
	_tools.press(Vector2i(int(p[0]), int(p[1])))
	_tools.drag_to(end)
	if apply:
		_tools.release(end)


func _evidence_room(spec: String, apply: bool) -> void:
	var p: PackedStringArray = spec.split(",")
	if p.size() != 5:
		return
	var type_id := StringName(p[0])
	var start := Vector2i(int(p[1]), int(p[2]))
	var end := Vector2i(int(p[3]), int(p[4]))
	if apply:
		_service.try_place(type_id, CellRect.from_cells(start, end, _map.size()))
		return
	_tools.select_room_type(type_id)
	_tools.press(start)
	_tools.drag_to(end)


## --evidence-wall=x1,y1,x2,y2,tier[,f] builds a straight wall line (built, or a
## Foundation ghost with f): a column of east edges when x1 == x2, else a row of
## south edges. --evidence-door=x,y,e|s,tier,mode builds a door on the east or
## south edge of that cell. --evidence-door-panel=x,y,e|s opens the door panel.
func _evidence_barrier(arg: String) -> void:
	var p: PackedStringArray = arg.get_slice("=", 1).split(",")
	if arg.begins_with("--evidence-wall="):
		if p.size() < 5:
			return
		var orient: int = 0 if int(p[0]) == int(p[2]) else 1
		var built: bool = not (p.size() > 5 and p[5] == "f")
		for e: Vector3i in EdgeMath.line(Vector3i(int(p[0]), int(p[1]), orient), Vector3i(int(p[2]), int(p[3]), orient)):
			_barriers.add(EdgeMath.cell_a(e), EdgeMath.cell_b(e), &"wall", StringName(p[4]), built)
		return
	if p.size() < 3:
		return
	var door_edge := Vector3i(int(p[0]), int(p[1]), 0 if p[2] == "e" else 1)
	if arg.begins_with("--evidence-door-panel=") or arg.begins_with("--evidence-break="):
		var found: BarrierRecord = _barriers.at_edge(EdgeMath.cell_a(door_edge), EdgeMath.cell_b(door_edge))
		if found != null:
			if arg.begins_with("--evidence-break="):
				_barriers.apply_damage(found.id, 100000)
			_door_panel.show_door(found.id)
		return
	if p.size() < 5:
		return
	var tier := StringName(p[3])
	var rec: BarrierRecord
	if _placer.catalog().leaves(&"door", tier) == 2:
		var second: Vector3i = EdgeMath.next_along(door_edge, 1)
		rec = _barriers.add_double(EdgeMath.cell_a(door_edge), EdgeMath.cell_b(door_edge), EdgeMath.cell_a(second), EdgeMath.cell_b(second), tier, true)
	else:
		rec = _barriers.add(EdgeMath.cell_a(door_edge), EdgeMath.cell_b(door_edge), &"door", tier, true)
	if rec != null:
		_door_control.set_mode(rec.id, StringName(p[4]))
