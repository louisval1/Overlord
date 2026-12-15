extends Node3D
## Milestone 1 entry scene: loads the starting map and wires the map view,
## camera, lighting and HUD together. Data paths are the only constants here.

const TILES_PATH := "res://assets/data/tiles.json"
const MAP_PATH := "res://assets/data/maps/start_map.txt"
const CAMERA_PATH := "res://assets/data/camera.json"
const HUD_PATH := "res://assets/data/hud.json"

var _catalog: TileCatalog
var _map: MapData
var _map_view: MapView
var _camera_rig: CameraRig
var _hud: Hud
var _wallet: Wallet
var _supplies_cap: SuppliesCap
var _oil_store: OilStore
var _lamp_oil: LampOil
var _tools: ToolController
var _construction: ConstructionConfig
var _registry: RoomRegistry
var _build_jobs: BuildJobs
var _furniture_registry: FurnitureRegistry
var _furniture_service: FurnitureService
var _furniture_jobs: FurnitureBuildJobs
var _service: ConstructionService
var _clock: SimClock
var _economy: EconomyController
var _roster_service: RosterService
var _nav: NavGrid
var _board: JobBoard
var _priorities: JobPriorities
var _jobs_config: JobsConfig
var _staff: StaffController
var _stations: StationService
var _staff_panel: StaffPanel
var _staff_view: StaffView
var _overlay: DesignationOverlay
var _selected_room_cell: Vector2i = GridMath.INVALID_CELL # room cell whose panel is shown
var _selected_worker: int = -1 # worker whose info the panel shows, or -1


func _ready() -> void:
	InputSetup.ensure_actions()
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
	_oil_store = OilStore.new(EconomyConfig.load_file(), _registry, room_catalog)
	_map_view.bind_rooms(_registry, room_catalog)
	var hud_values: Dictionary = DataFile.load_dict(HUD_PATH)
	var sim_config: SimConfig = SimConfig.load_file()
	_clock = SimClock.new(sim_config)
	_hud.bind_clock(_clock, sim_config.speed_labels)
	var staff_config: StaffConfig = StaffConfig.load_file()
	_roster_service = RosterService.new(staff_config, _wallet, _clock, _construction.spawn_cell)
	_roster_service.roster.table_ready_source = _table_ready
	_nav = NavGrid.new(_map, Walkability.new(_map, _catalog, _registry, room_catalog))
	_jobs_config = JobsConfig.load_file()
	_board = JobBoard.new()
	_priorities = JobPriorities.new(_jobs_config)
	_build_jobs = BuildJobs.new(_board, _registry, _construction.build_seconds_per_tile)
	_staff = StaffController.new(_roster_service.roster, _board, _priorities, _nav, _map, _catalog,
		_jobs_config, _wallet, staff_config, sim_config, _construction.dug_kind)
	_staff.bind_clock(_clock)
	var economy_config: EconomyConfig = EconomyConfig.load_file()
	var needs := Needs.new(staff_config, sim_config.ticks_per_day)
	_staff.bind_needs(needs, _registry, room_catalog, staff_config, economy_config, sim_config)
	var furniture_catalog: FurnitureCatalog = FurnitureCatalog.load_file()
	_furniture_registry = FurnitureRegistry.new()
	_furniture_service = FurnitureService.new(furniture_catalog, _furniture_registry, _registry, _wallet,
		economy_config.refund_rate, economy_config.unfinished_refund_rate)
	_furniture_service.removal_blocker = Callable(_staff.seeker(), "is_in_use")
	_furniture_jobs = FurnitureBuildJobs.new(_board, _furniture_registry, furniture_catalog)
	_staff.bind_furniture(_furniture_registry)
	room_catalog.bind_furniture(_furniture_registry, furniture_catalog)
	_map_view.bind_furniture(_furniture_registry, furniture_catalog)
	_service.room_removal_hook = Callable(_furniture_service, "remove_room_furniture")
	_stations = StationService.new(_board, _registry, room_catalog, economy_config, _oil_store, _wallet)
	_staff.bind_stations(_stations)
	var lamp_oil := LampOil.new(economy_config, _registry, room_catalog, _oil_store, _wallet)
	_economy = EconomyController.new(Payroll.new(staff_config, _wallet, _roster_service.roster),
		lamp_oil,
		needs, _roster_service.roster, _clock, sim_config.ticks_per_day, Loyalty.new(staff_config),
		_wallet, economy_config.stub_coin_per_hour)
	_lamp_oil = lamp_oil
	_hud.bind_oil(_oil_store, _lamp_oil)
	_hud.bind_loyalty_warn(staff_config.loyalty_warn_below)
	_hud.bind_room_info(room_catalog, economy_config, _staff.seeker(), {
		"wage": staff_config.wage_of(&"runner"),
		"eat_seconds": staff_config.eat_seconds,
		"mine_supplies": _jobs_config.supplies_yield(&"mine"),
		"oil_shift_yield": int(room_catalog.station_of(economy_config.cistern_room).get("yield_per_shift", 0)),
		"kitchen_room": staff_config.kitchen_room,
	})
	_map_view.bind_dark(_lamp_oil, float(hud_values.get("dark_tint", 0.85)))
	_overlay = DesignationOverlay.new()
	_overlay.name = "DesignationOverlay"
	add_child(_overlay)
	_overlay.bind(_board, _staff, _map, _catalog)
	_staff_view = StaffView.new()
	_staff_view.name = "StaffView"
	add_child(_staff_view)
	_staff_view.bind(_roster_service.roster, _staff, _catalog.height_of(_construction.dug_kind),
		staff_config.loyalty_warn_below, String(hud_values.get("loyalty_icon", "!")), hud_values.get("status_icons", {}))
	_service.worker_cells_source = Callable(_staff, "worker_cells")
	_service.room_placed.connect(_on_room_changed_placed)
	_service.room_removed.connect(_on_room_changed_removed)
	_tools = ToolController.new(_map, _catalog, _construction, _service, _furniture_service, _furniture_registry)
	_hud.bind_tools(_tools, _construction.status_seconds)
	_hud.bind_construction(_service)
	_hud.bind_furniture_palette(FurniturePalette.new(furniture_catalog, _furniture_registry, _wallet))
	_staff_panel = StaffPanel.new()
	_hud.add_overlay(_staff_panel)
	var panel_values: Dictionary = DataFile.load_dict(StaffPanel.PATH)
	_staff_panel.bind(panel_values, _roster_service.roster, _roster_service.pool, staff_config,
		_jobs_config, _priorities, _wallet)
	_staff_panel.attach_button(_hud.add_toolbar_button("StaffButton", String((panel_values.get("texts", {}) as Dictionary).get("toolbar_button", "Staff"))))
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
	_apply_evidence_args(OS.get_cmdline_user_args())


