extends RefCounted
## The school calendar: level 0 is the first Monday, 4 its Friday, 5 the next
## Monday… Weeks never end; each one brings more kids, faster and less
## patient, and the menus alternate.

const Config = preload("res://src/game/config.gd")
const Menu = preload("res://src/game/menu.gd")
const Gifts = preload("res://src/game/gifts.gd")
const Seasons = preload("res://src/art/seasons.gd")
const Characters = preload("res://src/game/characters.gd")

const WEDNESDAY := 2
const EVERY_DAY := ["crepes", "donuts", "mousse", "compote", "tart"]  # desserts for any day; the others are for their feast
const WOULD_DO := {"cheese": "burger"}  # goods that can be left out -> what is made without them too


## The same day once kids are on strike for `food`: it comes on the menu, and vegetables go.
static func on_strike(day: Dictionary, food: String) -> Dictionary:
	var out := day.duplicate()
	var is_side: bool = food == "fries"
	out.sides = day.sides.filter(func(side): return side != food and not side in Config.VEGETABLES)
	out.mains = day.mains.filter(func(main): return main != food and not main in Config.VEGETABLES)
	if is_side:
		out.sides.push_front(food)
	else:
		out.mains.push_front(food)
	out.starters = Menu.starters(day).filter(func(starter): return not starter in Config.VEGETABLES)
	out.starter = "" if out.starters.is_empty() else out.starters[0]
	out.favourite = food
	return out


## The one outside, in France, by the date of this computer. A number in src/art/seasons.gd.
static func season(date := Time.get_date_dict_from_system()) -> int:
	return [Seasons.WINTER, Seasons.SPRING, Seasons.SUMMER, Seasons.AUTUMN][int(date.month % 12 / 3.0)]


## From the first of December to Epiphany.
static func is_christmas(date := Time.get_date_dict_from_system()) -> bool:
	return date.month == 12 or date.month == 1 and date.day <= 6


## What kids can go on strike for: only on a day with vegetables and nothing they love; they had it before, and it fits on the counter and on the order screen.
static func strike_options(level: int, owned: Array = Config.MACHINES.keys(), recipes: Variant = null) -> Array:
	var today := Menu.foods(day(level, 0, owned, recipes))
	if not today.any(func(food): return food in Config.VEGETABLES) or today.any(func(food): return food in Config.NO_STRIKE_WITH):
		return []
	var had := []
	for before in level + 1:
		had.append_array(Menu.foods(day(before, 0, owned, recipes)))
	return Config.STRIKE_FOR.filter(func(food):
		var then := on_strike(day(level, 0, owned, recipes), food)
		return food in had and (food != "fries" or makes_fries(owned) and _fried(then).size() == 1 and then.mains.any(func(main): return "fries" in Menu.sides_with(main, then))) and Menu.foods(then).size() <= Config.dishes_max(owned) and not Menu.is_too_much(then))


