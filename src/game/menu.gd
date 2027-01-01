extends RefCounted
## The recipes: what kids can ask for, and what cooks must buy to make it.

const Config = preload("res://src/game/config.gd")

## What is served: from the big dishes, or from the cold display for starters
## and desserts. `ready`: what fills the dish or the display;
## `needs`: what to buy.
const FOODS := {
	"steak": {"name": "le steak", "menu": "Steak haché", "ready": "steaks", "needs": ["raw_steak"]},
	"fish": {"name": "le poisson", "menu": "Poisson pané", "ready": "cooked_fish", "needs": ["fillets", "eggs", "breadcrumbs"]},
	"pizza": {"name": "la part de pizza", "menu": "Pizza jambon fromage", "ready": "slices", "needs": ["flour", "tomatoes", "onions", "ham", "cheese"]},
	"chicken": {"name": "le poulet", "menu": "Poulet rôti", "ready": "roast_chicken", "needs": ["raw_chicken", "butter", "herbs"]},
	"pasta": {"name": "les spaghettis bolognaise", "menu": "Spaghettis bolognaise", "ready": "bolognese", "needs": ["raw_spaghetti", "raw_steak", "tomatoes", "onions"]},
	"tomato_pasta": {"name": "les pâtes à la tomate", "menu": "Pâtes à la tomate", "ready": "napolitana", "needs": ["raw_pasta", "tomatoes", "onions"]},
	"carbonara": {"name": "les pâtes carbonara", "menu": "Pâtes carbonara", "ready": "carbonara", "needs": ["raw_pasta", "eggs", "cream", "bacon"]},
	"lasagna": {"name": "les lasagnes", "menu": "Lasagnes", "ready": "lasagna", "needs": ["flour", "milk", "butter", "sheets", "ragu", "cheese"]},
	"hachis": {"name": "le hachis parmentier", "menu": "Hachis parmentier", "ready": "hachis", "needs": ["raw_potatoes", "milk", "butter", "raw_steak", "cheese"]},
	"burger": {"name": "le burger", "menu": "Burger", "ready": "burgers", "needs": ["buns", "raw_steak", "cheese", "salad", "tomatoes"]},
	"mash": {"name": "la purée", "menu": "Purée", "ready": "mash", "needs": ["raw_potatoes", "milk", "butter"]},
	"broccoli": {"name": "les brocolis", "menu": "Brocolis", "ready": "cooked_broccoli", "needs": ["raw_broccoli", "butter"]},
	"peas": {"name": "les petits pois", "menu": "Petits pois", "ready": "cooked_peas", "needs": ["raw_peas", "butter"]},
	"fries": {"name": "les frites", "menu": "Frites", "ready": "fries", "needs": ["raw_potatoes"]},
	"carrots": {"name": "les carottes", "menu": "Carottes", "ready": "cooked_carrots", "needs": ["raw_carrots", "butter"]},
	"beans": {"name": "les haricots verts", "menu": "Haricots verts", "ready": "cooked_beans", "needs": ["raw_beans", "butter"]},
	"omelette": {"name": "l'omelette", "menu": "Omelette", "ready": "omelettes", "needs": ["eggs", "milk"]},
	"lentils": {"name": "la saucisse lentilles", "menu": "Saucisse lentilles", "ready": "lentil_dish", "needs": ["raw_lentils", "raw_sausage", "onions"]},
	"dauphinois": {"name": "le gratin dauphinois", "menu": "Gratin dauphinois", "ready": "dauphinois", "needs": ["raw_potatoes", "garlic", "cream", "cheese"]},
	"couscous": {"name": "le couscous", "menu": "Couscous", "ready": "couscous", "needs": ["semolina", "raw_merguez", "raw_courgettes"]},
	"chili": {"name": "le chili", "menu": "Chili con carne", "ready": "chili", "needs": ["red_beans", "raw_steak", "onions"]},
	"curry": {"name": "le curry", "menu": "Curry de poulet", "ready": "curry", "needs": ["raw_rice", "curry_sauce", "raw_chicken", "onions"]},
	"paella": {"name": "la paella", "menu": "Paella", "ready": "paella", "needs": ["raw_rice", "raw_chicken", "prawns", "peppers"]},
	"croque": {"name": "le croque-monsieur", "menu": "Croque-monsieur", "ready": "croques", "needs": ["toast", "ham", "cheese"]},
	"quiche": {"name": "la part de quiche", "menu": "Quiche lorraine", "ready": "quiche", "needs": ["pastry", "ham", "eggs", "cream"]},
	"cordon": {"name": "le cordon bleu", "menu": "Cordon bleu", "ready": "cordons", "needs": ["raw_chicken", "ham", "cheese", "breadcrumbs"]},
	"tartiflette": {"name": "la tartiflette", "menu": "Tartiflette", "ready": "tartiflette", "needs": ["raw_potatoes", "ham", "cheese"]},
	"beef_carrots": {"name": "le bœuf carottes", "menu": "Bœuf carottes", "ready": "beef_stew", "needs": ["raw_beef", "raw_carrots"]},
	"ratatouille": {"name": "la ratatouille", "menu": "Ratatouille", "ready": "ratatouille", "needs": ["raw_courgettes", "raw_aubergines", "tomatoes"]},
	"bread": {"name": "le pain", "menu": "Pain", "ready": "bread", "needs": ["baguettes"]},
	"grated_carrots": {"name": "les carottes râpées", "menu": "Carottes râpées", "ready": "grated_carrots", "needs": ["raw_carrots", "lemons"]},
	"cucumbers": {"name": "la salade de concombre", "menu": "Salade de concombre", "ready": "cucumbers", "needs": ["raw_cucumbers", "lemons", "cream"]},
	"soup": {"name": "la soupe", "menu": "Soupe de légumes", "ready": "soup", "needs": ["raw_carrots", "raw_potatoes", "cream"]},
	"egg_mayo": {"name": "l'œuf mayonnaise", "menu": "Œuf mayonnaise", "ready": "egg_mayo", "needs": ["eggs", "mayo", "salad"]},
	"tomato_salad": {"name": "la salade de tomates", "menu": "Salade de tomates", "ready": "cut_tomatoes", "needs": ["tomatoes"]},
	"yogurt": {"name": "le yaourt", "menu": "Yaourt", "ready": "yogurt", "needs": ["yogurt"]},
	"fruit": {"name": "le fruit", "menu": "Fruit", "ready": "apples", "needs": ["apples"]},
	"orange": {"name": "l'orange", "menu": "Orange", "ready": "oranges", "needs": ["oranges"]},
	"pear": {"name": "la poire", "menu": "Poire", "ready": "pears", "needs": ["pears"]},
	"galette": {"name": "la galette", "menu": "Galette des rois", "ready": "galette_slices", "needs": ["almonds", "sugar", "butter", "pastry", "eggs"]},
	"crepes": {"name": "la crêpe", "menu": "Crêpe au sucre", "ready": "crepes", "needs": ["flour", "eggs", "milk", "sugar"]},
	"donuts": {"name": "le beignet", "menu": "Beignet", "ready": "donuts", "needs": ["flour", "eggs", "milk", "sugar"]},
	"log": {"name": "la bûche", "menu": "Bûche de Noël", "ready": "log_slices", "needs": ["flour", "eggs", "sugar", "cream", "chocolate"]},
	"tart": {"name": "la part de tarte", "menu": "Tarte aux pommes", "ready": "tart", "needs": ["pastry", "apples", "sugar"]},
	"mousse": {"name": "la mousse au chocolat", "menu": "Mousse au chocolat", "ready": "mousse", "needs": ["chocolate", "eggs", "sugar"]},
	"compote": {"name": "la compote", "menu": "Compote de pommes", "ready": "compote", "needs": ["apples", "sugar"]},
}

