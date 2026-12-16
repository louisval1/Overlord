class_name BarrierPaletteText
extends RefCounted
## Plain-words description of one wall or door tier for the barrier palette (M45-S03c).
## Numbers come from the BarrierCatalog; nothing is hardcoded here but the wording.

## One line each: cost, build time, strength, and the traits that matter.
static func lines(catalog: BarrierCatalog, kind: StringName, tier: StringName) -> Array[String]:
	var d: Dictionary = catalog.def(kind, tier)
	var out: Array[String] = []
	out.append("Cost: %d Coin, %d Supplies" % [catalog.cost_coin(kind, tier), catalog.cost_supplies(kind, tier)])
	out.append("Build time: %d s" % int(d.get("build_seconds", 0)))
	out.append("Strength: %d HP" % catalog.hp(kind, tier))
	if kind == &"door":
		var lock: int = int(d.get("lock_rating", 0))
		out.append("Lock: %s" % ("none" if lock <= 0 else "rating %d%s" % [lock, "" if bool(d.get("pickable", true)) else ", cannot be picked"]))
	out.append("Noise when bashed: %d tiles" % int(d.get("noise_bash_radius", 0)))
	out.append("Sealable: %s" % ("yes" if bool(d.get("sealable", false)) else "no"))
	var speed: float = catalog.crew_speed_mult(kind, tier)
	out.append("Crew move at %d%% speed through it" % int(round(speed * 100.0)))
	return out
