extends RefCounted
## Every number that sets how the game plays, in one place.

const VERSION := "2027-01-02.67"
const DEMO_DAYS := 5  # the demo is the first week
const DEMO_VERSION := VERSION + "-demo"
const SHOP_PAGE := "https://mi-rion.itch.io/feed-the-french-kids"
const PORT := 24870  # not 7777, which many other games use
const MAX_PLAYERS := 4
const SNAPSHOT_EVERY := 1.0 / 15.0

## One service a day, Monday to Friday (calendar.gd makes the next weeks harder).
const DAYS := [
	{"day": "Lundi", "kids": 14, "every": 10.5, "patience": 90.0},
	{"day": "Mardi", "kids": 16, "every": 10.0, "patience": 80.0},
	{"day": "Mercredi", "kids": 18, "every": 9.6, "patience": 80.0},
	{"day": "Jeudi", "kids": 20, "every": 9.3, "patience": 75.0},
	{"day": "Vendredi", "kids": 22, "every": 9.0, "patience": 75.0},
]
## Garlands.
const ITALY := "italy"
const MOROCCO := "morocco"
const AMERICA := "america"
const INDIA := "india"
const SPAIN := "spain"
const MEXICO := "mexico"
const COUNTRIES := [ITALY, MOROCCO, AMERICA, INDIA, SPAIN, MEXICO]
const GOLD := [Color(0.97, 0.78, 0.33), Color(0.98, 0.95, 0.85), Color(0.6, 0.45, 0.75)]
const SWEET := [Color(0.97, 0.82, 0.5), Color(0.93, 0.6, 0.55), Color(0.98, 0.95, 0.85)]
const CARNIVAL := [Color(0.93, 0.45, 0.42), Color(0.97, 0.78, 0.33), Color(0.4, 0.7, 0.5), Color(0.38, 0.6, 0.86), Color(0.63, 0.5, 0.82)]
const CHRISTMAS := [Color(0.82, 0.3, 0.3), Color(0.3, 0.56, 0.38), Color(0.97, 0.8, 0.4)]

## What every kitchen has from the first day.
const FIRST_MACHINES := ["grill", "fridge", "pantry", "pot"]
## The others are never sold: they are unlocked with stars (unlock_screen.gd). The next day, the truck brings it in a big box (big_box.gd).
const MACHINES := {"fryer": "Friteuse", "cutter": "Découpeuse", "peeler": "Éplucheuse", "oven": "Four"}
## What the stars are for: once a kitchen has all of the first ones, it can choose among the next ones. The dishwasher does not change what is cooked.
const UNLOCKS := [["fryer", "cutter"], ["peeler", "oven", "dishwasher"]]
const STARS_FOR_ONE := 2
const STARS_FROM := [2, 4, 6, 8, 10]  # the first one can come on that day, the next one…
## The kitchen of each of the SCHOOLS: its walls move back when the school grows. `machines`: from that many of the MACHINES on, a smaller kitchen has no room;
## `right`, `back`: x and z of these walls; `homes`: what has another place, x, z and quarter turns,
## or x alone. `hall`, `tables`: the right wall and the tables of the dining hall while the school is small.
## Every room is a whole number of squares (floor_grid.gd): kitchens of 12 x 10, 14 x 11 and 18 x 13, halls of 15, 17 and 28 x 12.
const KITCHENS := [
	{"machines": 0, "right": 1.4, "back": 4.17, "hall": 3.5, "tables": 2,
		"homes": {"counter_1": [-2.8, 0.4, 0], "counter_2": [-2.1, 0.4, 0], "counter_3": [-1.4, 0.4, 0], "counter_4": [-0.7, 0.4, 0], "fridge": [-6.125], "dishwasher": [-4.025, 3.72, 0], "grill": [-2.8], "pot": [-1.575], "fryer": [-0.35]}},
	{"machines": 3, "right": 2.8, "back": 4.87, "hall": 4.9, "tables": 4,
		"homes": {"fridge": [-5.075], "grill": [-3.5], "pot": [-1.925], "oven": [-0.7], "fryer": [0.7], "counter_1": [-1.05, 1.95, 0], "counter_2": [-0.35, 1.95, 0], "counter_3": [0.35, 1.95, 0], "counter_4": [1.05, 1.95, 0]}},
	{"machines": 9, "right": 5.6, "back": 6.27, "hall": 4.9, "tables": 4, "homes": {"fridge": [-4.725], "grill": [-2.8], "pot": [-1.225], "oven": [0.0], "fryer": [1.4]}},
]

