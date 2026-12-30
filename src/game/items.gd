extends RefCounted
## What a cook can hold. A hand is a dictionary with a type "t", and either
## a number "n" of things, or a trolley {"t": "cart"}, or a delivery {"t": "crate",
## "good": what is inside, "n": how many}, or a plate for a kid:
## {"t": "plate", "on": foods}. Any food can go on it: cooks can get it wrong. On picnic days, {"t": "bag", "on": foods} too.

const Config = preload("res://src/game/config.gd")
const Menu = preload("res://src/game/menu.gd")
const BurgerTray = preload("res://src/game/burger_tray.gd")
const Together = preload("res://src/game/together.gd")

const NAMES := {
	"steaks": "%d steaks cuits",
	"cooked_fish": "%d poissons panés cuits",
	"grated_cheese": "du fromage coupé",
	"raw_pizza": "une pizza crue", "slices": "%d parts de pizza",
	"fries": "%d portions de frites", "peeled": "%d pommes de terre épluchées",
	"peeled_carrots": "%d carottes épluchées", "cooked_carrots": "%d portions de carottes",
	"cooked_beans": "%d portions de haricots verts",
	"roast_chicken": "%d cuisses de poulet rôties",
	"bolognese": "%d portions de spaghettis bolognaise",
	"grated_carrots": "%d portions de carottes râpées", "cucumbers": "%d salades de concombre",
	"napolitana": "%d portions de pâtes à la tomate",
	"carbonara": "%d portions de pâtes carbonara",
	"boiled_pasta": "la marmite de pâtes, à égoutter", "drained_pasta": "la marmite de pâtes",
	"boiled_spaghetti": "la marmite de spaghettis, à égoutter", "drained_spaghetti": "la marmite de spaghettis",
	"raw_lasagna": "un plat de lasagnes à mettre au four", "lasagna": "%d parts de lasagnes",
	"raw_hachis": "un hachis parmentier à mettre au four", "hachis": "%d parts de hachis parmentier", "mash": "%d portions de purée",
	"burgers": "%d burgers", "burger_tray": "le plateau de burgers",
	"cooked_broccoli": "%d portions de brocolis",
	"cooked_peas": "%d portions de petits pois",
	"omelettes": "%d omelettes", "raw_dauphinois": "un gratin dauphinois à mettre au four", "dauphinois": "%d parts de gratin dauphinois",
	"sausages": "%d saucisses grillées", "merguez": "%d merguez grillées", "lentil_dish": "%d portions de saucisse lentilles", "couscous": "%d portions de couscous",
	"chili": "%d portions de chili", "curry": "%d portions de curry", "paella": "%d portions de paella", "bread": "%d portions de pain",
	"raw_galette": "une galette à mettre au four", "baked_galette": "une galette à couper", "galette_slices": "%d parts de galette", "crepes": "%d crêpes", "donuts": "%d beignets", "log_slices": "%d parts de bûche",
	"diced_ham": "du jambon coupé", "raw_croque": "une plaque de croque-monsieur à mettre au four", "croques": "%d croque-monsieur", "raw_quiche": "une quiche à mettre au four", "quiche": "%d parts de quiche",
	"cordons": "%d cordons bleus cuits", "raw_tartiflette": "une tartiflette à mettre au four", "tartiflette": "%d parts de tartiflette", "beef": "%d pièces de bœuf grillées", "beef_stew": "%d portions de bœuf carottes",
	"cut_courgettes": "%d courgettes coupées", "cut_aubergines": "%d aubergines coupées", "cut_tomatoes": "%d portions de tomates coupées", "ratatouille": "%d portions de ratatouille",
	"soup": "%d bols de soupe", "boiled_eggs": "%d œufs durs", "egg_mayo": "%d œufs mayonnaise", "cut_apples": "%d pommes coupées", "peeled_apples": "%d pommes épluchées",
	"raw_tart": "une tarte à mettre au four", "tart": "%d parts de tarte", "melted_chocolate": "du chocolat fondu", "mousse": "%d mousses au chocolat", "compote": "%d compotes",
	"boiled_potatoes": "%d pommes de terre cuites", "beaten_eggs": "des œufs battus", "batter": "de la pâte à crêpes", "dough": "de la pâte à beignets", "frangipane": "de la frangipane", "white_sauce": "de la sauce blanche", "pizza_dough": "de la pâte à pizza",
	"raw_steak": "%d steaks crus", "raw_fish": "%d poissons panés crus", "herb_chicken": "%d cuisses de poulet aux herbes",
	"plain_beans": "%d portions de haricots verts", "plain_peas": "%d portions de petits pois", "plain_broccoli": "%d portions de brocolis", "plain_carrots": "%d portions de carottes",
	"ragu": "de la sauce bolognaise", "sauce": "de la sauce tomate", "carbo": "de la sauce carbonara", "cut_onions": "%d oignons coupés", "cut_peppers": "%d poivrons coupés",
	"cut_cucumbers": "%d concombres coupés", "shredded_carrots": "%d portions de carottes râpées", "plain_crepes": "%d crêpes sans sucre", "raw_donuts": "%d beignets crus", "plain_donuts": "%d beignets sans sucre",
	"grilled_bacon": "%d portions de lardons grillés", "log_batter": "de la pâte à biscuit", "sponge": "le biscuit", "raw_log": "la bûche à couper",
	"toilet_paper": "le papier toilette", "soap": "le savon",
	"cart": "le chariot", "dolly": "le chariot", "trolley_1": "le chariot", "trolley_2": "le chariot", "crate": "la caisse", "broom": "le balai", "medikit": "la trousse de secours", "extinguisher": "l'extincteur", "wrench": "la clé plate", "rubbish": "le sac-poubelle",
	"clean": "%d assiettes et verres propres", "used_carafe": "%d carafes à laver", "clean_carafe": "%d carafes propres", "burnt": "nourriture brûlée (poubelle)",
}

