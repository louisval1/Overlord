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


## Binds the roster (who exists) and controller (where and what they do).
## `floor_top` is the walking surface height in metres.
func bind(roster: StaffRoster, staff: StaffController, floor_top: float, warn_below: int = 0, icon_text: String = "!") -> void:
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
	for member: StaffMember in _roster.members():
		var icon: Label3D = (_capsules[member.id] as Node3D).get_node("LoyaltyIcon")
		icon.visible = member.loyalty < _warn_below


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
	icon.position = Vector3(0.0, HEIGHT * 0.5 + 0.4, 0.0)
	icon.visible = false
	capsule.add_child(icon)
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
