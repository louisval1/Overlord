class_name DesignationOverlay
extends Node3D
## Translucent cell markers on every open or claimed job (M3-S08): amber, or
## red-tinted when the controller found the job unreachable. One MultiMesh for
## all markers (instance data is swapped, never one node per cell), updated
## incrementally from job board signals. Never takes mouse input.

## Marker footprint and thickness in metres.
const SIZE_XZ: float = 0.9
const THICKNESS: float = 0.04
const ALPHA: float = 0.55
## Lift above the rock top to avoid z-fighting.
const LIFT: float = 0.06
const START_CAPACITY: int = 64

var _board: JobBoard
var _staff: StaffController
var _map: MapData
var _catalog: TileCatalog
var _multimesh: MultiMesh
var _instance: MultiMeshInstance3D
var _cells: Array[Vector2i] = [] # slot -> cell
var _job_ids: Array[int] = [] # slot -> job id
var _slot_of_job: Dictionary = {} # job id -> slot
var _capacity: int = 0


## Binds the job board, controller (for unreachable info), map and catalog.
## Existing active jobs are drawn at once.
func bind(board: JobBoard, staff: StaffController, map: MapData, catalog: TileCatalog) -> void:
	_board = board
	_staff = staff
	_map = map
	_catalog = catalog
	var mesh := BoxMesh.new()
	mesh.size = Vector3(SIZE_XZ, THICKNESS, SIZE_XZ)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	mesh.material = material
	_multimesh = MultiMesh.new()
	_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_multimesh.use_colors = true
	_multimesh.mesh = mesh
	_multimesh.instance_count = 0
	_instance = MultiMeshInstance3D.new()
	_instance.name = "Markers"
	_instance.multimesh = _multimesh
	add_child(_instance)
	_grow(START_CAPACITY)
	board.job_added.connect(_on_job_added)
	board.job_completed.connect(_on_job_removed)
	board.job_cancelled.connect(_on_job_cancelled)
	staff.unreachable_marked.connect(_on_unreachable_marked)
	staff.unreachable_reset.connect(_recolour_all)
	for status: StringName in [Job.OPEN, Job.CLAIMED]:
		for job: Job in board.with_status(status):
			_add(job)


## Number of markers showing (open + claimed jobs).
func marker_count() -> int:
	return _cells.size()


## True if a marker is showing on the cell.
func has_marker_at(cell: Vector2i) -> bool:
	return _cells.has(cell)


## Marker colour on a cell (alpha included), or transparent if none.
func marker_color_at(cell: Vector2i) -> Color:
	var slot: int = _cells.find(cell)
	# Derived from job state, not read back from the MultiMesh buffer (the
	# headless dummy renderer does not store instance colours).
	return _color_for(_job_ids[slot]) if slot >= 0 else Color(0, 0, 0, 0)


## Number of MultiMeshInstance3D / MeshInstance3D children (for tests: stays 1).
func node_count() -> int:
	return get_child_count()


func _on_job_added(job: Job) -> void:
	_add(job)


func _on_job_removed(job: Job) -> void:
	_remove(job.id)


func _on_job_cancelled(job: Job, _freed_worker: int) -> void:
	_remove(job.id)


func _on_unreachable_marked(job_id: int) -> void:
	var slot: int = _slot_of_job.get(job_id, -1)
	if slot >= 0:
		_multimesh.set_instance_color(slot, _color_for(job_id))


func _recolour_all() -> void:
	for slot: int in _job_ids.size():
		_multimesh.set_instance_color(slot, _color_for(_job_ids[slot]))


func _add(job: Job) -> void:
	if _slot_of_job.has(job.id):
		return
	if _cells.size() >= _capacity:
		_grow(_capacity * 2)
	var slot: int = _cells.size()
	_cells.append(job.cell)
	_job_ids.append(job.id)
	_slot_of_job[job.id] = slot
	_write(slot)
	_multimesh.visible_instance_count = _cells.size()


## Swap-remove: the last marker fills the freed slot, so no gaps and no rebuild.
func _remove(job_id: int) -> void:
	var slot: int = _slot_of_job.get(job_id, -1)
	if slot < 0:
		return
	var last: int = _cells.size() - 1
	_slot_of_job.erase(job_id)
	if slot != last:
		_cells[slot] = _cells[last]
		_job_ids[slot] = _job_ids[last]
		_slot_of_job[_job_ids[slot]] = slot
	_cells.remove_at(last)
	_job_ids.remove_at(last)
	if slot != last:
		_write(slot)
	_multimesh.visible_instance_count = _cells.size()


func _write(slot: int) -> void:
	var cell: Vector2i = _cells[slot]
	var top: float = _catalog.height_of(_map.get_kind(cell))
	var origin: Vector3 = GridMath.cell_to_world(cell, top + LIFT)
	_multimesh.set_instance_transform(slot, Transform3D(Basis.IDENTITY, origin))
	_multimesh.set_instance_color(slot, _color_for(_job_ids[slot]))


func _color_for(job_id: int) -> Color:
	return Color(UiPalette.SIGNAL_RED if _staff.is_unreachable(job_id) else UiPalette.AMBER, ALPHA)


## Growing reallocates the MultiMesh buffer, so every live slot is rewritten.
func _grow(capacity: int) -> void:
	_capacity = capacity
	_multimesh.instance_count = capacity
	_multimesh.visible_instance_count = _cells.size()
	for slot: int in _cells.size():
		_write(slot)
