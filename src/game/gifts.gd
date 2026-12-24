extends RefCounted
## What each new day brings once it has a star: furniture for the canteen one day, something to wear the next.
## The furniture is the canteen's; what cooks wear is each player's own (settings.gd).

const Config = preload("res://src/game/config.gd")
const CookLook = preload("res://src/game/cook_look.gd")

## [what, which one]. "tables": those that were not chosen on the first day.
const DAYS := [
	["decor", "ficus"], ["outfit", 1], ["decor", "drawings"], ["hat", 5], ["tables", 0],
	["outfit", 2], ["decor", "lamp"], ["hat", 6], ["rail", 1], ["outfit", 5],
	["decor", "books"], ["hat", 8], ["decor", "rug"], ["outfit", 4], ["decor", "lamps_enamel"],
	["hat", 7], ["decor", "map"], ["outfit", 6], ["decor", "aquarium"], ["outfit", 3],
]
const TO_WEAR := ["hat", "outfit"]
const TABLES := ["Bancs en bois", "Chaises d'école"]  # the styles of woodwork.gd
const RAILS := ["Ustensiles en cuivre", "Ustensiles émaillés", "Ustensiles en bois"]  # and of kitchenware.gd


## Empty when there is none.
static func of_day(level: int) -> Array:
	return DAYS[level] if level < DAYS.size() else []


static func name_of(gift: Array) -> String:
	match gift[0]:
		"decor":
			return Config.DECOR[gift[1]].name
		"tables":
			return TABLES[gift[1]]
		"rail":
			return RAILS[gift[1]]
	return CookLook.NAMES[gift[0]][gift[1]]


## Its name in assets/pictures.
static func picture_of(gift: Array) -> String:
	return "%s_%s" % gift


static func to_wear(what: String, n: int) -> bool:
	return what in TO_WEAR and [what, n] in DAYS


## Has one of the days that were won brought it?
static func has(progress: RefCounted, gift: Array) -> bool:
	return progress.best.get(DAYS.find(gift), 0) > 0


## The furniture that is still to come, for a canteen that began with a choice of tables: `first`.
static func locked(progress: RefCounted, first: int) -> Array:
	if first < 0:
		return []
	var out := DAYS.filter(func(gift): return not gift[0] in TO_WEAR and not has(progress, gift))
	return out.map(func(gift): return ["tables", 1 - first] if gift[0] == "tables" else gift)