## What is ordered, for free. One of anything always makes `Config.LOT` helpings of the recipe.
## Meat, fruit and vegetables are counted one by one. The rest comes in bags, jars… (`unit`), each one
## enough for `per` helpings: they are counted in bags everywhere on screen, and in helpings in the stock.
## `times`: the dishes that take it more than once, and how many times (a galette has pastry under and over).
## What is put away stays for the next days (progress.gd).
const GOODS := {
	"raw_steak": {"name": "Steaks", "words": "steaks crus"},
	"fillets": {"name": "Poisson", "words": "filets de poisson"},
	"raw_chicken": {"name": "Poulet", "words": "cuisses de poulet"},
	"raw_pasta": {"name": "Pâtes", "unit": "paquet", "of": "de pâtes", "per": 4},
	"raw_spaghetti": {"name": "Spaghettis", "unit": "paquet", "of": "de spaghettis", "per": 4},
	"ragu": {"name": "Sauce bolognaise", "unit": "pot", "of": "de sauce bolognaise", "per": 4},
	"sheets": {"name": "Feuilles de lasagne", "unit": "paquet", "of": "de feuilles de lasagne", "per": 4},
	"flour": {"name": "Farine", "unit": "sac", "of": "de farine", "per": 4},
	"cheese": {"name": "Fromage", "unit": "bloc", "of": "de fromage", "per": 4},
	"raw_potatoes": {"name": "Pommes de terre", "words": "pommes de terre"},
	"raw_carrots": {"name": "Carottes", "words": "carottes"},
	"raw_beans": {"name": "Haricots verts", "unit": "cagette", "of": "de haricots verts", "per": 4},
	"raw_broccoli": {"name": "Brocolis", "words": "brocolis"},
	"raw_peas": {"name": "Petits pois", "unit": "cagette", "of": "de petits pois", "per": 4},
	"raw_cucumbers": {"name": "Concombres", "words": "concombres"},
	"yogurt": {"name": "Yaourts", "words": "yaourts"},
	"apples": {"name": "Pommes", "words": "pommes"},
	"oranges": {"name": "Oranges", "words": "oranges"},
	"pears": {"name": "Poires", "words": "poires"},
	"eggs": {"name": "Œufs", "words": "œufs"},
	"buns": {"name": "Pains à burger", "words": "pains à burger"},
	"salad": {"name": "Salade", "unit": "salade", "of": "", "per": 4},
	"tomatoes": {"name": "Tomates", "words": "tomates"},
	"cream": {"name": "Crème", "unit": "brique", "of": "de crème", "per": 4},
	"raw_sausage": {"name": "Saucisses", "words": "saucisses"},
	"raw_merguez": {"name": "Merguez", "words": "merguez"},
	"raw_lentils": {"name": "Lentilles", "unit": "sac", "of": "de lentilles", "per": 4},
	"semolina": {"name": "Semoule", "unit": "sac", "of": "de semoule", "per": 4},
	"red_beans": {"name": "Haricots rouges", "unit": "boîte", "of": "de haricots rouges", "per": 4},
	"raw_rice": {"name": "Riz", "unit": "sac", "of": "de riz", "per": 4},
	"curry_sauce": {"name": "Sauce curry", "unit": "pot", "of": "de sauce curry", "per": 4},
	"prawns": {"name": "Crevettes", "unit": "barquette", "of": "de crevettes", "per": 4},
	"baguettes": {"name": "Baguettes", "unit": "baguette", "of": "", "per": 4},
	"pastry": {"name": "Pâte feuilletée", "unit": "paquet", "of": "de pâte feuilletée", "per": 4, "times": {"galette": 2}},
	"milk": {"name": "Lait", "unit": "brique", "of": "de lait", "per": 4},
	"butter": {"name": "Beurre", "unit": "plaquette", "of": "de beurre", "per": 4},
	"almonds": {"name": "Amandes", "unit": "sachet", "of": "d'amandes", "per": 4},
	"raw_beef": {"name": "Bœuf", "words": "pièces de bœuf"},
	"raw_courgettes": {"name": "Courgettes", "words": "courgettes"},
	"raw_aubergines": {"name": "Aubergines", "words": "aubergines"},
	"ham": {"name": "Jambon", "unit": "paquet", "of": "de jambon", "per": 4},
	"toast": {"name": "Pain de mie", "unit": "paquet", "of": "de pain de mie", "per": 4},
	"mayo": {"name": "Mayonnaise", "unit": "pot", "of": "de mayonnaise", "per": 4},
	"sugar": {"name": "Sucre", "unit": "paquet", "of": "de sucre", "per": 4},
	"chocolate": {"name": "Chocolat", "unit": "tablette", "of": "de chocolat", "per": 4},
	"onions": {"name": "Oignons", "words": "oignons"},
	"peppers": {"name": "Poivrons", "words": "poivrons"},
	"lemons": {"name": "Citrons", "words": "citrons"},
	"garlic": {"name": "Ail", "unit": "tête", "of": "d'ail", "per": 4},
	"herbs": {"name": "Herbes", "unit": "bouquet", "of": "d'herbes", "per": 4},
	"breadcrumbs": {"name": "Chapelure", "unit": "paquet", "of": "de chapelure", "per": 4},
	"bacon": {"name": "Lardons", "unit": "barquette", "of": "de lardons", "per": 4},
}


