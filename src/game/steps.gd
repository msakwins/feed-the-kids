extends RefCounted
## How each dish is made, step by step: what the intro of a day shows
## (day_intro.gd).

const Calendar = preload("res://src/game/calendar.gd")
const Menu = preload("res://src/game/menu.gd")
const Config = preload("res://src/game/config.gd")
const Items = preload("res://src/game/items.gd")

## The steps of a dish: [where, what to do, what to take there], where = one of PLACES.
## The others: [where, what to do], where = the station, drawn in assets/icons as at_…; "" for another of these icons, given last.
const HOW := {
	"steak": [["grill", "Griller", ["raw_steak"]], ["dish", "Poser le plat", ["steaks"]]],
	"fish": [["counter", "Mélanger", ["fillets", "eggs"]], ["counter", "Ajouter la chapelure", ["breadcrumbs"]], ["fryer", "Frire", ["raw_fish"]], ["dish", "Poser le plat", ["cooked_fish"]]],
	"chicken": [["counter", "Mélanger", ["raw_chicken", "butter", "herbs"]], ["oven", "Rôtir", ["herb_chicken"]], ["dish", "Poser le plat", ["roast_chicken"]]],
	"pasta": [["grill", "Griller", ["raw_steak"]], ["prep_board", "Couper", ["tomatoes", "onions"]], ["counter", "Mélanger", ["sliced_tomatoes", "cut_onions"]], ["counter", "Mélanger", ["steaks", "tomato_onions"]], ["pot", "Cuire", ["raw_spaghetti"]], ["sink", "Égoutter", ["boiled_spaghetti"]], ["pot", "Ajouter la sauce", ["ragu"]], ["dish", "Poser le plat", ["bolognese"]]],
	"tomato_pasta": [["prep_board", "Couper", ["tomatoes", "onions"]], ["counter", "Mélanger", ["sliced_tomatoes", "cut_onions"]], ["pot", "Cuire", ["raw_pasta"]], ["sink", "Égoutter", ["boiled_pasta"]], ["pot", "Ajouter la sauce", ["tomato_onions"]], ["dish", "Poser le plat", ["napolitana"]]],
	"carbonara": [["grill", "Griller", ["bacon"]], ["counter", "Mélanger", ["grilled_bacon", "eggs", "cream"]], ["pot", "Cuire", ["raw_pasta"]], ["sink", "Égoutter", ["boiled_pasta"]], ["pot", "Ajouter la sauce", ["carbo"]], ["dish", "Poser le plat", ["carbonara"]]],
	"pizza": [["mixer", "Pétrir la pâte", ["flour"]], ["prep_board", "Couper", ["tomatoes", "onions"]], ["counter", "Mélanger", ["sliced_tomatoes", "cut_onions"]], ["cutter", "Couper", ["ham", "cheese"]], ["prep_board", "Étaler la pâte", ["pizza_dough"]], ["prep_board", "Garnir", ["tomato_onions", "diced_ham", "grated_cheese"]], ["oven", "Cuire", ["raw_pizza"]], ["dish", "Poser le plat", ["slices"]]],
	"lasagna": [["mixer", "Mélanger", ["flour", "milk", "butter"]], ["prep_board", "Garnir", ["sheets", "ragu"]], ["prep_board", "Recouvrir", ["white_sauce", "cheese"]], ["oven", "Cuire", ["raw_lasagna"]], ["dish", "Poser le plat", ["lasagna"]]],
	"hachis": [["peeler", "Éplucher", ["raw_potatoes"]], ["pot", "Cuire", ["peeled"]], ["mixer", "Mélanger", ["boiled_potatoes", "milk", "butter"]], ["grill", "Griller", ["raw_steak"]], ["cutter", "Râper", ["cheese"]], ["prep_board", "Garnir", ["steaks", "mash", "grated_cheese"]], ["oven", "Cuire", ["raw_hachis"]], ["dish", "Poser le plat", ["hachis"]]],
	"burger": [["grill", "Griller", ["raw_steak"]], ["cutter", "Couper", ["cheese", "tomatoes"]], ["counter", "Garnir", ["buns", "steaks", "salad"]], ["counter", "Ajouter", ["grated_cheese", "sliced_tomatoes"]], ["counter", "Fermer", ["buns"]], ["dish", "Poser le plat", ["burgers"]]],
	"plain_burger": [["grill", "Griller", ["raw_steak"]], ["prep_board", "Couper", ["tomatoes"]], ["counter", "Garnir", ["buns", "steaks", "salad"]], ["counter", "Ajouter", ["sliced_tomatoes"]], ["counter", "Fermer", ["buns"]], ["dish", "Poser le plat", ["burgers"]]],
	"mash": [["peeler", "Éplucher", ["raw_potatoes"]], ["pot", "Cuire", ["peeled"]], ["mixer", "Mélanger", ["boiled_potatoes", "milk", "butter"]], ["dish", "Poser le plat", ["mash"]]],
	"broccoli": [["pot", "Cuire", ["raw_broccoli"]], ["counter", "Ajouter du beurre", ["bowl_broccoli", "butter"]], ["dish", "Poser le plat", ["bowl_broccoli"]]],
	"peas": [["pot", "Cuire", ["raw_peas"]], ["counter", "Ajouter du beurre", ["bowl_peas", "butter"]], ["dish", "Poser le plat", ["bowl_peas"]]],
	"beans": [["pot", "Cuire", ["raw_beans"]], ["counter", "Ajouter du beurre", ["bowl_beans", "butter"]], ["dish", "Poser le plat", ["bowl_beans"]]],
	"carrots": [["peeler", "Éplucher", ["raw_carrots"]], ["pot", "Cuire", ["peeled_carrots"]], ["counter", "Ajouter du beurre", ["bowl_carrots", "butter"]], ["dish", "Poser le plat", ["bowl_carrots"]]],
	"fresh_fries": [["peeler", "Éplucher", ["raw_potatoes"]], ["cutter", "Couper", ["peeled"]], ["fryer", "Frire", ["raw_fries"]], ["dish", "Poser le plat", ["fries"]]],
	"grated_carrots": [["peeler", "Éplucher", ["raw_carrots"]], ["cutter", "Râper", ["peeled_carrots"]], ["counter", "Ajouter du citron", ["grated_carrots", "lemons"]], ["cold_0", "Remplir", ["grated_carrots"]]],
	"cucumbers": [["cutter", "Couper", ["raw_cucumbers"]], ["counter", "Mélanger", ["bowl_cucumbers", "lemons", "cream"]], ["cold_0", "Remplir", ["bowl_cucumbers"]]],
	"yogurt": [["cart", "Charger", ["yogurt"]], ["cold_1", "Remplir", ["yogurt"]]],
	"fruit": [["cart", "Charger", ["apples", "oranges", "pears"]], ["cold_1", "Remplir", ["apples", "oranges", "pears"]]],
	"omelette": [["mixer", "Mélanger", ["eggs", "milk"]], ["grill", "Cuire", ["beaten_eggs"]], ["dish", "Poser le plat", ["omelettes"]]],
	"lentils": [["grill", "Griller", ["raw_sausage"]], ["prep_board", "Couper", ["onions"]], ["pot", "Cuire", ["raw_lentils"]], ["pot", "Ajouter", ["sausages", "cut_onions"]], ["dish", "Poser le plat", ["lentil_dish"]]],
	"dauphinois": [["peeler", "Éplucher", ["raw_potatoes"]], ["prep_board", "Garnir", ["peeled", "garlic"]], ["prep_board", "Recouvrir", ["cream", "cheese"]], ["oven", "Cuire", ["raw_dauphinois"]], ["dish", "Poser le plat", ["dauphinois"]]],
	"couscous": [["grill", "Griller", ["raw_merguez"]], ["prep_board", "Couper", ["raw_courgettes"]], ["pot", "Cuire", ["semolina"]], ["pot", "Ajouter", ["merguez", "cut_courgettes"]], ["dish", "Poser le plat", ["couscous"]]],
	"chili": [["grill", "Griller", ["raw_steak"]], ["prep_board", "Couper", ["onions"]], ["pot", "Cuire", ["red_beans"]], ["pot", "Ajouter", ["steaks", "cut_onions"]], ["dish", "Poser le plat", ["chili"]]],
	"curry": [["oven", "Rôtir", ["raw_chicken"]], ["prep_board", "Couper", ["onions"]], ["pot", "Cuire", ["raw_rice"]], ["pot", "Ajouter", ["roast_chicken", "cut_onions", "curry_sauce"]], ["dish", "Poser le plat", ["curry"]]],
	"paella": [["oven", "Rôtir", ["raw_chicken"]], ["prep_board", "Couper", ["peppers"]], ["pot", "Cuire", ["raw_rice"]], ["pot", "Ajouter", ["roast_chicken", "cut_peppers", "prawns"]], ["dish", "Poser le plat", ["paella"]]],
	"bread": [["cutter", "Couper", ["baguettes"]], ["dish", "Poser le plat", ["bread"]]],
	"galette": [["mixer", "Mélanger", ["almonds", "sugar", "butter"]], ["prep_board", "Garnir", ["pastry", "frangipane"]], ["prep_board", "Recouvrir", ["pastry", "eggs"]], ["oven", "Cuire", ["raw_galette"]], ["prep_board", "Couper", ["galette"]], ["cold_1", "Remplir", ["galette_slices"]]],
	"crepes": [["mixer", "Mélanger", ["flour", "eggs", "milk"]], ["grill", "Cuire", ["batter"]], ["counter", "Ajouter du sucre", ["plain_crepes", "sugar"]], ["cold_1", "Remplir", ["crepes"]]],
	"donuts": [["mixer", "Mélanger", ["flour", "eggs", "milk"]], ["prep_board", "Découper", ["dough"]], ["fryer", "Frire", ["raw_donuts"]], ["counter", "Ajouter du sucre", ["plain_donuts", "sugar"]], ["cold_1", "Remplir", ["donuts"]]],
	"log": [["mixer", "Mélanger", ["flour", "eggs", "sugar"]], ["oven", "Cuire", ["log_batter"]], ["counter", "Garnir", ["sponge", "cream", "chocolate"]], ["prep_board", "Couper", ["raw_log"]], ["cold_1", "Remplir", ["log_slices"]]],
	"croque": [["cutter", "Râper", ["cheese"]], ["prep_board", "Garnir", ["toast", "ham"]], ["prep_board", "Recouvrir", ["grated_cheese"]], ["oven", "Cuire", ["raw_croque"]], ["dish", "Poser le plat", ["croques"]]],
	"quiche": [["cutter", "Couper", ["ham"]], ["prep_board", "Garnir", ["pastry", "diced_ham"]], ["prep_board", "Verser", ["eggs", "cream"]], ["oven", "Cuire", ["raw_quiche"]], ["dish", "Poser le plat", ["quiche"]]],
	"cordon": [["counter", "Garnir", ["raw_chicken", "ham", "cheese"]], ["counter", "Ajouter la chapelure", ["breadcrumbs"]], ["fryer", "Frire", ["raw_cordon"]], ["dish", "Poser le plat", ["cordons"]]],
	"tartiflette": [["peeler", "Éplucher", ["raw_potatoes"]], ["prep_board", "Garnir", ["peeled", "ham", "cheese"]], ["oven", "Cuire", ["raw_tartiflette"]], ["dish", "Poser le plat", ["tartiflette"]]],
	"beef_carrots": [["peeler", "Éplucher", ["raw_carrots"]], ["grill", "Griller", ["raw_beef"]], ["pot", "Cuire", ["beef", "peeled_carrots"]], ["dish", "Poser le plat", ["beef_stew"]]],
	"ratatouille": [["cutter", "Couper", ["raw_courgettes", "raw_aubergines", "tomatoes"]], ["pot", "Cuire", ["cut_courgettes", "cut_aubergines", "sliced_tomatoes"]], ["dish", "Poser le plat", ["ratatouille"]]],
	"soup": [["peeler", "Éplucher", ["raw_carrots", "raw_potatoes"]], ["pot", "Cuire", ["peeled_carrots", "peeled", "cream"]], ["cold_0", "Remplir", ["soup"]]],
	"egg_mayo": [["pot", "Cuire", ["eggs"]], ["prep_board", "Garnir", ["salad", "boiled_eggs", "mayo"]], ["cold_0", "Remplir", ["egg_mayo"]]],
	"tomato_salad": [["cutter", "Couper", ["tomatoes"]], ["cold_0", "Remplir", ["cut_tomatoes"]]],
	"tart": [["cutter", "Couper", ["apples"]], ["prep_board", "Garnir", ["pastry", "cut_apples", "sugar"]], ["oven", "Cuire", ["raw_tart"]], ["cold_1", "Remplir", ["tart"]]],
	"mousse": [["pot", "Fondre", ["chocolate"]], ["prep_board", "Mélanger", ["melted_chocolate", "eggs", "sugar"]], ["cold_1", "Remplir", ["mousse"]]],
	"compote": [["peeler", "Éplucher", ["apples"]], ["pot", "Cuire", ["peeled_apples", "sugar"]], ["cold_1", "Remplir", ["compote"]]],
	# What every day needs.
	"shop": [["order", "Commander\nles ingrédients"], ["", "Charger les caisses\nsur le chariot", "dolly"], ["fridge", "Tout ranger\nau bon endroit"]],
	"serve": [["plates", "Préparer l'assiette\ncommandée"], ["", "Servir\nl'enfant", "kid"]],
	"wash": [["trolley", "Amener le chariot\nen cuisine"], ["bin", "Vider les restes\nà la poubelle"], ["wash", "Laver les assiettes\ndans l'évier"], ["plates", "Ranger\nles assiettes"], ["trolley", "Ramener le chariot\ndans la salle"]],
	"water": [["", "Éponger\nles flaques", "puddle"], ["", "Changer\nla bonbonne", "bottle"], ["", "Laver les carafes\ndans l'évier", "carafe"]],
	# What comes later in the year.
	"rubbish": [["bin", "Sortir le sac\nde la poubelle"], ["", "Jeter le sac\nprès du camion", "truck"]],
	"messes": [["", "Un enfant glisse\navec son plateau", "trait_clumsy"], ["", "Prendre le balai\nau local électrique", "broom"], ["", "Balayer\nla salle", "mess"], ["", "Éponger\nla cuisine", "puddle"]],
	"allergies": [["", "L'aliment barré\nest interdit", "allergy"], ["dish", "Servir\nautre chose"], ["bin", "Jeter une assiette\nmal servie"]],
	"picnic": [["", "Prendre\nun sac", "bag"], ["dish", "Mettre les plats\ndans le sac"], ["", "Donner le sac\nà l'enfant", "kid"]],
	"toilets": [["", "Balayer\nle papier", "broom"], ["", "Éponger\nles flaques", "puddle"], ["", "Remettre\ndu papier", "toilet_paper"], ["", "Remettre\ndu savon", "soap"]],
	"inspector": [["", "Balayer et éponger\npartout", "broom"], ["bin", "Vider\nla poubelle"], ["", "Remettre\npapier et savon", "toilet_paper"], ["", "Plus de 10 / 20\nrapporte des pièces", "inspection"]],
	"power": [["", "Le courant\nest coupé", "power"], ["", "Relever les manettes\nau local électrique", "lever"]],
	"breaks": [["", "Une machine\nest en panne", "broken"], ["", "Prendre la clé\nau local électrique", "wrench"], ["", "Réparer\nla machine", "repair"]],
	"strike": [["", "Les enfants\nfont grève", "strike"], ["", "Ils refusent\nles légumes", "no_vegetables"], ["dish", "Cuisiner le plat\nréclamé"], ["", "Le service\nreprend", "kid"]],
	"fights": [["", "Deux enfants\nse battent", "fight"], ["", "Séparer\nles enfants", "kid"]],
	"cuts": [["", "Prendre la trousse\nau local électrique", "medikit"], ["", "Soigner\nl'enfant blessé", "plaster"]],
}
## The same in a few icons, for the board in the kitchen (recipe_board.gd): what to buy, and the
## machine that everything written before it goes in.
const IN_SHORT := {
	"steak": ["raw_steak", "grill"],
	"fish": ["fillets", "eggs", "breadcrumbs", "fryer"],
	"chicken": ["raw_chicken", "butter", "herbs", "oven"],
	"pasta": ["raw_spaghetti", "pot", "sink", "raw_steak", "grill", "tomatoes", "onions", "pot"],
	"tomato_pasta": ["raw_pasta", "pot", "sink", "tomatoes", "onions", "pot"],
	"carbonara": ["raw_pasta", "pot", "sink", "bacon", "grill", "eggs", "cream", "pot"],
	"pizza": ["flour", "mixer", "tomatoes", "onions", "ham", "cheese", "cutter", "prep_board", "oven"],
	"lasagna": ["flour", "milk", "butter", "mixer", "sheets", "ragu", "cheese", "prep_board", "oven"],
	"hachis": ["raw_potatoes", "peeler", "pot", "milk", "butter", "mixer", "raw_steak", "grill", "cheese", "cutter", "prep_board", "oven"],
	"burger": ["buns", "raw_steak", "grill", "cheese", "cutter", "salad", "tomatoes"],
	"plain_burger": ["buns", "raw_steak", "grill", "salad", "tomatoes"],
	"mash": ["raw_potatoes", "peeler", "pot", "milk", "butter", "mixer"],
	"broccoli": ["raw_broccoli", "pot", "butter"],
	"peas": ["raw_peas", "pot", "butter"],
	"beans": ["raw_beans", "pot", "butter"],
	"carrots": ["raw_carrots", "peeler", "pot", "butter"],
	"fresh_fries": ["raw_potatoes", "peeler", "cutter", "fryer"],
	"grated_carrots": ["raw_carrots", "peeler", "cutter", "lemons"],
	"cucumbers": ["raw_cucumbers", "cutter", "lemons", "cream"],
	"omelette": ["eggs", "milk", "mixer", "grill"],
	"lentils": ["raw_lentils", "pot", "raw_sausage", "grill", "onions", "pot"],
	"dauphinois": ["raw_potatoes", "peeler", "garlic", "cream", "cheese", "prep_board", "oven"],
	"couscous": ["semolina", "pot", "raw_merguez", "grill", "raw_courgettes", "pot"],
	"chili": ["red_beans", "pot", "raw_steak", "grill", "onions", "pot"],
	"curry": ["raw_rice", "pot", "raw_chicken", "oven", "onions", "curry_sauce", "pot"],
	"paella": ["raw_rice", "pot", "raw_chicken", "oven", "peppers", "prawns", "pot"],
	"bread": ["baguettes", "cutter"],
	"galette": ["almonds", "sugar", "butter", "mixer", "pastry", "eggs", "prep_board", "oven", "prep_board"],
	"crepes": ["flour", "eggs", "milk", "mixer", "grill", "sugar"],
	"donuts": ["flour", "eggs", "milk", "mixer", "prep_board", "fryer", "sugar"],
	"log": ["flour", "eggs", "sugar", "mixer", "oven", "cream", "chocolate", "prep_board"],
	"croque": ["toast", "ham", "cheese", "cutter", "prep_board", "oven"],
	"quiche": ["ham", "cutter", "pastry", "eggs", "cream", "prep_board", "oven"],
	"cordon": ["raw_chicken", "ham", "cheese", "breadcrumbs", "fryer"],
	"tartiflette": ["raw_potatoes", "peeler", "ham", "cheese", "prep_board", "oven"],
	"beef_carrots": ["raw_beef", "grill", "raw_carrots", "peeler", "pot"],
	"ratatouille": ["raw_courgettes", "raw_aubergines", "tomatoes", "cutter", "pot"],
	"soup": ["raw_carrots", "raw_potatoes", "peeler", "cream", "pot"],
	"egg_mayo": ["eggs", "pot", "salad", "mayo", "prep_board"],
	"tomato_salad": ["tomatoes", "cutter"],
	"tart": ["apples", "cutter", "pastry", "sugar", "prep_board", "oven"],
	"mousse": ["chocolate", "pot", "eggs", "sugar", "prep_board"],
	"compote": ["apples", "peeler", "sugar", "pot"],
}
## Not dishes: their name, icon, and the day they are explained.
const TOPICS := {"shop": ["Commander", "truck", 0], "serve": ["Servir", "plate", 0], "wash": ["Vaisselle", "wash", 0], "water": ["Eau", "carafe", 0],
	"messes": ["Ménage", "broom", Config.FROM_DAY.messes], "rubbish": ["Poubelle", "rubbish", Config.FROM_DAY.rubbish], "allergies": ["Allergies", "allergy", Config.FROM_DAY.allergies],
	"picnic": ["Pique-nique", "bag", Config.FROM_DAY.picnic],
	"power": ["Courant", "power", Config.FROM_DAY.power], "cuts": ["Bobos", "plaster", Config.FROM_DAY.cuts], "fights": ["Bagarres", "fight", Config.FROM_DAY.fights],
	"strike": ["Grève", "strike", -1],
	"toilets": ["Toilettes", "toilets", -1], "inspector": ["Inspection", "inspection", -1],  # see firsts()
	"breaks": ["Pannes", "wrench", Config.FROM_DAY.breaks]}
