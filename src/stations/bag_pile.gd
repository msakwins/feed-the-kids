extends "res://src/stations/station.gd"
## Paper bags on the counter, on picnic days: some kids want their meal in one, and leave with it. There are always enough.

const LunchBag = preload("res://src/art/lunch_bag.gd")

const SHOWN := 9


func used_today() -> bool:
	return game.service.is_picnic()


func prompt(hand) -> String:
	if hand == null:
		return "E : prendre un sac"
	return "E : remettre le sac" if _is_unused(hand) else ""


func _use(peer: int, hand) -> void:
	if hand == null:
		game.hands.give(peer, Items.new_bag())
	elif _is_unused(hand):
		game.hands.empty(peer)


func _is_unused(hand) -> bool:
	return Items.is_type(hand, "bag") and hand.on.is_empty()


func _build() -> void:
	Shapes.shadow(self, Vector2(0.2, 0.27), Vector3(0, -top + 0.002, 0), 0.05, 0.4)
	LunchBag.pile(self, Vector3(0, -top, 0), SHOWN)
