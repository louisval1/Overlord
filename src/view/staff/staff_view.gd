class_name StaffView
extends Node3D
## One unit per worker (M3-S08, spec 9). Reads StaffController getters only
## (fractional position, state); owns no truth and takes no mouse input.
## Each worker is a Node3D root standing on the floor at its feet, holding a
## "Model" (animated rig preferred, static pose files as the alternative) or,
## when no model is configured or it fails to load, a plain "Capsule" mesh.
## Units face their movement direction with a smooth turn. Colours from UiPalette.

## Fallback capsule / default unit height in metres (data target_height overrides).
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
var _capsules: Dictionary = {} # worker id -> Node3D (unit root)
var _units: Dictionary = {} # worker id -> runtime dict (model, player, facing, ...)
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
var _models: Dictionary = {} # unit_models.json (empty = capsules)
var _unit_height: float = HEIGHT
var _scenes: Dictionary = {} # path -> PackedScene (or null when missing)
var _role_scale: Dictionary = {} # role id -> float
var _clock: float = 0.0
var _barks: CrewBarks
var _bark_seconds: float = 4.0


## Binds the roster (who exists) and controller (where and what they do).
## `floor_top` is the walking surface height in metres. `models` is the parsed
## unit_models.json; leave it empty to use capsules.
func bind(roster: StaffRoster, staff: StaffController, floor_top: float, warn_below: int = 0, icon_text: String = "!", status_icons: Dictionary = {}, models: Dictionary = {}) -> void:
	_load_status_icons(status_icons)
	_models = models
	_unit_height = float(models.get("target_height", HEIGHT)) if not models.is_empty() else HEIGHT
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


## Syncs units with the roster, then places them. delta < 0 snaps to the
## controller's position; delta >= 0 eases toward it for smooth motion.
func refresh(delta: float = -1.0) -> void:
	if _roster == null:
		return
	if delta > 0.0:
		_clock += delta
	var live: Dictionary = {}
	for member: StaffMember in _roster.members():
		live[member.id] = true
		if not _capsules.has(member.id):
			_add_capsule(member)
	for id: int in _capsules.keys():
		if not live.has(id):
			var gone: Node3D = _capsules[id]
			_capsules.erase(id)
			_units.erase(id)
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
		_update_bark(member, _capsules[member.id] as Node3D)
		_update_need_bubble(member, _capsules[member.id] as Node3D, camera)
		var shown: Label3D = (_capsules[member.id] as Node3D).get_node_or_null("Bark")
		if shown != null and camera != null and camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
			shown.pixel_size = 0.00075 * clampf(camera.size, 6.0, 60.0)
		_scale_icons(_capsules[member.id] as Node3D, k)


## Turns on speech bubbles: `barks` picks the lines, each shows for `show_seconds`.
func set_barks(barks: CrewBarks, show_seconds: float = 4.0) -> void:
	_barks = barks
	_bark_seconds = show_seconds


## The bubble text currently above a worker ("" = none), for tests.
func bark_text(worker_id: int) -> String:
	var unit: Node3D = _capsules.get(worker_id)
	var bubble: Label3D = unit.get_node_or_null("Bark") if unit != null else null
	return bubble.text if bubble != null and bubble.visible else ""


func _update_bark(member: StaffMember, unit: Node3D) -> void:
	var bubble: Label3D = unit.get_node_or_null("Bark")
	if bubble != null and bubble.visible and _clock >= float(bubble.get_meta("until", 0.0)):
		bubble.visible = false
	if _barks == null or (bubble != null and bubble.visible):
		return
	var text: String = _barks.bark_for(member, _clock)
	if text == "":
		return
	if bubble == null:
		bubble = _make_bubble()
		unit.add_child(bubble)
	bubble.text = text
	bubble.set_meta("until", _clock + _bark_seconds)
	bubble.visible = true


const NEED_STRIPS: Dictionary = {
	&"hungry": "res://assets/fx/strips/need_bubble_food_8f.png",
	&"tired": "res://assets/fx/strips/need_bubble_rest_8f.png",
	&"unhappy": "res://assets/fx/strips/need_bubble_fun_8f.png",
}


