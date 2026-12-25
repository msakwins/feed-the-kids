extends RefCounted
## What each new day brings once it has a star: a recipe, the next day something to wear, then furniture, and so on.
## The recipes and the furniture are the canteen's; what cooks wear is each player's own (settings.gd).

const Config = preload("res://src/game/config.gd")
const CookLook = preload("res://src/game/cook_look.gd")
const Menu = preload("res://src/game/menu.gd")

## The dishes that are not known at first, and from which of the MACHINES on they can be made.
const RECIPES := {
	"burger": 0, "crepes": 0, "pasta": 1, "lentils": 1, "couscous": 1, "carbonara": 1, "chili": 1, "donuts": 2,
	"pizza": 4, "lasagna": 4, "hachis": 4, "galette": 4, "curry": 4, "dauphinois": 4, "paella": 4, "log": 4,
}
## [what, which one], in the order they come.
const CLOTHES := [["outfit", 1], ["hat", 5], ["outfit", 2], ["hat", 6], ["outfit", 5], ["hat", 8], ["outfit", 4], ["hat", 7], ["outfit", 6], ["outfit", 3]]
## "tables": those that were not chosen on the first day.
const FURNITURE := [["decor", "ficus"], ["decor", "drawings"], ["tables", 0], ["decor", "lamp"], ["rail", 1], ["decor", "books"],
	["decor", "rug"], ["decor", "lamps_enamel"], ["decor", "map"], ["decor", "aquarium"]]
## What the days brought when there were no recipes among them, for the saves of that time.
const BEFORE := [
	["decor", "ficus"], ["outfit", 1], ["decor", "drawings"], ["hat", 5], ["tables", 0],
	["outfit", 2], ["decor", "lamp"], ["hat", 6], ["rail", 1], ["outfit", 5],
	["decor", "books"], ["hat", 8], ["decor", "rug"], ["outfit", 4], ["decor", "lamps_enamel"],
	["hat", 7], ["decor", "map"], ["outfit", 6], ["decor", "aquarium"], ["outfit", 3],
]
const TO_WEAR := ["hat", "outfit"]
const TABLES := ["Bancs en bois", "Chaises d'école"]  # the styles of woodwork.gd
const RAILS := ["Ustensiles en cuivre", "Ustensiles émaillés", "Ustensiles en bois"]  # and of kitchenware.gd


## What a day brings the first time it is won, with the machines of the next one (`tier`). When nothing is left
## of its kind, one of the next kind. Empty when there is nothing at all.
static func next(progress: RefCounted, level: int, tier: int) -> Array:
	for i in 3:
		var some := _left(progress, (level + i) % 3, tier)
		if not some.is_empty():
			return some[0]
	return []


static func _left(progress: RefCounted, turn: int, tier: int) -> Array:
	if turn > 0:
		return [CLOTHES, FURNITURE][turn - 1].filter(func(gift): return not has(progress, gift))
	var dishes := RECIPES.keys().filter(func(dish): return not dish in progress.recipes and RECIPES[dish] <= tier)
	var newest: int = dishes.reduce(func(most, dish): return maxi(most, RECIPES[dish]), 0)
	return dishes.filter(func(dish): return RECIPES[dish] == newest).map(func(dish): return ["recipe", dish])  # for the last machine first


static func name_of(gift: Array) -> String:
	match gift[0]:
		"recipe":
			return Menu.FOODS[gift[1]].menu
		"decor":
			return Config.DECOR[gift[1]].name
		"tables":
			return TABLES[gift[1]]
		"rail":
			return RAILS[gift[1]]
	return CookLook.NAMES[gift[0]][gift[1]]


## Its name in assets/pictures. Recipes have an icon instead.
static func picture_of(gift: Array) -> String:
	return "%s_%s" % gift


static func to_wear(what: String, n: int) -> bool:
	return [what, n] in CLOTHES


static func has(progress: RefCounted, gift: Array) -> bool:
	return gift in progress.won


## The furniture that is still to come, for a canteen that began with a choice of tables: `first`.
static func locked(progress: RefCounted, first: int) -> Array:
	if first < 0:
		return []
	var out := FURNITURE.filter(func(gift): return not has(progress, gift))
	return out.map(func(gift): return ["tables", 1 - first] if gift[0] == "tables" else gift)