## Everything about one service. `school`: how big it is, a number in Config.SCHOOLS.
## `owned`: which of Config.MACHINES there are. `recipes`: those that were won, null for all of them.
## `difficulty`: a number in Config.DIFFICULTIES. `alone`: for a single cook, there is less of everything.
static func day(level: int, school := 0, owned: Array = Config.MACHINES.keys(), recipes: Variant = null, difficulty := Config.NORMAL, alone := false) -> Dictionary:
	var week := int(level / float(Config.DAYS.size()))
	var out: Dictionary = Config.DAYS[level % Config.DAYS.size()].duplicate()
	var has_all := owned.size() == Config.MACHINES.size()
	var menus: Array = Config.MENUS[week % Config.MENUS.size()] if has_all else Config.EARLY_MENUS[Config.in_order(owned)]
	var menu: Dictionary = menus[level % Config.DAYS.size()]
	var fresh := "" if recipes == null or recipes.find_key(level - 1) == null else str(recipes.find_key(level - 1))  # the recipe of the day before: it stays on the menu
	if not has_all:
		menu = menu.duplicate()
		menu.without = [] if "cutter" in owned else ["cheese"]  # it is cut
		if not makes_fries(owned):
			_no_fries(menu, level, owned)
	if fresh in Menu.DESSERTS and level < Config.DESSERTS_FROM or fresh in Menu.STARTERS and level < Config.STARTERS_FROM:
		fresh = ""
	if level % Config.DAYS.size() != WEDNESDAY:
		if fresh in Menu.ABROAD:
			fresh = ""
		menu = _at_home(menu, level, owned)
	menu = _first_weeks(menu, level)
	out.merge(menu if recipes == null else _with(recipes, menu, level, owned))
	out.desserts = _two_desserts(out.dessert, level, owned, recipes) if level >= Config.DESSERTS_FROM else []
	_with_fries(out, fresh, level, owned)
	_fry_less(out, fresh, level, owned, recipes)
	_fit(out, fresh)
	if level == Config.FROM_DAY.allergies and not has_all:
		_give_choice(out, owned, fresh)
	_with_vegetable(out, fresh, level, owned)
	if level < Config.DESSERTS_FROM:
		out.dessert = ""
		out.desserts = []
	out.bread = "cutter" in owned and level >= Config.FROM_DAY.bread and Menu.foods(out).size() < Config.DISHES_MAX and not Menu.is_too_much(_and_bread(out))
	out.starters = _two_starters(out, level, owned, recipes) if not alone else [out.starter] if out.starter != "" else []
	out.week = week + 1
	out.picnic = level % Config.PICNIC_EVERY == Config.FROM_DAY.picnic % Config.PICNIC_EVERY and level >= Config.FROM_DAY.picnic
	if out.picnic:
		out.title = "Pique-nique"
	var size: Dictionary = Config.SCHOOLS[school]
	var usual: int = out.kids + week * Config.MORE_KIDS
	var pace: Dictionary = Config.DIFFICULTIES[difficulty]
	out.kids = mini(roundi(mini(usual + size.more_kids, size.max_kids) * (maxf(Config.KIDS_LEAST, pace.kids * Config.ALONE.kids) if alone else pace.kids)), size.max_kids)
	if alone:
		out.kids = mini(out.kids, roundi(Config.ALONE_KIDS[school] * pace.kids))
	var every: float = pace.every * (Config.ALONE.every if alone else 1.0)
	out.every = maxf(4.5, out.every * pow(0.92, week)) * every
	if alone:
		out.every = maxf(out.every, Config.ALONE_EVERY * pace.every)
	out.patience = maxf(45.0, out.patience * pow(0.95, week)) * pace.patience * (Config.ALONE.patience if alone else 1.0)
	out.time = (Config.BASE_TIME + out.kids * Config.TIME_PER_KID) * maxf(1.0, every)
	out.stars = pace.stars.map(func(share): return ceili(out.kids * share))
	return out


## Only main dishes and vegetables in the first week, desserts in the second one, then starters.
static func _first_weeks(menu: Dictionary, level: int) -> Dictionary:
	if level >= maxi(Config.DESSERTS_FROM, Config.STARTERS_FROM):
		return menu
	var out := menu.duplicate()
	out.starter = ""
	if level < Config.DESSERTS_FROM and out.dessert in Menu.DESSERTS:
		out.dessert = Menu.EASY_DESSERTS[0]
		out.title = Menu.FOODS[out.mains[0]].menu
		out.erase("flags")
	return out


## Dishes from elsewhere are for Wednesdays: something else on the other days.
static func _at_home(menu: Dictionary, level: int, owned: Array) -> Dictionary:
	if not menu.mains.any(func(main): return main in Menu.ABROAD):
		return menu
	var out := menu.duplicate()
	out.mains = menu.mains.filter(func(main): return not main in Menu.ABROAD)
	if out.mains.all(func(main): return main in Menu.MEATLESS):
		out.mains.push_front("chicken" if "oven" in owned and level % 2 == 0 else "steak")
	_choose_sides(out, owned)
	if out.get("flags", "") in Config.COUNTRIES:
		out.erase("flags")
	if not out.has("flags"):
		out.title = Menu.FOODS[out.mains[0]].menu
	return out