## The menus of a week for the MACHINES a kitchen has, when there are not all of them yet. The last one to come is used every day.
## Fish is on Fridays, once there is a fryer, and on Mondays too until potatoes can be peeled and cut: then there are fries (calendar.gd).
const EARLY_MENUS := {
	[]: [  # grill and pot: always a vegetable
		{"title": "Steak ou omelette", "mains": ["steak", "omelette"], "sides": ["beans"], "starter": "", "dessert": "yogurt"},
		{"title": "Saucisse lentilles", "mains": ["lentils", "tomato_pasta"], "sides": ["broccoli"], "starter": "", "dessert": "yogurt"},
		{"title": "Pâtes d'Italie", "mains": ["pasta", "tomato_pasta"], "sides": ["beans"], "starter": "", "dessert": "yogurt", "flags": ITALY},
		{"title": "Steak ou pâtes", "mains": ["steak", "tomato_pasta"], "sides": ["peas"], "starter": "", "dessert": "fruit"},
		{"title": "Steak ou omelette", "mains": ["steak", "omelette"], "sides": ["broccoli"], "starter": "", "dessert": "fruit"},
	],
	["fryer"]: [
		{"title": "Jour du poisson", "mains": ["fish", "omelette"], "sides": ["beans"], "starter": "", "dessert": "yogurt"},
		{"title": "Jour des beignets", "mains": ["lentils", "omelette"], "sides": ["fries", "peas"], "starter": "", "dessert": "donuts", "flags": CARNIVAL},
		{"title": "Burger des États-Unis", "mains": ["burger", "omelette"], "sides": ["fries"], "starter": "", "dessert": "yogurt", "flags": AMERICA},
		{"title": "Steak frites", "mains": ["steak", "tomato_pasta"], "sides": ["fries", "peas"], "starter": "", "dessert": "fruit"},
		{"title": "Jour du poisson", "mains": ["fish", "tomato_pasta"], "sides": ["fries", "beans"], "starter": "", "dessert": "yogurt"},
	],
	["cutter"]: [
		{"title": "Steak ou omelette", "mains": ["steak", "omelette"], "sides": ["beans"], "starter": "cucumbers", "dessert": "yogurt"},
		{"title": "Saucisse lentilles", "mains": ["lentils", "tomato_pasta"], "sides": ["broccoli"], "starter": "cucumbers", "dessert": "fruit"},
		{"title": "Pâtes d'Italie", "mains": ["pasta", "tomato_pasta"], "sides": ["beans"], "starter": "cucumbers", "dessert": "yogurt", "flags": ITALY},
		{"title": "Steak ou pâtes", "mains": ["steak", "tomato_pasta"], "sides": ["peas"], "starter": "cucumbers", "dessert": "fruit"},
		{"title": "Steak ou omelette", "mains": ["steak", "omelette"], "sides": ["broccoli"], "starter": "cucumbers", "dessert": "yogurt"},
	],
	["fryer", "cutter"]: [
		{"title": "Jour du poisson", "mains": ["fish", "omelette"], "sides": ["beans"], "starter": "cucumbers", "dessert": "yogurt"},
		{"title": "Jour des beignets", "mains": ["lentils", "omelette"], "sides": ["fries", "peas"], "starter": "cucumbers", "dessert": "donuts", "flags": CARNIVAL},
		{"title": "Burger des États-Unis", "mains": ["burger", "omelette"], "sides": ["fries"], "starter": "cucumbers", "dessert": "yogurt", "flags": AMERICA},
		{"title": "Pâtes d'Italie", "mains": ["pasta", "omelette"], "sides": ["fries", "beans"], "starter": "cucumbers", "dessert": "fruit", "flags": ITALY},
		{"title": "Jour du poisson", "mains": ["fish", "tomato_pasta"], "sides": ["fries", "broccoli"], "starter": "cucumbers", "dessert": "yogurt"},
	],
	["fryer", "peeler"]: [
		{"title": "Steak purée", "mains": ["steak", "omelette"], "sides": ["mash", "carrots"], "starter": "", "dessert": "yogurt"},
		{"title": "Jour des beignets", "mains": ["lentils", "omelette"], "sides": ["fries", "carrots"], "starter": "", "dessert": "donuts", "flags": CARNIVAL},
		{"title": "Burger des États-Unis", "mains": ["burger", "omelette"], "sides": ["fries", "carrots"], "starter": "", "dessert": "yogurt", "flags": AMERICA},
		{"title": "Steak purée", "mains": ["steak", "tomato_pasta"], "sides": ["mash", "peas"], "starter": "", "dessert": "fruit"},
		{"title": "Jour du poisson", "mains": ["fish", "omelette"], "sides": ["fries", "carrots"], "starter": "", "dessert": "yogurt"},
	],
	["cutter", "peeler"]: [
		{"title": "Steak purée", "mains": ["steak", "omelette"], "sides": ["mash", "beans"], "starter": "cucumbers", "dessert": "yogurt"},
		{"title": "Saucisse lentilles", "mains": ["lentils", "omelette"], "sides": ["carrots"], "starter": "cucumbers", "dessert": "fruit"},
		{"title": "Pâtes d'Italie", "mains": ["pasta", "tomato_pasta"], "sides": [], "starter": "grated_carrots", "dessert": "yogurt", "flags": ITALY},
		{"title": "Steak purée", "mains": ["steak", "tomato_pasta"], "sides": ["mash", "carrots"], "starter": "cucumbers", "dessert": "fruit"},
		{"title": "Steak purée", "mains": ["steak", "omelette"], "sides": ["mash", "broccoli"], "starter": "grated_carrots", "dessert": "yogurt"},
	],
	["fryer", "cutter", "peeler"]: [
		{"title": "Frites maison", "mains": ["steak", "omelette"], "sides": ["fries", "beans"], "starter": "cucumbers", "dessert": "fruit"},
		{"title": "Steak purée", "mains": ["steak", "omelette"], "sides": ["mash", "beans"], "starter": "grated_carrots", "dessert": "yogurt"},
		{"title": "Couscous du Maroc", "mains": ["couscous", "omelette"], "sides": ["fries"], "starter": "grated_carrots", "dessert": "fruit", "flags": MOROCCO},
		{"title": "Pâtes au choix", "mains": ["carbonara", "omelette"], "sides": ["fries", "beans"], "starter": "grated_carrots", "dessert": "yogurt"},
		{"title": "Jour du poisson", "mains": ["fish", "tomato_pasta"], "sides": ["fries", "carrots"], "starter": "grated_carrots", "dessert": "fruit"},
	],
	["fryer", "cutter", "oven"]: [
		{"title": "Poulet frites", "mains": ["chicken", "omelette"], "sides": ["fries", "beans"], "starter": "cucumbers", "dessert": "yogurt"},
		{"title": "Galette des rois", "mains": ["chicken", "tomato_pasta"], "sides": ["fries", "peas"], "starter": "", "dessert": "galette", "flags": GOLD},
		{"title": "Curry d'Inde", "mains": ["curry", "omelette"], "sides": ["fries"], "starter": "cucumbers", "dessert": "yogurt", "flags": INDIA},
		{"title": "Lasagnes", "mains": ["lasagna", "omelette"], "sides": ["fries"], "starter": "cucumbers", "dessert": "fruit"},
		{"title": "Poisson ou poulet", "mains": ["fish", "chicken", "omelette"], "sides": ["fries"], "starter": "cucumbers", "dessert": "yogurt"},
	],
	["fryer", "peeler", "oven"]: [
		{"title": "Poulet purée", "mains": ["chicken", "omelette"], "sides": ["mash", "carrots"], "starter": "", "dessert": "yogurt"},
		{"title": "Galette des rois", "mains": ["chicken", "tomato_pasta"], "sides": ["fries", "carrots"], "starter": "", "dessert": "galette", "flags": GOLD},
		{"title": "Curry d'Inde", "mains": ["curry", "omelette"], "sides": ["fries", "carrots"], "starter": "", "dessert": "yogurt", "flags": INDIA},
		{"title": "Poulet frites", "mains": ["chicken", "omelette"], "sides": ["fries", "peas"], "starter": "", "dessert": "fruit"},
		{"title": "Poisson ou poulet", "mains": ["fish", "chicken", "omelette"], "sides": ["mash"], "starter": "", "dessert": "yogurt"},
	],
	["cutter", "peeler", "oven"]: [
		{"title": "Poulet purée", "mains": ["chicken", "omelette"], "sides": ["mash", "beans"], "starter": "cucumbers", "dessert": "yogurt"},
		{"title": "Galette des rois", "mains": ["chicken", "tomato_pasta"], "sides": ["carrots", "beans"], "starter": "", "dessert": "galette", "flags": GOLD},
		{"title": "Curry d'Inde", "mains": ["curry", "omelette"], "sides": ["peas"], "starter": "cucumbers", "dessert": "yogurt", "flags": INDIA},
		{"title": "Lasagnes", "mains": ["lasagna", "omelette"], "sides": ["carrots"], "starter": "grated_carrots", "dessert": "fruit"},
		{"title": "Poulet purée", "mains": ["chicken", "omelette"], "sides": ["mash", "broccoli"], "starter": "grated_carrots", "dessert": "yogurt"},
	],
}
## The menus of each week, Monday to Friday, with all the machines. They take turns for ever.
## Wednesdays are for a dish from somewhere in the world, and most later weeks have a feast.
## Two main dishes a day: meat or fish, then one without either.
## At most four mains and sides, and eight goods to buy (see menu.gd); bread comes on top when there is room.
## `starter` "" = none that day; `without`: goods that would do, but are not sold yet;
## `flags`: the colours of the garlands hung in the hall.
const MENUS := [
	[
		{"title": "Steak ou omelette", "mains": ["steak", "omelette"], "sides": ["fries", "beans"], "starter": "", "dessert": "yogurt"},  # grill, fryer, pot
		{"title": "Poulet ou omelette", "mains": ["chicken", "omelette"], "sides": ["fries", "beans"], "starter": "", "dessert": "fruit"},  # and the oven
		{"title": "Pâtes d'Italie", "mains": ["pasta", "tomato_pasta"], "sides": [], "starter": "cucumbers", "dessert": "yogurt", "flags": ITALY},  # a sauce to add, a starter to cut
		{"title": "Frites maison", "mains": ["steak", "omelette"], "sides": ["fries", "beans"], "starter": "cucumbers", "dessert": "fruit"},  # potatoes to peel and cut
		{"title": "Jour du poisson", "mains": ["fish", "tomato_pasta"], "sides": ["fries", "carrots"], "starter": "grated_carrots", "dessert": "yogurt"},  # carrots to grate
	],
	[
		{"title": "Jour de la pizza", "mains": ["pizza", "omelette"], "sides": [], "starter": "cucumbers", "dessert": "fruit"},
		{"title": "Galette des rois", "mains": ["chicken", "omelette"], "sides": ["carrots", "beans"], "starter": "", "dessert": "galette", "flags": GOLD},
		{"title": "Burger des États-Unis", "mains": ["burger", "omelette"], "sides": ["fries"], "starter": "", "dessert": "yogurt", "flags": AMERICA},
		{"title": "Hachis parmentier", "mains": ["hachis", "tomato_pasta"], "sides": [], "starter": "grated_carrots", "dessert": "fruit"},
		{"title": "Jour du poisson", "mains": ["fish", "omelette"], "sides": ["mash", "broccoli"], "starter": "grated_carrots", "dessert": "fruit"},
	],
	[
		{"title": "Lasagnes", "mains": ["lasagna", "omelette"], "sides": [], "starter": "grated_carrots", "dessert": "yogurt"},
		{"title": "Chandeleur", "mains": ["chicken", "dauphinois"], "sides": ["peas"], "starter": "", "dessert": "crepes", "flags": SWEET},
		{"title": "Couscous du Maroc", "mains": ["couscous", "omelette"], "sides": [], "starter": "grated_carrots", "dessert": "fruit", "flags": MOROCCO},
		{"title": "Saucisse lentilles", "mains": ["lentils", "tomato_pasta"], "sides": [], "starter": "grated_carrots", "dessert": "fruit"},
		{"title": "Jour du poisson", "mains": ["fish", "tomato_pasta"], "sides": ["broccoli"], "starter": "", "dessert": "yogurt"},
	],
	[
		{"title": "Steak purée", "mains": ["steak", "omelette"], "sides": ["mash", "peas"], "starter": "cucumbers", "dessert": "fruit"},
		{"title": "Mardi gras", "mains": ["chicken", "tomato_pasta"], "sides": ["carrots", "beans"], "starter": "grated_carrots", "dessert": "donuts", "flags": CARNIVAL},
		{"title": "Chili du Mexique", "mains": ["chili", "omelette"], "sides": [], "starter": "cucumbers", "dessert": "yogurt", "flags": MEXICO},
		{"title": "Pâtes au choix", "mains": ["carbonara", "tomato_pasta"], "sides": [], "starter": "cucumbers", "dessert": "fruit"},
		{"title": "Jour du poisson", "mains": ["fish", "dauphinois"], "sides": ["beans"], "starter": "", "dessert": "fruit"},
	],
	[
		{"title": "Jour de la pizza", "mains": ["pizza", "tomato_pasta"], "sides": [], "starter": "grated_carrots", "dessert": "yogurt"},
		{"title": "Steak ou omelette", "mains": ["steak", "omelette"], "sides": ["fries", "peas"], "starter": "grated_carrots", "dessert": "fruit"},
		{"title": "Curry d'Inde", "mains": ["curry", "omelette"], "sides": [], "starter": "cucumbers", "dessert": "yogurt", "flags": INDIA},
		{"title": "Repas de Noël", "mains": ["chicken", "dauphinois"], "sides": ["beans"], "starter": "", "dessert": "log", "flags": CHRISTMAS},
		{"title": "Jour du poisson", "mains": ["fish", "omelette"], "sides": ["mash", "broccoli"], "starter": "grated_carrots", "dessert": "yogurt"},
	],
	[
		{"title": "Poulet purée", "mains": ["chicken", "omelette"], "sides": ["mash", "peas"], "starter": "cucumbers", "dessert": "fruit"},
		{"title": "Gratin dauphinois", "mains": ["steak", "dauphinois"], "sides": ["beans"], "starter": "grated_carrots", "dessert": "yogurt"},
		{"title": "Paella d'Espagne", "mains": ["paella", "omelette"], "sides": [], "starter": "cucumbers", "dessert": "yogurt", "flags": SPAIN},
		{"title": "Lasagnes", "mains": ["lasagna", "tomato_pasta"], "sides": [], "starter": "cucumbers", "dessert": "fruit"},
		{"title": "Jour du poisson", "mains": ["fish", "tomato_pasta"], "sides": ["carrots"], "starter": "", "dessert": "yogurt"},
	],
]
const GOODS_MAX := 13  # what fits on the order screen and in the corner of the screen, with two more fruits
const DISHES_MAX := 4  # on the counter
const BREAD_CHANCE := 0.45  # a kid asks for some with the meal
const CROWN_EVERY := 8  # slices of galette, one of them with the charm
const MORE_KIDS := 4  # each week: the more there are, the more trays pile up and block seats
const STAR_SHARES := [0.5, 0.75, 0.92]  # of the kids to serve, for each star
## How hard a canteen is, chosen by its host and kept in the save (progress.gd). Times what is usual: `kids` in a day, seconds
## between two of them (`every`), their `patience`, and seconds before food burns, then before it catches fire (`burn`).
## `line`: more or less of them waiting at once. `calm`: no trouble comes twice in a day, and groups are smaller.
const DIFFICULTIES := [
	{"name": "Facile", "kids": 0.55, "every": 1.55, "patience": 1.5, "burn": 2.0, "line": -1, "calm": true, "stars": [0.4, 0.65, 0.85]},
	{"name": "Normal", "kids": 1.0, "every": 1.0, "patience": 1.0, "burn": 1.0, "line": 0, "calm": false, "stars": STAR_SHARES},
	{"name": "Difficile", "kids": 1.2, "every": 0.85, "patience": 0.8, "burn": 0.7, "line": 1, "calm": false, "stars": STAR_SHARES},
]
const NORMAL := 1
## The same for a cook who plays alone, on top of the difficulty: `trouble` is how often something is spilled, breaks down or happens.
const ALONE := {"kids": 0.65, "every": 1.4, "trouble": 0.5, "to_cook": 120.0, "patience": 1.2}
## …never more kids than that in each of the SCHOOLS, nor less time between two of them: starters and desserts take a cook longer and longer.
const ALONE_KIDS := [15, 22, 28]
const ALONE_EVERY := 9.0
const KIDS_LEAST := 0.45  # of the usual number, at least
const TIDY_TIME := 20.0  # seconds to clean once the last kid is out, before the bell and the end of the day
const TIDY_MAX := 60.0  # …at most, if one stays behind
const FIRST_KID := 60.0  # seconds to cook, once the day has started, before the first kid; before that, cooks build and shop as long as they like
const TO_COOK := 30.0  # …and this many more, however fast kids come: recipes are long
const BASE_TIME := 150.0  # a service lasts this, plus a little for each kid
const TIME_PER_KID := 9.0
const EAT_TIME := 15.0
const SEAT_PATIENCE := 20.0  # a fed kid who finds no seat gives up after this, and is paid back

