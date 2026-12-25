extends RefCounted
## How each dish is made, step by step: what the intro of a day shows
## (day_intro.gd).

const Calendar = preload("res://src/game/calendar.gd")
const Menu = preload("res://src/game/menu.gd")
const Config = preload("res://src/game/config.gd")

## The steps: [where, what to do]. Where = a picture in assets/pictures, named after
## the station; "" for an icon of assets/icons instead, given last. Six at most: fetching a thing is only said
## where there is little else to do.
const HOW := {
	"steak": [["order", "Commander\ndes steaks"], ["", "Ranger les caisses\nau frigo", "dolly"], ["grill", "Griller les steaks\nsur la plaque"], ["dish", "Poser le plat\nau comptoir"]],
	"fish": [["fridge", "Prendre le poisson\nau frigo"], ["grill", "Le griller\nsur la plaque"], ["dish", "Poser le plat\nau comptoir"]],
	"chicken": [["fridge", "Prendre le poulet\nau frigo"], ["oven", "Le cuire\nau four"], ["dish", "Poser le plat\nau comptoir"]],
	"pasta": [["pot", "Cuire les pâtes\ndans la marmite"], ["", "Vider l'eau\ndans l'évier", "at_sink"], ["", "Ajouter\nla sauce bolognaise", "ragu"], ["dish", "Poser le plat\nau comptoir"]],
	"tomato_pasta": [["pot", "Cuire les pâtes\ndans la marmite"], ["", "Vider l'eau\ndans l'évier", "at_sink"], ["", "Ajouter\nla sauce tomate", "sauce"], ["dish", "Poser le plat\nau comptoir"]],
	"carbonara": [["pot", "Cuire les pâtes\ndans la marmite"], ["", "Vider l'eau\ndans l'évier", "at_sink"], ["", "Ajouter\nla sauce carbonara", "carbo"], ["dish", "Poser le plat\nau comptoir"]],
	"pizza": [["cutter", "Couper\nle fromage"], ["prep_board", "Réunir farine,\nsauce et fromage"], ["oven", "Cuire la pizza\nau four"], ["", "La couper\nen parts", "slices"], ["dish", "Poser le plat\nau comptoir"]],
	"lasagna": [["prep_board", "Poser les feuilles\ndans le plat"], ["", "Étaler\nla sauce bolognaise", "ragu"], ["", "Ajouter\nle fromage", "cheese"], ["oven", "Cuire le plat\nau four"], ["dish", "Poser le plat\nau comptoir"]],
	"hachis": [["peeler", "Éplucher les\npommes de terre"], ["pot", "Les cuire\nen purée"], ["grill", "Griller\nles steaks"], ["cutter", "Couper\nle fromage"], ["prep_board", "Réunir viande,\npurée et fromage"], ["oven", "Cuire au four\npuis servir"]],
	"burger": [["grill", "Griller\nles steaks"], ["cutter", "Couper\nle fromage"], ["", "Garnir les pains\nsur un comptoir", "buns"], ["", "Ajouter salade\net tomates", "tomatoes"], ["", "Fermer\nles burgers", "burgers"], ["dish", "Poser le plat\nau comptoir"]],
	"plain_burger": [["grill", "Griller\nles steaks"], ["", "Les poser\nsur les pains", "buns"], ["", "Ajouter salade\net tomates", "tomatoes"], ["", "Fermer\nles burgers", "burgers"], ["dish", "Poser le plat\nau comptoir"]],
	"mash": [["peeler", "Éplucher les\npommes de terre"], ["pot", "Les cuire\nen purée"], ["dish", "Poser le plat\nau comptoir"]],
	"broccoli": [["freezer", "Prendre les brocolis\nau congélateur"], ["pot", "Les cuire\ndans la marmite"], ["dish", "Poser le plat\nau comptoir"]],
	"peas": [["freezer", "Prendre les petits pois\nau congélateur"], ["pot", "Les cuire\ndans la marmite"], ["dish", "Poser le plat\nau comptoir"]],
	"beans": [["freezer", "Prendre les haricots\nau congélateur"], ["pot", "Les cuire\ndans la marmite"], ["dish", "Poser le plat\nau comptoir"]],
	"carrots": [["peeler", "Éplucher\nles carottes"], ["pot", "Les cuire\ndans la marmite"], ["dish", "Poser le plat\nau comptoir"]],
	"fries": [["freezer", "Prendre les frites\nau congélateur"], ["fryer", "Les plonger\ndans la friteuse"], ["dish", "Poser le plat\nau comptoir"]],
	"fresh_fries": [["peeler", "Éplucher les\npommes de terre"], ["cutter", "Les couper\nen frites"], ["fryer", "Les plonger\ndans la friteuse"], ["dish", "Poser le plat\nau comptoir"]],
	"grated_carrots": [["peeler", "Éplucher\nles carottes"], ["cutter", "Les râper\nà la découpeuse"], ["cold_0", "Les apporter\naux étagères de la salle"]],
	"cucumbers": [["fridge", "Prendre les concombres\nau frigo"], ["cutter", "Les couper\nen rondelles"], ["cold_0", "Les apporter\naux étagères de la salle"]],
	"yogurt": [["cart", "Pousser le chariot\nà la réserve"], ["pantry", "Prendre\nles yaourts"], ["cold_1", "Les mettre au frigo\nde la salle"]],
	"fruit": [["cart", "Pousser le chariot\nà la réserve"], ["pantry", "Prendre\nles fruits"], ["cold_1", "Les mettre au frigo\nde la salle"]],
	"omelette": [["fridge", "Prendre les œufs\nau frigo"], ["grill", "Cuire les omelettes\nsur la plaque"], ["dish", "Poser le plat\nau comptoir"]],
	"lentils": [["pot", "Cuire les lentilles\ndans la marmite"], ["grill", "Griller\nles saucisses"], ["", "Les ajouter\naux lentilles", "sausages"], ["dish", "Poser le plat\nau comptoir"]],
	"dauphinois": [["peeler", "Éplucher les\npommes de terre"], ["prep_board", "Les poser\ndans le plat"], ["", "Verser\nla crème", "cream"], ["", "Ajouter\nle fromage", "cheese"], ["oven", "Cuire au four\npuis servir"]],
	"couscous": [["pot", "Cuire la semoule\ndans la marmite"], ["grill", "Griller\nles merguez"], ["", "Les ajouter\nà la semoule", "merguez"], ["dish", "Poser le plat\nau comptoir"]],
	"chili": [["pot", "Cuire les haricots\ndans la marmite"], ["grill", "Griller\nles steaks"], ["", "Les ajouter\naux haricots", "steaks"], ["dish", "Poser le plat\nau comptoir"]],
	"curry": [["pot", "Cuire le riz\ndans la marmite"], ["oven", "Cuire le poulet\nau four"], ["", "Ajouter le poulet\nau riz", "roast_chicken"], ["", "Ajouter\nla sauce curry", "curry_sauce"], ["dish", "Poser le plat\nau comptoir"]],
	"paella": [["pot", "Cuire le riz\ndans la marmite"], ["oven", "Cuire le poulet\nau four"], ["", "Ajouter le poulet\nau riz", "roast_chicken"], ["", "Ajouter\nles crevettes", "prawns"], ["dish", "Poser le plat\nau comptoir"]],
	"bread": [["pantry", "Prendre\nles baguettes"], ["cutter", "Les couper\nen tranches"], ["dish", "Poser le plat\nau comptoir"]],
	"galette": [["prep_board", "Étaler\nune pâte"], ["", "Ajouter\nla frangipane", "frangipane"], ["", "Couvrir avec\nune autre pâte", "pastry"], ["oven", "Cuire la galette\nau four"], ["", "La couper\nen parts", "galette_slices"], ["cold_1", "Apporter le plat\nau frigo de la salle"]],
	"crepes": [["fridge", "Prendre la pâte\nau frigo"], ["grill", "Cuire les crêpes\nsur la plaque"], ["cold_1", "Apporter le plat\nau frigo de la salle"]],
	"donuts": [["fridge", "Prendre la pâte\nau frigo"], ["fryer", "Cuire les beignets\ndans la friteuse"], ["cold_1", "Apporter le plat\nau frigo de la salle"]],
	"log": [["freezer", "Prendre la bûche\nau congélateur"], ["prep_board", "La couper\nen parts"], ["cold_1", "Apporter le plat\nau frigo de la salle"]],
	# What every day needs.
	"shop": [["order", "Commander\nles ingrédients"], ["", "Attendre\nla livraison", "truck"], ["", "Charger les caisses\nsur le chariot", "dolly"], ["fridge", "Tout ranger\nau bon endroit"]],
	"serve": [["plates", "Prendre\nune assiette"], ["dish", "La remplir selon\nla commande"], ["", "La donner\nà l'enfant", "kid"]],
	"wash": [["trolley", "Amener le chariot\nen cuisine"], ["bin", "Vider les restes\nà la poubelle"], ["dishwasher", "Laver\nla vaisselle"], ["plates", "Ranger\nles assiettes"], ["trolley", "Ramener le chariot\ndans la salle"]],
	"water": [["", "Éponger\nles flaques", "puddle"], ["", "Changer\nla bonbonne", "bottle"], ["", "Laver les carafes\ndans l'évier", "carafe"]],
	# What comes later in the year.
	"rubbish": [["bin", "La poubelle\nse remplit"], ["", "Prendre\nle sac plein", "rubbish"], ["", "Le jeter dehors,\nprès du camion", "truck"]],
	"traits": [["", "Les pressés\nattendent moins", "trait_hurried"], ["", "Les gourmands\nse resservent", "trait_hungry"], ["", "Les indécis\nchangent d'avis", "trait_undecided"], ["", "Les polis laissent\nun pourboire", "trait_polite"]],
	"fire": [["", "Un plat brûlé\npeut prendre feu", "fire"], ["", "Prendre\nl'extincteur", "extinguisher"], ["", "Éteindre\nles flammes", "spray"]],
	"messes": [["", "Un enfant glisse\navec son plateau", "trait_clumsy"], ["", "Prendre le balai\nau local électrique", "broom"], ["", "Balayer\nla salle", "mess"], ["", "Éponger\nla cuisine", "puddle"]],
	"allergies": [["", "L'aliment barré\nest interdit", "allergy"], ["dish", "Servir\nautre chose"], ["bin", "Jeter une assiette\nmal servie"]],
	"power": [["", "Le courant\nest coupé", "power"], ["", "Relever les manettes\nau local électrique", "lever"]],
	"breaks": [["", "Une machine\nest en panne", "broken"], ["", "Prendre la clé\nau local électrique", "wrench"], ["", "Réparer\nla machine", "repair"]],
	"strike": [["", "Les enfants\nfont grève", "strike"], ["", "Ils refusent\nles légumes", "no_vegetables"], ["dish", "Remplir le plat\nréclamé"], ["", "Le service\nreprend", "kid"]],
	"fights": [["", "Deux enfants\nse battent", "fight"], ["", "Séparer\nles enfants", "kid"]],
	"cuts": [["", "Prendre la trousse\nau local électrique", "medikit"], ["", "Soigner\nl'enfant blessé", "plaster"]],
}
## The same in a few icons, for the board in the kitchen (recipe_board.gd): what to buy, and the
## machine that everything written before it goes in.
const IN_SHORT := {
	"steak": ["raw_steak", "grill"],
	"fish": ["raw_fish", "grill"],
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
}
## Not dishes: their name, icon, and the day they are explained.
const TOPICS := {"shop": ["Commander", "truck", 0], "serve": ["Servir", "plate", 0], "wash": ["Vaisselle", "wash", 0], "water": ["Eau", "carafe", 0],
	"traits": ["Caractères", "kid", Config.FROM_DAY.traits], "fire": ["Feu", "fire", Config.FROM_DAY.fire], "messes": ["Ménage", "broom", Config.FROM_DAY.messes], "rubbish": ["Poubelle", "rubbish", Config.FROM_DAY.rubbish], "allergies": ["Allergies", "allergy", Config.FROM_DAY.allergies],
	"power": ["Courant", "power", Config.FROM_DAY.power], "cuts": ["Bobos", "plaster", Config.FROM_DAY.cuts], "fights": ["Bagarres", "fight", Config.FROM_DAY.fights],
	"strike": ["Grève", "strike", Config.FROM_DAY.strike],
	"breaks": ["Pannes", "wrench", Config.FROM_DAY.breaks]}
