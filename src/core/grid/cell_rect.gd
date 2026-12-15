class_name CellRect
extends RefCounted
## Cell rectangles for drag selections. Pure helper.


## Rectangle spanned by two corner cells: identical for any drag direction,
## inclusive of both corner cells, clamped to a map of map_size. The result
## has zero size if the corners lie entirely outside the map.
static func from_cells(a: Vector2i, b: Vector2i, map_size: Vector2i) -> Rect2i:
	var low := Vector2i(mini(a.x, b.x), mini(a.y, b.y))
	var high := Vector2i(maxi(a.x, b.x), maxi(a.y, b.y))
	var rect := Rect2i(low, high - low + Vector2i.ONE)
	return rect.intersection(Rect2i(Vector2i.ZERO, map_size))