const COIN := "¤"  # stands for money in a text; shown as the coin icon (rich_line.gd)
const MEAL_PRICE := 2  # what kids pay goes to the savings
const EXTRA_PRICE := 1  # for a starter or a dessert
const STAR_PRIZE := 10  # for the savings, on top of what kids paid
const LOT := 4  # helpings that one order of any food makes (menu.gd), and what a cook takes at once from where it is kept
const TRAYS_MAX := 4  # orders of each food on their way at once: food is free…
const SHARED_BY := 3  # …but as many as the kitchen keeps of what goes in at least that many dishes: eggs, milk, butter
const STOCK_MAX := 8  # orders of each food the kitchen keeps, from one day to the next, with what is on its way
const CRATE := 8  # how many fit in one, for what is counted one by one…
const BAGS_IN_A_CRATE := 6  # …and for what comes in bags
const DELIVERY_TIME := 9.0  # and the truck needs a few seconds to park
const BIN_HOLDS := 24  # trays emptied and things thrown away, before the bag has to go out

const BATCH := LOT  # what one cooking makes, and what a machine takes until the shop improves it
const TRAY := 8  # helpings in one big dish on the counter; dirty trays a cook carries
const DISH_MAX := 16
const DISH_FAST := 4  # dishes start empty, except with the `fast` start-up option
const ON_PLATE := 2  # foods on one plate, besides bread
## What the canteen owns at first, always less than there are kids, and what the shop adds each time (`more`): for how much, from how many stars on.
const COUNTER := {"price": 20, "stars": 0}
const WARES := {
	"counters": {"name": "Plan de travail", "count": 4, "more": 1, "levels": [COUNTER, COUNTER, COUNTER, COUNTER, COUNTER, COUNTER, COUNTER, COUNTER, COUNTER, COUNTER, COUNTER, COUNTER, COUNTER, COUNTER, COUNTER, COUNTER]},
	"grill_2": {"name": "Plaque", "count": 1, "more": 1, "levels": [{"price": 120, "stars": 0}, {"price": 200, "stars": 0}]},
	"pot_2": {"name": "Marmite", "count": 1, "more": 1, "levels": [{"price": 150, "stars": 0}]},
	"prep_board_2": {"name": "Planche", "count": 1, "more": 1, "levels": [{"price": 40, "stars": 0}]},
	"mixer_2": {"name": "Batteur", "count": 1, "more": 1, "levels": [{"price": 90, "stars": 0}]},
	"cutter_2": {"name": "Découpeuse", "count": 1, "more": 1, "levels": [{"price": 110, "stars": 0}]},
	"dishwasher_2": {"name": "Lave-vaisselle", "count": 1, "more": 1, "levels": [{"price": 250, "stars": 0}]},
	"pantry_2": {"name": "Étagères de réserve", "count": 2, "more": 1, "levels": [{"price": 50, "stars": 0}, {"price": 80, "stars": 0}]},
	"trolley_2": {"name": "Chariot à plateaux", "count": 1, "more": 1, "levels": [{"price": 60, "stars": 4}]},
	"brooms": {"name": "Balais", "count": 1, "more": 1, "levels": [{"price": 20, "stars": 0}, {"price": 20, "stars": 0}, {"price": 20, "stars": 0}]},
	"plates": {"name": "Assiettes", "count": 8, "more": 2, "levels": [{"price": 20, "stars": 0}, {"price": 30, "stars": 9}, {"price": 40, "stars": 22}, {"price": 50, "stars": 30}]},
	"glasses": {"name": "Verres", "count": 10, "more": 5, "levels": [{"price": 20, "stars": 0}, {"price": 40, "stars": 15}]},
	"trays": {"name": "Plateaux", "count": 12, "more": 4, "levels": [{"price": 20, "stars": 0}, {"price": 35, "stars": 9}, {"price": 45, "stars": 22}]},
}
const WARES_BEFORE := {"trolley_2": 1, "plates": 1, "glasses": 1, "trays": 1}  # for the canteens that opened when all this was there from the start
## The machines that can be bought besides the first one of their kind, one after the other: what is bought -> which they are…
const MORE := {"grill_2": ["grill_2", "grill_3"], "pot_2": ["pot_2"], "prep_board_2": ["prep_board_2"], "mixer_2": ["mixer_2"], "cutter_2": ["cutter_2"], "dishwasher_2": ["dishwasher_2"]}
const MORE_MACHINES := ["grill_2", "grill_3", "pot_2", "prep_board_2", "mixer_2", "cutter_2", "dishwasher_2"]  # …all of them…
const MODELS := {"grill_2": "grill", "grill_3": "grill", "pot_2": "pot", "prep_board_2": "prep_board", "mixer_2": "mixer", "cutter_2": "cutter", "dishwasher_2": "dishwasher"}  # …and what each is one more of
## What the shop does to a machine, twice: to all of that kind. `holds`: how much it takes at once, `time`: seconds it needs, `burn`: seconds before it burns.
const UPGRADES := {
	"grill": {"name": "Plaque", "levels": [
		{"price": 100, "time": 7.0, "burn": 22.0, "text": "Cuit plus vite, brûle moins vite"},
		{"price": 300, "time": 5.0, "burn": 30.0, "text": "Cuit plus vite, brûle moins vite"}]},
	"pot": {"name": "Marmite", "levels": [
		{"price": 100, "time": 7.0, "burn": 27.0, "text": "Cuit plus vite, brûle moins vite"},
		{"price": 300, "time": 5.0, "burn": 36.0, "text": "Cuit plus vite, brûle moins vite"}]},
	"fryer": {"name": "Friteuse", "levels": [
		{"price": 150, "time": 6.0, "burn": 22.0, "text": "Cuit plus vite, brûle moins vite"},
		{"price": 300, "time": 4.0, "burn": 30.0, "text": "Cuit plus vite, brûle moins vite"}]},
	"oven": {"name": "Four", "levels": [
		{"price": 150, "holds": 8, "time": 11.0, "burn": 22.0, "text": "Deux plats en même temps"},
		{"price": 300, "holds": 8, "time": 8.0, "burn": 30.0, "text": "Cuit plus vite, brûle moins vite"}]},
}
const SINK_MAX := 8  # plates in the sink, and as many that dry beside it
const PLATE_WASH := 1.2  # seconds to wash one
const STRAIN_TIME := 1.5  # seconds with the pot tipped over the sink
const TABLEWARE_LOW := 2  # shown in red from here
const TROLLEY_MAX := 6  # dirty trays on each trolley; after that, or when it is away, they stay on the tables
const FOUNTAIN_MAX := 12  # drinks in a full water jug
const PUDDLES_MAX := 3
const SPILL_CHANCE := 0.3  # a kid who fills a carafe leaves a puddle
const TOILET_CHANCE := 0.4  # of a kid who has eaten
const TOILET_TIME := Vector2(4.0, 6.0)  # seconds in a cabin…
const WASH_TIME := 1.8  # …and at a sink
const TOILET_MESS := 0.35  # paper or water left on the floor
const PAPER_USES := 4  # kids for each roll…
const SOAP_USES := 8  # …and for each bottle of soap
const FIRE_AFTER := 8.0  # seconds after food burned in a machine, it catches fire…
const FIRE_SPRAYS := 9.0  # …and takes this many fifths of a second to put out,
const FIRE_GROWS := 0.3  # but wins this much back each second
const CARAFE := 6  # glasses in a full one
const CARAFES := 6  # how many the canteen has
const CARAFES_HELD := 4  # by a cook, or in the sink
const CARAFE_WASH := 1.2  # seconds for each one

