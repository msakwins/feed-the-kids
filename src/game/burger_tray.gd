extends RefCounted
## A tray of burgers being made: {"t": "burger_tray", "n": how many have it all, "in": what is there, "got": how much of each}.
## It is made on any counter, in any order: each thing put onto another one makes the tray.
## Once everything is there, someone closes them. There is no cheese before the machine that grates it.

const Burger = preload("res://src/art/burger.gd")
const Config = preload("res://src/game/config.gd")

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


## How much of each there is.
static func amounts(hand) -> Dictionary:
	var out := {}
	for part: String in parts(hand):
		out[part] = hand.get("got", {}).get(part, hand.n)
	return out


static func most(hand) -> int:
	return maxi(hand.n, amounts(hand).values().reduce(maxi, 0))


## Both together, or {} when they don't go together. What was short is completed later: 4 steaks, then 4 more.
static func join(a, b) -> Dictionary:
	var got := amounts(a)
	var more := amounts(b)
	if got.is_empty() or more.is_empty() or more.keys().any(func(part): return got.get(part, 0) >= Config.BATCH):
		return {}
	for part: String in more:
		got[part] = mini(Config.BATCH, got[part] + more[part]) if got.has(part) else more[part]
	if got.size() < 2:
		return {}
	return {"t": "burger_tray", "n": got.values().min(), "in": PARTS.keys().filter(func(part): return got.has(part)), "got": got}


## What E does with `hand` on what lies there.
static func words(hand: Dictionary, there: Dictionary) -> String:
	var n: int = hand.n + (amounts(there).get(hand.t, 0) if there.has("t") else 0)
	var wanted: int = most(there) if there.has("t") else there.n
	return "E : " + PARTS.get(hand.t, "réunir les burgers") + (" · %d / %d" % [n, wanted] if n < wanted else "")


static func words_to_close(tray: Dictionary) -> String:
	return "E : fermer les burgers" + (" · %d / %d" % [tray.n, most(tray)] if tray.n < most(tray) else "")


## [ingredient, is it in?]
static func needs(hand: Dictionary) -> Array:
	var there := amounts(hand)
	return all().map(func(part): return [part, there.get(part, 0) >= most(hand)])
