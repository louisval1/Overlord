class_name JobDesignation
extends RefCounted
## Turns designated cells (ToolController.designated payload) into jobs
## (M3 spec 4.3): one job per diggable cell, type from the tile kind via
## JobsConfig. Bedrock, floor and other non-diggable cells are skipped, as are
## kinds no job type covers and cells that already have an active job.


## Creates jobs for the cells. Returns the new jobs in input order.
static func designate(
	board: JobBoard, map: MapData, catalog: TileCatalog, config: JobsConfig, cells: Array[Vector2i]
) -> Array[Job]:
	var created: Array[Job] = []
	for cell: Vector2i in cells:
		if not DigRules.can_dig(map, catalog, cell):
			continue
		var kind: StringName = map.get_kind(cell)
		var type_id: StringName = config.type_for_kind(kind)
		if type_id == &"":
			continue
		var job: Job = board.add(type_id, cell, kind, config.work_seconds(kind))
		if job != null:
			created.append(job)
	return created
