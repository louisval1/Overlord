class_name StaffView
extends Node3D
## One placeholder capsule per worker (M3-S08, spec 9). Reads StaffController
## getters only (fractional position, state); owns no truth and takes no mouse
## input. Capsules are created and removed as the roster changes. The capsule
## is a plain shape: no theme styling, colours from UiPalette.

## Capsule size in metres.
const HEIGHT: float = 1.7
const RADIUS: float = 0.3
## Visual smoothing between sim ticks (1/s); presentation only.
const SMOOTH_RATE: float = 18.0
## State -> capsule colour (palette only).
const STATE_COLORS: Dictionary = {
	StaffMember.IDLE: UiPalette.TEXT_DIM,
	StaffMember.WALKING: UiPalette.TEXT,
	StaffMember.WORKING: UiPalette.TEAL,
}

var _roster: StaffRoster
var _staff: StaffController
var _floor_top: float = 0.0
var _capsules: Dictionary = {} # worker id -> MeshInstance3D
var _materials: Dictionary = {} # state -> StandardMaterial3D (shared)
var _mesh: CapsuleMesh
var _warn_below: int = 0 # Loyalty under this shows the icon; 0 = never
var _icon_text: String = "!"
var _icon_size: float = 1.0
var _icon_height: float = 0.75
var _icon_font: int = 72
var _icon_gap: float = 0.25
var _icon_zoom_ref: float = 22.0 # camera size at which icons are drawn at 1x; larger sizes scale them up
var _icon_states: Dictionary = {} # state id -> {letter, color, texture?}
var _icon_textures: Dictionary = {} # state id -> Texture2D (loaded or generated disc)


## Binds the roster (who exists) and controller (where and what they do).
## `floor_top` is the walking surface height in metres.
func bind(roster: StaffRoster, staff: StaffController, floor_top: float, warn_below: int = 0, icon_text: String = "!", status_icons: Dictionary = {}) -> void:
	_load_status_icons(status_icons)
	_warn_below = warn_below
	_icon_text = icon_text
	_roster = roster
	_staff = staff
	_floor_top = floor_top
	_mesh = CapsuleMesh.new()
	_mesh.height = HEIGHT
	_mesh.radius = RADIUS
	for state: StringName in STATE_COLORS:
		var material := StandardMaterial3D.new()
		material.albedo_color = STATE_COLORS[state]
		material.roughness = 0.8
		_materials[state] = material
	roster.member_hired.connect(func(_member: StaffMember) -> void: refresh(-1.0))
	refresh(-1.0)


## Syncs capsules with the roster, then places them. delta < 0 snaps to the
## controller's position; delta >= 0 eases toward it for smooth motion.
func refresh(delta: float = -1.0) -> void:
	if _roster == null:
		return
	var live: Dictionary = {}
	for member: StaffMember in _roster.members():
		live[member.id] = true
		if not _capsules.has(member.id):
			_add_capsule(member.id)
	for id: int in _capsules.keys():
		if not live.has(id):
			var gone: MeshInstance3D = _capsules[id]
			_capsules.erase(id)
			remove_child(gone)
			gone.queue_free()
	for id: int in _capsules:
		_place(id, delta)
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	# Orthographic zoom shrinks icons on screen, so grow them to stay readable.
	var k: float = maxf(1.0, camera.size / _icon_zoom_ref) if camera != null and camera.projection == Camera3D.PROJECTION_ORTHOGONAL else 1.0
	for member: StaffMember in _roster.members():
		var icon: Label3D = (_capsules[member.id] as Node3D).get_node("LoyaltyIcon")
		icon.visible = member.loyalty < _warn_below
		_update_status((_capsules[member.id] as Node3D), _staff.status_of(member.id))
		_scale_icons(_capsules[member.id] as Node3D, k)


## Number of capsules (for tests).
func capsule_count() -> int:
	return _capsules.size()


## True if the worker's Loyalty icon is showing (for tests).
func icon_visible(worker_id: int) -> bool:
	var capsule: MeshInstance3D = _capsules.get(worker_id)
	return capsule != null and (capsule.get_node("LoyaltyIcon") as Label3D).visible


## A worker's capsule, or null (for tests).
func capsule_of(worker_id: int) -> MeshInstance3D:
	return _capsules.get(worker_id)


## Status state id shown over a worker's head (for tests), &"" if none.
func status_of(worker_id: int) -> StringName:
	var capsule: MeshInstance3D = _capsules.get(worker_id)
	if capsule == null:
		return &""
	return StringName(capsule.get_meta("status", &""))