## How many steps on each row, for so many of them.
const ROWS := {4: [2, 2], 5: [3, 2], 6: [3, 3], 7: [4, 3], 8: [4, 4]}
## The name of each place, as it is said on a step.
const PLACES := {"mixer": "Batteur", "cutter": "Découpeuse", "prep_board": "Planche", "oven": "Four", "pot": "Marmite", "grill": "Plaque", "fryer": "Friteuse", "peeler": "Éplucheuse",
	"sink": "Évier", "counter": "Plan de travail", "dish": "Comptoir", "cart": "Chariot", "cold_0": "Entrées", "cold_1": "Desserts"}
## These stay hidden until they are there: Config.FIRST_MACHINES and Config.MACHINES.
const UNLOCKED := ["fridge", "grill", "pot", "oven", "fryer", "cutter", "peeler", "pantry"]
## What a new machine is wanted for, the best first (`brings`).
const WANTED := ["chicken", "pizza", "lasagna", "fresh_fries", "mash", "grated_carrots", "donuts", "fish", "cucumbers", "carrots", "bread",
	"galette", "curry", "paella", "hachis", "dauphinois", "croque", "quiche", "tart", "tartiflette", "cordon", "ratatouille", "soup", "compote", "beef_carrots", "tomato_salad"]


## The picture of one step: where it is done, or what comes out. On the board, a knife for what is cut and a rolling pin for the rest.
static func picture_of(step: Array) -> String:
	if step[0] == "":
		return step[2]
	if step[0] == "cart":
		return "cart"
	return "at_cutting" if step[0] == "prep_board" and step[1].begins_with("Couper") else "at_" + step[0]


