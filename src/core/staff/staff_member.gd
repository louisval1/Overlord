class_name StaffMember
extends RefCounted
## One hired person (M3 spec 4.1). Plain data; no node holds the truth.

const IDLE: StringName = &"idle"
const WALKING: StringName = &"walking"
const WORKING: StringName = &"working"
## job_id value when no job is held (matches Job ids starting at 1).
## Walking to a Kitchen or Bunks (M4-S08), eating, or sleeping.
const SEEKING: StringName = &"seeking"
const EATING: StringName = &"eating"
const SLEEPING: StringName = &"sleeping"
## On a break at the Crown and Rat.
const UNWINDING: StringName = &"unwinding"
const NO_JOB: int = -1

var id: int = 0
var name: String = ""
var role: StringName = &""
var cell: Vector2i = Vector2i.ZERO
## Multiplies work speed.
var skill: float = 1.0
## One of IDLE, WALKING, WORKING.
var state: StringName = IDLE
var job_id: int = NO_JOB
## Wage owed from missed paydays (M4 spec 3).
var owed: int = 0
## Consecutive paydays missed.
var days_late: int = 0
## Food need, 0..max (M4 spec 6).
var food: float = 100.0
## Rest need, 0..max.
var rest: float = 100.0
## True while sleeping (Rest does not decay).
var asleep: bool = false
## Loyalty 0..100 (M4 spec 7).
var loyalty: int = 50
## Sticky flag set when Loyalty fell below the informer threshold.
var informer: bool = false
## Recreation need, 0..max (design/recreation.md section 1). Stays at max while
## needs.recreation_enabled is false.
var recreation: float = 100.0
## Daily Loyalty flags (design/gate-tuning.md F, recreation.md section 2).
## Set by NeedSeeking, read and cleared by Loyalty at the day change.
var slept_in_place_today: bool = false
var meal_failed_today: bool = false
var no_unwind_today: bool = false
var social_today: bool = false
## Extra Fight from Rat Pit bouts (design/recreation.md 4.2); added to the role's Fight in rolls.
var pit_fight: int = 0
## Tick until which the member is Bruised (-Grit); 0 = not bruised. Set by the Pit (GT-18).
var bruised_until_tick: int = 0