## Fries are made from potatoes: peeled, cut, then fried.
static func makes_fries(owned: Array) -> bool:
	return ["fryer", "cutter", "peeler"].all(func(machine): return machine in owned)


static func _no_fries(menu: Dictionary, level: int, owned: Array) -> void:
	if not "fries" in menu.sides:
		return
	menu.sides = menu.sides.filter(func(side): return side != "fries")
	if "peeler" in owned and not "mash" in menu.sides:
		menu.sides.append("mash")
	if menu.sides.is_empty():
		menu.sides = [_vegetable(level)]
	if menu.title.ends_with("frites"):
		menu.title = Menu.FOODS[menu.mains[0]].menu


## What is special today, for the board of the hall, or "".
static func feast(day: Dictionary) -> String:
	for main: String in day.mains:
		if main in Menu.ABROAD:
			return "Journée internationale : " + Menu.FROM[main]
	return day.title if day.has("flags") or day.get("picnic", false) else ""


## The same whether the game was closed since or not: a save does not keep them in the order they were won.
static func _in_order(recipes: Dictionary) -> Array:
	var out := recipes.keys()
	out.sort()
	return out


## A menu with only the `recipes` that were won, dish -> day. The one of the day before is on it.
static func _with(recipes: Dictionary, menu: Dictionary, level: int, owned: Array) -> Dictionary:
	var is_abroad := level % Config.DAYS.size() == WEDNESDAY  # the day of the dishes from elsewhere
	var is_known := func(dish): return not dish in Gifts.RECIPES or dish in recipes and Gifts.can_make(dish, owned) and (is_abroad or not dish in Menu.ABROAD)
	var fresh: String = "" if recipes.find_key(level - 1) == null else recipes.find_key(level - 1)
	if not is_known.call(fresh) or fresh in Menu.DESSERTS and level < Config.DESSERTS_FROM or fresh in Menu.STARTERS and level < Config.STARTERS_FROM:
		fresh = ""
	var out := menu.duplicate()
	if not is_known.call(menu.dessert):
		out.dessert = "yogurt"
	out.starter = _starter(recipes, menu, level, owned, fresh)
	var other: String = menu.mains[-1]  # without meat or fish
	if not is_known.call(other):
		other = "tomato_pasta" if level % 2 == 0 else "omelette"
	if level % 3 == 1 and "ratatouille" in recipes and is_known.call("ratatouille"):
		other = "ratatouille"
	var mains: Array = menu.mains.slice(0, -1).filter(is_known)
	if mains.is_empty():
		var for_oven: bool = owned.slice(-1) == ["oven"] and owned.size() < Config.MACHINES.size()  # it has just come: they want to use it
		var some := ["chicken"] if for_oven else ["steak", "chicken"] if "oven" in owned else ["steak"]
		some.append_array(_in_order(recipes).filter(func(dish): return is_known.call(dish) and (not for_oven or "oven" in Gifts.RECIPES[dish]) and not dish in Menu.DESSERTS + Menu.MEATLESS + Menu.STARTERS))
		mains = [some[level % some.size()]]
	var classics := Menu.CLASSICS.filter(func(dish): return dish in recipes and is_known.call(dish))
	var elsewhere := Menu.ABROAD.filter(func(dish): return is_known.call(dish))
	if is_abroad and not elsewhere.is_empty():
		mains = [elsewhere[int(level / float(Config.DAYS.size())) % elsewhere.size()]]
	elif not classics.is_empty() and level % 2 == 0 and not menu.has("flags") and not "fish" in mains:
		mains = [classics[int(level / 2.0) % classics.size()]]
	if fresh in Menu.DESSERTS:
		out.dessert = fresh
	elif fresh in Menu.MEATLESS:
		other = fresh
	elif fresh != "" and not fresh in mains + Menu.STARTERS:
		mains = ["fish", fresh] if "fish" in mains and Config.dishes_max(owned) > 3 else [fresh]
	out.mains = mains + [other]
	var is_same: bool = out.mains == menu.mains and out.dessert == menu.dessert
	if out.mains != menu.mains:
		_choose_sides(out, owned)
	if is_same:
		return out
	var feast := _feast_of([out.dessert, mains[-1]])
	if feast.is_empty() and mains[-1] in Menu.ABROAD:  # the garlands of its country
		var kin := _feast_of(Menu.ABROAD.filter(func(dish): return Menu.FROM[dish] == Menu.FROM[mains[-1]]))
		feast = {"title": Menu.FOODS[mains[-1]].menu, "flags": kin.flags} if kin.has("flags") else {}
	out.title = feast.title if not feast.is_empty() else "Jour du poisson" if "fish" in mains else Menu.FOODS[mains[0]].menu
	out.erase("flags")
	if feast.has("flags"):
		out.flags = feast.flags
	return out


