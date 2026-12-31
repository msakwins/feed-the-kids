extends "res://src/stations/station.gd"
## Where the front kid gets a plate, right or wrong. They keep their tray.
## A kid back for more holds out their own plate: cooks take it and fill it again, or give
## them another one that is ready, and get theirs in return.

const Menu = preload("res://src/game/menu.gd")

const EMPTY := "Assiette vide"
const AROUND := Vector3(0.76, 0.3, 0.76)  # where it can be aimed at, more than what is seen
const FAR := 3.0
const NOT_THAT := {"plate": "Dans un sac", "bag": "Dans une assiette"}


func prompt(hand) -> String:
	var kid = game.kids.front()
	if kid == null:
		return ""
	if hand == null:
		return "E : prendre son assiette" if kid.keeps_plate else ""
	if not Items.is_meal(hand):
		return ""
	return NOT_THAT[hand.t] if not _suits(kid, hand) else EMPTY if kid.keeps_plate and hand.on.is_empty() else "E : donner " + Items.describe(hand)


## Some want a bag instead of a plate.
func _suits(kid, hand: Dictionary) -> bool:
	return kid.wants_bag == Items.is_type(hand, "bag")


## Can the front kid take what is held, or give their plate? Then cooks can aim at the kid too.
func concerns(hand) -> bool:
	return prompt(hand).begins_with("E : ") and (hand == null or not hand.on.is_empty())


## Do they look at the counter in front of the kid, or just over it?
func is_looked_at(eye: Vector3, way: Vector3) -> bool:
	var there := AABB(global_position - AROUND / 2.0 + Vector3(0, AROUND.y / 2.0, 0), AROUND)
	return eye.distance_to(global_position) < FAR and there.intersects_ray(eye, way) != null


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
	elif not _suits(kid, hand):
		tell(peer, NOT_THAT[hand.t])
	elif kid.keeps_plate and hand.on.is_empty():
		tell(peer, EMPTY)
	elif kid.glass_no == 0 and not kid.wants_bag:
		tell(peer, "Pas de verre propre")
	elif kid.allergy in hand.on:
		kid.patience_left = maxf(0.0, kid.patience_left - Config.ALLERGY_ANGER)
		tell(peer, "Allergique · " + Menu.FOODS[kid.allergy].menu)
	else:
		game.hands.empty(peer)
		if kid.keeps_plate:
			game.hands.give(peer, Items.new_plate())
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
