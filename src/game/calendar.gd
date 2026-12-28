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
const FRIDAY := 4  # always fish
const WOULD_DO := {"raw_potatoes": "fries", "cheese": "burger"}  # goods that can be left out -> what is made without them too


## The same day once kids are on strike for `food`: it comes on the menu, and vegetables go.
static func on_strike(day: Dictionary, food: String) -> Dictionary:
	var out := day.duplicate()
	var is_side: bool = food == "fries"
	out.sides = day.sides.filter(func(side): return side != food and not side in Config.VEGETABLES)
	out.mains = day.mains.filter(func(main): return main != food)
	if is_side:
		out.sides.push_front(food)
	else:
		out.mains.push_front(food)
	if day.starter in Config.VEGETABLES:
		out.starter = ""
	out.favourite = food
	if is_side and not "raw_potatoes" in Menu.goods(day):  # frozen ones, it is quicker
		out.without = day.get("without", []) + ["raw_potatoes"]
	return out


## The one outside, in France, by the date of this computer. A number in src/art/seasons.gd.
static func season(date := Time.get_date_dict_from_system()) -> int:
	return [Seasons.WINTER, Seasons.SPRING, Seasons.SUMMER, Seasons.AUTUMN][int(date.month % 12 / 3.0)]


## From the first of December to Epiphany.
static func is_christmas(date := Time.get_date_dict_from_system()) -> bool:
	return date.month == 12 or date.month == 1 and date.day <= 6


## What kids can go on strike for: they had it before, and it fits on the counter and on the order screen.
static func strike_options(level: int, owned: Array = Config.MACHINES.keys(), recipes: Variant = null) -> Array:
	var had := []
	for before in level + 1:
		had.append_array(Menu.foods(day(before, 0, owned, recipes)))
	return Config.STRIKE_FOR.filter(func(food):
		var then := on_strike(day(level, 0, owned, recipes), food)
		return food in had and (food != "fries" or then.mains.any(func(main): return not main in Menu.STARCHY)) and Menu.foods(then).size() <= Config.dishes_max(owned) and Menu.goods(then).size() <= Config.GOODS_MAX)


## Everything about one service. `school`: how big it is, a number in Config.SCHOOLS.
## `owned`: which of Config.MACHINES there are. `recipes`: those that were won, null for all of them.
## `difficulty`: a number in Config.DIFFICULTIES.
static func day(level: int, school := 0, owned: Array = Config.MACHINES.keys(), recipes: Variant = null, difficulty := Config.NORMAL) -> Dictionary:
	var week := int(level / float(Config.DAYS.size()))
	var out: Dictionary = Config.DAYS[level % Config.DAYS.size()].duplicate()
	var has_all := owned.size() == Config.MACHINES.size()
	var menus: Array = Config.MENUS[week % Config.MENUS.size()] if has_all else Config.EARLY_MENUS[Config.in_order(owned)]
	var menu: Dictionary = menus[level % Config.DAYS.size()]
	if not has_all:
		menu = menu.duplicate()
		menu.without = _not_sold(menu, owned)
	out.merge(menu if recipes == null else _with(recipes, menu, level, owned))
	_fit(out)
	if level == Config.FROM_DAY.allergies and not has_all:
		_give_choice(out, owned, "" if recipes == null else str(recipes.find_key(level - 1)))
	out.bread = "cutter" in owned and level >= Config.FROM_DAY.bread and Menu.foods(out).size() < Config.DISHES_MAX and Menu.goods(out).size() < Config.GOODS_MAX
	out.week = week + 1
	out.picnic = level % Config.PICNIC_EVERY == Config.FROM_DAY.picnic % Config.PICNIC_EVERY and level >= Config.FROM_DAY.picnic
	if out.picnic:
		out.title = "Pique-nique"
	var size: Dictionary = Config.SCHOOLS[school]
	var usual: int = out.kids + week * Config.MORE_KIDS
	var pace: Dictionary = Config.DIFFICULTIES[difficulty]
	out.kids = mini(roundi(mini(usual + size.more_kids, size.max_kids) * pace.kids), size.max_kids)
	out.every = maxf(4.5, out.every * pow(0.92, week)) * pace.every
	out.patience = maxf(45.0, out.patience * pow(0.95, week)) * pace.patience
	out.time = (Config.BASE_TIME + out.kids * Config.TIME_PER_KID) * maxf(1.0, pace.every)
	out.stars = pace.stars.map(func(share): return ceili(out.kids * share))
	return out


## What would do for a dish, but not with these machines: cheese is cut, and so are potatoes for the fries.
static func _not_sold(menu: Dictionary, owned: Array) -> Array:
	var out := [] if "cutter" in owned else ["cheese"]
	if not ("cutter" in owned and "peeler" in owned or menu.sides.has("mash")):
		out.append("raw_potatoes")
	return out


