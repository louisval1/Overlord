class_name FurnitureBuildJobs
extends RefCounted
## Z3 (design/zones-and-furniture.md section 2, "Remove" and "Placing"): placing
## furniture posts one `build` job on the piece's first cell (work seconds =
## piece.build_seconds). The StaffController walks a Runner next to it, works the
## job (scaled by skill and Needs) and marks the piece built, firing
## FurnitureRegistry.furniture_built once. Removing the piece cancels its job,
## which frees the claiming Runner through JobBoard.job_cancelled.

var _board: JobBoard
var _registry: FurnitureRegistry
var _catalog: FurnitureCatalog


func _init(board: JobBoard, registry: FurnitureRegistry, catalog: FurnitureCatalog) -> void:
	_board = board
	_registry = registry
	_catalog = catalog
	registry.furniture_added.connect(_on_added)
	registry.furniture_removed.connect(_on_removed)


func _on_added(item: PlacedFurniture) -> void:
	if item.built:
		return
	var piece: FurniturePiece = _catalog.get_piece(item.piece_id)
	var seconds: float = piece.build_seconds if piece != null else 6.0
	_board.add(BuildJobs.TYPE_ID, item.origin, &"", seconds)


func _on_removed(item: PlacedFurniture) -> void:
	var job: Job = _board.active_job_at(item.origin)
	if job != null and job.type_id == BuildJobs.TYPE_ID:
		_board.cancel(job.id)
