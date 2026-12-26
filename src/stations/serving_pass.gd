extends "res://src/stations/station.gd"
## Where the front kid gets a plate, right or wrong. They keep their tray.
## A kid back for more holds out their own plate: cooks take it, and fill it again.

const Menu = preload("res://src/game/menu.gd")

const HIS_FIRST := "Son assiette d'abord"


func prompt(hand) -> String:
	var kid = game.kids.front()
	if kid == null:
		return ""
	if hand == null:
		return "E : prendre son assiette" if kid.keeps_plate else ""
	if not Items.is_type(hand, "plate"):
		return ""
	return HIS_FIRST if kid.keeps_plate else "E : donner l'assiette"


## Can the front kid take what is held, or give their plate? Then cooks can aim at the kid too.
func concerns(hand) -> bool:
	var kid = game.kids.front()
	return kid != null and (kid.keeps_plate if hand == null else Items.is_type(hand, "plate"))


## Over the other side of the counter: the kid pulls it from there.
func _spot(_now: Job) -> Vector3:
	return to_global(Vector3(0, 0.09, -0.27))


func _use(peer: int, hand) -> void:
	var kid = game.kids.front()
	if kid == null:
		return
	if hand == null:
		if kid.keeps_plate:
			kid.keeps_plate = false
			game.hands.give(peer, Items.new_plate())
	elif not Items.is_type(hand, "plate"):
		return
	elif kid.keeps_plate:
		tell(peer, HIS_FIRST)
	elif kid.glass_no == 0:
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
		tell(peer, "Assiette vide")
	else:
		tell(peer, "Mauvais plat · +%d %s" % [paid, Config.COIN])


func lands(now: Job, _item: HandView) -> Vector3:
	return _spot(now)
