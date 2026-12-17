class_name IntruderView
extends Node3D
## One unit per intruder (M45-S05). Reads IntruderController only. The model
## is the type's animated rig (intruders.json `model.rig`, the same rig as the
## Runner, scaled to `model.target_height`) driven by its AnimationPlayer;
## downed / bound / carried may use static pose files (`model.poses`), and a
## capsule stands in when the model is missing. Intruders no crew can see are hidden
## (sight_check). A teal-ringed disc marks the entrance.

const FALLBACK_HEIGHT := 1.7
const CAPSULE_RADIUS := 0.3
const SMOOTH_RATE := 18.0

var _ctrl: IntruderController
var _config: IntruderConfig
var _floor_top: float = 0.0
var _units: Dictionary = {} # intruder id -> {node, player, rig, poses, last, yaw, clip}
var _scenes: Dictionary = {}
var _scale: Dictionary = {} # type -> float
var _marker: MeshInstance3D
## Optional Callable(Intruder) -> bool: true when crew can see it (M45-S06). Unset = all drawn.
## Downed, bound, carried and captive intruders are always drawn.
var sight_check: Callable


func bind(controller: IntruderController, config: IntruderConfig, floor_top: float) -> void:
	_ctrl = controller
	_config = config
	_floor_top = floor_top
	controller.roster.intruder_added.connect(func(_id: int) -> void: refresh(-1.0))
	_update_marker()
	refresh(-1.0)


func unit_count() -> int:
	return _units.size()


## The pose or clip key an intruder shows now (for tests).
func pose_of(id: int) -> StringName:
	return _units[id]["pose"] if _units.has(id) else &""


## The unit root of an intruder (for tests), or null.
func unit_of(id: int) -> Node3D:
	var data: Dictionary = _units.get(id, {})
	return data.get("node")


## The model node ("Model") of an intruder, or null when it uses the capsule.
func model_of(id: int) -> Node3D:
	var node: Node3D = unit_of(id)
	return node.get_node_or_null("Model") as Node3D if node != null else null


## Animation clip currently playing for an intruder (&"" for capsules).
func clip_of(id: int) -> StringName:
	return StringName(_units.get(id, {}).get("clip", &""))


func _process(delta: float) -> void:
	refresh(delta)


func refresh(delta: float = -1.0) -> void:
	if _ctrl == null:
		return
	_update_marker()
	var live: Dictionary = {}
	for it: Intruder in _ctrl.roster.all():
		live[it.id] = true
		if not _units.has(it.id):
			_add(it)
		_place(it, delta)
	for id: int in _units.keys():
		if not live.has(id):
			var node: Node3D = (_units[id] as Dictionary)["node"]
			_units.erase(id)
			remove_child(node)
			node.queue_free()


func _update_marker() -> void:
	if _ctrl.entrance == GridMath.INVALID_CELL:
		return
	if _marker == null:
		_marker = MeshInstance3D.new()
		_marker.name = "EntranceMarker"
		var disc := CylinderMesh.new()
		disc.top_radius = 0.42
		disc.bottom_radius = 0.42
		disc.height = 0.03
		var mat := StandardMaterial3D.new()
		mat.albedo_color = UiPalette.AMBER
		mat.emission_enabled = true
		mat.emission = UiPalette.AMBER
		mat.emission_energy_multiplier = 0.6
		disc.material = mat
		_marker.mesh = disc
		add_child(_marker)
	_marker.position = Vector3(_ctrl.entrance.x + 0.5, _floor_top + 0.02, _ctrl.entrance.y + 0.5)
	# Only marks the door while a raid is on: otherwise it is a stray yellow half-disc in the rock.
	_marker.visible = not _units.is_empty()


func _model_def(type_id: StringName) -> Dictionary:
	var m: Variant = _config.type_def(type_id).get("model", {})
	return m if m is Dictionary else {}