## True when a complete Table zone has its required map table built (hiring rule).
func _table_ready() -> bool:
	var catalog: RoomCatalog = _service.room_catalog()
	for room: PlacedRoom in _registry.complete_rooms_of_type(catalog.command_center_id()):
		if catalog.is_working(room):
			return true
	return false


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
		_tools.release(_cell_under_mouse(button.position))
	elif button.button_index == MOUSE_BUTTON_RIGHT and not button.pressed:
		_tools.release_secondary(_cell_under_mouse(button.position))


func _unhandled_input(event: InputEvent) -> void:
	if _map == null:
		return
	if event is InputEventMouseMotion:
		var cell: Vector2i = _cell_under_mouse((event as InputEventMouseMotion).position)
		_tools.hover(cell)
		_tools.drag_to(cell)
	elif event.is_action_pressed(&"select") and event is InputEventMouseButton:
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
		_tools.press_secondary(_cell_under_mouse((event as InputEventMouseButton).position))
	elif event.is_action_pressed(&"cancel"):
		_tools.cancel()
	elif event.is_action_pressed(&"tool_select"):
		_tools.set_tool(ToolController.Tool.SELECT)
	elif event.is_action_pressed(&"tool_dig"):
		_tools.set_tool(ToolController.Tool.DIG)
	elif event.is_action_pressed(&"tool_place"):
		_tools.set_tool(ToolController.Tool.PLACE_ROOM)
	elif event.is_action_pressed(&"tool_remove"):
		_tools.set_tool(ToolController.Tool.REMOVE)
	elif event.is_action_pressed(&"tool_furniture"):
		_tools.set_tool(ToolController.Tool.FURNITURE)
	elif event.is_action_pressed(&"rotate_piece"):
		_tools.rotate_piece()


## Dig drag in designate mode: one job per diggable cell (M3 spec 4.3).
func _on_designated(cells: Array[Vector2i]) -> void:
	JobDesignation.designate(_board, _map, _catalog, _jobs_config, cells)