## The one of the menu, or one they know. Eggs with mayonnaise wait for a day without burgers: salad goes in both.
static func _starter(recipes: Dictionary, menu: Dictionary, level: int, owned: Array, fresh: String) -> String:
	if level < Config.STARTERS_FROM:
		return ""
	if fresh in Menu.STARTERS:
		return fresh
	var known := Menu.STARTERS.filter(func(dish): return dish in recipes and Gifts.can_make(dish, owned) and not (dish == "egg_mayo" and "burger" in menu.mains + [fresh]))
	if menu.starter != "":
		known.push_front(menu.starter)
	return "" if known.is_empty() else known[level % known.size()]


## Another one for kids to choose from, when it is not too much to buy.
static func _two_starters(day: Dictionary, level: int, owned: Array, recipes: Variant) -> Array:
	if day.starter == "":
		return []
	var known := Menu.EASY_STARTERS.keys().filter(func(dish): return Menu.EASY_STARTERS[dish].all(func(machine): return machine in owned))
	known.append_array(Menu.STARTERS.filter(func(dish): return Gifts.can_make(dish, owned) and (recipes == null or dish in recipes)))
	known = known.filter(func(dish):
		var then := day.duplicate()
		then.starters = [day.starter, dish]
		return dish != day.starter and not Menu.is_too_much(then))
	return [day.starter] + ([] if known.is_empty() else [known[level % known.size()]])


## Burgers come with fries. Where there are none yet, or something else is fried, there is a steak instead.
static func _with_fries(day: Dictionary, fresh: String, level: int, owned: Array) -> void:
	if not "burger" in day.mains:
		return
	if makes_fries(owned) and (fresh == "burger" or not fresh in Menu.FRIED + ["ratatouille"]):
		day.mains = day.mains.map(func(main): return "omelette" if main == "ratatouille" else main)
		day.sides = ["fries"]
		return
	day.mains = day.mains.map(func(main): return "steak" if main == "burger" else main)
	day.sides = [_vegetable(level)]
	day.title = Menu.FOODS.steak.menu
	day.erase("flags")


static func _fried(day: Dictionary) -> Array:
	return Menu.FRIED.filter(func(food): return food in day.mains + day.sides + day.desserts)