## The big dishes: one cooking, with one pack of each thing, makes twice as many helpings of them. For the others, one pack makes `Config.LOT`.
const BIG := ["bolognese", "napolitana", "carbonara", "couscous", "chili", "curry", "paella", "lentil_dish", "beef_stew", "ratatouille", "soup", "mash", "cooked_carrots", "cooked_peas", "cooked_beans", "cooked_broccoli", "bread", "fries",
	"grated_carrots", "cucumbers", "mousse", "log_slices", "compote", "slices", "quiche", "tart", "galette_slices", "lasagna", "hachis", "dauphinois", "tartiflette", "raw_cordon"]

## Dishes of pasta, potatoes, rice, grain or dough: one of them is enough on a plate.
const STARCHY := ["fries", "mash", "pasta", "tomato_pasta", "carbonara", "lasagna", "hachis", "dauphinois", "pizza", "lentils", "couscous", "chili", "curry", "paella", "croque", "quiche", "tartiflette"]
const WITH_SIDE := ["croque", "quiche"]  # …but those want a vegetable
const ALONE := ["pasta", "tomato_pasta", "carbonara", "lasagna", "hachis", "dauphinois", "pizza", "lentils", "couscous", "chili", "curry", "paella", "tartiflette", "beef_carrots", "ratatouille"]  # a full plate already: nothing beside them. All the others have a side
const FRIED := ["fish", "cordon", "fries", "donuts"]  # one of these a day, at most: the first ones stay
const FROM := {"pasta": "Italie", "carbonara": "Italie", "pizza": "Italie", "lasagna": "Italie", "burger": "États-Unis", "couscous": "Maroc", "chili": "Mexique", "curry": "Inde", "paella": "Espagne"}
const ABROAD := ["pasta", "burger", "couscous", "carbonara", "chili", "pizza", "lasagna", "curry", "paella"]  # dishes from elsewhere, in the order they come: on Wednesdays only
const MEATLESS := ["omelette", "tomato_pasta", "dauphinois", "ratatouille"]
const CLASSICS := ["cordon", "croque", "quiche", "beef_carrots", "tartiflette"]  # main dishes that take turns with those of the menus, once known…
const STARTERS := ["egg_mayo", "tomato_salad", "soup"]  # …the same for the starters…
const EASY_STARTERS := {"grated_carrots": ["peeler", "cutter"], "cucumbers": ["cutter"]}  # those they always know -> the machines they take
const DESSERTS := ["galette", "crepes", "donuts", "log", "tart", "mousse", "compote"]  # those that are cooked
const EASY_DESSERTS := ["yogurt", "fruit"]
const FRUITS := {"apples": "fruit", "oranges": "orange", "pears": "pear"}  # on a day with "fruit", cooks buy the ones they like -> what a kid takes
const WITH_DOUGH := ["pizza", "burger", "croque", "quiche"]  # no bread with those