## A menu with only the `recipes` that were won, dish -> day. The one of the day before is on it.
static func _with(recipes: Dictionary, menu: Dictionary, level: int, owned: Array) -> Dictionary:
	var is_abroad := level % Config.DAYS.size() == WEDNESDAY  # the day of the dishes from elsewhere: burgers wait for it
	var is_known := func(dish): return not dish in Gifts.RECIPES or dish in recipes and Gifts.can_make(dish, owned) and (dish != "burger" or is_abroad)
	var fresh: String = "" if recipes.find_key(level - 1) == null else recipes.find_key(level - 1)
	if not is_known.call(fresh):
		fresh = ""
	var out := menu.duplicate()
	if not is_known.call(menu.dessert):
		out.dessert = "yogurt"
	var other: String = menu.mains[-1]  # without meat or fish
	if not is_known.call(other):
		other = "tomato_pasta" if level % 2 == 0 else "omelette"
	var mains: Array = menu.mains.slice(0, -1).filter(is_known)
	if mains.is_empty():
		var for_oven: bool = owned.slice(-1) == ["oven"] and owned.size() < Config.MACHINES.size()  # it has just come: they want to use it
		var some := ["chicken"] if for_oven else ["steak", "chicken"] if "oven" in owned else ["steak"]
		some.append_array(recipes.keys().filter(func(dish): return is_known.call(dish) and (not for_oven or "oven" in Gifts.RECIPES[dish]) and not dish in Menu.DESSERTS + Menu.MEATLESS))
		mains = [some[level % some.size()]]
	if fresh in Menu.DESSERTS:
		out.dessert = fresh
	elif fresh in Menu.MEATLESS:
		other = fresh
	elif fresh != "" and not fresh in mains:
		mains = mains + [fresh] if level % Config.DAYS.size() == FRIDAY and mains.size() + 2 <= Config.dishes_max(owned) else [fresh]
	out.mains = mains + [other]
	if out.mains == menu.mains and out.dessert == menu.dessert:
		return menu
	if out.mains != menu.mains:
		_choose_sides(out, owned)
	var feast := _feast_of([out.dessert, mains[-1]])
	out.title = feast.title if not feast.is_empty() else "Jour du poisson" if "fish" in mains else Menu.FOODS[mains[0]].menu
	out.erase("flags")
	if feast.has("flags"):
		out.flags = feast.flags
	return out


## What goes with other main dishes than those of the menu.
static func _choose_sides(day: Dictionary, owned: Array) -> void:
	if day.sides.is_empty() and day.mains.any(func(main): return main in ["steak", "chicken", "burger"]):
		day.sides = ["fries", "beans"] if "fryer" in owned else ["beans"]
		day.without = day.get("without", []) + ["raw_potatoes"]
	if not day.mains.any(func(main): return not main in Menu.STARCHY):
		day.sides = []
	day.sides = day.sides.slice(0, Config.dishes_max(owned) - day.mains.size())


## Everything it takes is sold, and there is not too much to buy: burgers do without cheese first, then there is a side less, then no starter.
static func _fit(day: Dictionary) -> void:
	var foods := Menu.foods(day)
	var is_needed := func(good): return foods.any(func(food): return good in Menu.FOODS[food].needs and food != WOULD_DO[good])
	var without: Array = day.get("without", [])
	day.without = without.filter(func(good): return not is_needed.call(good))
	if Menu.goods(day).size() > Config.GOODS_MAX and "burger" in foods and not is_needed.call("cheese"):
		day.without = day.without + ["cheese"]
	while Menu.goods(day).size() > Config.GOODS_MAX and day.sides.size() > 1:
		day.sides = day.sides.slice(0, -1)
	if Menu.goods(day).size() > Config.GOODS_MAX:
		day.starter = ""
	if Menu.goods(day).size() > Config.GOODS_MAX:
		day.sides = []


## The first allergic kids need two sides. `fresh`: the recipe of the day before, that stays on the menu.
static func _give_choice(day: Dictionary, owned: Array, fresh: String) -> void:
	if day.mains.any(func(main): return Characters.has_choice(day, main)):
		return
	day.sides = ["beans", "broccoli"]
	var mains: Array = day.mains
	if mains.size() + 2 > Config.dishes_max(owned):
		day.mains = [fresh] if fresh in mains else [mains[0]]
		day.title = Menu.FOODS[day.mains[0]].menu
	if Menu.goods(day).size() > Config.GOODS_MAX:
		day.starter = ""


## The menu of the feast one of these dishes is for, if there is one.
static func _feast_of(dishes: Array) -> Dictionary:
	for week: Array in Config.EARLY_MENUS.values() + Config.MENUS:
		for menu: Dictionary in week:
			if menu.has("flags") and (menu.dessert in dishes if menu.dessert in Menu.DESSERTS else menu.mains[0] in dishes):
				return menu
	return {}