## Only one fried thing a day: the recipe of the day before, or what the feast is for, or the first of Menu.FRIED.
static func _fry_less(day: Dictionary, fresh: String, level: int, owned: Array, recipes: Variant) -> void:
	var fried := _fried(day)
	if fried.size() < 2:
		return
	var stays: String = "fries" if "burger" in day.mains else fresh if fresh in fried else "donuts" if day.dessert == "donuts" and day.has("flags") else fried[0]
	var too_many := func(food): return food in fried and food != stays
	if day.mains.any(too_many):
		day.mains = day.mains.filter(func(main): return not too_many.call(main))
		if day.mains.all(func(main): return main in Menu.MEATLESS):
			day.mains.push_front("chicken" if "oven" in owned else "steak")
		if not day.has("flags"):
			day.title = Menu.FOODS[day.mains[0]].menu
	if too_many.call("fries") and "fries" in day.sides:
		day.sides = day.sides.filter(func(side): return side != "fries")
		if "peeler" in owned and not "mash" in day.sides and day.mains.any(func(main): return not main in Menu.STARCHY + Menu.ALONE):
			day.sides.append("mash")
		if day.sides.is_empty():
			day.sides = [_vegetable(level)]
		if "rites" in day.title:
			day.title = Menu.FOODS[day.mains[0]].menu
	if too_many.call("donuts"):
		var others := EVERY_DAY.filter(func(dish): return dish != "donuts" and Gifts.can_make(dish, owned) and (recipes == null or dish in recipes))
		day.desserts = Menu.EASY_DESSERTS if others.is_empty() else [Menu.EASY_DESSERTS[level % 2], others[level % others.size()]]
		day.dessert = day.desserts[0]


static func _vegetable(level: int) -> String:
	return ["beans", "broccoli", "peas"][level % 3]


## Every main dish that is not a full plate has something beside it, and every day has a vegetable: as a starter, beside a main dish, or in it.
static func _with_vegetable(day: Dictionary, fresh: String, level: int, owned: Array) -> void:
	var green := _vegetable(level)
	day.sides = day.sides.filter(func(side): return day.mains.any(func(main): return side in Menu.sides_with(main, day)))
	var is_there: bool = (day.mains + day.sides + [day.starter]).any(func(food): return food in Config.VEGETABLES + ["beef_carrots", "burger"])
	if is_there and day.mains.all(func(main): return main in Menu.ALONE or not Menu.sides_with(main, day).is_empty()):
		return
	if day.mains.all(func(main): return main in Menu.ALONE):  # one that takes a vegetable
		if day.mains[-1] != fresh:
			day.mains = day.mains.slice(0, -1) + ["omelette"]
		else:
			day.mains = ["steak", fresh]
			var feast := _feast_of([day.dessert])
			day.title = feast.title if not feast.is_empty() else Menu.FOODS.steak.menu
			if feast.is_empty():
				day.erase("flags")
	var sides: Array = day.sides.filter(func(side): return side != green)
	day.sides = [green] + sides
	if Menu.foods(day).size() > Config.dishes_max(owned) or Menu.is_too_much(day):
		day.sides = [green] + sides.slice(0, -1)
	_easy_desserts(day, fresh)
	if Menu.is_too_much(day) and day.starter != fresh:
		day.starter = ""
	if Menu.is_too_much(day) and day.mains.size() > 2:
		day.mains = day.mains.filter(func(main): return main in [day.mains[0], day.mains[-1], fresh])
	if Menu.is_too_much(day) and day.mains[-1] != fresh:
		day.mains = day.mains.slice(0, -1) + ["omelette"]
	if Menu.is_too_much(day) and day.mains.size() > 2:  # fish waits for another Friday
		day.mains = day.mains.slice(1)
		day.title = Menu.FOODS[day.mains[0]].menu
	if Menu.is_too_much(day) and not day.mains[0] in [fresh, "fish"]:
		day.erase("flags")
		day.mains = ["steak"] + day.mains.slice(1)
		day.title = Menu.FOODS.steak.menu


## An easy one, then one to cook, as soon as they know a recipe. `dessert`: the one of the menu.
static func _two_desserts(dessert: String, level: int, owned: Array, recipes: Variant) -> Array:
	if dessert in Menu.DESSERTS:
		return [Menu.EASY_DESSERTS[level % 2], dessert]
	var known := EVERY_DAY.filter(func(dish): return Gifts.can_make(dish, owned) and (recipes == null or dish in recipes))
	return Menu.EASY_DESSERTS if known.is_empty() else [dessert, known[level % known.size()]]


static func _and_bread(day: Dictionary) -> Dictionary:
	var out := day.duplicate()
	out.bread = true
	return out


