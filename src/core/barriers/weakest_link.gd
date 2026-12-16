class_name WeakestLink
extends RefCounted
## Names the weakest barrier on an intruder route (M45-S03c). Pure logic: it reads the route
## IntruderRoute.plan returned and prices each barrier with BreachResolver; it changes nothing.
## "Weakest" is the barrier the intruder gets through fastest, so strengthening anything else
## on the route would not help.

## Weakest of the barrier ids a route must breach, in plain data:
## {found, id, kind, tier, seconds}. `found` is false for an empty route.
static func of_route(ids: Array, registry: BarrierRegistry, resolver: BreachResolver, type_id: StringName) -> Dictionary:
	var out: Dictionary = {"found": false, "id": -1, "kind": &"", "tier": &"", "seconds": 0.0}
	var best: float = INF
	for raw: Variant in ids:
		var rec: BarrierRecord = registry.get_record(int(raw))
		if rec == null:
			continue
		var p: Dictionary = resolver.price(type_id, rec)
		if bool(p["free"]):
			continue
		var seconds: float = float(p["seconds"]) if bool(p["ok"]) else INF
		if seconds < best:
			best = seconds
			out["found"] = true
			out["id"] = rec.id
			out["kind"] = rec.kind
			out["tier"] = rec.tier
			out["seconds"] = seconds
	return out


## One line for the player, or "" when the route has no barrier to name.
## `names` maps a tier id to its display name (hud.json); an unknown tier shows its id.
static func warning_text(link: Dictionary, names: Dictionary, template: String) -> String:
	if not bool(link.get("found", false)):
		return ""
	var tier_name: String = String(names.get(String(link["tier"]), String(link["tier"]).replace("_", " ").to_lower()))
	return template % [tier_name, String(link["kind"]), int(round(float(link["seconds"])))]