## An animated need bubble (food, rest, fun) above a unit while that need is low.
func _update_need_bubble(member: StaffMember, unit: Node3D, camera: Camera3D) -> void:
	var sprite: Sprite3D = unit.get_node_or_null("NeedBubble")
	var state: StringName = _barks.state_of(member) if _barks != null and not member.asleep else &""
	var path: String = String(NEED_STRIPS.get(state, ""))
	if path == "" or not ResourceLoader.exists(path):
		if sprite != null:
			sprite.visible = false
		return
	if sprite == null:
		sprite = Sprite3D.new()
		sprite.name = "NeedBubble"
		sprite.no_depth_test = true # never clipped by rock walls
		sprite.hframes = 8
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.shaded = false
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.position = Vector3(0.45, HEIGHT + 0.5, 0.0)
		unit.add_child(sprite)
	if sprite.get_meta("path", "") != path:
		sprite.texture = load(path) as Texture2D
		sprite.set_meta("path", path)
	var zoom: float = clampf(camera.size, 6.0, 60.0) if camera != null and camera.projection == Camera3D.PROJECTION_ORTHOGONAL else 22.0
	sprite.pixel_size = 0.0018 * zoom
	sprite.frame = int(_clock * 8.0) % 8
	sprite.visible = true


func _make_bubble() -> Label3D:
	var bubble := Label3D.new()
	bubble.name = "Bark"
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.no_depth_test = true
	bubble.pixel_size = 0.0055
	bubble.font_size = 36
	bubble.outline_size = 14
	bubble.width = 360.0
	bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble.modulate = UiPalette.AMBER
	bubble.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	bubble.position = Vector3(0.0, HEIGHT + 1.7, 0.0)
	return bubble


## Number of units (for tests).
func capsule_count() -> int:
	return _capsules.size()


## True if the worker's Loyalty icon is showing (for tests).
func icon_visible(worker_id: int) -> bool:
	var unit: Node3D = _capsules.get(worker_id)
	return unit != null and (unit.get_node("LoyaltyIcon") as Label3D).visible


## A worker's unit root (stands at its feet), or null (for tests).
func capsule_of(worker_id: int) -> Node3D:
	return _capsules.get(worker_id)


## The worker's model node ("Model"), or null when it uses the capsule fallback.
func model_of(worker_id: int) -> Node3D:
	var unit: Node3D = _capsules.get(worker_id)
	return unit.get_node_or_null("Model") as Node3D if unit != null else null


## Current pose key of a worker (idle/walk/work/sleep), &"" if unknown (for tests).
func pose_of(worker_id: int) -> StringName:
	var data: Dictionary = _units.get(worker_id, {})
	return StringName(data.get("pose", &""))


## Status state id shown over a worker's head (for tests), &"" if none.
func status_of(worker_id: int) -> StringName:
	var unit: Node3D = _capsules.get(worker_id)
	if unit == null:
		return &""
	return StringName(unit.get_meta("status", &""))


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


func _scale_icons(unit: Node3D, k: float) -> void:
	var sprite: Node3D = unit.get_node_or_null("StatusIcon")
	var loyalty: Node3D = unit.get_node_or_null("LoyaltyIcon")
	if sprite == null or loyalty == null:
		return
	sprite.scale = Vector3.ONE * k
	loyalty.scale = Vector3.ONE * k
	var y: float = _unit_height + (_icon_height + _icon_size * 0.5) * k
	sprite.position = Vector3(0.0, y, 0.0)
	loyalty.position = Vector3((_icon_size * 0.5 + _icon_gap + 0.2) * k, y, 0.0)


func _update_status(unit: Node3D, state: StringName) -> void:
	var sprite: Sprite3D = unit.get_node_or_null("StatusIcon")
	if sprite == null or unit.get_meta("status", &"") == state:
		return
	unit.set_meta("status", state)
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


