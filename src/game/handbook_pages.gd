extends RefCounted
## What the "Manuel de cuisine" says (src/ui/handbook.gd): a page for each dish this kitchen can make, and for each
## machine, those it does not have yet too. Of the dishes that are still to be won, only the shadow shows.

const Config = preload("res://src/game/config.gd")
const Gifts = preload("res://src/game/gifts.gd")
const Items = preload("res://src/game/items.gd")
const Menu = preload("res://src/game/menu.gd")
const Steps = preload("res://src/game/steps.gd")

## Its tabs: [name, icon].
const PARTS := {"mains": ["Plats", "steaks"], "sides": ["Légumes", "fries"], "starters": ["Entrées", "bowl_cucumbers"], "desserts": ["Desserts", "tart"], "machines": ["Appareils", "at_oven"]}
const SIDES := ["mash", "broccoli", "peas", "beans", "carrots", "fresh_fries", "ratatouille"]
const STARTERS := ["grated_carrots", "cucumbers", "tomato_salad", "egg_mayo", "soup", "bread"]
const MACHINES := {"grill": "Plaque", "pot": "Marmite", "prep_board": "Planche", "mixer": "Batteur", "sink": "Évier", "fridge": "Frigo", "pantry": "Étagères",
	"fryer": "Friteuse", "cutter": "Découpeuse", "peeler": "Éplucheuse", "oven": "Four", "dishwasher": "Lave-vaisselle"}
## What each of them turns into what: [icon, icon, name]. The others keep things (`kept`).
const MAKES := {
	"grill": [["raw_steak", "steaks", "Steaks"], ["beaten_eggs", "omelettes", "Omelettes"], ["raw_sausage", "sausages", "Saucisses"], ["raw_merguez", "merguez", "Merguez"], ["raw_beef", "beef", "Bœuf"], ["batter", "plain_crepes", "Crêpes"], ["bacon", "grilled_bacon", "Lardons"]],
	"pot": [["raw_pasta", "boiled_pasta", "Pâtes"], ["raw_spaghetti", "boiled_spaghetti", "Spaghettis"], ["peeled", "boiled_potatoes", "Pommes de terre"], ["raw_broccoli", "bowl_broccoli", "Brocolis"], ["raw_peas", "bowl_peas", "Petits pois"], ["raw_beans", "bowl_beans", "Haricots verts"],
		["peeled_carrots", "bowl_carrots", "Carottes"], ["raw_lentils", "lentil_dish", "Saucisse lentilles"], ["semolina", "couscous", "Couscous"], ["red_beans", "chili", "Chili con carne"], ["raw_rice", "curry", "Curry de poulet"],
		["raw_rice", "paella", "Paella"], ["beef", "beef_stew", "Bœuf carottes"], ["cut_courgettes", "ratatouille", "Ratatouille"], ["peeled_carrots", "soup", "Soupe de légumes"], ["eggs", "boiled_eggs", "Œufs durs"],
		["peeled_apples", "compote", "Compote de pommes"], ["chocolate", "melted_chocolate", "Chocolat fondu"]],
	"prep_board": [["pizza_dough", "raw_pizza", "Pizza"], ["sheets", "raw_lasagna", "Lasagnes"], ["mash", "raw_hachis", "Hachis parmentier"], ["peeled", "raw_dauphinois", "Gratin dauphinois"], ["ham", "raw_tartiflette", "Tartiflette"],
		["toast", "raw_croque", "Croque-monsieur"], ["diced_ham", "raw_quiche", "Quiche lorraine"], ["buns", "burgers", "Burger"], ["boiled_eggs", "egg_mayo", "Œuf mayonnaise"], ["cut_apples", "raw_tart", "Tarte aux pommes"],
		["frangipane", "raw_galette", "Galette des rois"], ["melted_chocolate", "mousse", "Mousse au chocolat"], ["raw_log", "log_slices", "Bûche de Noël"], ["onions", "cut_onions", "Oignons"], ["tomatoes", "cut_tomatoes", "Tomates"], ["raw_courgettes", "cut_courgettes", "Courgettes"], ["peppers", "cut_peppers", "Poivrons"], ["dough", "raw_donuts", "Beignets"]],
	"mixer": [["beaten_eggs", "Œufs battus"], ["batter", "Pâte à crêpes"], ["dough", "Pâte à beignets"], ["mash", "Purée"], ["pizza_dough", "Pâte à pizza"], ["white_sauce", "Sauce blanche"], ["frangipane", "Frangipane"], ["log_batter", "Pâte à biscuit"]],
	"sink": [["dirty", "clean", "Assiettes"], ["carafe", "carafe", "Carafes"], ["boiled_pasta", "boiled_pasta", "Pâtes à égoutter"], ["boiled_spaghetti", "boiled_spaghetti", "Spaghettis à égoutter"]],
	"fryer": [["raw_fries", "fries", "Frites"], ["raw_fish", "cooked_fish", "Poisson pané"], ["raw_cordon", "cordons", "Cordons bleus"], ["raw_donuts", "plain_donuts", "Beignets"]],
	"cutter": [["peeled", "raw_fries", "Frites"], ["peeled_carrots", "grated_carrots", "Carottes râpées"], ["raw_cucumbers", "bowl_cucumbers", "Concombres"], ["tomatoes", "cut_tomatoes", "Tomates"], ["raw_courgettes", "cut_courgettes", "Courgettes"],
		["raw_aubergines", "cut_aubergines", "Aubergines"], ["cheese", "grated_cheese", "Fromage"], ["ham", "diced_ham", "Jambon"], ["apples", "cut_apples", "Pommes"], ["onions", "cut_onions", "Oignons"], ["peppers", "cut_peppers", "Poivrons"], ["baguettes", "bread", "Pain"]],
	"peeler": [["raw_potatoes", "peeled", "Pommes de terre"], ["raw_carrots", "peeled_carrots", "Carottes"], ["apples", "peeled_apples", "Pommes"]],
	"oven": [["herb_chicken", "roast_chicken", "Poulet rôti"], ["raw_chicken", "roast_chicken", "Poulet"], ["raw_pizza", "pizza", "Pizza"], ["raw_lasagna", "lasagna", "Lasagnes"], ["raw_hachis", "hachis", "Hachis parmentier"], ["raw_croque", "croques", "Croque-monsieur"],
		["raw_quiche", "quiche", "Quiche lorraine"], ["raw_dauphinois", "dauphinois", "Gratin dauphinois"], ["raw_tartiflette", "tartiflette", "Tartiflette"], ["raw_tart", "tart", "Tarte aux pommes"], ["raw_galette", "galette", "Galette des rois"], ["log_batter", "sponge", "Biscuit"]],
	"dishwasher": [["dirty", "clean", "Assiettes"]],
}

