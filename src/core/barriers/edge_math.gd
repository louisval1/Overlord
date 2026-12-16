class_name EdgeMath
extends RefCounted
## Cell-edge coordinates for the wall and door tools (design/walls-and-doors.md 5).
## An edge is Vector3i(x, y, o): o = 0 lies between cells (x, y) and (x + 1, y)
## (a line running along Y); o = 1 lies between (x, y) and (x, y + 1) (a line
## running along X). Pure statics, no nodes.

## "No edge" marker.
const NONE := Vector3i(-9999, -9999, -9999)


## First cell of an edge.
static func cell_a(e: Vector3i) -> Vector2i:
	return Vector2i(e.x, e.y)


## Second cell of an edge.
static func cell_b(e: Vector3i) -> Vector2i:
	return Vector2i(e.x + 1, e.y) if e.z == 0 else Vector2i(e.x, e.y + 1)


## Edge between two neighbouring cells, or NONE if they are not neighbours.
static func from_cells(a: Vector2i, b: Vector2i) -> Vector3i:
	var d: Vector2i = b - a
	if absi(d.x) + absi(d.y) != 1:
		return NONE
	var first: Vector2i = a if (d.x > 0 or d.y > 0) else b
	return Vector3i(first.x, first.y, 0 if d.x != 0 else 1)


## Nearest cell edge to the ground point (px, pz) in world metres.
## Returns {"edge": Vector3i, "dist": float} (dist in metres to that edge line).
static func nearest(px: float, pz: float) -> Dictionary:
	var cx: int = floori(px)
	var cy: int = floori(pz)
	var fx: float = px - float(cx)
	var fy: float = pz - float(cy)
	var best: Vector3i = Vector3i(cx - 1, cy, 0)
	var dist: float = fx
	if 1.0 - fx < dist:
		best = Vector3i(cx, cy, 0)
		dist = 1.0 - fx
	if fy < dist:
		best = Vector3i(cx, cy - 1, 1)
		dist = fy
	if 1.0 - fy < dist:
		best = Vector3i(cx, cy, 1)
		dist = 1.0 - fy
	return {"edge": best, "dist": dist}


## The straight line of edges from `from` to `to`, in the orientation of
## `from` (the other coordinate of `to` is ignored).
static func line(from: Vector3i, to: Vector3i) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	if from.z == 0:
		var lo: int = mini(from.y, to.y)
		var hi: int = maxi(from.y, to.y)
		for y: int in range(lo, hi + 1):
			out.append(Vector3i(from.x, y, 0))
	else:
		var lo2: int = mini(from.x, to.x)
		var hi2: int = maxi(from.x, to.x)
		for x: int in range(lo2, hi2 + 1):
			out.append(Vector3i(x, from.y, 1))
	return out


## The edge `step` places further along the line of `e`.
static func next_along(e: Vector3i, step: int) -> Vector3i:
	return Vector3i(e.x, e.y + step, 0) if e.z == 0 else Vector3i(e.x + step, e.y, 1)