## Made for one dish only, on the days there is one.
const ONLY_FOR := {"boiled_eggs": ["egg_mayo"], "cut_tomatoes": ["tomato_salad", "ratatouille", "tomato_pasta", "pasta", "pizza", "burger"], "cut_apples": ["tart"], "peeled_apples": ["compote"], "diced_ham": ["quiche", "pizza"], "boiled_potatoes": ["mash", "hachis"],
	"plain_carrots": ["carrots"], "shredded_carrots": ["grated_carrots"], "raw_fries": ["fries"], "raw_cordon": ["cordon"]}


## How many helpings come out, once `n` of everything went into `ready`. `foods`: all that is served. Tomatoes make as many as other
## starters, but not on a day with burgers: they go in those by four.
static func helpings(ready: String, n: int, foods: Array) -> int:
	return n * 2 if ready in BIG or ready == "cut_tomatoes" and "tomato_salad" in foods and not "burger" in foods else n


## Is this worth making today?
static func is_of_use(thing: String, day: Dictionary) -> bool:
	return not ONLY_FOR.has(thing) or (foods(day) + cold(day)).any(func(food): return food in ONLY_FOR[thing])


## What a day's big dishes hold, main dishes first, bread last.
static func foods(day: Dictionary) -> Array:
	return day.mains + day.sides + (["bread"] if day.get("bread", false) else [])


