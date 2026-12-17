extends SceneTree
## Renders the six style D units side by side at the game camera angle on a slate floor.
## Needs a rendering driver (not --headless):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x500 -s tools/render_unit_lineup.gd
## Writes production/qa/evidence/style-d-units/lineup.png

const OUT := "res://production/qa/evidence/style-d-units/lineup.png"
const UNITS: Array = [
	["runner", 1.6], ["lookout", 1.7], ["tinker", 1.7],
	["burglar", 1.6], ["spy", 1.8], ["watch", 1.85],
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1600, 520)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30, 30)
	floor_mesh.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("2A2F36")
	floor_mesh.material_override = mat
	vp.add_child(floor_mesh)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.6
	vp.add_child(cam)
	var basis := Basis.from_euler(Vector3(deg_to_rad(-35.264), deg_to_rad(45), 0))
	var centre := Vector3(0, 0.9, 0)
	cam.global_transform = Transform3D(basis, centre + basis.z * 20.0)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 0.9
	vp.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.55, 0.6)
	vp.add_child(env)
	var models: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/unit_models.json"))["roles"]
	var intr: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/intruders.json"))
	var x := -5.0
	for u: Array in UNITS:
		var path := "res://assets/models/units/style_d/%s.glb" % ("thug" if u[0] == "lookout" else u[0])
		var node := (load(path) as PackedScene).instantiate() as Node3D
		vp.add_child(node)
		node.position = Vector3(x * 0.7, 0, -x * 0.7)
		node.rotation_degrees.y = 180.0 + 45.0
		var ap := _find_player(node)
		if ap != null and ap.has_animation("idle"):
			ap.play("idle")
			ap.seek(0.4, true)
		x += 2.0
	for i in 6:
		await process_frame
	vp.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT))
	quit()


func _find_player(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var r := _find_player(c)
		if r != null:
			return r
	return null
