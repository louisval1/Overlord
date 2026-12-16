class_name MainDragHelper
extends RefCounted
## Picks a screen-space dig drag over real rock, from the cells' world positions, so the tests
## do not depend on where the camera starts. Returns {start, finish} (Vector2 screen points),
## or {} when no rock rectangle is on screen.


static func rock_drag(main: Node) -> Dictionary:
	var viewport: Viewport = main.get_viewport()
	var camera: Camera3D = viewport.get_camera_3d()
	# Keep clear of the HUD docks (left stack, right info panel) and the toolbar.
	var full: Rect2 = viewport.get_visible_rect()
	var visible := Rect2(full.position + Vector2(540.0, 200.0), full.size - Vector2(540.0 + 120.0, 200.0 + 220.0))
	var size: Vector2i = main._map.size()
	for x: int in range(16, 48):
		for y: int in range(0, 20):
			var a := Vector2i(x, y)
			var b := a + Vector2i(2, 1)
			if b.x >= size.x or b.y >= size.y:
				continue
			var start: Vector2 = camera.unproject_position(GridMath.cell_to_world(a, 0.0))
			var finish: Vector2 = camera.unproject_position(GridMath.cell_to_world(b, 0.0))
			if not (visible.has_point(start) and visible.has_point(finish)):
				continue
			var rect: Rect2i = CellRect.from_cells(main._cell_under_mouse(start), main._cell_under_mouse(finish), size)
			if DigRules.count_diggable(main._map, main._catalog, rect) >= 3:
				return {"start": start, "finish": finish}
	return {}
