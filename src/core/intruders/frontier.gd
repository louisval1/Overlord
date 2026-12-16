class_name Frontier
extends RefCounted
## Cheapest-route search over the cells an intruder knows (M45-S05b). Pure
## logic over callbacks so it is unit-testable without a map:
##   walkable(cell) -> bool          known cell can be stood on
##   edge_cost(a, b) -> float        step cost, INF = cannot cross
##   enter_unknown(a, b) -> bool     an UNKNOWN cell may be entered across this
##                                   edge (a seen barrier); it is a terminal node
##   is_target(cell) -> bool         a cell the search may end on
## Unknown cells are otherwise unwalkable, so a route never passes through one.

const STEPS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]


## Cells from `from` to the cheapest target (inclusive), or [] if none. With a
## valid `bias` Callable(cell) -> float the whole reachable area is searched and
## the target with the lowest cost + bias wins (hint-guided exploration).
static func search(from: Vector2i, known: Dictionary, walkable: Callable, edge_cost: Callable,
		enter_unknown: Callable, is_target: Callable, bias: Callable = Callable()) -> Array[Vector2i]:
	var dist: Dictionary = {from: 0.0}
	var prev: Dictionary = {}
	var open: Array[Vector2i] = [from]
	var done: Dictionary = {}
	var best: Vector2i = GridMath.INVALID_CELL
	var best_score: float = INF
	while not open.is_empty():
		var bi: int = 0
		for i: int in open.size():
			if float(dist[open[i]]) < float(dist[open[bi]]):
				bi = i
		var cur: Vector2i = open[bi]
		open[bi] = open[open.size() - 1]
		open.pop_back()
		done[cur] = true
		if bool(is_target.call(cur)):
			if bias.is_null():
				return _rebuild(prev, cur, from)
			var score: float = float(dist[cur]) + float(bias.call(cur))
			if score < best_score:
				best_score = score
				best = cur
		if not known.has(cur):
			continue # unknown cells are terminal
		for step: Vector2i in STEPS:
			var nxt: Vector2i = cur + step
			if done.has(nxt):
				continue
			var cost: float = float(edge_cost.call(cur, nxt))
			if is_inf(cost):
				continue
			if known.has(nxt):
				if not bool(walkable.call(nxt)):
					continue
			elif not bool(enter_unknown.call(cur, nxt)):
				continue
			var nd: float = float(dist[cur]) + cost
			if not dist.has(nxt) or nd < float(dist[nxt]):
				dist[nxt] = nd
				prev[nxt] = cur
				if not open.has(nxt):
					open.append(nxt)
	if best == GridMath.INVALID_CELL:
		return [] as Array[Vector2i]
	return _rebuild(prev, best, from)


static func _rebuild(prev: Dictionary, end: Vector2i, from: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = [end]
	var cur: Vector2i = end
	while cur != from:
		cur = prev[cur]
		out.push_front(cur)
	return out
