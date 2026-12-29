extends RefCounted
## How each dish is made, step by step: what the intro of a day shows
## (day_intro.gd).

const Calendar = preload("res://src/game/calendar.gd")
const Menu = preload("res://src/game/menu.gd")
const Config = preload("res://src/game/config.gd")
const Items = preload("res://src/game/items.gd")

## The steps: [where, what to do]. Where = the station, drawn in assets/icons as at_…;
## "" for another of these icons, given last. Six at most: fetching a thing is only said
## where there is little else to do.
const HOW := {
	"steak": [["order", "Commander\ndes steaks"], ["", "Ranger les caisses\nau frigo", "dolly"], ["grill", "Griller les steaks\nsur la plaque"], ["dish", "Poser le plat\nau comptoir"]],
	"fish": [["fridge", "Sortir le poisson\ndu frigo"], ["fryer", "Plonger le poisson\ndans l'huile"], ["dish", "Poser le plat\nau comptoir"]],
	"chicken": [["fridge", "Sortir le poulet\ndu frigo"], ["oven", "Rôtir le poulet\nau four"], ["dish", "Poser le plat\nau comptoir"]],
	"pasta": [["pot", "Cuire les pâtes\ndans la marmite"], ["", "Égoutter les pâtes\ndans l'évier", "at_sink"], ["", "Ajouter\nla sauce bolognaise", "ragu"], ["dish", "Poser le plat\nau comptoir"]],
	"tomato_pasta": [["pot", "Cuire les pâtes\ndans la marmite"], ["", "Égoutter les pâtes\ndans l'évier", "at_sink"], ["", "Ajouter\nla sauce tomate", "sauce"], ["dish", "Poser le plat\nau comptoir"]],
	"carbonara": [["pot", "Cuire les pâtes\ndans la marmite"], ["", "Égoutter les pâtes\ndans l'évier", "at_sink"], ["", "Ajouter\nla sauce carbonara", "carbo"], ["dish", "Poser le plat\nau comptoir"]],
	"pizza": [["cutter", "Couper\nle fromage"], ["prep_board", "Garnir la pâte de\nsauce et fromage"], ["oven", "Cuire la pizza\nau four"], ["", "Couper la pizza\nen parts", "slices"], ["dish", "Poser le plat\nau comptoir"]],
	"lasagna": [["prep_board", "Disposer les feuilles\ndans le plat"], ["", "Étaler\nla sauce bolognaise", "ragu"], ["", "Parsemer\nde fromage", "cheese"], ["oven", "Cuire les lasagnes\nau four"], ["dish", "Poser le plat\nau comptoir"]],
	"hachis": [["peeler", "Éplucher les\npommes de terre"], ["pot", "Préparer\nla purée"], ["grill", "Griller\nles steaks"], ["cutter", "Couper\nle fromage"], ["prep_board", "Superposer viande,\npurée et fromage"], ["oven", "Cuire au four\npuis servir"]],
	"burger": [["grill", "Griller\nles steaks"], ["cutter", "Couper\nle fromage"], ["", "Garnir les pains\nsur un comptoir", "buns"], ["", "Ajouter salade\net tomates", "tomatoes"], ["", "Fermer\nles burgers", "burgers"], ["dish", "Poser le plat\nau comptoir"]],
	"plain_burger": [["grill", "Griller\nles steaks"], ["", "Poser les steaks\nsur les pains", "buns"], ["", "Ajouter salade\net tomates", "tomatoes"], ["", "Fermer\nles burgers", "burgers"], ["dish", "Poser le plat\nau comptoir"]],
	"mash": [["peeler", "Éplucher les\npommes de terre"], ["pot", "Préparer la purée\ndans la marmite"], ["dish", "Poser le plat\nau comptoir"]],
	"broccoli": [["freezer", "Sortir les brocolis\ndu congélateur"], ["pot", "Cuire les brocolis\ndans la marmite"], ["dish", "Poser le plat\nau comptoir"]],
	"peas": [["freezer", "Sortir les petits pois\ndu congélateur"], ["pot", "Cuire les petits pois\ndans la marmite"], ["dish", "Poser le plat\nau comptoir"]],
	"beans": [["freezer", "Sortir les haricots\ndu congélateur"], ["pot", "Cuire les haricots\ndans la marmite"], ["dish", "Poser le plat\nau comptoir"]],
	"carrots": [["peeler", "Éplucher\nles carottes"], ["pot", "Cuire les carottes\ndans la marmite"], ["dish", "Poser le plat\nau comptoir"]],
	"fries": [["freezer", "Sortir les frites\ndu congélateur"], ["fryer", "Plonger les frites\ndans l'huile"], ["dish", "Poser le plat\nau comptoir"]],
	"fresh_fries": [["peeler", "Éplucher les\npommes de terre"], ["cutter", "Couper\nles frites"], ["fryer", "Plonger les frites\ndans l'huile"], ["dish", "Poser le plat\nau comptoir"]],
	"grated_carrots": [["peeler", "Éplucher\nles carottes"], ["cutter", "Râper\nles carottes"], ["cold_0", "Garnir les étagères\nde la salle"]],
	"cucumbers": [["fridge", "Sortir les concombres\ndu frigo"], ["cutter", "Couper les concombres\nen rondelles"], ["cold_0", "Garnir les étagères\nde la salle"]],
	"yogurt": [["", "Charger les yaourts\ndans le chariot", "cart"], ["cold_1", "Remplir\nle frigo"]],
	"fruit": [["", "Charger les fruits\ndans le chariot", "cart"], ["cold_1", "Remplir\nle frigo"]],
	"omelette": [["fridge", "Sortir les œufs\ndu frigo"], ["grill", "Cuire les omelettes\nsur la plaque"], ["dish", "Poser le plat\nau comptoir"]],
	"lentils": [["pot", "Cuire les lentilles\ndans la marmite"], ["grill", "Griller\nles saucisses"], ["", "Ajouter les saucisses\naux lentilles", "sausages"], ["dish", "Poser le plat\nau comptoir"]],
	"dauphinois": [["peeler", "Éplucher les\npommes de terre"], ["prep_board", "Garnir le plat\nde pommes de terre"], ["", "Verser\nla crème", "cream"], ["", "Parsemer\nde fromage", "cheese"], ["oven", "Cuire au four\npuis servir"]],
	"couscous": [["pot", "Cuire la semoule\ndans la marmite"], ["grill", "Griller\nles merguez"], ["", "Ajouter les merguez\nà la semoule", "merguez"], ["dish", "Poser le plat\nau comptoir"]],
	"chili": [["pot", "Cuire les haricots\ndans la marmite"], ["grill", "Griller\nles steaks"], ["", "Ajouter les steaks\naux haricots", "steaks"], ["dish", "Poser le plat\nau comptoir"]],
	"curry": [["pot", "Cuire le riz\ndans la marmite"], ["oven", "Cuire le poulet\nau four"], ["", "Ajouter le poulet\nau riz", "roast_chicken"], ["", "Ajouter\nla sauce curry", "curry_sauce"], ["dish", "Poser le plat\nau comptoir"]],
	"paella": [["pot", "Cuire le riz\ndans la marmite"], ["oven", "Cuire le poulet\nau four"], ["", "Ajouter le poulet\nau riz", "roast_chicken"], ["", "Ajouter\nles crevettes", "prawns"], ["dish", "Poser le plat\nau comptoir"]],
	"bread": [["pantry", "Prendre\nles baguettes"], ["cutter", "Couper le pain\nen tranches"], ["dish", "Poser le plat\nau comptoir"]],
	"galette": [["prep_board", "Étaler\nune pâte"], ["", "Ajouter\nla frangipane", "frangipane"], ["", "Recouvrir\nd'une autre pâte", "pastry"], ["oven", "Cuire la galette\nau four"], ["", "Couper la galette\nen parts", "galette_slices"], ["cold_1", "Garnir le frigo\nde la salle"]],
	"crepes": [["fridge", "Sortir la pâte\ndu frigo"], ["grill", "Cuire les crêpes\nsur la plaque"], ["cold_1", "Garnir le frigo\nde la salle"]],
	"donuts": [["fridge", "Sortir la pâte\ndu frigo"], ["fryer", "Cuire les beignets\ndans la friteuse"], ["cold_1", "Garnir le frigo\nde la salle"]],
	"log": [["freezer", "Sortir la bûche\ndu congélateur"], ["prep_board", "Couper la bûche\nen parts"], ["cold_1", "Garnir le frigo\nde la salle"]],
	"croque": [["cutter", "Couper\nle fromage"], ["prep_board", "Poser le jambon\nsur le pain"], ["", "Ajouter pain\net fromage", "grated_cheese"], ["oven", "Cuire les croques\nau four"], ["dish", "Poser le plat\nau comptoir"]],
	"quiche": [["cutter", "Couper\nle jambon"], ["prep_board", "Étaler la pâte\net le jambon"], ["", "Verser\nles œufs", "eggs"], ["", "Verser\nla crème", "cream"], ["oven", "Cuire la quiche\nau four"], ["dish", "Poser le plat\nau comptoir"]],
	"cordon": [["fridge", "Sortir les cordons\nbleus du frigo"], ["fryer", "Plonger les cordons\nbleus dans l'huile"], ["dish", "Poser le plat\nau comptoir"]],
	"tartiflette": [["peeler", "Éplucher les\npommes de terre"], ["prep_board", "Garnir le plat\nde pommes de terre"], ["", "Ajouter\nle jambon", "ham"], ["", "Poser\nle fromage", "cheese"], ["oven", "Cuire au four\npuis servir"]],
	"beef_carrots": [["peeler", "Éplucher\nles carottes"], ["grill", "Griller\nle bœuf"], ["pot", "Cuire bœuf et carottes\ndans la marmite"], ["dish", "Poser le plat\nau comptoir"]],
	"ratatouille": [["cutter", "Couper courgettes\net aubergines"], ["", "Couper\nles tomates", "cut_tomatoes"], ["pot", "Cuire le tout\ndans la marmite"], ["dish", "Poser le plat\nau comptoir"]],
	"soup": [["peeler", "Éplucher carottes\net pommes de terre"], ["pot", "Mettre les légumes\ndans la marmite"], ["", "Ajouter\nla crème", "cream"], ["cold_0", "Garnir les étagères\nde la salle"]],
	"egg_mayo": [["pot", "Cuire les œufs\ndans la marmite"], ["prep_board", "Poser les œufs\nsur la salade"], ["", "Ajouter\nla mayonnaise", "mayo"], ["cold_0", "Garnir les étagères\nde la salle"]],
	"tomato_salad": [["fridge", "Sortir les tomates\ndu frigo"], ["cutter", "Couper les tomates\nen rondelles"], ["cold_0", "Garnir les étagères\nde la salle"]],
	"tart": [["cutter", "Couper\nles pommes"], ["prep_board", "Poser les pommes\nsur la pâte"], ["", "Ajouter\nle sucre", "sugar"], ["oven", "Cuire la tarte\nau four"], ["cold_1", "Garnir le frigo\nde la salle"]],
	"mousse": [["pot", "Fondre le chocolat\ndans la marmite"], ["prep_board", "Ajouter les œufs\nau chocolat"], ["", "Ajouter\nle sucre", "sugar"], ["cold_1", "Garnir le frigo\nde la salle"]],
	"compote": [["peeler", "Éplucher\nles pommes"], ["pot", "Cuire pommes et sucre\ndans la marmite"], ["cold_1", "Garnir le frigo\nde la salle"]],
	# What every day needs.
	"shop": [["order", "Commander\nles ingrédients"], ["", "Charger les caisses\nsur le chariot", "dolly"], ["fridge", "Tout ranger\nau bon endroit"]],
	"serve": [["plates", "Préparer l'assiette\ncommandée"], ["", "Servir\nl'enfant", "kid"]],
	"wash": [["trolley", "Amener le chariot\nen cuisine"], ["bin", "Vider les restes\nà la poubelle"], ["wash", "Laver les assiettes\ndans l'évier"], ["plates", "Ranger\nles assiettes"], ["trolley", "Ramener le chariot\ndans la salle"]],
	"water": [["", "Éponger\nles flaques", "puddle"], ["", "Changer\nla bonbonne", "bottle"], ["", "Laver les carafes\ndans l'évier", "carafe"]],
	# What comes later in the year.
	"rubbish": [["bin", "Sortir le sac\nde la poubelle"], ["", "Jeter le sac\nprès du camion", "truck"]],
	"traits": [["", "Les pressés\nattendent moins", "trait_hurried"], ["", "Les gourmands\nse resservent", "trait_hungry"], ["", "Les indécis\nchangent d'avis", "trait_undecided"], ["", "Les polis laissent\nun pourboire", "trait_polite"]],
	"messes": [["", "Un enfant glisse\navec son plateau", "trait_clumsy"], ["", "Prendre le balai\nau local électrique", "broom"], ["", "Balayer\nla salle", "mess"], ["", "Éponger\nla cuisine", "puddle"]],
	"allergies": [["", "L'aliment barré\nest interdit", "allergy"], ["dish", "Servir\nautre chose"], ["bin", "Jeter une assiette\nmal servie"]],
	"picnic": [["", "Prendre\nun sac", "bag"], ["dish", "Mettre les plats\ndans le sac"], ["", "Donner le sac\nà l'enfant", "kid"]],
	"toilets": [["", "Balayer\nle papier", "broom"], ["", "Éponger\nles flaques", "puddle"], ["", "Remettre\ndu papier", "toilet_paper"], ["", "Remettre\ndu savon", "soap"]],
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
	"fish": ["raw_fish", "fryer"],
	"chicken": ["raw_chicken", "oven"],
	"pasta": ["raw_pasta", "pot", "sink", "ragu", "pot"],
	"tomato_pasta": ["raw_pasta", "pot", "sink", "sauce", "pot"],
	"carbonara": ["raw_pasta", "pot", "sink", "carbo", "pot"],
	"pizza": ["flour", "sauce", "cheese", "cutter", "prep_board", "oven", "prep_board"],
	"lasagna": ["sheets", "ragu", "cheese", "prep_board", "oven"],
	"hachis": ["raw_potatoes", "peeler", "pot", "raw_steak", "grill", "cheese", "cutter", "prep_board", "oven"],
	"burger": ["buns", "raw_steak", "grill", "cheese", "cutter", "salad", "tomatoes"],
	"plain_burger": ["buns", "raw_steak", "grill", "salad", "tomatoes"],
	"mash": ["raw_potatoes", "peeler", "pot"],
	"broccoli": ["raw_broccoli", "pot"],
	"peas": ["raw_peas", "pot"],
	"beans": ["raw_beans", "pot"],
	"carrots": ["raw_carrots", "peeler", "pot"],
	"fries": ["raw_fries", "fryer"],
	"fresh_fries": ["raw_potatoes", "peeler", "cutter", "fryer"],
	"grated_carrots": ["raw_carrots", "peeler", "cutter"],
	"cucumbers": ["raw_cucumbers", "cutter"],
	"omelette": ["eggs", "grill"],
	"lentils": ["raw_lentils", "pot", "raw_sausage", "grill", "pot"],
	"dauphinois": ["raw_potatoes", "peeler", "cream", "cheese", "prep_board", "oven"],
	"couscous": ["semolina", "pot", "raw_merguez", "grill", "pot"],
	"chili": ["red_beans", "pot", "raw_steak", "grill", "pot"],
	"curry": ["raw_rice", "pot", "raw_chicken", "oven", "curry_sauce", "pot"],
	"paella": ["raw_rice", "pot", "raw_chicken", "oven", "prawns", "pot"],
	"bread": ["baguettes", "cutter"],
	"galette": ["pastry", "frangipane", "pastry", "prep_board", "oven", "prep_board"],
	"crepes": ["batter", "grill"],
	"donuts": ["dough", "fryer"],
	"log": ["raw_log", "prep_board"],
	"croque": ["toast", "ham", "cheese", "cutter", "prep_board", "oven"],
	"quiche": ["ham", "cutter", "pastry", "eggs", "cream", "prep_board", "oven"],
	"cordon": ["raw_cordon", "fryer"],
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
	"traits": ["Caractères", "kid", Config.FROM_DAY.traits], "messes": ["Ménage", "broom", Config.FROM_DAY.messes], "rubbish": ["Poubelle", "rubbish", Config.FROM_DAY.rubbish], "allergies": ["Allergies", "allergy", Config.FROM_DAY.allergies],
	"picnic": ["Pique-nique", "bag", Config.FROM_DAY.picnic],
	"power": ["Courant", "power", Config.FROM_DAY.power], "cuts": ["Bobos", "plaster", Config.FROM_DAY.cuts], "fights": ["Bagarres", "fight", Config.FROM_DAY.fights],
	"strike": ["Grève", "strike", Config.FROM_DAY.strike],
	"toilets": ["Toilettes", "toilets", -1],  # see FROM_DAY
	"breaks": ["Pannes", "wrench", Config.FROM_DAY.breaks]}