## Is it a step of a dish, with what to take?
static func is_of_dish(step: Array) -> bool:
	return step.size() > 2 and step[2] is Array


## What a day asks cooks to make, main dishes first.
static func dishes(level: int, owned: Array = Config.MACHINES.keys(), recipes: Variant = null, alone := false) -> Array:
	var day := Calendar.day(level, 0, owned, recipes, Config.NORMAL, alone)
	var out: Array = []
	for food: String in Menu.foods(day) + Menu.cold(day):
		if food != "":
			out.append("plain_burger" if food == "burger" and not "cheese" in Menu.goods(day) else "fresh_fries" if food == "fries" else food)
	return out


## Explained the first day they can happen, whenever this kitchen gets there: older saves are past that day.
const WHEN_FIRST := ["toilets", "strike", "inspector"]


## Those of today. The strike and the inspector wait for a day when nothing else is new. `can_strike`: does the menu fit?
static func firsts(level: int, known: Array, can_strike: bool) -> Array:
	var is_quiet: bool = not Config.TROUBLES.any(func(other): return not other in WHEN_FIRST and Config.FROM_DAY[other] == level)
	var out := WHEN_FIRST.filter(func(what): return level >= Config.FROM_DAY[what] and not what in known and (what == "toilets" or is_quiet) and (what != "strike" or can_strike))
	if "strike" in out:
		out.erase("inspector")
	return out


