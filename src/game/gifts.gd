extends RefCounted
## What each new day brings once it has a star: a recipe, something to wear or furniture, always on the same days of the week.
## The recipes and the furniture are the canteen's; what cooks wear is each player's own (settings.gd).

const Config = preload("res://src/game/config.gd")
const CookLook = preload("res://src/game/cook_look.gd")
const Menu = preload("res://src/game/menu.gd")

## The dishes that are not known at first, and which of the MACHINES they take. The Christmas log needs none, but comes last.
const RECIPES := {
	"lentils": [], "crepes": [], "egg_mayo": [], "pasta": [], "mousse": [], "couscous": [], "carbonara": [], "chili": [],
	"burger": ["cutter", "peeler", "fryer"], "cordon": ["fryer"], "donuts": ["fryer"], "ratatouille": ["cutter"], "tomato_salad": ["cutter"], "compote": ["peeler"], "beef_carrots": ["peeler"], "soup": ["peeler"],
	"pizza": ["cutter", "oven"], "croque": ["cutter", "oven"], "lasagna": ["oven"], "tart": ["cutter", "oven"], "quiche": ["cutter", "oven"], "tartiflette": ["peeler", "oven"],
	"hachis": ["cutter", "peeler", "oven"], "galette": ["oven"], "curry": ["oven"], "dauphinois": ["peeler", "oven"], "paella": ["oven"], "log": ["oven"],
}
## [what, which one], in the order they come.
const CLOTHES := [["outfit", 1], ["hat", 5], ["outfit", 2], ["hat", 6], ["outfit", 5], ["hat", 8], ["outfit", 14], ["outfit", 4], ["hat", 7],
	["outfit", 16], ["outfit", 6], ["outfit", 17], ["outfit", 3], ["outfit", 15], ["outfit", 13], ["outfit", 11], ["outfit", 12]]
## "tables": those that were not chosen on the first day, in order.
const FURNITURE := [["decor", "ficus"], ["decor", "drawings"], ["tables", 0], ["decor", "lamp"], ["decor", "books"],
	["tables", 1], ["decor", "rug"], ["decor", "lamps_enamel"], ["tables", 2], ["decor", "map"], ["decor", "aquarium"]]
## What the days brought when there were no recipes among them, for the saves of that time.
const BEFORE := [
	["decor", "ficus"], ["outfit", 1], ["decor", "drawings"], ["hat", 5], ["tables", 0],
	["outfit", 2], ["decor", "lamp"], ["hat", 6], ["rail", 1], ["outfit", 5],
	["decor", "books"], ["hat", 8], ["decor", "rug"], ["outfit", 4], ["decor", "lamps_enamel"],
	["hat", 7], ["decor", "map"], ["outfit", 6], ["decor", "aquarium"], ["outfit", 3],
]
## What comes from Monday to Friday: a French dish, clothes, a dish from elsewhere, furniture, a dessert or a starter…
const WEEK := ["dish", "clothes", "abroad", "furniture", "sweet"]
const INSTEAD := ["clothes", "furniture", "dish", "sweet"]  # …and once none is left. Dishes from elsewhere wait for a Wednesday
const TO_WEAR := ["hat", "outfit"]
const TABLES := ["Bancs en bois", "Chaises d'école", "Tabourets ronds", "Bancs colorés"]  # the first styles of woodwork.gd, the others come along with one of these


## What a day brings the first time it is won, for the next one, with the MACHINES of that one, the last to come at the end (`owned`). When
## nothing is left of its kind, one of another kind. Empty when there is nothing at all.
static func next(progress: RefCounted, level: int, owned: Array) -> Array:
	var kind: String = WEEK[(level + 1) % Config.DAYS.size()]
	for each: String in [kind] + INSTEAD:
		var some := _left(progress, each, owned, level + 1)
		if not some.is_empty():
			return some[0]
	return []


## `tomorrow`: the day it is for. Desserts and starters are not served in the first weeks.
static func _left(progress: RefCounted, kind: String, owned: Array, tomorrow: int) -> Array:
	if kind in ["clothes", "furniture"]:
		return (CLOTHES if kind == "clothes" else FURNITURE).filter(func(gift): return not has(progress, gift))
	var dishes := RECIPES.keys().filter(func(dish): return not dish in progress.recipes and can_make(dish, owned))
	match kind:
		"abroad":
			dishes = Menu.ABROAD.filter(func(dish): return dish in dishes)
		"sweet":
			dishes = dishes.filter(func(dish): return dish in Menu.DESSERTS and tomorrow >= Config.DESSERTS_FROM or dish in Menu.STARTERS and tomorrow >= Config.STARTERS_FROM)
		_:
			dishes = dishes.filter(func(dish): return not dish in Menu.ABROAD + Menu.DESSERTS + Menu.STARTERS)
	for machine: String in owned.slice(-1) if kind != "abroad" else []:  # for the last machine first
		var its := dishes.filter(func(dish): return machine in RECIPES[dish])
		if not its.is_empty():
			dishes = its
	return dishes.map(func(dish): return ["recipe", dish])


## Of those above.
static func can_make(dish: String, owned: Array) -> bool:
	return RECIPES[dish].all(func(kind): return kind in owned)


static func name_of(gift: Array) -> String:
	match gift[0]:
		"recipe":
			return Menu.FOODS[gift[1]].menu
		"decor":
			return Config.DECOR[gift[1]].name
		"tables":
			return TABLES[gift[1]]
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
	return out.map(func(gift): return other_tables(gift, first))


## Which style that gift is, when the canteen began with `first`.
static func other_tables(gift: Array, first: int) -> Array:
	return ["tables", range(TABLES.size()).filter(func(style): return style != first)[gift[1]]] if gift[0] == "tables" else gift