## The dishes each of these things is for. Those that are not here are a dish, or for all.
const FOR := {
	"steaks": ["steak", "pasta", "burger", "hachis", "chili"], "omelettes": ["omelette"], "beaten_eggs": ["omelette"], "sausages": ["lentils"], "merguez": ["couscous"], "beef": ["beef_carrots"],
	"batter": ["crepes"], "plain_crepes": ["crepes"], "grilled_bacon": ["carbonara"], "boiled_pasta": ["tomato_pasta", "carbonara"], "boiled_spaghetti": ["pasta"], "boiled_potatoes": ["mash", "hachis"],
	"bowl_broccoli": ["broccoli"], "bowl_peas": ["peas"], "bowl_beans": ["beans"], "bowl_carrots": ["carrots"], "lentil_dish": ["lentils"], "beef_stew": ["beef_carrots"], "boiled_eggs": ["egg_mayo"],
	"melted_chocolate": ["mousse"], "pizza_dough": ["pizza"], "raw_pizza": ["pizza"], "white_sauce": ["lasagna"], "raw_lasagna": ["lasagna"], "raw_hachis": ["hachis"], "raw_dauphinois": ["dauphinois"],
	"raw_tartiflette": ["tartiflette"], "raw_croque": ["croque"], "croques": ["croque"], "raw_quiche": ["quiche"], "burgers": ["burger"], "raw_tart": ["tart"], "frangipane": ["galette"], "raw_galette": ["galette"],
	"log_batter": ["log"], "sponge": ["log"], "log_slices": ["log"], "dough": ["donuts"], "raw_donuts": ["donuts"], "plain_donuts": ["donuts"], "mash": ["mash", "hachis"], "raw_fries": ["fresh_fries"],
	"fries": ["fresh_fries"], "raw_cordon": ["cordon"], "cooked_fish": ["fish"], "cordons": ["cordon"], "bowl_cucumbers": ["cucumbers"], "roast_chicken": ["chicken", "curry", "paella"],
	"sauce": ["tomato_pasta", "pasta", "pizza"], "cut_onions": ["pasta", "tomato_pasta", "pizza", "lentils", "chili", "curry"], "cut_tomatoes": ["tomato_pasta", "pasta", "pizza", "burger", "ratatouille", "tomato_salad"], "cut_courgettes": ["couscous", "ratatouille"],
	"cut_aubergines": ["ratatouille"], "cut_peppers": ["paella"], "grated_cheese": ["pizza", "hachis", "burger", "croque"], "diced_ham": ["pizza", "quiche"], "cut_apples": ["tart"],
	"peeled": ["mash", "hachis", "fresh_fries", "dauphinois", "tartiflette", "soup"], "peeled_carrots": ["carrots", "grated_carrots", "beef_carrots", "soup"], "peeled_apples": ["compote"],
}