## What comes later in the year: from which day on (0 = the first Monday).
## Bread is a dish, and picnics are always on a Thursday.
const FROM_DAY := {
	"fire": 0, "toilets": 1, "messes": 1, "spills": 1, "rubbish": 2, "inspector": 3, "seconds": 4, "allergies": 5, "bread": 6,
	"breaks": 7, "strike": 9, "cuts": 11, "picnic": 13, "power": 15, "fights": 17,
}
const DESSERTS_FROM := 5  # the second Monday
const STARTERS_FROM := 10  # the third one
## The day from which the shop sells each thing, 1 = the first Monday. What is not here is sold from the start: the decor.
const SHOP_DAYS := {
	"counters": 2, "plates": 2, "glasses": 2, "trays": 2, "grill_2": 3, "prep_board_2": 3, "mixer_2": 4, "cutter_2": 5, "pantry_2": 3, "table": 3, "trolley_2": 5, "pot_2": 10,  # equipment
	"school_2": 5, "school_3": 20, "grill": 10, "pot": 10, "fryer": 15, "oven": 15,  # a bigger school, and better machines
	"sweeper": 5, "hauler": 6, "washer": 7, "carrier": 11, "refiller": 13, "saver": 15, "fry_arm": 18,  # robots
}
const TROUBLES := ["inspector", "allergies", "breaks", "strike", "cuts", "power", "fights"]  # sure to happen on their first day…
const QUIETER := 0.4  # …when the others happen that much less
const TWICE_AFTER := 10  # days after it is new, some of it comes twice as often
const SECONDS_CHANCE := 0.1  # a kid comes back for a second plate
const ALLERGY_CHANCE := 0.18
const PICNIC_EVERY := 10  # days from one picnic to the next…
const PICNIC_CHANCE := 0.5  # …when a kid wants a bag to leave with
const ALLERGY_ANGER := 0.2  # share of their patience lost when a cook gets it wrong
const CALMED := 0.15  # patience back when a cook stops their fight
const HIT_ANGER := 0.15  # lost by a kid who gets food in the face
const TURN_PATIENCE := 4.0  # seconds more for each kid ahead in the line: about what it takes to serve one
const SECONDS_PATIENCE := 0.7  # in line again for a second plate, compared with the first time
const CLEAN_TABLE := 1  # from a kid who ate at a table without dirty trays or food around it
const CLEAN_HALL := 12  # at the end of the day…
const DIRT_COST := 2  # …minus this for each thing left to clean
const TIP := 2  # from a kid who got a plaster
## Robots, in the order they are sold; `home`: where those of the dining hall wait. The others find a corner (robots.gd).
## `models`: what follows the name, at first, then improved once and twice.
const ROBOTS := {
	"sweeper": {"name": "Balayeur", "models": ["3000", "4000", "5000"], "price": 200, "home": Vector3(8.4, 0.004, -3.85), "small": Vector3(-1.13, 0.004, -11.35)},
	"washer": {"name": "Plongeur", "models": ["X8", "X9", "X10"], "price": 250},
	"carrier": {"name": "Livreur", "models": ["GT 500", "GT 600", "GT 700"], "price": 250},
	"refiller": {"name": "Papier Pro", "models": ["10", "20", "30"], "price": 250},
	"saver": {"name": "Cuistot", "models": ["2000", "2001", "2002"], "price": 250},
	"fry_arm": {"name": "Friteuse Turbo", "models": ["180", "190", "200"], "price": 250},
	"hauler": {"name": "Express", "models": ["R1", "R2", "R3"], "price": 250, "home": Vector3(6.6, 0.004, -3.85), "small": Vector3(-0.3, 0.004, -11.35)},
}
## Not in the game until there is something better for them to do (src/robots/water.gd, firefighter.gd). Who bought one gets this back.
const ROBOTS_SET_ASIDE := {"water": 250, "firefighter": 250}
## What the shop does to the robots that are there. `does`: [picture, words, before, after once, after twice], as src/robots do it.
const ROBOT_UPGRADES := {
	"sweeper": {"levels": [{"price": 150, "text": "Nettoie plus vite"}, {"price": 250, "text": "Nettoie plus vite"}], "does": [["clock", "Par tache", "3 s", "1,5 s", "1 s"]]},
	"washer": {"levels": [{"price": 200, "text": "Lave plus vite"}, {"price": 300, "text": "Lave plus vite"}], "does": [["clock", "Par assiette", "3,2 s", "1,6 s", "1,2 s"]]},
	"carrier": {"levels": [{"price": 200, "text": "Porte plus de caisses"}, {"price": 300, "text": "Roule plus vite"}], "does": [["dolly", "Caisses", "3", "5", "5"], ["clock", "Vitesse", "x1", "x1", "x1,5"]]},
	"refiller": {"levels": [{"price": 150, "text": "Recharge plus tôt"}, {"price": 250, "text": "Recharge plus tôt"}], "does": [["toilet_paper", "Recharge à", "1/4", "1/2", "3/4"]]},
	"saver": {"levels": [{"price": 200, "text": "Cuisine plus de portions"}, {"price": 300, "text": "Cuisine plus vite"}], "does": [["at_dish", "Portions", "4", "8", "8"], ["clock", "Cuisson", "45 s", "45 s", "30 s"]]},
	"fry_arm": {"levels": [{"price": 200, "text": "Plonge aussi les paniers"}, {"price": 300, "text": "Sort les paniers plus vite"}], "does": [["at_fryer", "Plonge", "Non", "Oui", "Oui"], ["clock", "Par panier", "0,9 s", "0,9 s", "0,5 s"]]},
	"hauler": {"levels": [{"price": 150, "text": "Vide plus vite"}, {"price": 250, "text": "Vide plus vite"}], "does": [["clock", "Par plateau", "0,6 s", "0,3 s", "0,2 s"]]},
}
const SWEEPERS := ["sweeper", "sweeper_2", "sweeper_3"]  # one for each room: the dining hall, the kitchen and the toilets
const ROBOT_REACH := 0.95  # how far a robot can be from what it cleans or takes
const ROBOT_CLEANS := 3.0  # seconds for each mess
const ROBOT_CARRIES := 3  # crates at once
## What makes the school nicer, bought with the savings and placed anywhere (decor.gd): the front is along x.
const DECOR := {
	"ficus": {"name": "Ficus", "price": 15, "size": Vector3(0.7, 1.42, 0.7)},
	"palm": {"name": "Plante verte", "price": 15, "size": Vector3(0.8, 1.0, 0.8)},
	"cactus": {"name": "Cactus", "price": 10, "size": Vector3(0.52, 0.95, 0.36)},
	"rug": {"name": "Tapis", "price": 20, "size": Vector3(2.0, 0.012, 2.0)},
	"coats": {"name": "Porte-manteau", "price": 25, "size": Vector3(1.36, 1.2, 0.36)},
	"books": {"name": "Bibliothèque", "price": 30, "size": Vector3(0.96, 1.1, 0.32)},
	"hedge": {"name": "Jardinière", "price": 35, "size": Vector3(1.42, 1.1, 0.5)},
	"games": {"name": "Étagère à jeux", "price": 30, "size": Vector3(1.1, 0.96, 0.36)},
	"lamp": {"name": "Lampadaire", "price": 25, "size": Vector3(0.5, 1.63, 0.5)},
	"neon": {"name": "Plafonnier", "price": 15, "size": Vector3(1.32, 0.08, 0.52), "ceiling": true},
	"neon_cream": {"name": "Plafonnier crème", "price": 20, "size": Vector3(1.36, 0.12, 0.44), "ceiling": true},
	"neon_round": {"name": "Plafonnier rond", "price": 20, "size": Vector3(0.8, 0.14, 0.8), "ceiling": true},
	"neon_tubes": {"name": "Néons", "price": 20, "size": Vector3(1.4, 0.12, 0.3), "ceiling": true},
	"neon_wood": {"name": "Plafonnier en bois", "price": 20, "size": Vector3(0.87, 0.11, 0.87), "ceiling": true},
	"lamps_enamel": {"name": "Lampes émaillées", "price": 30, "size": Vector3(1.5, 0.84, 0.4), "ceiling": true},
	"lamps_woven": {"name": "Lampes en rotin", "price": 35, "size": Vector3(1.54, 0.98, 0.44), "ceiling": true},
	"lamps_glass": {"name": "Lampes en verre", "price": 40, "size": Vector3(1.5, 0.94, 0.32), "ceiling": true},
	"lockers": {"name": "Casiers", "price": 40, "size": Vector3(1.32, 1.34, 0.44)},
	"foosball": {"name": "Baby-foot", "price": 60, "size": Vector3(1.32, 1.0, 1.14)},
	"aquarium": {"name": "Aquarium", "price": 60, "size": Vector3(1.04, 1.39, 0.46)},
	"hamsters": {"name": "Cage à hamsters", "price": 50, "size": Vector3(1.18, 1.25, 0.52)},
	"drawings": {"name": "Dessins", "price": 10, "size": Vector3(1.6, 0.5, 0.03), "wall": true},
	"frame": {"name": "Tableau", "price": 15, "size": Vector3(0.8, 0.62, 0.03), "wall": true},
	"food_picture": {"name": "Petit tableau", "price": 5, "size": Vector3(0.4, 0.4, 0.03), "wall": true},
	"map": {"name": "Carte de France", "price": 20, "size": Vector3(0.9, 0.9, 0.03), "wall": true},
	"poster": {"name": "Affiche", "price": 10, "size": Vector3(0.62, 0.86, 0.03), "wall": true},
	"pans": {"name": "Casseroles", "price": 25, "size": Vector3(1.4, 0.58, 0.12), "wall": true},
	"tools": {"name": "Ustensiles", "price": 15, "size": Vector3(1.16, 0.54, 0.17), "wall": true},
	"wooden_tools": {"name": "Ustensiles en bois", "price": 15, "size": Vector3(1.1, 0.56, 0.09), "wall": true},
	"spices": {"name": "Épices", "price": 20, "size": Vector3(1.66, 0.36, 0.18), "wall": true},
	"herbs": {"name": "Ail et herbes", "price": 15, "size": Vector3(1.68, 0.48, 0.1), "wall": true},
	"planter": {"name": "Petites plantes", "price": 15, "size": Vector3(1.0, 0.44, 0.22), "wall": true},
	"bunting": {"name": "Guirlande", "price": 15, "size": Vector3(1.96, 0.42, 0.13), "wall": true},
}
const DECOR_MAX := 60  # with the lamps that are there from the start
## What hangs on the walls from the start, and can be moved like decor: it is not bought, and is only listed with it once it was moved.
const FIXTURES := {
	"menu": {"name": "Menu", "price": 0, "size": Vector3(3.2, 1.3, 0.07), "wall": true},
	"notices": {"name": "Panneau", "price": 0, "size": Vector3(1.24, 0.84, 0.05), "wall": true},
	"window_1": {"name": "Fenêtre", "price": 0, "size": Vector3(1.84, 1.36, 0.24), "wall": true, "sides": true},  # on the sides of the hall
	"window_2": {"name": "Fenêtre", "price": 0, "size": Vector3(1.84, 1.36, 0.24), "wall": true, "sides": true},
	"window_3": {"name": "Fenêtre", "price": 0, "size": Vector3(1.84, 1.36, 0.24), "wall": true, "sides": true},
	"clock_hall": {"name": "Horloge", "price": 0, "size": Vector3(0.44, 0.44, 0.06), "wall": true},
	"clock_kitchen": {"name": "Horloge", "price": 0, "size": Vector3(0.44, 0.44, 0.06), "wall": true},
	"kitchen_menu": {"name": "Menu du jour", "price": 0, "size": Vector3(1.75, 1.2, 0.06), "wall": true},
	"recipes": {"name": "Recettes", "price": 0, "size": Vector3(1.74, 1.2, 0.06), "wall": true},
	"extinguisher": {"name": "Extincteur", "price": 0, "size": Vector3(0.4, 0.7, 0.26), "wall": true},
	"shelf": {"name": "Étagère", "price": 0, "size": Vector3(1.76, 0.5, 0.28), "wall": true},
	"tree": {"name": "Sapin", "price": 0, "size": Vector3(1.5, 2.4, 1.5)},  # at Christmas, with its gifts
}
## Some days, the line goes on strike: no more vegetables, and nobody takes a plate until what they ask for is ready.
const INSPECTOR_CHANCE := 0.35  # for each day, once they came for the first time
const INSPECTOR_COSTS := {"floor": 2, "empty": 1, "bin": 2, "burnt": 3, "fire": 6}  # points out of 20, for each thing on the floor…
const INSPECTOR_PAYS := 2  # coins for each point over 10
const STRIKE_CHANCE := 0.35  # for each day
const STRIKE_FOR := ["fries", "fries", "pizza", "pasta", "carbonara"]  # one of these, if it was on a menu before
const NO_STRIKE_WITH := ["fries", "pizza", "pasta", "tomato_pasta", "carbonara", "lasagna", "burger", "croque", "cordon"]  # they are happy with these
const STRIKE_READY := 8  # helpings in the dish, to end it
const STRIKE_CLOCK := 0.35  # how fast the day goes on meanwhile
const STRIKE_FANS := 0.75  # share of the kids who then ask for it
const VEGETABLES := ["beans", "carrots", "broccoli", "peas", "grated_carrots", "cucumbers", "ratatouille", "tomato_salad", "soup"]
const FIGHT_EVERY := Vector2(25.0, 50.0)  # seconds between two fights in the line, at least and at most
const FIGHT_TIME := 14.0  # they stop alone after this, and drop food…
const FIGHT_ANGER := 2.5  # …but lose patience this many times faster until then
const MESSES_MAX := 5
const SPILLS_MAX := 2  # on the kitchen's floor
const SPILL_BIG := 3  # the biggest size: cooks fall in it
const SPILL_GROWS := Vector2(25.0, 55.0)  # seconds before one gets bigger, the least and the most
const DRIP_FAR := 0.6  # how far from the front of the machine a drip can end up
const DRIP_CHANCE := 0.12  # each time a wet machine is filled or emptied, or something is washed or strained
const DRIPS := {"fryer": "oil", "pot": "water", "dishwasher": "water", "sink": "water"}
const MESS_CHANCE := 0.06  # for a kid who is not clumsy
const PUSH_REST := 6.0  # seconds after a cook fell from a push of the broom, before the same two can do it again
const SLIP_CHANCE := 0.5  # a kid who carries a meal through food or water on the floor falls and loses it, once at most
const FALL_TIME := 1.8
const HURT_CHANCE := 0.12  # a kid cuts a finger at the table
const HURT_PATIENCE := 40.0  # seconds before a hurt kid goes to the nurse
## Stop during a power cut. The gas of the stove goes through an electric valve; the cutter works by hand.
const ELECTRIC := ["grill", "pot", "oven", "fryer", "dishwasher", "peeler", "mixer", "order"]
## One of these may break down while kids are there.
const BREAKABLE := ["grill", "pot", "oven", "fryer", "dishwasher", "peeler"]
const REPAIR_TURNS := 3  # of the wrench
const LEVERS := 3  # to push back up in the electrical room

