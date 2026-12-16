class_name CaptureOrderHandler
extends AttackOrderHandler
## Capture order (M45-S08): same pursuit as Attack, but the finishing blow uses
## the `capture` source (90 percent Downed alive). Binding the Downed intruder
## is M45-S08b.


func _init(engagement: Engagement) -> void:
	super(engagement, &"capture")
