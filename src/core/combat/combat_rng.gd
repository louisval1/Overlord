class_name CombatRng
extends RefCounted
## Seeded dice for combat (design/m45 section 4). Inject one into
## CombatResolver; tests subclass or reseed it for determinism.

var _rng := RandomNumberGenerator.new()


func _init(seed_value: int = 1) -> void:
	_rng.seed = seed_value


## Re-seeds the generator.
func reseed(seed_value: int) -> void:
	_rng.seed = seed_value


## Uniform float in [0, 1).
func next_float() -> float:
	return _rng.randf()


## True with probability `percent` / 100.
func percent_roll(percent: float) -> bool:
	return next_float() * 100.0 < percent


## True with probability `p` (0..1).
func chance(p: float) -> bool:
	return next_float() < p