## What goes with other main dishes than those of the menu.
static func _choose_sides(day: Dictionary, owned: Array) -> void:
	if day.sides.is_empty() and day.mains.any(func(main): return main in ["steak", "chicken", "burger", "cordon"]):
		day.sides = ["fries", "beans"] if makes_fries(owned) else ["beans"]
	if not day.mains.any(func(main): return not main in Menu.STARCHY):
		day.sides = []
	if day.mains.any(func(main): return main in Menu.WITH_SIDE) and not day.sides.any(func(side): return not side in Menu.STARCHY):
		day.sides = ["beans"] + day.sides
	day.sides = day.sides.slice(0, Config.dishes_max(owned) - day.mains.size())


## Everything it takes is sold, and there is not too much to buy: burgers do without cheese first, then there is a side less,
## no starter, an easier dessert, and easier main dishes. `fresh`: what must stay.
static func _fit(day: Dictionary, fresh := "") -> void:
	var foods := Menu.foods(day)
	var is_needed := func(good): return foods.any(func(food): return good in Menu.FOODS[food].needs and food != WOULD_DO[good])
	var without: Array = day.get("without", [])
	day.without = without.filter(func(good): return not is_needed.call(good))
	if Menu.is_too_much(day) and "burger" in foods and not is_needed.call("cheese"):
		day.without = day.without + ["cheese"]
	while Menu.is_too_much(day) and day.sides.size() > 1:
		day.sides = day.sides.slice(0, -1)
	if Menu.is_too_much(day) and (fresh == "" or day.starter != fresh):
		day.starter = ""
	_make_easier(day, fresh)


## Easier desserts, except on the day of a feast, then easier main dishes.
static func _make_easier(day: Dictionary, fresh: String) -> void:
	if not day.has("flags"):
		_easy_desserts(day, fresh)
	if Menu.is_too_much(day) and day.mains[-1] != fresh and day.mains.size() > 1:
		day.mains = day.mains.slice(0, -1) + ["omelette"]
	if not Menu.is_too_much(day):
		return
	day.erase("flags")
	_easy_desserts(day, fresh)
	if Menu.is_too_much(day) and not fresh in day.mains.slice(0, -1):
		day.mains = ["fish" if "fish" in day.mains else "steak"] + day.mains.slice(-1)
		day.title = "Jour du poisson" if "fish" in day.mains else Menu.FOODS.steak.menu
		if day.sides.is_empty():
			day.sides = ["beans"]


static func _easy_desserts(day: Dictionary, fresh: String) -> void:
	if Menu.is_too_much(day) and not (fresh != "" and fresh in day.desserts):
		day.dessert = Menu.EASY_DESSERTS[0]
		day.desserts = Menu.EASY_DESSERTS


## The first allergic kids need two sides. `fresh`: the recipe of the day before, that stays on the menu.
static func _give_choice(day: Dictionary, owned: Array, fresh: String) -> void:
	if day.mains.any(func(main): return Characters.has_choice(day, main)):
		return
	day.sides = ["fries" if "burger" in day.mains else "beans", "broccoli"]
	var mains: Array = day.mains
	if mains.all(func(main): return main in Menu.ALONE):
		mains = [mains[0] if mains[-1] != fresh else fresh, "omelette"]
		day.mains = mains
	if mains.size() + 2 > Config.DISHES_MAX:
		var some := mains.filter(func(main): return not main in Menu.ALONE)
		day.mains = [fresh] if fresh in some else [some[0]]
		day.title = Menu.FOODS[day.mains[0]].menu
	if Menu.is_too_much(day) and (fresh == "" or day.starter != fresh):
		day.starter = ""
	_make_easier(day, fresh)


## The menu of the feast one of these dishes is for, if there is one.
static func _feast_of(dishes: Array) -> Dictionary:
	for week: Array in Config.EARLY_MENUS.values() + Config.MENUS:
		for menu: Dictionary in week:
			if menu.has("flags") and (menu.dessert in dishes if menu.dessert in Menu.DESSERTS else menu.mains[0] in dishes):
				return menu
	return {}
