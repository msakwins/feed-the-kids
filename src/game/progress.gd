extends RefCounted
## The best stars for each day played, the machines they brought and the savings, kept on this computer, in one of three saves.
## One that is erased stays next to them until the next time, in case it was a mistake.

const Config = preload("res://src/game/config.gd")
const Steps = preload("res://src/game/steps.gd")
const Gifts = preload("res://src/game/gifts.gd")

const SLOTS := [1, 2, 3]
const SECTION := "days"
const BEFORE := "avant"
const LONG_AGO := -9  # no day comes after that one

var slot := 1  # which of the saves
var best := {}  # level -> stars
var savings := 0  # what the days earned, for the shop
var owned := []  # those of Config.MACHINES that came, in that order
var coming := ""  # the one that was unlocked, which is on its way
var has_dishwasher := false  # it is kept with the kitchen (layout.gd)
var known := []  # the dishes made so far
var won := []  # the clothes and the furniture the days brought, see gifts.gd
var recipes := {}  # dish -> the day that brought it
var given := []  # the decor of those that was put in the shop
var difficulty := Config.NORMAL  # a number in Config.DIFFICULTIES
var stock := {}  # good -> helpings left from the last day
var shelves := []  # which food was on each place of the stock room's shelves, "" = none (pantry.gd)


func _init(of_slot := 1) -> void:
	slot = of_slot
	var cfg := ConfigFile.new()
	if cfg.load(path("cantine", slot)) != OK:
		return
	savings = cfg.get_value("money", "savings", 0)
	difficulty = clampi(cfg.get_value("kitchen", "difficulty", Config.NORMAL), 0, Config.DIFFICULTIES.size() - 1)
	stock = cfg.get_value("kitchen", "stock", {})
	shelves = cfg.get_value("kitchen", "shelves", [])
	won = cfg.get_value("kitchen", "won", [])
	recipes = cfg.get_value("kitchen", "recipes", {})
	given = cfg.get_value("kitchen", "given", [])
	for key in cfg.get_section_keys(SECTION) if cfg.has_section(SECTION) else PackedStringArray():
		best[int(key)] = cfg.get_value(SECTION, key)
	if cfg.has_section_key("kitchen", "machines"):
		owned = cfg.get_value("kitchen", "machines")
		coming = cfg.get_value("kitchen", "coming", "")
	else:
		_count_machines(cfg)
	if cfg.has_section_key("kitchen", "known"):
		known = cfg.get_value("kitchen", "known")
	else:
		for level in next_day():
			_learn(Steps.dishes(level))
	if not cfg.has_section_key("kitchen", "won"):
		_keep_what_was_won()


## They used to come in the same order for all, and before that, all of them were there from the first week.
func _count_machines(cfg: ConfigFile) -> void:
	var kinds := Config.MACHINES.keys()
	var tier := clampi(cfg.get_value("kitchen", "tier", 0 if best.is_empty() else kinds.size()), 0, kinds.size())
	owned = kinds.slice(0, tier)
	if tier < kinds.size() and cfg.get_value("kitchen", "unlocked", tier) > tier:
		coming = kinds[tier]


## From before recipes were won: those already made are known, and nothing is lost.
func _keep_what_was_won() -> void:
	won = range(Gifts.BEFORE.size()).filter(func(day): return best.get(day, 0) > 0).map(func(day): return Gifts.BEFORE[day])
	given = given.map(func(day): return Gifts.BEFORE[day][1])
	for dish: String in Gifts.RECIPES:
		if dish in known or dish == "burger" and "plain_burger" in known:
			recipes[dish] = LONG_AGO


## Where a save is: "cantine" for the days, "kitchen" for how it is arranged (layout.gd). The first one has no number.
static func path(what: String, of_slot: int) -> String:
	return "user://%s%s.cfg" % [what, "" if of_slot == 1 else "_%d" % of_slot]


