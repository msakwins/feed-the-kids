extends "res://src/stations/station.gd"
## Where the front kid gets a plate, right or wrong. They keep their tray.
## A kid back for more holds out their own plate: cooks take it, and fill it again.

const Menu = preload("res://src/game/menu.gd")

const HIS_FIRST := "Son assiette d'abord"
const NOT_THAT := {"plate": "Dans un sac", "bag": "Dans une assiette"}


func prompt(hand) -> String:
	var kid = game.kids.front()
	if kid == null:
		return ""
	if hand == null:
		return "E : prendre son assiette" if kid.keeps_plate else ""
	if not Items.is_meal(hand):
		return ""
	return HIS_FIRST if kid.keeps_plate else NOT_THAT[hand.t] if not _suits(kid, hand) else "E : donner " + Items.describe(hand)


## Some want a bag instead of a plate.
func _suits(kid, hand: Dictionary) -> bool:
	return kid.wants_bag == Items.is_type(hand, "bag")


## Can the front kid take what is held, or give their plate? Then cooks can aim at the kid too.
func concerns(hand) -> bool:
	var kid = game.kids.front()
	return kid != null and (kid.keeps_plate if hand == null else Items.is_meal(hand))


func _use(peer: int, hand) -> void:
	var kid = game.kids.front()
	if kid == null:
		return
	if hand == null:
		if kid.keeps_plate:
			kid.keeps_plate = false
			game.hands.give(peer, Items.new_plate())
	elif not Items.is_meal(hand):
		return
	elif kid.keeps_plate:
		tell(peer, HIS_FIRST)
	elif not _suits(kid, hand):
		tell(peer, NOT_THAT[hand.t])
	elif kid.glass_no == 0 and not kid.wants_bag:
		tell(peer, "Pas de verre propre")
	elif kid.allergy in hand.on:
		kid.patience_left = maxf(0.0, kid.patience_left - Config.ALLERGY_ANGER)
		tell(peer, "Allergique · " + Menu.FOODS[kid.allergy].menu)
	else:
		game.hands.empty(peer)
		_give(peer, kid, hand.on)


func _give(peer: int, kid, foods: Array) -> void:
	var share: float = kid.how_right(foods)
	kid.receive_meal(foods)
	var paid: int = game.service.meal_served(kid, share)
	if share == 1.0:
		tell(peer, "+%d %s" % [paid, Config.COIN])
	elif foods.is_empty():
		tell(peer, "Sac vide" if kid.wants_bag else "Assiette vide")
	else:
		tell(peer, "Mauvais plat · +%d %s" % [paid, Config.COIN])
