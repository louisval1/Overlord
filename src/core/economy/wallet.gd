class_name Wallet
extends RefCounted
## The player's funds. Pure data (no nodes). Spending can never take the
## balance below zero. Start funds come from assets/data/economy.json.

## Emitted after the balance changed.
signal funds_changed(funds: int)

## Emitted after the Supplies counter changed.
signal supplies_changed(supplies: int)

## Current balance (never negative).
var funds: int = 0
## Supplies counter (stub until M4: nothing consumes it yet; never negative).
var supplies: int = 0
## Supplies cap; credits above it are lost. -1 means no cap.
var supplies_cap: int = -1


## Creates a wallet with a starting balance (clamped to zero or more).
func _init(start_funds: int = 0, start_supplies: int = 0) -> void:
	funds = maxi(start_funds, 0)
	supplies = maxi(start_supplies, 0)


## Sets both balances outright (loading a save); signals fire so the HUD follows.
func restore(new_funds: int, new_supplies: int) -> void:
	funds = maxi(new_funds, 0)
	supplies = maxi(new_supplies, 0)
	funds_changed.emit(funds)
	supplies_changed.emit(supplies)


## True if the balance covers the amount.
func can_afford(amount: int) -> bool:
	return amount <= funds


## Deducts the amount. Returns false and changes nothing if it is negative
## or not affordable.
func spend(amount: int) -> bool:
	if amount < 0 or not can_afford(amount):
		return false
	if amount == 0:
		return true
	funds -= amount
	funds_changed.emit(funds)
	return true


## Adds the amount. Negative amounts are ignored.
func credit(amount: int) -> void:
	if amount <= 0:
		return
	funds += amount
	funds_changed.emit(funds)


## True if the Supplies counter covers the amount.
func can_afford_supplies(amount: int) -> bool:
	return amount <= supplies


## Deducts Supplies. Returns false and changes nothing if negative or short.
func spend_supplies(amount: int) -> bool:
	if amount < 0 or not can_afford_supplies(amount):
		return false
	if amount == 0:
		return true
	supplies -= amount
	supplies_changed.emit(supplies)
	return true


## Sets the Supplies cap (negative = none) and clamps current Supplies to it.
func set_supplies_cap(cap: int) -> void:
	var changed: bool = cap != supplies_cap
	supplies_cap = maxi(cap, -1)
	if supplies_cap >= 0 and supplies > supplies_cap:
		supplies = supplies_cap
		changed = true
	if changed:
		supplies_changed.emit(supplies)


## Adds Supplies, clamped to the cap (the excess is lost). Non-positive
## amounts are ignored.
func credit_supplies(amount: int) -> void:
	if amount <= 0:
		return
	var new_supplies: int = supplies + amount
	if supplies_cap >= 0:
		new_supplies = mini(new_supplies, supplies_cap)
	if new_supplies == supplies:
		return
	supplies = new_supplies
	supplies_changed.emit(supplies)
