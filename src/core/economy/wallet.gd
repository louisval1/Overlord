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


## Creates a wallet with a starting balance (clamped to zero or more).
func _init(start_funds: int = 0, start_supplies: int = 0) -> void:
	funds = maxi(start_funds, 0)
	supplies = maxi(start_supplies, 0)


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


## Adds Supplies. Non-positive amounts are ignored.
func credit_supplies(amount: int) -> void:
	if amount <= 0:
		return
	supplies += amount
	supplies_changed.emit(supplies)