## The other things explained on a day.
static func topics(level: int) -> Array:
	return TOPICS.keys().filter(func(topic): return TOPICS[topic][2] == level)


## Of a dish: [name, icon].
static func name_of(dish: String) -> Array:
	if dish == "fresh_fries":
		return ["Frites maison", "fries"]
	if dish == "plain_burger":
		dish = "burger"
	return [Menu.FOODS[dish].menu, Items.icon_of_food(dish)]


## The dishes that one of Config.MACHINES brings to a kitchen that has `owned` ones, `most` at most.
static func brings(kind: String, owned: Array, most: int) -> Array:
	var there := Config.FIRST_MACHINES + owned + [kind]
	return WANTED.filter(func(dish): return kind in IN_SHORT[dish] and IN_SHORT[dish].all(func(thing): return not thing in UNLOCKED or thing in there)).slice(0, most)


## How a new machine comes in.
static func delivery(machine: String) -> Array:
	return [["", "Pousser le carton\nen cuisine", "dolly"], ["", "Déballer\nla machine", "at_" + machine]]


## The machines that the dishes of a day go through.
static func used_on(level: int, owned: Array, recipes: Variant = null) -> Array:
	var out := []
	for dish: String in dishes(level, owned, recipes):
		for thing: String in IN_SHORT.get(dish, []):
			if thing in UNLOCKED and not thing in out:
				out.append(thing)
	return out