static func erase(of_slot: int) -> void:
	for what: String in ["cantine", "kitchen"]:
		var file := path(what, of_slot)
		if FileAccess.file_exists(file):
			DirAccess.rename_absolute(file, "user://%s_%s.cfg" % [what, BEFORE])


func is_empty() -> bool:
	return best.is_empty() and savings == 0


## A day is over, with these machines and these dishes, and that much food `left`.
func record(level: int, got: int, earned: int, with: Array, dishes: Array, left: Dictionary) -> void:
	best[level] = maxi(got, best.get(level, 0))
	if coming in with:
		owned.append(coming)
		coming = ""
	_learn(dishes)
	stock = left
	savings += earned
	_save()


func _learn(dishes: Array) -> void:
	for dish: String in dishes:
		if not dish in known:
			known.append(dish)


## A day brought this.
func win(gift: Array, level: int) -> void:
	if gift[0] == "recipe":
		recipes[gift[1]] = level
	else:
		won.append(gift)
	_save()


## The decor that was won, once.
func new_decor() -> Array:
	var kinds := won.filter(func(gift): return gift[0] == "decor" and not gift[1] in given).map(func(gift): return gift[1])
	given.append_array(kinds)
	if not kinds.is_empty():
		_save()
	return kinds


## All those won.
func stars() -> int:
	return best.values().reduce(func(sum, got): return sum + got, 0)


## Those not spent yet on Config.UNLOCKS. A kitchen from before can have more of them than its stars would pay.
func stars_left() -> int:
	return maxi(0, stars() - Config.STARS_FOR_ONE * _unlocked())


func _unlocked() -> int:
	return Config.UNLOCKS.reduce(func(sum, some): return sum + some.size() - _left(some).size(), 0)


func _left(some: Array) -> Array:
	return some.filter(func(kind): return not kind in next_owned() and (kind != "dishwasher" or not has_dishwasher))


## The machines cooks can unlock next.
func choices() -> Array:
	for some: Array in Config.UNLOCKS:
		if not _left(some).is_empty():
			return _left(some)
	return []


func can_unlock() -> bool:
	return coming == "" and not choices().is_empty() and stars_left() >= Config.STARS_FOR_ONE and next_day() >= Config.STARS_FROM[_unlocked()]


func unlock(kind: String) -> bool:
	if not can_unlock() or not kind in choices():
		return false
	if kind == "dishwasher":
		has_dishwasher = true
	else:
		coming = kind
	_save()
	return true


## The machines of the next day.
func next_owned() -> Array:
	return owned + ([coming] if coming != "" else [])


## False when there is not enough.
func spend(price: int) -> bool:
	if savings < price:
		return false
	savings -= price
	_save()
	return true


func refund(price: int) -> void:
	savings += price
	_save()


func choose_difficulty(n: int) -> void:
	difficulty = n
	_save()


func _save() -> void:
	var cfg := ConfigFile.new()
	for i: int in best:
		if best[i] > 0:
			cfg.set_value(SECTION, str(i), best[i])
	cfg.set_value("kitchen", "machines", owned)
	cfg.set_value("kitchen", "coming", coming)
	cfg.set_value("kitchen", "known", known)
	cfg.set_value("kitchen", "difficulty", difficulty)
	cfg.set_value("kitchen", "stock", stock)
	cfg.set_value("kitchen", "shelves", shelves)
	cfg.set_value("kitchen", "won", won)
	cfg.set_value("kitchen", "recipes", recipes)
	cfg.set_value("kitchen", "given", given)
	cfg.set_value("money", "savings", savings)
	cfg.save(path("cantine", slot))


## A day opens once the one before has a star. The demo stops after its days.
func is_unlocked(level: int) -> bool:
	if Config.is_demo() and level >= Config.DEMO_DAYS:
		return false
	return level == 0 or best.get(level - 1, 0) > 0


## The first day not yet won.
func next_day() -> int:
	var i := 0
	while best.get(i, 0) > 0:
		i += 1
	return i