func _add(it: Intruder) -> void:
	var def: Dictionary = _model_def(it.type_id)
	var unit := Node3D.new()
	unit.name = "Intruder_%d" % it.id
	var data: Dictionary = {"node": unit, "player": null, "rig": null, "poses": {}, "last": Vector2.INF,
		"yaw": 0.0, "shown_yaw": 0.0, "have_yaw": false, "clip": &"", "pose": &"", "moved_at": -1.0, "age": 0.0}
	var height: float = float(def.get("target_height", FALLBACK_HEIGHT))
	unit.add_child(TeamRing.make(UiPalette.SIGNAL_RED))
	var model := Node3D.new()
	model.name = "Model"
	var rig_scene: PackedScene = _scene(String(def.get("rig", "")))
	var ok: bool = false
	if rig_scene != null:
		var rig: Node3D = rig_scene.instantiate() as Node3D
		if rig != null:
			model.add_child(rig)
			var players: Array[Node] = rig.find_children("*", "AnimationPlayer", true, false)
			if not players.is_empty():
				var player: AnimationPlayer = players[0]
				# Per-clip loop table: clips in `once` hold their last frame, the rest loop.
				var once: Array = def.get("once", ["downed", "captured"])
				for clip: StringName in player.get_animation_list():
					var anim: Animation = player.get_animation(clip)
					anim.loop_mode = Animation.LOOP_NONE if once.has(String(clip)) else Animation.LOOP_LINEAR
				data["player"] = player
				data["blend"] = float(def.get("blend_seconds", 0.0))
			data["rig"] = rig
			var h: float = _height_of(model, rig)
			var s: float = height / h if h > 0.001 else 1.0
			_scale[it.type_id] = s
			model.scale = Vector3.ONE * s
			model.set_meta("facing_deg", float(def.get("facing_deg", 0.0)))
			ok = true
		else:
			model.free()
			model = Node3D.new()
			model.name = "Model"
	elif def.get("poses", {}) is Dictionary and (def.get("poses", {}) as Dictionary).has("idle"):
		# No animated rig: static poses only (idle, walk_a, walk_b, strike, downed, bound, carried).
		var idle_scene: PackedScene = _scene(String((def["poses"] as Dictionary)["idle"]))
		var probe: Node3D = idle_scene.instantiate() as Node3D if idle_scene != null else null
		if probe != null:
			model.add_child(probe)
			var h: float = _height_of(model, probe)
			var s: float = height / h if h > 0.001 else 1.0
			_scale[it.type_id] = s
			model.scale = Vector3.ONE * s
			model.set_meta("facing_deg", float(def.get("facing_deg", 0.0)))
			model.remove_child(probe)
			probe.free()
			data["pose_mode"] = true
			ok = true
	if ok:
		var poses: Dictionary = def.get("poses", {})
		for pose: String in poses:
			var scene: PackedScene = _scene(String(poses[pose]))
			var node: Node3D = scene.instantiate() as Node3D if scene != null else null
			if node != null:
				node.name = "Pose_%s" % pose
				node.visible = false
				model.add_child(node)
				(data["poses"] as Dictionary)[StringName(pose)] = node
		unit.add_child(model)
	else:
		model.free()
		var capsule := MeshInstance3D.new()
		capsule.name = "Capsule"
		var mesh := CapsuleMesh.new()
		mesh.height = FALLBACK_HEIGHT
		mesh.radius = CAPSULE_RADIUS
		capsule.mesh = mesh
		capsule.position = Vector3(0.0, FALLBACK_HEIGHT * 0.5, 0.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = UiPalette.SIGNAL_RED
		capsule.material_override = mat
		unit.add_child(capsule)
	add_child(unit)
	_units[it.id] = data
	_place(it, -1.0)


func _scene(path: String) -> PackedScene:
	if path == "":
		return null
	if not _scenes.has(path):
		_scenes[path] = load(path) as PackedScene if ResourceLoader.exists(path) else null
	return _scenes[path]


## y extent of every mesh under `root`, in the space of `model`.
func _height_of(model: Node3D, root: Node3D) -> float:
	var lo: float = INF
	var hi: float = -INF
	for found: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := found as MeshInstance3D
		var t: Transform3D = Transform3D.IDENTITY
		var cur: Node = mesh_node
		while cur != null and cur != model:
			if cur is Node3D:
				t = (cur as Node3D).transform * t
			cur = cur.get_parent()
		var box: AABB = t * mesh_node.get_aabb()
		lo = minf(lo, box.position.y)
		hi = maxf(hi, box.end.y)
	return hi - lo if hi > lo else 0.0


func _is_drawn(it: Intruder) -> bool:
	if not sight_check.is_valid():
		return true
	match it.mode:
		IntruderController.DOWNED, IntruderController.BOUND, IntruderController.CARRIED, IntruderController.CAPTIVE:
			return true
	return bool(sight_check.call(it))


func _place(it: Intruder, delta: float) -> void:
	var data: Dictionary = _units[it.id]
	var unit: Node3D = data["node"]
	unit.visible = _is_drawn(it)
	var target := Vector3(it.pos.x + 0.5, _floor_top, it.pos.y + 0.5)
	if delta < 0.0:
		unit.position = target
	else:
		unit.position = unit.position.lerp(target, 1.0 - exp(-SMOOTH_RATE * delta))
		data["age"] = float(data["age"]) + delta
	var last: Vector2 = data["last"]
	var moved: bool = last != Vector2.INF and it.pos.distance_to(last) > 0.001
	if moved:
		data["moved_at"] = float(data["age"])
		var step: Vector2 = it.pos - last
		data["yaw"] = atan2(step.x, step.y)
		if not data["have_yaw"]:
			data["have_yaw"] = true
			data["shown_yaw"] = data["yaw"]
	data["last"] = it.pos
	var model: Node3D = unit.get_node_or_null("Model") as Node3D
	if model == null:
		return
	if data["have_yaw"]:
		var shown: float = float(data["shown_yaw"])
		if delta >= 0.0:
			shown = lerp_angle(shown, float(data["yaw"]), 1.0 - exp(-12.0 * delta))
		data["shown_yaw"] = shown
		model.rotation.y = shown + deg_to_rad(float(model.get_meta("facing_deg", 0.0)))
	var walking: bool = float(data["age"]) - float(data["moved_at"]) < 0.25 and float(data["moved_at"]) >= 0.0
	_apply(it, data, walking)


## Static-pose intruders (no rig): shows one pose file at a time. Walking alternates walk_a and walk_b.
func _apply_static(data: Dictionary, key: StringName, walking: bool) -> void:
	var poses: Dictionary = data["poses"]
	var want: StringName = &"idle"
	match key:
		&"sneak", &"walk":
			want = (&"walk_a" if int(float(data["age"]) / 0.25) % 2 == 0 else &"walk_b") if walking else &"idle"
		&"breach":
			want = &"strike"
		&"downed":
			want = &"downed"
		&"bound", &"captive":
			want = &"bound"
		&"carried":
			want = &"carried"
	if not poses.has(want):
		want = &"idle"
	data["pose"] = want
	for k: StringName in poses:
		(poses[k] as Node3D).visible = k == want


## Mode -> clip key (idle, walk, sneak, breach, downed, captive) or a static pose key.
func _apply(it: Intruder, data: Dictionary, walking: bool) -> void:
	var key: StringName = &"idle"
	match it.mode:
		IntruderController.ENTERING, IntruderController.EXPLORING:
			key = &"sneak" if walking else &"idle"
		IntruderController.LEAVING:
			key = &"walk" if walking else &"idle"
		IntruderController.FLEEING:
			key = &"flee" if walking else &"idle"
		IntruderController.BREACHING:
			key = &"breach"
		IntruderController.AT_GOAL:
			key = &"goal"
		IntruderController.DOWNED, IntruderController.DEAD:
			key = &"downed"
		IntruderController.BOUND:
			key = &"bound"
		IntruderController.CARRIED:
			key = &"carried"
		IntruderController.CAPTIVE:
			key = &"captive"
	data["pose"] = key
	var poses: Dictionary = data["poses"]
	if data.get("pose_mode", false):
		_apply_static(data, key, walking)
		return
	var rig: Node3D = data["rig"]
	var use_pose: bool = poses.has(key) and (key == &"bound" or key == &"carried")
	if rig != null:
		rig.visible = not use_pose
	for k: StringName in poses:
		(poses[k] as Node3D).visible = use_pose and k == key
	var player: AnimationPlayer = data["player"]
	if player == null or use_pose:
		return
	var clips: Dictionary = _model_def(it.type_id).get("clips", {})
	var clip_name: StringName = _clip_for(clips, key)
	if player.has_animation(clip_name) and data["clip"] != clip_name:
		player.play(clip_name, float(data.get("blend", 0.0)))
		data["clip"] = clip_name


## Clip for a mode key. Fallbacks: flee -> walk, bound/carried -> captive (rigs with static
## bound/carried poses), anything unmapped -> idle.
func _clip_for(clips: Dictionary, key: StringName) -> StringName:
	var k: String = String(key)
	if clips.has(k):
		return StringName(String(clips[k]))
	if key == &"flee" and clips.has("walk"):
		return StringName(String(clips["walk"]))
	if (key == &"bound" or key == &"carried") and clips.has("captive"):
		return StringName(String(clips["captive"]))
	return StringName(String(clips.get("idle", "idle")))
