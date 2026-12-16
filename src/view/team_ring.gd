class_name TeamRing
extends RefCounted
## A flat unlit ring on the floor under a unit (design review, readability): teal for crew, red
## for intruders, so units never blend into the floor.

const INNER := 0.34
const OUTER := 0.44
const LIFT := 0.03


## A ring node of `color`, to add as a child of the unit's root node.
static func make(color: Color) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = INNER
	mesh.outer_radius = OUTER
	mesh.rings = 24
	mesh.ring_segments = 6
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	mesh.material = material
	var node := MeshInstance3D.new()
	node.name = "TeamRing"
	node.mesh = mesh
	node.position = Vector3(0.0, LIFT, 0.0)
	node.scale = Vector3(1.0, 0.15, 1.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