# Places the kids walk to.
const ENTRANCE_SIZE := Vector2(2.0, 2.5)  # the glass doors there: how wide, how high
const ENTRANCE := Vector3(-5.8, 0.0, -11.5)
const DOORSTEP := Vector3(-5.8, 0.0, -13.7)  # straight out of the doors
const PLAYGROUND := Vector3(-8.7, 0.0, -15.5)  # out of the school, across the playground: they come from there
const GET_TIME := 0.25  # seconds for a kid to pull their plate on their tray
const TAKE_TIME := 0.75  # for a kid to take a tray, cutlery or a glass by the line
## The fountain, with the carafes next to it: they move together. Then where kids stand for one and the other: how far aside, and how far in front.
const WATER := Vector3(-6.7, 0.0, -6.625)
const WATER_SIZE := Vector3(1.3, 1.1, 0.5)
const TAP := Vector2(0.425, 0.6)
const CARAFE_RACK := Vector2(-0.295, 0.6)
const BUFFET_STOP := 0.85  # how far in front of the desserts
const PASS_X := -1.72  # where the front kid stands and gets their plate
const LINE_X := [PASS_X, -2.65, -3.35, -4.0]  # the first places of the line: the pass, the starters, the cutlery with the glasses, the trays
## Where the desserts stand (cold_1), beside the serving counter: x is from the right wall in the smaller schools. `robots`: their own places.
const BUFFET := [
	{"at": Vector2(-1.55, -3.57), "robots": Rect2(-2.4, -11.85, 1.7, 0.95)},
	{"at": Vector2(4.75, -3.57), "robots": Rect2(7.05, -4.35, 1.8, 0.95)},
]
const NO_SEAT := Vector3(0.6, 0.0, -9.6)  # where kids wait for a free seat
const TROLLEYS := [Vector3(-4.1, 0.0, -10.9), Vector3(-3.0, 0.0, -10.9)]
const TROLLEY_AREA := Vector2(0.8, 0.6)
## Where tables stand at first. The first ones are there with the small school (KITCHENS), two more with the next; those after TABLES_OWNED have to be bought.
const TABLES := [Vector3(-1.0, 0.0, -6.9), Vector3(-1.0, 0.0, -9.6), Vector3(1.75, 0.0, -6.8), Vector3(1.75, 0.0, -9.6),
	Vector3(4.5, 0.0, -6.8), Vector3(4.5, 0.0, -9.6), Vector3(7.25, 0.0, -6.8),
	Vector3(7.25, 0.0, -9.6), Vector3(10.0, 0.0, -6.8), Vector3(10.0, 0.0, -9.6)]