## The card at the bottom of the screen: type -> [picture, name, how it is].
const CARDS := {
	"raw_steak": ["raw_steak", "Steaks", "crus"], "steaks": ["steaks", "Steaks", "cuits"],
	"raw_fish": ["raw_fish", "Poisson pané", "cru"], "cooked_fish": ["cooked_fish", "Poisson pané", "cuit"], "fillets": ["fillets", "Poisson", "cru"], "breadcrumbs": ["breadcrumbs", "Chapelure", ""], "lemons": ["lemons", "Citrons", ""],
	"onions": ["onions", "Oignons", "entiers"], "cut_onions": ["cut_onions", "Oignons", "coupés"], "peppers": ["peppers", "Poivrons", "entiers"], "cut_peppers": ["cut_peppers", "Poivrons", "coupés"],
	"garlic": ["garlic", "Ail", ""], "herbs": ["herbs", "Herbes", ""], "bacon": ["bacon", "Lardons", "crus"], "grilled_bacon": ["grilled_bacon", "Lardons", "grillés"],
	"raw_chicken": ["raw_chicken", "Poulet", "cru"], "herb_chicken": ["herb_chicken", "Poulet", "aux herbes"], "roast_chicken": ["roast_chicken", "Poulet", "rôti"],
	"flour": ["flour", "Farine", ""], "sauce": ["sauce", "Sauce tomate", ""], "cheese": ["cheese", "Fromage", "entier"], "grated_cheese": ["grated_cheese", "Fromage", "coupé"],
	"raw_pizza": ["raw_pizza", "Pizza", "crue"], "slices": ["slices", "Pizza", "en parts"],
	"raw_pasta": ["raw_pasta", "Pâtes", "crues"], "boiled_pasta": ["boiled_pasta", "Pâtes", "à égoutter"], "drained_pasta": ["boiled_pasta", "Pâtes", "égouttées"],
	"raw_spaghetti": ["raw_spaghetti", "Spaghettis", "crus"], "boiled_spaghetti": ["boiled_spaghetti", "Spaghettis", "à égoutter"], "drained_spaghetti": ["boiled_spaghetti", "Spaghettis", "égouttés"], "ragu": ["ragu", "Sauce bolognaise", ""], "carbo": ["carbo", "Sauce carbonara", ""],
	"bolognese": ["bolognese", "Spaghettis", "bolognaise"], "napolitana": ["napolitana", "Pâtes", "à la tomate"], "carbonara": ["carbonara", "Pâtes", "carbonara"],
	"sheets": ["sheets", "Feuilles de lasagne", ""], "raw_lasagna": ["raw_lasagna", "Lasagnes", "crues"], "lasagna": ["lasagna", "Lasagnes", "en parts"],
	"raw_hachis": ["raw_hachis", "Hachis parmentier", "cru"], "hachis": ["hachis", "Hachis parmentier", "en parts"],
	"raw_fries": ["raw_fries", "Frites", "surgelées"], "fries": ["fries", "Frites", "cuites"], "mash": ["mash", "Purée", ""],
	"raw_potatoes": ["raw_potatoes", "Pommes de terre", ""], "peeled": ["peeled", "Pommes de terre", "épluchées"],
	"raw_carrots": ["raw_carrots", "Carottes", ""], "peeled_carrots": ["peeled_carrots", "Carottes", "épluchées"],
	"plain_carrots": ["bowl_carrots", "Carottes", "sans beurre"], "cooked_carrots": ["raw_carrots", "Carottes", "au beurre"], "shredded_carrots": ["grated_carrots", "Carottes", "sans citron"], "grated_carrots": ["grated_carrots", "Carottes", "râpées"],
	"raw_beans": ["raw_beans", "Haricots verts", "surgelés"], "plain_beans": ["bowl_beans", "Haricots verts", "sans beurre"], "cooked_beans": ["raw_beans", "Haricots verts", "au beurre"],
	"raw_broccoli": ["raw_broccoli", "Brocolis", "surgelés"], "plain_broccoli": ["bowl_broccoli", "Brocolis", "sans beurre"], "cooked_broccoli": ["raw_broccoli", "Brocolis", "au beurre"],
	"raw_peas": ["raw_peas", "Petits pois", "surgelés"], "plain_peas": ["bowl_peas", "Petits pois", "sans beurre"], "cooked_peas": ["raw_peas", "Petits pois", "au beurre"],
	"raw_cucumbers": ["raw_cucumbers", "Concombres", "entiers"], "cut_cucumbers": ["bowl_cucumbers", "Concombres", "coupés"], "cucumbers": ["raw_cucumbers", "Concombres", "en salade"],
	"eggs": ["eggs", "Œufs", ""], "omelettes": ["omelettes", "Omelettes", ""],
	"buns": ["buns", "Pains à burger", ""], "salad": ["salad", "Salade", ""], "tomatoes": ["tomatoes", "Tomates", ""], "burgers": ["burgers", "Burgers", ""],
	"cream": ["cream", "Crème", ""], "raw_dauphinois": ["raw_dauphinois", "Gratin dauphinois", "cru"], "dauphinois": ["dauphinois", "Gratin dauphinois", "en parts"],
	"raw_sausage": ["raw_sausage", "Saucisses", "crues"], "sausages": ["sausages", "Saucisses", "grillées"],
	"raw_merguez": ["raw_merguez", "Merguez", "crues"], "merguez": ["merguez", "Merguez", "grillées"],
	"raw_lentils": ["raw_lentils", "Lentilles", "crues"], "lentil_dish": ["lentil_dish", "Saucisse lentilles", ""],
	"semolina": ["semolina", "Semoule", ""], "couscous": ["couscous", "Couscous", ""],
	"red_beans": ["red_beans", "Haricots rouges", ""], "chili": ["chili", "Chili con carne", ""],
	"raw_rice": ["raw_rice", "Riz", "cru"], "curry_sauce": ["curry_sauce", "Sauce curry", ""], "curry": ["curry", "Curry de poulet", ""],
	"prawns": ["prawns", "Crevettes", "surgelées"], "paella": ["paella", "Paella", ""],
	"baguettes": ["baguettes", "Baguettes", "entières"], "bread": ["bread", "Pain", "en tranches"],
	"pastry": ["pastry", "Pâte feuilletée", ""], "frangipane": ["frangipane", "Frangipane", ""],
	"raw_galette": ["raw_galette", "Galette des rois", "crue"], "baked_galette": ["galette", "Galette des rois", "à couper"], "galette_slices": ["galette_slices", "Galette des rois", "en parts"],
	"milk": ["milk", "Lait", ""], "butter": ["butter", "Beurre", ""], "almonds": ["almonds", "Amandes", ""], "boiled_potatoes": ["boiled_potatoes", "Pommes de terre", "cuites"], "beaten_eggs": ["beaten_eggs", "Œufs", "battus"],
	"white_sauce": ["white_sauce", "Sauce blanche", ""], "pizza_dough": ["pizza_dough", "Pâte à pizza", ""],
	"batter": ["batter", "Pâte à crêpes", ""], "plain_crepes": ["plain_crepes", "Crêpes", "sans sucre"], "crepes": ["crepes", "Crêpes", "au sucre"],
	"dough": ["dough", "Pâte à beignets", ""], "raw_donuts": ["raw_donuts", "Beignets", "crus"], "plain_donuts": ["plain_donuts", "Beignets", "sans sucre"], "donuts": ["donuts", "Beignets", "au sucre"],
	"log_batter": ["log_batter", "Pâte à biscuit", ""], "sponge": ["sponge", "Biscuit", "cuit"], "raw_log": ["raw_log", "Bûche de Noël", "à couper"], "log_slices": ["log_slices", "Bûche de Noël", "en parts"],
	"yogurt": ["yogurt", "Yaourts", ""], "apples": ["apples", "Pommes", ""], "oranges": ["oranges", "Oranges", ""], "pears": ["pears", "Poires", ""],
	"toast": ["toast", "Pain de mie", ""], "ham": ["ham", "Jambon", ""], "diced_ham": ["diced_ham", "Jambon", "coupé"],
	"raw_croque": ["raw_croque", "Croque-monsieur", "crus"], "croques": ["croques", "Croque-monsieur", ""],
	"raw_quiche": ["raw_quiche", "Quiche lorraine", "crue"], "quiche": ["quiche", "Quiche lorraine", "en parts"],
	"raw_cordon": ["raw_cordon", "Cordons bleus", "crus"], "cordons": ["cordons", "Cordons bleus", "cuits"],
	"raw_tartiflette": ["raw_tartiflette", "Tartiflette", "crue"], "tartiflette": ["tartiflette", "Tartiflette", "en parts"],
	"raw_beef": ["raw_beef", "Bœuf", "cru"], "beef": ["beef", "Bœuf", "grillé"], "beef_stew": ["beef_stew", "Bœuf carottes", ""],
	"raw_courgettes": ["raw_courgettes", "Courgettes", "entières"], "cut_courgettes": ["cut_courgettes", "Courgettes", "coupées"],
	"raw_aubergines": ["raw_aubergines", "Aubergines", "entières"], "cut_aubergines": ["cut_aubergines", "Aubergines", "coupées"],
	"cut_tomatoes": ["cut_tomatoes", "Tomates", "coupées"], "ratatouille": ["ratatouille", "Ratatouille", ""], "soup": ["soup", "Soupe de légumes", ""],
	"mayo": ["mayo", "Mayonnaise", ""], "boiled_eggs": ["boiled_eggs", "Œufs", "durs"], "egg_mayo": ["egg_mayo", "Œufs mayonnaise", ""],
	"sugar": ["sugar", "Sucre", ""], "cut_apples": ["cut_apples", "Pommes", "coupées"], "peeled_apples": ["peeled_apples", "Pommes", "épluchées"],
	"raw_tart": ["raw_tart", "Tarte aux pommes", "crue"], "tart": ["tart", "Tarte aux pommes", "en parts"], "compote": ["compote", "Compotes", ""],
	"chocolate": ["chocolate", "Chocolat", ""], "melted_chocolate": ["melted_chocolate", "Chocolat", "fondu"], "mousse": ["mousse", "Mousses au chocolat", ""],
	"clean": ["clean", "Vaisselle", "propre"], "used_carafe": ["carafe", "Carafes", "à laver"], "clean_carafe": ["carafe", "Carafes", "propres"], "burnt": ["burnt", "Brûlé", ""], "cart": ["cart", "Chariot", ""], "dolly": ["dolly", "Chariot", ""], "trolley_1": ["dirty", "Chariot", ""], "trolley_2": ["dirty", "Chariot", ""],
	"toilet_paper": ["toilet_paper", "Papier toilette", ""], "soap": ["soap", "Savon", ""],
	"broom": ["broom", "Balai", ""], "medikit": ["medikit", "Trousse de secours", ""], "extinguisher": ["extinguisher", "Extincteur", ""], "wrench": ["wrench", "Clé plate", ""], "rubbish": ["rubbish", "Sac-poubelle", ""],
}
## Pushed, not carried.
const TRAY_CARTS := ["trolley_1", "trolley_2"]  # for dirty trays
const CARTS := ["cart", "dolly"] + TRAY_CARTS
## There is one of each, with a place of its own on a wall (hook.gd).
const TOOLS := ["broom", "medikit", "extinguisher", "wrench"]
const FOR_TOILETS := ["toilet_paper", "soap"]
const STRAINS := {"boiled_pasta": "drained_pasta", "boiled_spaghetti": "drained_spaghetti"}  # at the sink
const POTS := ["boiled_pasta", "drained_pasta", "boiled_spaghetti", "drained_spaghetti"]  # the whole pot, off the stove (pot.gd)
const CARAFES := ["used_carafe", "clean_carafe"]
const ONE := ["raw_pizza", "raw_lasagna", "raw_hachis", "raw_dauphinois", "raw_galette", "baked_galette", "raw_croque", "raw_quiche", "raw_tartiflette", "raw_tart", "log_batter", "sponge", "raw_log", "burnt", "rubbish"] + CARTS + TOOLS + FOR_TOILETS  # never counted


