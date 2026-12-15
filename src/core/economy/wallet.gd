class_name Wallet
extends RefCounted
## The player's funds. Pure data (no nodes). Spending can never take the
## balance below zero. Start funds come from assets/data/economy.json.

## Emitted after the balance changed.
signal funds_changed(funds: int)

## Current balance (never negative).
var funds: int = 0


## Creates a wallet with a starting balance (clamped to zero or more).
func _init(start_funds: int = 0) -> void:
	funds = maxi(start_funds, 0)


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