const TABLES_OWNED := 4
const TABLE_PRICES := [60, 80, 100, 120, 140, 160]  # each one costs more
## The school grows: a bigger kitchen (KITCHENS), a bigger dining hall and more kids. `right`: x of the hall's right wall.
const SCHOOLS := [
	{"name": "Petite école", "price": 0, "right": 4.9, "tables": 2, "kitchen": "Petite cuisine", "more_kids": 0, "max_kids": 28},
	{"name": "École moyenne", "price": 250, "right": 4.9, "tables": 4, "kitchen": "Cuisine moyenne", "more_kids": 6, "max_kids": 48},
	{"name": "Grande école", "price": 800, "right": 12.6, "tables": 10, "kitchen": "Grande cuisine", "more_kids": 12, "max_kids": 60},
]
const BENCH_Z := 0.72  # benches, on both sides of a table
const SEAT_X := 0.42  # two kids on each, that far from its middle
const TABLE_TOP := 0.75


## Is its dining hall the wide one?
static func is_big(school: int) -> bool:
	return school == SCHOOLS.size() - 1


## `right`: x of the hall's right wall, which the desserts of the smaller schools follow.
static func buffet(school: int, right: float) -> Dictionary:
	var out: Dictionary = BUFFET[1 if is_big(school) else 0].duplicate()
	if not is_big(school):
		out.at += Vector2(right, 0)
	return out


## How many foods the menu has in a day: fewer in the first kitchen. `owned`: the MACHINES it has.
static func dishes_max(owned: Array) -> int:
	return 3 if owned.is_empty() else DISHES_MAX


## Which of the machines it is: a second plaque is a plaque.
static func model(kind: String) -> String:
	return MODELS.get(kind, kind)


static func machine_name(kind: String) -> String:
	return MACHINES.get(kind, "Lave-vaisselle")


## The smallest school whose kitchen has room for that many of the MACHINES.
static func school_for(how_many: int) -> int:
	return KITCHENS.rfind_custom(func(size): return size.machines <= how_many)


## In the order of MACHINES, as in EARLY_MENUS.
static func in_order(owned: Array) -> Array:
	return MACHINES.keys().filter(func(kind): return kind in owned)


## The demo: the "Demo" preset of the export, or the one_week option for tests.
static func is_demo() -> bool:
	return OS.has_feature("one_week") or "--one_week" in OS.get_cmdline_user_args()


## Two games only meet when this is the same.
static func version() -> String:
	return DEMO_VERSION if is_demo() else VERSION