static func new_plate(foods := []) -> Dictionary:
	return {"t": "plate", "on": foods.duplicate()}


static func new_bag(foods := []) -> Dictionary:
	return {"t": "bag", "on": foods.duplicate()}


## What a kid is served in.
static func is_meal(hand) -> bool:
	return is_type(hand, "plate") or is_type(hand, "bag")


static func dirty_trays(n: int) -> Dictionary:
	return {"t": "dirty", "n": n, "w": n}  # w = how many plates still have leftovers


static func used_carafe() -> Dictionary:
	return {"t": "used_carafe", "n": 1}


static func is_type(hand, type: String) -> bool:
	return hand != null and hand.t == type


static func is_unscraped(hand) -> bool:
	return is_type(hand, "dirty") and hand.w > 0


## Dirty trays pile up in the same hands, and carafes too.
static func can_pile(hand, more: Dictionary) -> bool:
	if hand == null or hand.t != more.t or not (hand.t == "dirty" or hand.t in CARAFES):
		return false
	return hand.n + more.n <= (Config.BATCH if hand.t == "dirty" else Config.CARAFES_HELD)


static func pile(hand: Dictionary, more: Dictionary) -> void:
	hand.n += more.n
	if hand.has("w"):
		hand.w += more.w


## Is there room for this food? One helping of each, bread on the edge.
static func has_room_for(hand: Dictionary, food: String) -> bool:
	return not food in hand.on and (food == "bread" or hand.on.filter(func(other): return other != "bread").size() < Config.ON_PLATE)


