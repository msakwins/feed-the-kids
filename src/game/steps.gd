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
	"steak": [["order", "Commander\nles steaks"], ["", "Ranger les caisses\nau frigo", "dolly"], ["grill", "Griller\nles steaks"], ["dish", "Poser le plat\nau comptoir"]],
	"fish": [["", "Paner le poisson,\nœufs et chapelure", "raw_fish"], ["fryer", "Plonger le poisson\ndans l'huile"], ["", "Ajouter\ndu citron", "lemons"], ["dish", "Poser le plat\nau comptoir"]],
	"chicken": [["", "Ajouter\nbeurre et herbes", "herbs"], ["oven", "Rôtir le poulet\nau four"], ["dish", "Poser le plat\nau comptoir"]],
	"pasta": [["grill", "Griller\nles steaks"], ["", "Mélanger steaks,\nsauce et oignons", "ragu"], ["pot", "Cuire les pâtes\ndans la marmite"], ["", "Égoutter les pâtes\ndans l'évier", "at_sink"], ["pot", "Ajouter\nla sauce bolognaise"], ["dish", "Poser le plat\nau comptoir"]],
	"tomato_pasta": [["prep_board", "Couper tomates\net oignons"], ["", "Mélanger\nles deux", "cut_tomatoes"], ["pot", "Cuire les pâtes\ndans la marmite"], ["", "Égoutter les pâtes\ndans l'évier", "at_sink"], ["pot", "Ajouter\nla sauce tomate"], ["dish", "Poser le plat\nau comptoir"]],
	"carbonara": [["grill", "Griller\nles lardons"], ["", "Mélanger lardons,\nœufs et crème", "carbo"], ["pot", "Cuire les pâtes\ndans la marmite"], ["", "Égoutter les pâtes\ndans l'évier", "at_sink"], ["pot", "Ajouter\nla sauce carbonara"], ["dish", "Poser le plat\nau comptoir"]],
	"pizza": [["mixer", "Pétrir\nla pâte"], ["cutter", "Couper jambon\net fromage"], ["prep_board", "Garnir la pâte de sauce,\njambon et fromage"], ["oven", "Cuire la pizza\nau four"], ["", "Couper la pizza\nen parts", "slices"], ["dish", "Poser le plat\nau comptoir"]],
	"lasagna": [["mixer", "Mélanger farine,\nlait et beurre"], ["prep_board", "Poser les feuilles et\nla sauce bolognaise"], ["", "Étaler\nla sauce blanche", "white_sauce"], ["", "Parsemer\nde fromage", "cheese"], ["oven", "Cuire les lasagnes\nau four"], ["dish", "Poser le plat\nau comptoir"]],
	"hachis": [["pot", "Éplucher et cuire\nles pommes de terre"], ["mixer", "Mélanger avec\nlait et beurre"], ["grill", "Griller\nles steaks"], ["prep_board", "Superposer viande,\npurée et fromage"], ["oven", "Cuire au four\npuis servir"]],
	"burger": [["grill", "Griller\nles steaks"], ["cutter", "Couper fromage\net tomates"], ["", "Garnir les pains\nsur un comptoir", "buns"], ["", "Fermer\nles burgers", "burgers"], ["dish", "Poser le plat\nau comptoir"]],
	"plain_burger": [["grill", "Griller\nles steaks"], ["prep_board", "Couper\nles tomates"], ["", "Garnir les pains\nsur un comptoir", "buns"], ["", "Fermer\nles burgers", "burgers"], ["dish", "Poser le plat\nau comptoir"]],
	"mash": [["peeler", "Éplucher les\npommes de terre"], ["pot", "Cuire les pommes de terre\ndans la marmite"], ["mixer", "Mélanger avec\nlait et beurre"], ["dish", "Poser le plat\nau comptoir"]],
	"broccoli": [["pot", "Cuire les brocolis\ndans la marmite"], ["", "Ajouter\ndu beurre", "butter"], ["dish", "Poser le plat\nau comptoir"]],
	"peas": [["pot", "Cuire les petits pois\ndans la marmite"], ["", "Ajouter\ndu beurre", "butter"], ["dish", "Poser le plat\nau comptoir"]],
	"beans": [["pot", "Cuire les haricots\ndans la marmite"], ["", "Ajouter\ndu beurre", "butter"], ["dish", "Poser le plat\nau comptoir"]],
	"carrots": [["peeler", "Éplucher\nles carottes"], ["pot", "Cuire les carottes\ndans la marmite"], ["", "Ajouter\ndu beurre", "butter"], ["dish", "Poser le plat\nau comptoir"]],
	"fries": [["freezer", "Sortir les frites\ndu congélateur"], ["fryer", "Plonger les frites\ndans l'huile"], ["dish", "Poser le plat\nau comptoir"]],
	"fresh_fries": [["peeler", "Éplucher les\npommes de terre"], ["cutter", "Couper\nles frites"], ["fryer", "Plonger les frites\ndans l'huile"], ["dish", "Poser le plat\nau comptoir"]],
	"grated_carrots": [["peeler", "Éplucher\nles carottes"], ["cutter", "Râper\nles carottes"], ["", "Ajouter\ndu citron", "lemons"], ["cold_0", "Garnir les étagères\nde la salle"]],
	"cucumbers": [["cutter", "Couper les concombres\nen rondelles"], ["", "Ajouter\ncitron et crème", "lemons"], ["cold_0", "Garnir les étagères\nde la salle"]],
	"yogurt": [["", "Charger les yaourts\ndans le chariot", "cart"], ["cold_1", "Remplir\nle frigo"]],
	"fruit": [["", "Charger les fruits\ndans le chariot", "cart"], ["cold_1", "Remplir\nle frigo"]],
	"omelette": [["mixer", "Mélanger\nœufs et lait"], ["grill", "Cuire les omelettes\nsur la plaque"], ["dish", "Poser le plat\nau comptoir"]],
	"lentils": [["pot", "Cuire les lentilles\ndans la marmite"], ["grill", "Griller\nles saucisses"], ["prep_board", "Couper\nles oignons"], ["", "Ajouter saucisses\net oignons", "sausages"], ["dish", "Poser le plat\nau comptoir"]],
	"dauphinois": [["peeler", "Éplucher les\npommes de terre"], ["prep_board", "Garnir le plat\nde pommes de terre"], ["", "Ajouter ail\net crème", "garlic"], ["", "Parsemer\nde fromage", "cheese"], ["oven", "Cuire au four\npuis servir"]],
	"couscous": [["pot", "Cuire la semoule\ndans la marmite"], ["grill", "Griller\nles merguez"], ["prep_board", "Couper\nles courgettes"], ["", "Ajouter merguez\net courgettes", "merguez"], ["dish", "Poser le plat\nau comptoir"]],
	"chili": [["pot", "Cuire les haricots\ndans la marmite"], ["prep_board", "Couper\nles oignons"], ["grill", "Griller\nles steaks"], ["", "Ajouter steaks\net oignons", "steaks"], ["dish", "Poser le plat\nau comptoir"]],
	"curry": [["pot", "Cuire le riz\ndans la marmite"], ["oven", "Cuire le poulet\nau four"], ["prep_board", "Couper\nles oignons"], ["", "Ajouter poulet\net oignons", "roast_chicken"], ["", "Ajouter\nla sauce curry", "curry_sauce"], ["dish", "Poser le plat\nau comptoir"]],
	"paella": [["pot", "Cuire le riz\ndans la marmite"], ["oven", "Cuire le poulet\nau four"], ["prep_board", "Couper\nles poivrons"], ["", "Ajouter poulet\net poivrons", "roast_chicken"], ["", "Ajouter\nles crevettes", "prawns"], ["dish", "Poser le plat\nau comptoir"]],
	"bread": [["pantry", "Prendre\nles baguettes"], ["cutter", "Couper le pain\nen tranches"], ["dish", "Poser le plat\nau comptoir"]],
	"galette": [["mixer", "Mélanger amandes,\nsucre et beurre"], ["prep_board", "Garnir une pâte\nde frangipane"], ["", "Recouvrir, puis\nmettre l'œuf", "eggs"], ["oven", "Cuire la galette\nau four"], ["", "Couper la galette\nen parts", "galette_slices"], ["cold_1", "Garnir le frigo\nde la salle"]],
	"crepes": [["mixer", "Mélanger farine, œufs,\nlait et sucre"], ["grill", "Cuire les crêpes\nsur la plaque"], ["", "Ajouter\ndu sucre", "sugar"], ["cold_1", "Garnir le frigo\nde la salle"]],
	"donuts": [["mixer", "Mélanger farine, œufs,\nlait et sucre"], ["prep_board", "Découper\nles beignets"], ["fryer", "Cuire les beignets\ndans la friteuse"], ["", "Ajouter\ndu sucre", "sugar"], ["cold_1", "Garnir le frigo\nde la salle"]],
	"log": [["mixer", "Mélanger farine,\nœufs et sucre"], ["oven", "Cuire le biscuit\nau four"], ["", "Ajouter crème\net chocolat", "chocolate"], ["prep_board", "Couper la bûche\nen parts"], ["cold_1", "Garnir le frigo\nde la salle"]],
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
	"fish": ["fillets", "eggs", "breadcrumbs", "fryer", "lemons"],
	"chicken": ["raw_chicken", "butter", "herbs", "oven"],
	"pasta": ["raw_pasta", "pot", "sink", "raw_steak", "grill", "sauce", "onions", "pot"],
	"tomato_pasta": ["raw_pasta", "pot", "sink", "tomatoes", "onions", "pot"],
	"carbonara": ["raw_pasta", "pot", "sink", "bacon", "grill", "eggs", "cream", "pot"],
	"pizza": ["flour", "mixer", "sauce", "ham", "cheese", "cutter", "prep_board", "oven", "prep_board"],
	"lasagna": ["flour", "milk", "butter", "mixer", "sheets", "ragu", "cheese", "prep_board", "oven"],
	"hachis": ["raw_potatoes", "peeler", "pot", "milk", "butter", "mixer", "raw_steak", "grill", "cheese", "cutter", "prep_board", "oven"],
	"burger": ["buns", "raw_steak", "grill", "cheese", "cutter", "salad", "tomatoes"],
	"plain_burger": ["buns", "raw_steak", "grill", "salad", "tomatoes"],
	"mash": ["raw_potatoes", "peeler", "pot", "milk", "butter", "mixer"],
	"broccoli": ["raw_broccoli", "pot", "butter"],
	"peas": ["raw_peas", "pot", "butter"],
	"beans": ["raw_beans", "pot", "butter"],
	"carrots": ["raw_carrots", "peeler", "pot", "butter"],
	"fries": ["raw_fries", "fryer"],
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
	"crepes": ["flour", "eggs", "milk", "sugar", "mixer", "grill", "sugar"],
	"donuts": ["flour", "eggs", "milk", "sugar", "mixer", "prep_board", "fryer", "sugar"],
	"log": ["flour", "eggs", "sugar", "mixer", "oven", "cream", "chocolate", "prep_board"],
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
	"messes": ["Ménage", "broom", Config.FROM_DAY.messes], "rubbish": ["Poubelle", "rubbish", Config.FROM_DAY.rubbish], "allergies": ["Allergies", "allergy", Config.FROM_DAY.allergies],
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
