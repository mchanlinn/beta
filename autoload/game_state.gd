extends Node
## Runtime session state. Keep this small; gameplay systems own their own logic.

signal gold_changed(new_amount: int)
signal civilization_changed(civilization_id: String)

const STARTING_GOLD := 500

var gold: int = STARTING_GOLD:
	set(value):
		gold = maxi(0, value)
		gold_changed.emit(gold)

var active_civilization: String = "myanmar":
	set(value):
		active_civilization = value
		civilization_changed.emit(active_civilization)

func add_gold(amount: int) -> void:
	if amount > 0:
		gold += amount

func spend_gold(amount: int) -> bool:
	if amount <= 0 or gold < amount:
		return false
	gold -= amount
	return true

func reset_session() -> void:
	gold = STARTING_GOLD
	active_civilization = "myanmar"
