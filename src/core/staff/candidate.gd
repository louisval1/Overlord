class_name Candidate
extends RefCounted
## One person on offer in the recruitment pool (M3 spec 4.2).

var id: int = 0
var name: String = ""
## Rolled once, rounded to 2 decimals.
var skill: float = 1.0
## Live roles this person can be hired as (set by the pool; M45-S01b).
var roles: Array[StringName] = []