## How many steps on each row, for so many of them.
const ROWS := {4: [2, 2], 5: [3, 2], 6: [3, 3]}
## These stay hidden until they are there: Config.FIRST_MACHINES and Config.MACHINES.
const UNLOCKED := ["fridge", "grill", "pot", "oven", "fryer", "freezer", "cutter", "peeler", "pantry"]
## What a new machine is wanted for, the best first (`brings`).
const WANTED := ["chicken", "pizza", "lasagna", "fresh_fries", "fries", "mash", "grated_carrots", "donuts", "cucumbers", "carrots", "bread",
	"galette", "curry", "paella", "hachis", "dauphinois", "croque", "quiche", "tart", "tartiflette", "cordon", "ratatouille", "soup", "compote", "beef_carrots", "tomato_salad"]


## What a day asks cooks to make, main dishes first.
static func dishes(level: int, owned: Array = Config.MACHINES.keys(), recipes: Variant = null) -> Array:
	var day := Calendar.day(level, 0, owned, recipes)
	var out: Array = []
	for food: String in Menu.foods(day) + Menu.cold(day):
		if food != "":
			out.append("plain_burger" if food == "burger" and not "cheese" in Menu.goods(day) else food)
		if food == "fries" and "raw_potatoes" in Menu.goods(day) and "cutter" in owned:
			out.append("fresh_fries")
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
	var out := WANTED.filter(func(dish): return kind in IN_SHORT[dish] and IN_SHORT[dish].all(func(thing): return not thing in UNLOCKED or thing in there))
	if "fresh_fries" in out:  # better than frozen ones
		out.erase("fries")
	return out.slice(0, most)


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