func _load_status_icons(cfg: Dictionary) -> void:
	_icon_size = float(cfg.get("size", _icon_size))
	_icon_height = float(cfg.get("height", _icon_height))
	_icon_font = int(cfg.get("font_size", _icon_font))
	_icon_gap = float(cfg.get("loyalty_gap", _icon_gap))
	_icon_zoom_ref = maxf(float(cfg.get("zoom_ref", _icon_zoom_ref)), 0.01)
	_icon_states = cfg.get("states", {})
	var disc: ImageTexture = _disc_texture()
	for state: String in _icon_states:
		var tex: Texture2D = disc
		var path: String = String((_icon_states[state] as Dictionary).get("texture", ""))
		if path != "" and ResourceLoader.exists(path):
			var loaded: Resource = load(path)
			if loaded is Texture2D:
				tex = loaded
		_icon_textures[StringName(state)] = tex


## White anti-aliased disc with a dark rim (tinted per state).
func _disc_texture() -> ImageTexture:
	var n: int = 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c: float = (n - 1) * 0.5
	for y: int in n:
		for x: int in n:
			var d: float = Vector2(x - c, y - c).length()
			var a: float = clampf(c + 0.5 - d, 0.0, 1.0)
			var rim: float = clampf((d - (c - 6.0)) / 2.0, 0.0, 1.0)
			var col: Color = Color.WHITE.lerp(Color(0.1, 0.1, 0.12), rim)
			img.set_pixel(x, y, Color(col.r, col.g, col.b, a))
	return ImageTexture.create_from_image(img)


func _scale_icons(capsule: Node3D, k: float) -> void:
	var sprite: Node3D = capsule.get_node_or_null("StatusIcon")
	var loyalty: Node3D = capsule.get_node_or_null("LoyaltyIcon")
	if sprite == null or loyalty == null:
		return
	sprite.scale = Vector3.ONE * k
	loyalty.scale = Vector3.ONE * k
	var y: float = HEIGHT * 0.5 + (_icon_height + _icon_size * 0.5) * k
	sprite.position = Vector3(0.0, y, 0.0)
	loyalty.position = Vector3((_icon_size * 0.5 + _icon_gap + 0.2) * k, y, 0.0)


func _update_status(capsule: Node3D, state: StringName) -> void:
	var sprite: Sprite3D = capsule.get_node_or_null("StatusIcon")
	if sprite == null or capsule.get_meta("status", &"") == state:
		return
	capsule.set_meta("status", state)
	var def: Dictionary = _icon_states.get(state, {})
	var custom: bool = _icon_textures.get(state) != null and String(def.get("texture", "")) != "" \
		and ResourceLoader.exists(String(def.get("texture", "")))
	sprite.texture = _icon_textures.get(state)
	sprite.modulate = Color.WHITE if custom else Color(String(def.get("color", "#ffffff")))
	sprite.pixel_size = _icon_size / float(maxi(sprite.texture.get_width(), 1)) if sprite.texture != null else 0.01
	var letter: Label3D = sprite.get_node("Letter")
	letter.text = "" if custom else String(def.get("letter", ""))


func _process(delta: float) -> void:
	refresh(delta)


func _add_capsule(id: int) -> void:
	var capsule := MeshInstance3D.new()
	capsule.name = "Worker_%d" % id
	capsule.mesh = _mesh
	var icon := Label3D.new()
	icon.name = "LoyaltyIcon"
	icon.text = _icon_text
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.no_depth_test = true
	icon.pixel_size = 0.01
	icon.font_size = 64
	icon.outline_size = 12
	icon.modulate = UiPalette.SIGNAL_RED
	icon.outline_modulate = UiPalette.CHARCOAL
	icon.position = Vector3(_icon_size * 0.5 + _icon_gap + 0.2, HEIGHT * 0.5 + _icon_height + _icon_size * 0.5, 0.0)
	icon.visible = false
	capsule.add_child(icon)
	var sprite := Sprite3D.new()
	sprite.name = "StatusIcon"
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.no_depth_test = true
	sprite.shaded = false
	sprite.position = Vector3(0.0, HEIGHT * 0.5 + _icon_height + _icon_size * 0.5, 0.0)
	var letter := Label3D.new()
	letter.name = "Letter"
	letter.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	letter.no_depth_test = true
	letter.font_size = _icon_font
	letter.pixel_size = _icon_size / 100.0
	letter.outline_size = 10
	letter.modulate = Color.WHITE
	letter.outline_modulate = UiPalette.CHARCOAL
	letter.render_priority = 2
	letter.position = Vector3(0.0, 0.0, 0.01)
	sprite.add_child(letter)
	sprite.render_priority = 1
	capsule.add_child(sprite)
	add_child(capsule)
	_capsules[id] = capsule
	_place(id, -1.0)


func _place(id: int, delta: float) -> void:
	var capsule: MeshInstance3D = _capsules[id]
	var cell_pos: Vector2 = _staff.position_of(id)
	var target := Vector3(cell_pos.x + 0.5, _floor_top + HEIGHT * 0.5, cell_pos.y + 0.5)
	if delta < 0.0:
		capsule.position = target
	else:
		capsule.position = capsule.position.lerp(target, 1.0 - exp(-SMOOTH_RATE * delta))
	capsule.material_override = _materials.get(_staff.state_of(id), _materials[StaffMember.IDLE])
