extends SceneTree
## Renders a 128x128 transparent isometric thumbnail of every furniture piece in
## assets/data/furniture.json to assets/ui/furniture_thumbs/<piece_id>.png.
## Needs a rendering driver (not --headless):
##   xvfb-run -a godot --path . --rendering-method gl_compatibility --rendering-driver opengl3 -s tools/render_furniture_thumbs.gd
## Placeholder art: AR-049 asks for hand-made icons to replace these renders.

const OUT_DIR := "res://assets/ui/furniture_thumbs"
const SIZE := 128


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/furniture.json"))
	var pieces: Array[Dictionary] = []
	for zone: Variant in _zone_dicts(data):
		for p: Variant in (zone as Dictionary).get("pieces", []):
			pieces.append(p as Dictionary)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(SIZE, SIZE)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	viewport.add_child(camera)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, 30, 0)
	viewport.add_child(light)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	viewport.add_child(env)
	var done: int = 0
	for p: Dictionary in pieces:
		var scene := load(String(p.get("glb", ""))) as PackedScene
		if scene == null:
			push_error("no model for %s" % p.get("id"))
			continue
		var model := scene.instantiate() as Node3D
		viewport.add_child(model)
		var box: AABB = _bounds(model, Transform3D.IDENTITY)
		var centre: Vector3 = box.get_center()
		camera.size = maxf(box.get_longest_axis_size() * 1.45, 0.5)
		camera.rotation_degrees = Vector3(-35.264, 45, 0)
		camera.position = centre + camera.global_transform.basis.z * 10.0
		camera.position = centre + Basis.from_euler(Vector3(deg_to_rad(-35.264), deg_to_rad(45), 0)).z * 10.0
		await process_frame
		await process_frame
		await process_frame
		var image: Image = viewport.get_texture().get_image()
		image.save_png("%s/%s.png" % [OUT_DIR, p["id"]])
		done += 1
		viewport.remove_child(model)
		model.queue_free()
	print("thumbnails written: %d of %d" % [done, pieces.size()])
	quit()


func _zone_dicts(data: Dictionary) -> Array:
	var out: Array = []
	for v: Variant in data.values():
		if v is Dictionary and (v as Dictionary).has("pieces"):
			out.append(v)
		elif v is Dictionary:
			for w: Variant in (v as Dictionary).values():
				if w is Dictionary and (w as Dictionary).has("pieces"):
					out.append(w)
	return out


func _bounds(node: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first: bool = true
	var local: Transform3D = xf
	if node is Node3D:
		local = xf * (node as Node3D).transform
	if node is MeshInstance3D:
		out = local * (node as MeshInstance3D).get_aabb()
		first = false
	for c: Node in node.get_children():
		var b: AABB = _bounds(c, local)
		if b.size != Vector3.ZERO:
			out = b if first else out.merge(b)
			first = false
	return out