## The day's starters: none, one, or two.
static func starters(day: Dictionary) -> Array:
	return day.starters if day.has("starters") else [day.starter] if day.starter != "" else []


## What kids take themselves: the starters, then the desserts.
static func cold(day: Dictionary) -> Array:
	return starters(day) + day.desserts


## What can be put out for a food: any fruit will do.
static func fills(food: String) -> Array:
	return [] if food == "" else FRUITS.keys() if food == "fruit" else [FOODS[food].ready]


## The other way round, for what a kid takes from the cold display.
static func served_as(ready: String) -> String:
	return FRUITS[ready] if FRUITS.has(ready) else FOODS.keys().filter(func(food): return FOODS[food].ready == ready)[0]


## Everything a day's menu is made from, each thing once.
static func goods(day: Dictionary) -> Array:
	var out := []
	for food: String in foods(day) + cold(day):
		if food == "":
			continue
		for good: String in fills(food) if food == "fruit" else FOODS[food].needs:
			if not good in out and not good in day.get("without", []):
				out.append(good)
	return out


## More to buy than a day can take. Fruits count as one.
static func is_too_much(day: Dictionary) -> bool:
	var fruits := goods(day).filter(func(good): return FRUITS.has(good)).size()
	return goods(day).size() - maxi(0, fruits - 1) > Config.GOODS_MAX


## The day's sides that go with this main dish: none with a full plate, no fries with a quiche, and always fries with a burger.
static func sides_with(main: String, day: Dictionary) -> Array:
	if main == "burger" and "fries" in day.sides:
		return ["fries"]
	return day.sides.filter(func(side): return not (main in ALONE or main in STARCHY and side in STARCHY))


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


## How much comes at once: enough for four helpings of the recipe. `foods`: all that is served.
static func lot(good: String, foods: Array) -> int:
	var times: Dictionary = GOODS[good].get("times", {})
	return Config.LOT * foods.map(func(food): return times.get(food, 1)).reduce(func(most, n): return maxi(most, n), 1)


## Does it go in many dishes? Then a day can need a lot of it.
static func is_shared(good: String) -> bool:
	return FOODS.values().filter(func(food): return good in food.needs).size() >= Config.SHARED_BY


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
static func lot_name(good: String, foods: Array) -> String:
	if not GOODS[good].has("per"):
		return "%s x%d" % [GOODS[good].name, lot(good, foods)]
	var some := words(good, lot(good, foods)).split(" ", true, 1)  # "1", "sac de farine"
	return "%s x%s" % [some[1].left(1).to_upper() + some[1].substr(1), some[0]]


## The same without its pack, where there is little room: "Farine x1".
static func short_name(good: String, foods: Array) -> String:
	return "%s x%d" % [GOODS[good].name, units(good, lot(good, foods)) if GOODS[good].has("per") else lot(good, foods)]


## Empty: the first day of a kitchen.
static func start_stock() -> Dictionary:
	var out := {}
	for good: String in GOODS:
		out[good] = 0
	return out


## The menu in lines: starters, main dishes, sides, desserts.
static func lines(day: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	for group: Array in [starters(day), day.mains, day.sides, ["bread" if day.get("bread", false) else ""], day.desserts]:
		group = group.filter(func(food): return food != "")
		if not group.is_empty():
			var text: String = " ou ".join(group.map(func(food): return FOODS[food].menu.to_lower()))
			out.append(text.left(1).to_upper() + text.substr(1))
	return out
