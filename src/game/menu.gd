extends RefCounted
## The recipes: what kids can ask for, and what cooks must buy to make it.

const Config = preload("res://src/game/config.gd")

## What is served: from the big dishes, or from the cold display for starters
## and desserts. `ready`: what fills the dish or the display;
## `needs`: what to buy (fries can be made from either one).
const FOODS := {
	"steak": {"name": "le steak", "menu": "Steak haché", "ready": "steaks", "needs": ["raw_steak"]},
	"fish": {"name": "le poisson", "menu": "Poisson pané", "ready": "cooked_fish", "needs": ["raw_fish"]},
	"pizza": {"name": "la part de pizza", "menu": "Pizza au fromage", "ready": "slices", "needs": ["flour", "sauce", "cheese"]},
	"chicken": {"name": "le poulet", "menu": "Poulet rôti", "ready": "roast_chicken", "needs": ["raw_chicken"]},
	"pasta": {"name": "les pâtes bolognaise", "menu": "Pâtes bolognaise", "ready": "bolognese", "needs": ["raw_pasta", "ragu"]},
	"tomato_pasta": {"name": "les pâtes à la tomate", "menu": "Pâtes à la tomate", "ready": "napolitana", "needs": ["raw_pasta", "sauce"]},
	"carbonara": {"name": "les pâtes carbonara", "menu": "Pâtes carbonara", "ready": "carbonara", "needs": ["raw_pasta", "carbo"]},
	"lasagna": {"name": "les lasagnes", "menu": "Lasagnes", "ready": "lasagna", "needs": ["sheets", "ragu", "cheese"]},
	"hachis": {"name": "le hachis parmentier", "menu": "Hachis parmentier", "ready": "hachis", "needs": ["raw_steak", "raw_potatoes", "cheese"]},
	"burger": {"name": "le burger", "menu": "Burger", "ready": "burgers", "needs": ["buns", "raw_steak", "cheese", "salad", "tomatoes"]},
	"mash": {"name": "la purée", "menu": "Purée", "ready": "mash", "needs": ["raw_potatoes"]},
	"broccoli": {"name": "les brocolis", "menu": "Brocolis", "ready": "cooked_broccoli", "needs": ["raw_broccoli"]},
	"peas": {"name": "les petits pois", "menu": "Petits pois", "ready": "cooked_peas", "needs": ["raw_peas"]},
	"fries": {"name": "les frites", "menu": "Frites", "ready": "fries", "needs": ["raw_fries", "raw_potatoes"]},
	"carrots": {"name": "les carottes", "menu": "Carottes", "ready": "cooked_carrots", "needs": ["raw_carrots"]},
	"beans": {"name": "les haricots verts", "menu": "Haricots verts", "ready": "cooked_beans", "needs": ["raw_beans"]},
	"omelette": {"name": "l'omelette", "menu": "Omelette", "ready": "omelettes", "needs": ["eggs"]},
	"lentils": {"name": "les lentilles-saucisses", "menu": "Lentilles-saucisses", "ready": "lentil_dish", "needs": ["raw_lentils", "raw_sausage"]},
	"dauphinois": {"name": "le gratin dauphinois", "menu": "Gratin dauphinois", "ready": "dauphinois", "needs": ["raw_potatoes", "cream", "cheese"]},
	"couscous": {"name": "le couscous", "menu": "Couscous", "ready": "couscous", "needs": ["semolina", "raw_merguez"]},
	"chili": {"name": "le chili", "menu": "Chili con carne", "ready": "chili", "needs": ["red_beans", "raw_steak"]},
	"curry": {"name": "le curry", "menu": "Curry de poulet", "ready": "curry", "needs": ["raw_rice", "curry_sauce", "raw_chicken"]},
	"paella": {"name": "la paella", "menu": "Paella", "ready": "paella", "needs": ["raw_rice", "raw_chicken", "prawns"]},
	"bread": {"name": "le pain", "menu": "Pain", "ready": "bread", "needs": ["baguettes"]},
	"grated_carrots": {"name": "les carottes râpées", "menu": "Carottes râpées", "ready": "grated_carrots", "needs": ["raw_carrots"]},
	"cucumbers": {"name": "la salade de concombre", "menu": "Salade de concombre", "ready": "cucumbers", "needs": ["raw_cucumbers"]},
	"yogurt": {"name": "le yaourt", "menu": "Yaourt", "ready": "yogurt", "needs": ["yogurt"]},
	"fruit": {"name": "le fruit", "menu": "Fruit", "ready": "apples", "needs": ["apples"]},
	"galette": {"name": "la galette", "menu": "Galette des rois", "ready": "galette_slices", "needs": ["pastry", "frangipane"]},
	"crepes": {"name": "la crêpe", "menu": "Crêpe au sucre", "ready": "crepes", "needs": ["batter"]},
	"donuts": {"name": "le beignet", "menu": "Beignet", "ready": "donuts", "needs": ["dough"]},
	"log": {"name": "la bûche", "menu": "Bûche de Noël", "ready": "log_slices", "needs": ["raw_log"]},
}

