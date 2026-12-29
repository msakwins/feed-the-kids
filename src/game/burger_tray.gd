extends RefCounted
## A tray of burgers being made: {"t": "burger_tray", "n": how many, "in": what is there}.
## It is made on any counter, in any order: each thing put onto another one makes the tray.
## Once everything is there, someone closes them. There is no cheese before the machine that grates it.

const Burger = preload("res://src/art/burger.gd")

const PARTS := {"buns": "poser les pains", "steaks": "poser les steaks", "grated_cheese": "mettre le fromage", "salad": "ajouter la salade", "cut_tomatoes": "ajouter les tomates"}


static var with_cheese := true:  # today
	set(value):
		with_cheese = value
		Burger.with_cheese = value


## Everything a burger takes today.
static func all() -> Array:
	return PARTS.keys().filter(func(part): return with_cheese or part != "grated_cheese")


## What of the burgers this is, [] = nothing.
static func parts(hand) -> Array:
	if hand == null:
		return []
	return hand.in if hand.t == "burger_tray" else [hand.t] if PARTS.has(hand.t) else []


static func is_full(hand) -> bool:
	return hand != null and hand.t == "burger_tray" and all().all(func(part): return part in hand.in)


## Both together, or {} when they don't go together.
static func join(a, b) -> Dictionary:
	var there := parts(a)
	var more := parts(b)
	if there.is_empty() or more.is_empty() or more.any(func(part): return part in there):
		return {}
	return {"t": "burger_tray", "n": mini(a.n, b.n), "in": PARTS.keys().filter(func(part): return part in there or part in more)}


## What E does with `hand` on what lies there.
static func words(hand: Dictionary, there: Dictionary) -> String:
	var less := " · %d / %d" % [hand.n, there.n] if hand.n < there.n else ""
	return "E : " + PARTS.get(hand.t, "réunir les burgers") + less


## [ingredient, is it in?]
static func needs(hand: Dictionary) -> Array:
	var there := parts(hand)
	return all().map(func(part): return [part, part in there])