func _add_capsule(member: StaffMember) -> void:
	var id: int = member.id
	var unit := Node3D.new()
	unit.name = "Worker_%d" % id
	var data: Dictionary = {"pose": &"", "last_target": Vector3.INF, "moving_until": -1.0, "yaw": 0.0, "have_yaw": false, "poses": {}, "member": member}
	var model: Node3D = _build_model(member.role, data)
	if model != null:
		unit.add_child(model)
	else:
		var capsule := MeshInstance3D.new()
		capsule.name = "Capsule"
		capsule.mesh = _mesh
		capsule.position = Vector3(0.0, HEIGHT * 0.5, 0.0)
		unit.add_child(capsule)
	unit.add_child(TeamRing.make(UiPalette.TEAL))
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
	icon.position = Vector3(_icon_size * 0.5 + _icon_gap + 0.2, _unit_height + _icon_height + _icon_size * 0.5, 0.0)
	icon.visible = false
	unit.add_child(icon)
	var sprite := Sprite3D.new()
	sprite.name = "StatusIcon"
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.no_depth_test = true
	sprite.shaded = false
	sprite.position = Vector3(0.0, _unit_height + _icon_height + _icon_size * 0.5, 0.0)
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
	unit.add_child(sprite)
	add_child(unit)
	_capsules[id] = unit
	_units[id] = data
	_place(id, -1.0)


## Builds the "Model" node for a role (rig preferred, else static poses), or
## null so the caller falls back to the capsule. Fills `data` with player/poses.
func _build_model(role: StringName, data: Dictionary) -> Node3D:
	if _models.is_empty():
		return null
	var roles: Dictionary = _models.get("roles", {})
	var key: String = String(role)
	if not roles.has(key):
		key = String(_models.get("default_role", ""))
	if not roles.has(key):
		return null
	var def: Dictionary = roles[key]
	var model := Node3D.new()
	model.name = "Model"
	var rig_scene: PackedScene = _scene(String(def.get("rig", "")))
	if rig_scene != null:
		var rig: Node = rig_scene.instantiate()
		var players: Array[Node] = rig.find_children("*", "AnimationPlayer", true, false)
		if not players.is_empty():
			var player: AnimationPlayer = players[0]
			# Clips loop unless the role lists them in `once` (default: downed). Style D
			# one-shots (strike, downed, bind, steal) hold their last frame.
			var once: Array = def.get("once", ["downed"])
			for clip: StringName in player.get_animation_list():
				var anim: Animation = player.get_animation(clip)
				anim.loop_mode = Animation.LOOP_NONE if once.has(String(clip)) else Animation.LOOP_LINEAR
			model.add_child(rig)
			data["player"] = player
			data["clips"] = def.get("clips", {})
			data["blend"] = float(def.get("blend_seconds", 0.0))
			_fit(model, key, def, rig)
			return model
		rig.free()
	var poses: Dictionary = def.get("poses", {})
	for pose: String in poses:
		var scene: PackedScene = _scene(String(poses[pose]))
		if scene == null:
			continue
		var node: Node3D = scene.instantiate() as Node3D
		if node == null:
			continue
		node.name = "Pose_%s" % pose
		node.visible = false
		model.add_child(node)
		(data["poses"] as Dictionary)[StringName(pose)] = node
	if (data["poses"] as Dictionary).is_empty() or not (data["poses"] as Dictionary).has(UnitPose.IDLE):
		model.free()
		return null
	_fit(model, key, def, (data["poses"] as Dictionary)[UnitPose.IDLE])
	return model


## Scales so the reference node is `target_height` tall; sets the y offset.
func _fit(model: Node3D, role_key: String, def: Dictionary, reference: Node3D) -> void:
	if not _role_scale.has(role_key):
		var h: float = _height_of(reference)
		_role_scale[role_key] = float(def.get("target_height", _unit_height)) / h if h > 0.001 else 1.0
	var s: float = _role_scale[role_key]
	model.scale = Vector3.ONE * s
	model.position = Vector3(0.0, float(def.get("y_offset", 0.0)), 0.0)
	model.set_meta("facing_deg", float(def.get("facing_deg", 0.0)))