## What is ordered, for free. One of anything is always enough for one tray of the recipe (`Config.BATCH` helpings).
## Meat, fruit and vegetables are counted one by one. The rest comes in bags, jars… (`unit`), each one
## enough for `per` helpings: they are counted in bags everywhere on screen, and in helpings in the stock.
## `times`: how many times one dish takes it (a galette has pastry under and over).
## What is put away stays for the next days (progress.gd).
const GOODS := {
	"raw_steak": {"name": "Steaks", "words": "steaks crus"},
	"raw_fish": {"name": "Poisson", "words": "poissons panés"},
	"raw_chicken": {"name": "Poulet", "words": "cuisses de poulet"},
	"raw_pasta": {"name": "Pâtes", "unit": "paquet", "of": "de pâtes", "per": 8},
	"ragu": {"name": "Sauce bolognaise", "unit": "pot", "of": "de sauce bolognaise", "per": 8},
	"carbo": {"name": "Sauce carbonara", "unit": "pot", "of": "de sauce carbonara", "per": 8},
	"sheets": {"name": "Feuilles de lasagne", "unit": "paquet", "of": "de feuilles de lasagne", "per": 8},
	"flour": {"name": "Farine", "unit": "sac", "of": "de farine", "per": 8},
	"sauce": {"name": "Sauce tomate", "unit": "boîte", "of": "de sauce tomate", "per": 8},
	"cheese": {"name": "Fromage", "unit": "bloc", "of": "de fromage", "per": 8},
	"raw_fries": {"name": "Frites surgelées", "unit": "sac", "of": "de frites surgelées", "per": 8},
	"raw_potatoes": {"name": "Pommes de terre", "words": "pommes de terre"},
	"raw_carrots": {"name": "Carottes", "words": "carottes"},
	"raw_beans": {"name": "Haricots verts", "unit": "sac", "of": "de haricots surgelés", "per": 8},
	"raw_broccoli": {"name": "Brocolis", "unit": "sac", "of": "de brocolis surgelés", "per": 8},
	"raw_peas": {"name": "Petits pois", "unit": "sac", "of": "de petits pois surgelés", "per": 8},
	"raw_cucumbers": {"name": "Concombres", "words": "concombres"},
	"yogurt": {"name": "Yaourts", "words": "yaourts"},
	"apples": {"name": "Pommes", "words": "pommes"},
	"eggs": {"name": "Œufs", "words": "œufs"},
	"buns": {"name": "Pains à burger", "words": "pains à burger"},
	"salad": {"name": "Salade", "unit": "salade", "of": "", "per": 8},
	"tomatoes": {"name": "Tomates", "words": "tomates"},
	"cream": {"name": "Crème", "unit": "brique", "of": "de crème", "per": 8},
	"raw_sausage": {"name": "Saucisses", "words": "saucisses"},
	"raw_merguez": {"name": "Merguez", "words": "merguez"},
	"raw_lentils": {"name": "Lentilles", "unit": "sac", "of": "de lentilles", "per": 8},
	"semolina": {"name": "Semoule", "unit": "sac", "of": "de semoule", "per": 8},
	"red_beans": {"name": "Haricots rouges", "unit": "boîte", "of": "de haricots rouges", "per": 8},
	"raw_rice": {"name": "Riz", "unit": "sac", "of": "de riz", "per": 8},
	"curry_sauce": {"name": "Sauce curry", "unit": "pot", "of": "de sauce curry", "per": 8},
	"prawns": {"name": "Crevettes", "unit": "sac", "of": "de crevettes", "per": 8},
	"baguettes": {"name": "Baguettes", "unit": "baguette", "of": "", "per": 4},
	"pastry": {"name": "Pâte feuilletée", "unit": "paquet", "of": "de pâte feuilletée", "per": 8, "times": 2},
	"frangipane": {"name": "Frangipane", "unit": "pot", "of": "de frangipane", "per": 8},
	"batter": {"name": "Pâte à crêpes", "unit": "bouteille", "of": "de pâte à crêpes", "per": 8},
	"dough": {"name": "Pâte à beignets", "unit": "paquet", "of": "de pâte à beignets", "per": 8},
	"raw_log": {"name": "Bûches", "unit": "bûche", "of": "", "per": 8},
}


