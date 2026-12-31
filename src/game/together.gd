extends RefCounted
## What cooks put together on any counter: each thing laid onto another one, in any order. Once it is all there, it is made.
## Until then: {"t": "started", "of": what it will be, "n": how many, "in": what is there}.

const Config = preload("res://src/game/config.gd")
const Menu = preload("res://src/game/menu.gd")

const STARTED := "started"
## What is made -> the dishes it is for, what it takes, and what is said to who forgets the rest. Of what it takes, the first
## is the main thing. The number: how many helpings one of them is enough for, 0 = any amount is enough.
const JOINS := {
	"raw_fish": {"for": ["fish"], "of": {"fillets": 1, "eggs": 0, "breadcrumbs": 0}, "left": "Œufs et chapelure à ajouter"},
	"raw_cordon": {"for": ["cordon"], "of": {"raw_chicken": 1, "ham": 0, "cheese": 0, "breadcrumbs": 0}, "left": "Jambon, fromage et chapelure à ajouter"},
	"herb_chicken": {"for": ["chicken"], "of": {"raw_chicken": 1, "butter": 0, "herbs": 0}, "left": "Beurre et herbes à ajouter"},
	"cooked_beans": {"for": ["beans"], "of": {"plain_beans": 1, "butter": 0}, "left": "Beurre à ajouter"},
	"cooked_peas": {"for": ["peas"], "of": {"plain_peas": 1, "butter": 0}, "left": "Beurre à ajouter"},
	"cooked_broccoli": {"for": ["broccoli"], "of": {"plain_broccoli": 1, "butter": 0}, "left": "Beurre à ajouter"},
	"cooked_carrots": {"for": ["carrots"], "of": {"plain_carrots": 1, "butter": 0}, "left": "Beurre à ajouter"},
	"ragu": {"for": ["pasta"], "of": {"steaks": 2, "sauce": 0, "cut_onions": 0}, "left": "Sauce et oignons à ajouter", "fresh": true},
	"sauce": {"for": ["tomato_pasta"], "of": {"cut_tomatoes": 1, "cut_onions": 0}, "left": "Oignons à ajouter", "fresh": true},
	"carbo": {"for": ["carbonara"], "of": {"grilled_bacon": 2, "eggs": 0, "cream": 0}, "left": "Œufs et crème à ajouter"},
	"cucumbers": {"for": ["cucumbers"], "of": {"cut_cucumbers": 1, "lemons": 0, "cream": 0}, "left": "Citron et crème à ajouter"},
	"grated_carrots": {"for": ["grated_carrots"], "of": {"shredded_carrots": 1, "lemons": 0}, "left": "Citron à ajouter"},
	"crepes": {"for": ["crepes"], "of": {"plain_crepes": 1, "sugar": 0}, "left": "Sucre à ajouter"},
	"donuts": {"for": ["donuts"], "of": {"plain_donuts": 1, "sugar": 0}, "left": "Sucre à ajouter"},
	"raw_log": {"for": ["log"], "of": {"sponge": 1, "cream": 0, "chocolate": 0}, "left": "Crème et chocolat à ajouter"},
}
## What E does with each of them on the others.
const WORDS := {"cut_onions": "ajouter les oignons", "eggs": "ajouter les œufs", "breadcrumbs": "ajouter la chapelure", "ham": "ajouter le jambon", "cheese": "ajouter le fromage", "lemons": "ajouter le citron", "butter": "ajouter le beurre",
	"herbs": "ajouter les herbes", "sauce": "ajouter la sauce tomate", "cream": "ajouter la crème", "sugar": "ajouter le sucre", "chocolate": "ajouter le chocolat",
	"steaks": "ajouter les steaks", "grilled_bacon": "ajouter les lardons", "cut_tomatoes": "ajouter les tomates"}


## What is held; out of a crate, as much as one tray takes.
static func unpacked(hand):
	return {"t": hand.good, "n": mini(hand.n, Config.BATCH)} if hand != null and hand.t == "crate" else hand


static func parts(hand) -> Array:
	if hand == null:
		return []
	return hand.in if hand.t == STARTED else [hand.t]


## Both together, or {} when they don't go together today. `foods`: all that is served.
static func join(a, b, foods: Array) -> Dictionary:
	if a == null or b == null:
		return {}
	var there := parts(a) + parts(b)
	var made := _made_of(there, foods)
	if made == "" or there.size() < 2 or a.t == STARTED and a.of != made or b.t == STARTED and b.of != made:
		return {}
	var takes: Array = JOINS[made].of.keys()
	var n := mini(_enough_for(a, made), _enough_for(b, made))
	if there.size() < takes.size():
		return {"t": STARTED, "of": made, "n": n, "in": takes.filter(func(part): return part in there)}
	return {"t": made, "n": Menu.helpings(made, n, foods)}.merged({"fresh": true} if JOINS[made].has("fresh") else {})


## The one of today that takes all of these, each once ("" = none).
static func _made_of(things: Array, foods: Array) -> String:
	for made: String in JOINS:
		if things.all(func(thing): return JOINS[made].of.has(thing) and things.count(thing) == 1) and _is_for(made, foods):
			return made
	return ""


static func _is_for(made: String, foods: Array) -> bool:
	return JOINS[made].for.any(func(dish): return dish in foods)


static func _enough_for(hand: Dictionary, made: String) -> int:
	if hand.t == STARTED:
		return hand.n
	var each: int = JOINS[made].of[hand.t]
	return Config.BATCH if each == 0 else mini(Config.BATCH, hand.n * each)


## What this becomes once the rest is added, "" when it is of use as it is.
static func begins(hand, foods: Array) -> String:
	if hand == null:
		return ""
	if hand.t == STARTED:
		return hand.of
	if foods.any(func(food): return food != "" and Menu.FOODS[food].ready == hand.t):
		return ""
	for made: String in JOINS:
		if JOINS[made].of.keys()[0] == hand.t and _is_for(made, foods):
			return made
	return ""


## [ingredient, is it in?] for what lies on a counter, [] when nothing goes with it.
static func needs(hand: Dictionary, foods: Array) -> Array:
	var made := begins(hand, foods)
	return [] if made == "" else JOINS[made].of.keys().map(func(part): return [part, part in parts(hand)])


## For who brings it where it does not go yet.
static func left(hand, foods: Array) -> String:
	var made := begins(hand, foods)
	return "" if made == "" else JOINS[made].left


## What E does with `hand` on what lies there.
static func words(hand: Dictionary) -> String:
	return "E : " + WORDS.get(unpacked(hand).t, "mélanger")
