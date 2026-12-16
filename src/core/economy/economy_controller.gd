class_name EconomyController
extends RefCounted
## Wires the SimClock to wages (day change), the hourly stub income and needs
## decay (every tick). Day-change order per spec section 8: wages first.

var _payroll: Payroll
var _needs: Needs
var _roster: StaffRoster
var _hour_ticks: int
var _last_hour: int = 0
var _clock: SimClock
var _loyalty: Loyalty
var _wallet: Wallet
var _hourly_coin: int = 0
var _fence_hours: Array[int] = []
var _fence_coin: int = 0
var _fence_text: String = ""
var _fence_ready: Callable = Callable()
var _fence_note: Callable = Callable()


## Binds the parts; hour length is ticks_per_day / 24.
func _init(payroll: Payroll, needs: Needs, roster: StaffRoster, clock: SimClock, ticks_per_day: int, loyalty: Loyalty = null,
		wallet: Wallet = null, hourly_coin: int = 0) -> void:
	_wallet = wallet
	_hourly_coin = hourly_coin
	_loyalty = loyalty
	_payroll = payroll
	_needs = needs
	_roster = roster
	_clock = clock
	_hour_ticks = maxi(ticks_per_day / 24, 1)
	_last_hour = clock.total_ticks() / _hour_ticks
	clock.tick.connect(_on_tick)
	clock.day_changed.connect(_on_day_changed)
	roster.member_hired.connect(_needs.reset)


## Pays `coin` at each of `hours` (0..23) when `ready` returns true, then calls `note(text)`.
func bind_fence_visits(hours: Array[int], coin: int, text: String, ready: Callable, note: Callable) -> void:
	_fence_hours = hours
	_fence_coin = coin
	_fence_text = text
	_fence_ready = ready
	_fence_note = note


func _on_tick(count: int) -> void:
	for member: StaffMember in _roster.members():
		_needs.tick(member, count, _clock.day())
	var hour: int = _clock.total_ticks() / _hour_ticks
	while _last_hour < hour:
		_last_hour += 1
		# TEMPORARY stub guild tithe (economy.json stub_coin_per_hour), guild tithe.
		if _wallet != null and _hourly_coin > 0:
			_wallet.credit(_hourly_coin)
		if _wallet != null and _fence_coin > 0 and (_last_hour % 24) in _fence_hours \
				and _fence_ready.is_valid() and bool(_fence_ready.call()):
			_wallet.credit(_fence_coin)
			if _fence_note.is_valid():
				_fence_note.call(_fence_text % _fence_coin)


func _on_day_changed(_day: int) -> void:
	_payroll.pay_day()
	if _loyalty != null:
		_loyalty.apply_day_all(_roster.members()) # after wages (spec 8)