## How many steps on each row, for so many of them.
const ROWS := {4: [2, 2], 5: [3, 2], 6: [3, 3]}
## These stay hidden until they are delivered (Config.MACHINES).
const UNLOCKED := ["fridge", "grill", "pot", "oven", "fryer", "freezer", "cutter", "peeler", "pantry"]


## What a day asks cooks to make, main dishes first.
static func dishes(level: int, tier := Config.ALL_MACHINES, recipes: Variant = null) -> Array:
	var day := Calendar.day(level, 0, tier, recipes)
	var out: Array = []
	for food: String in Menu.foods(day) + Menu.cold(day):
		if food != "":
			out.append("plain_burger" if food == "burger" and not "cheese" in Menu.goods(day) else food)
		if food == "fries" and "raw_potatoes" in Menu.goods(day):
			out.append("fresh_fries")
	return out


## The other things explained on a day.
static func topics(level: int) -> Array:
	return TOPICS.keys().filter(func(topic): return TOPICS[topic][2] == level)


## How a new machine comes in.
static func delivery(tier: int) -> Array:
	return [["", "Attendre\nle camion", "truck"], ["", "Pousser le carton\nen cuisine", "dolly"], ["", "Déballer\nla machine", "at_" + Config.MACHINES[tier].shown[0]]]


## The machines that the dishes of a day go through.
static func used_on(level: int, tier: int, recipes: Variant = null) -> Array:
	var out := []
	for dish: String in dishes(level, tier, recipes):
		for thing: String in IN_SHORT.get(dish, []):
			if thing in UNLOCKED and not thing in out:
				out.append(thing)
	return out