## Dishes of pasta, potatoes, rice, grain or dough: one of them is enough on a plate.
const STARCHY := ["fries", "mash", "pasta", "tomato_pasta", "carbonara", "lasagna", "hachis", "dauphinois", "pizza", "lentils", "couscous", "chili", "curry", "paella"]
const MEATLESS := ["omelette", "tomato_pasta", "pizza", "dauphinois"]
const DESSERTS := ["galette", "crepes", "donuts", "log"]  # those that are cooked
const WITH_DOUGH := ["pizza", "burger"]  # no bread with those


## What a day's big dishes hold, main dishes first, bread last.
static func foods(day: Dictionary) -> Array:
	return day.mains + day.sides + (["bread"] if day.get("bread", false) else [])


## The day's starter ("" = none) and dessert.
static func cold(day: Dictionary) -> Array:
	return [day.starter, day.dessert]


## Everything a day's menu is made from, each thing once.
static func goods(day: Dictionary) -> Array:
	var out := []
	for food: String in foods(day) + cold(day):
		if food == "":
			continue
		for good: String in FOODS[food].needs:
			if not good in out and not good in day.get("without", []):
				out.append(good)
	return out


## The day's sides that go with this main dish: no fries with pasta.
static func sides_with(main: String, day: Dictionary) -> Array:
	return day.sides.filter(func(side): return not (main in STARCHY and side in STARCHY))


## What one kid asks for: a main dish, a side if one goes with it, and maybe bread.
static func pick(day: Dictionary) -> Array:
	var wants := [_choose(day.mains, day)]
	var sides := sides_with(wants[0], day)
	if not sides.is_empty():
		wants.append(_choose(sides, day))
	if day.get("bread", false) and not wants[0] in WITH_DOUGH and randf() < Config.BREAD_CHANCE:
		wants.append("bread")
	return wants


## After a strike, most want what it was for.
static func _choose(some: Array, day: Dictionary) -> String:
	var favourite: String = day.get("favourite", "")
	return favourite if favourite in some and randf() < Config.STRIKE_FANS else some.pick_random()


## How much comes at once: enough for one tray of the recipe.
static func lot(good: String) -> int:
	return Config.BATCH * GOODS[good].get("times", 1)


## How many helpings fit in one crate.
static func in_a_crate(good: String) -> int:
	return GOODS[good].per * Config.BAGS_IN_A_CRATE if GOODS[good].has("per") else Config.CRATE


## `helpings` as they are counted on screen: in bags for what comes in bags.
static func units(good: String, helpings: int) -> int:
	return ceili(helpings / float(GOODS[good].get("per", 1)))


## The same in words: "2 sacs de farine", "8 steaks crus".
static func words(good: String, helpings: int) -> String:
	var it: Dictionary = GOODS[good]
	var n := units(good, helpings)
	if it.has("per"):
		return ("%d %s%s %s" % [n, it.unit, "s" if n > 1 else "", it.of]).strip_edges()
	return "%d %s" % [n, it.words if n > 1 else " ".join(Array(it.words.split(" ")).map(func(word): return word.trim_suffix("s")))]


## What its card in the shop says: "Sac de farine x1", "Steaks x8".
static func lot_name(good: String) -> String:
	if not GOODS[good].has("per"):
		return "%s x%d" % [GOODS[good].name, lot(good)]
	var some := words(good, lot(good)).split(" ", true, 1)  # "1", "sac de farine"
	return "%s x%s" % [some[1].left(1).to_upper() + some[1].substr(1), some[0]]


## Empty: the first day of a kitchen.
static func start_stock() -> Dictionary:
	var out := {}
	for good: String in GOODS:
		out[good] = 0
	return out


## The menu in lines: starter, main dishes, sides, dessert.
static func lines(day: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	for group: Array in [[day.starter], day.mains, day.sides, ["bread" if day.get("bread", false) else ""], [day.dessert]]:
		group = group.filter(func(food): return food != "")
		if not group.is_empty():
			var text: String = " ou ".join(group.map(func(food): return FOODS[food].menu.to_lower()))
			out.append(text.left(1).to_upper() + text.substr(1))
	return out