## Right-drag with the Dig tool: cancel every designation in the rectangle.
func _on_clear_requested(rect: Rect2i) -> void:
	JobDesignation.clear(_board, rect)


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


func debug_tools() -> ToolController:
	return _tools


func _on_drag_changed(rect: Rect2i, diggable_count: int) -> void:
	_map_view.show_drag_preview(rect, diggable_count > 0)


func _on_cell_selected(info: CellInfo) -> void:
	_selected_worker = _staff.worker_at(info.cell)
	info.worker = _staff.worker_info(_selected_worker) if _selected_worker >= 0 else null
	info.room = _registry.room_at(info.cell)
	_selected_room_cell = info.cell if info.room != null and info.worker == null else GridMath.INVALID_CELL
	_map_view.show_selection(info.cell)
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


## Keeps a shown room panel live (slots in use, oil stock).
func _refresh_room_panel() -> void:
	if _selected_room_cell == GridMath.INVALID_CELL or _selected_worker >= 0:
		return
	var room: PlacedRoom = _registry.room_at(_selected_room_cell)
	if room == null:
		_selected_room_cell = GridMath.INVALID_CELL
		return
	var info: CellInfo = CellInfo.from_map(_selected_room_cell, _map, _catalog)
	info.room = room
	_hud.show_cell(info)


func _on_selection_cleared() -> void:
	_selected_room_cell = GridMath.INVALID_CELL
	_selected_worker = -1
	_map_view.show_selection(GridMath.INVALID_CELL)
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
	environment.ambient_light_color = UiPalette.NAVY.lightened(0.35)
	environment.ambient_light_energy = 0.8
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, 30.0, 0.0)
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	add_child(sun)


## Screenshot helpers for QA evidence runs (args after `--`):
## --evidence-room=X,Y selects the room at that cell (its panel shows);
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
## --evidence-hire=N hires N workers; --evidence-designate=x1,y1,x2,y2 marks
## that rectangle for digging; --evidence-pocket=x,y makes an isolated floor
## cell and marks the rock beside it (an unreachable job); --evidence-ticks=N
## advances the staff N sim ticks; --evidence-staff-panel=recruit|jobs opens
## the staff panel on that tab; --evidence-funds=N sets Funds to N (spends the
## difference, so it only lowers); --evidence-priority=type,level sets a level; --evidence-select-worker=ID selects that
## worker; --evidence-oil=N / --evidence-coin=N / --evidence-supplies=N set the
## stores (oil also runs one hourly lamp tick; set coin 0 first to stop inflow); --evidence-needs=food,rest,loyalty sets the selected Runner (use
## after --evidence-select-worker); --evidence-complete finishes every placed room; --evidence-build=N builds N tiles of the
## most recently placed room (never the last one, so it stays a foundation). Applied in order. Ignored in normal play.
func _apply_evidence_args(args: PackedStringArray) -> void:
	for arg: String in args:
		if arg.begins_with("--evidence-rotate="):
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
		elif arg.begins_with("--evidence-tool="):
			_tools.set_tool(ToolController.Tool.DIG if arg.get_slice("=", 1) == "dig" else ToolController.Tool.SELECT)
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
		elif arg.begins_with("--evidence-hire=") or arg.begins_with("--evidence-designate=") \
				or arg.begins_with("--evidence-pocket=") or arg.begins_with("--evidence-ticks=") \
				or arg.begins_with("--evidence-select-worker="):
			_evidence_staff(arg)
		elif arg.begins_with("--evidence-oil="):
			_oil_store.drain(_oil_store.stock)
			_oil_store.add(float(arg.get_slice("=", 1)))
			_lamp_oil.hourly_tick() # show the dark rooms this stock causes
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
		elif arg == "--evidence-complete":
			for done: PlacedRoom in _registry.rooms():
				done.build_all()
		elif arg.begins_with("--evidence-remove="):
			var cell_parts: PackedStringArray = arg.get_slice("=", 1).split(",")
			if cell_parts.size() == 2:
				_tools.set_tool(ToolController.Tool.REMOVE)
				_tools.click(Vector2i(int(cell_parts[0]), int(cell_parts[1])))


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
	if arg.begins_with("--evidence-hire="):
		for _i: int in int(value):
			var pool: Array = _roster_service.pool.candidates()
			if pool.is_empty() or not bool(_roster_service.roster.hire(pool[0])["ok"]):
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
			_tools.set_tool(ToolController.Tool.SELECT)
			_tools.click(cell)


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