## The pages of a tab: the dishes there are, and all machines, those the kitchen has first.
static func pages(part: String, game: Node) -> Array:
	var known: Array = (MACHINES.keys() if part == "machines" else dishes(part)).filter(is_known.bind(game))
	return known if part != "machines" else known + MACHINES.keys().filter(func(machine): return not machine in known)


## The dishes of a tab that are still to be won.
static func locked(part: String, game: Node) -> Array:
	return [] if part == "machines" else dishes(part).filter(func(dish): return not is_known(dish, game))


## All that can be cooked. Fruits share a page.
static func dishes(part: String) -> Array:
	match part:
		"sides":
			return SIDES
		"starters":
			return STARTERS
		"desserts":
			return Menu.EASY_DESSERTS + Menu.DESSERTS
	return Menu.FOODS.keys().filter(func(dish): return not dish in ["fries"] + SIDES + STARTERS + Menu.EASY_DESSERTS + Menu.DESSERTS + Menu.FRUITS.values())


## Can this kitchen make it, or does it have this machine?
static func is_known(page: String, game: Node) -> bool:
	var service: Node = game.service
	if page == "dishwasher":
		return game.stations.dishwasher.visible
	if MACHINES.has(page):
		return not Config.MACHINES.has(page) or page in service.owned
	if Gifts.RECIPES.has(page) and service.recipes != null and not page in service.recipes:
		return false
	return Steps.IN_SHORT.get(_version(page, game), []).all(func(thing): return not Config.MACHINES.has(thing) or thing in service.owned)


## [name, icon]
static func name_of(page: String) -> Array:
	return [MACHINES[page], "at_" + page] if MACHINES.has(page) else Steps.name_of(page)


static func steps(dish: String, game: Node) -> Array:
	return Steps.HOW[_version(dish, game)]


## What to buy for it.
static func goods(dish: String, game: Node) -> Array:
	if dish == "fruit":
		return Menu.FRUITS.keys()
	if dish == "fresh_fries":
		return Menu.FOODS.fries.needs
	return Menu.FOODS[dish].needs.filter(func(good): return good != "cheese" or _version(dish, game) != "plain_burger")


## What a machine makes for the dishes there are.
static func made(machine: String, game: Node) -> Array:
	return MAKES.get(machine, []).filter(func(it):
		var thing: String = it[0] if machine == "mixer" else it[1]
		return FOR.get(thing, [thing] if Menu.FOODS.has(thing) else []).any(is_known.bind(game)) or not FOR.has(thing) and not Menu.FOODS.has(thing))


## What a machine keeps for them.
static func kept(machine: String, game: Node) -> Array:
	if MAKES.has(machine):
		return []
	var needed := []
	for part: String in PARTS:
		if part != "machines":
			for dish: String in pages(part, game):
				needed += goods(dish, game)
	return game.stations[machine].holds.filter(func(good): return good in needed)


## Burgers have no cheese until something can cut it.
static func _version(dish: String, game: Node) -> String:
	return "plain_burger" if dish == "burger" and not "cutter" in game.service.owned else dish