## What is held, for its card: [picture, name, how it is, how many (0 = no number)].
static func card(hand: Dictionary) -> Array:
	match hand.t:
		"plate":
			return ["plate", "Assiette", "vide" if hand.on.is_empty() else "", 0]
		"bag":
			return ["bag", "Sac", "vide" if hand.on.is_empty() else "", 0]
		"dirty":
			return ["dirty", "Vaisselle sale", "avec des restes" if hand.w > 0 else "sans restes", hand.n]
		"crate":
			var inside: Array = CARDS[hand.good]
			return [inside[0], inside[1], "en caisse", Menu.units(hand.good, hand.n)]
		"burger_tray":
			return ["burgers", "Burgers", "à fermer" if BurgerTray.is_full(hand) else "à finir", hand.n]
		Together.STARTED:
			return [icon_of(hand.of), CARDS[hand.of][1], "à finir", hand.n]
	var look: Array = CARDS[hand.t]
	if hand.t == "raw_fries" and hand.get("fresh", false):
		look = ["fries", "Frites maison", "crues"]
	return look + [0 if hand.t in ONE else Menu.units(hand.t, hand.n) if is_good(hand) else hand.n]


## As it was bought: home-cut fries are not.
static func is_good(hand: Dictionary) -> bool:
	return Menu.GOODS.has(hand.t) and not hand.get("fresh", false)


## The name of its icon.
static func icon_of(thing: String) -> String:
	return CARDS[thing][0] if CARDS.has(thing) else thing


static func icon_of_food(food: String) -> String:
	return icon_of(Menu.FOODS[food].ready)


## The same, in a sentence.
static func describe(hand: Dictionary) -> String:
	match hand.t:
		"plate":
			return "l'assiette"
		"bag":
			return "le sac"
		Together.STARTED:
			return "la préparation"
		"raw_fries":
			return "%d portions de frites fraîches" % hand.n if hand.get("fresh", false) else Menu.words(hand.t, hand.n)
		"dirty":
			return "%d %s%s" % [hand.n, "plateau sale" if hand.n == 1 else "plateaux sales", " (avec des restes)" if hand.w > 0 else ""]
	if is_good(hand):
		return Menu.words(hand.t, hand.n)
	var words: String = NAMES[hand.t]
	return words % hand.n if words.contains("%d") else words