## Height (y extent) of all meshes under a node, in the node's parent space.
func _height_of(root: Node3D) -> float:
	var lo: float = INF
	var hi: float = -INF
	for found: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := found as MeshInstance3D
		var t: Transform3D = Transform3D.IDENTITY
		var cur: Node = mesh_node
		while cur != null and cur != root.get_parent():
			if cur is Node3D:
				t = (cur as Node3D).transform * t
			cur = cur.get_parent()
		var box: AABB = t * mesh_node.get_aabb()
		lo = minf(lo, box.position.y)
		hi = maxf(hi, box.end.y)
	return hi - lo if hi > lo else 0.0


func _scene(path: String) -> PackedScene:
	if path == "":
		return null
	if not _scenes.has(path):
		var scene: PackedScene = null
		if ResourceLoader.exists(path):
			scene = load(path) as PackedScene
		_scenes[path] = scene
	return _scenes[path]


func _place(id: int, delta: float) -> void:
	var unit: Node3D = _capsules[id]
	var data: Dictionary = _units[id]
	var cell_pos: Vector2 = _staff.position_of(id)
	var target := Vector3(cell_pos.x + 0.5, _floor_top, cell_pos.y + 0.5)
	if delta < 0.0:
		unit.position = target
	else:
		unit.position = unit.position.lerp(target, 1.0 - exp(-SMOOTH_RATE * delta))
	var last: Vector3 = data["last_target"]
	var step: Vector3 = Vector3.ZERO if last == Vector3.INF else target - last
	step.y = 0.0
	data["last_target"] = target
	var moved: bool = step.length() > 0.001
	if moved:
		data["moving_until"] = _clock + float(_models.get("move_hold_seconds", 0.25))
		data["yaw"] = atan2(step.x, step.z)
		if not data["have_yaw"] or delta < 0.0:
			data["have_yaw"] = true
			data["shown_yaw"] = data["yaw"]
	if not moved: # standing at work: turn toward what is being worked on
		var work_cell: Vector2i = _staff.work_target_of(id)
		if work_cell != GridMath.INVALID_CELL:
			var to_target := Vector3(work_cell.x + 0.5 - unit.position.x, 0.0, work_cell.y + 0.5 - unit.position.z)
			if to_target.length() > 0.3:
				data["yaw"] = atan2(to_target.x, to_target.z)
				if not data["have_yaw"]:
					data["have_yaw"] = true
					data["shown_yaw"] = data["yaw"]
	var model: Node3D = unit.get_node_or_null("Model") as Node3D
	if model == null:
		var capsule: MeshInstance3D = unit.get_node("Capsule")
		capsule.material_override = _materials.get(_staff.state_of(id), _materials[StaffMember.IDLE])
		return
	if data["have_yaw"]:
		var shown: float = float(data.get("shown_yaw", data["yaw"]))
		if delta >= 0.0:
			shown = lerp_angle(shown, float(data["yaw"]), 1.0 - exp(-float(_models.get("turn_rate", 12.0)) * delta))
		data["shown_yaw"] = shown
		model.rotation.y = shown + deg_to_rad(float(model.get_meta("facing_deg", 0.0)))
	var member: StaffMember = data.get("member")
	var asleep: bool = member != null and member.asleep
	var moving: bool = _clock < float(data["moving_until"])
	var pose: StringName = UnitPose.key(_staff.state_of(id), moving, asleep)
	_apply_pose(data, model, pose)


func _apply_pose(data: Dictionary, model: Node3D, pose: StringName) -> void:
	data["pose"] = pose
	var player: AnimationPlayer = data.get("player")
	if player != null:
		var clips: Dictionary = data.get("clips", {})
		var clip: StringName = StringName(clips.get(String(pose), clips.get("idle", "")))
		if clip != &"" and player.has_animation(clip) and player.current_animation != String(clip):
			player.play(clip, float(data.get("blend", 0.0)))
		return
	var poses: Dictionary = data["poses"]
	var wanted: StringName = UnitPose.pose_file_key(pose, _clock, float(_models.get("walk_swap_seconds", 0.25)))
	if not poses.has(wanted):
		wanted = UnitPose.resolve(UnitPose.IDLE, poses.keys())
	for key: StringName in poses:
		(poses[key] as Node3D).visible = key == wanted
