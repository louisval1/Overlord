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
var _tools: ToolController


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
	_wallet = Wallet.new(EconomyConfig.load_file().start_funds)
	_hud.bind_wallet(_wallet)
	_tools = ToolController.new(_map, _catalog)
	_tools.hover_changed.connect(_map_view.show_hover)
	_tools.cell_selected.connect(_on_cell_selected)
	_tools.selection_cleared.connect(_on_selection_cleared)
	_apply_evidence_args(OS.get_cmdline_user_args())


func _unhandled_input(event: InputEvent) -> void:
	if _map == null:
		return
	if event is InputEventMouseMotion:
		_tools.hover(_cell_under_mouse((event as InputEventMouseMotion).position))
	elif event.is_action_pressed(&"select") and event is InputEventMouseButton:
		_tools.click(_cell_under_mouse((event as InputEventMouseButton).position))
	elif event.is_action_pressed(&"cancel"):
		_tools.cancel()


func _on_cell_selected(info: CellInfo) -> void:
	_map_view.show_selection(info.cell)
	_hud.show_cell(info)


func _on_selection_cleared() -> void:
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
## --evidence-rotate=N turns the view N steps; --evidence-select=X,Y selects
## and hovers that cell. Ignored in normal play.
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
