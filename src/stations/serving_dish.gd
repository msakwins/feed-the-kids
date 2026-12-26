extends "res://src/stations/station.gd"
## A big dish on the counter: cooks fill it with a batch, then fill kids'
## plates from it. Any of today's foods goes in any empty one, and more of the same after that.

const Menu = preload("res://src/game/menu.gd")

const Dishes = preload("res://src/art/dishes.gd")

const FLOOR := -0.012  # how deep the pan is, from the middle of the station
const WALL := 0.02
## Loose food: how many pieces fill the pan, and their colour.
const LOOSE := {"fries": [230, Food.FRIES_DONE], "carrots": [330, Food.CARROT_DONE], "beans": [300, Food.BEANS_DONE],
	"pasta": [360, Food.PASTA_SAUCED], "tomato_pasta": [360, Food.PASTA_TOMATO], "carbonara": [360, Food.PASTA_CREAM],
	"broccoli": [110, Food.BROCCOLI_DONE], "peas": [420, Food.PEAS_DONE]}

const APART := 5  # pictures between two foods that are made ready: together, they would be felt

var _index := 0
var _made := {}  # food of today -> [all of it, its loose heap or null, its pieces], hidden until it is brought
var _wait := 0
var _holds := ""  # the last food put in it
var _filled_with := ""
var _contents: Node3D
var _heap: Food.Heap  # for loose food; the rest is laid out piece by piece in `units`


func setup(station_kind: String, the_game: Node, box: Vector3) -> void:
	super(station_kind, the_game, box)
	_index = int(kind.trim_prefix("dish_"))


## The counter of the first kitchen has room for fewer.
func used_today() -> bool:
	return _index < Config.dishes_max(game.service.tier)


## "" = empty.
func food() -> String:
	return _holds if count > 0 else ""


## Host: so many helpings of `what` are in it.
func put(what: String, n: int) -> void:
	_holds = what
	count = n
	refresh()


func reset() -> void:
	super()
	var today: Array = game.service.foods()
	if game.service.fast and _index < today.size():
		put(today[_index], Config.DISH_FAST)


## Today's food that a cook brings, ready to serve, or "".
func _brought(hand) -> String:
	if hand == null:
		return ""
	for each: String in game.service.foods():
		if Menu.FOODS[each].ready == hand.t:
			return each
	return ""


## An empty one takes a food that is in another already only if every other food of the day still finds its place.
func _is_free_for(what: String) -> bool:
	var dishes: Array = game.stations.values().filter(func(station): return station.has_method("_brought") and station.used_today())
	var out: Array = dishes.map(func(dish): return dish.food())
	return not what in out or out.count("") > game.service.foods().filter(func(each): return not each in out).size()


func prompt(hand) -> String:
	var brought := _brought(hand)
	if brought != "":
		if food() == "":
			return "E : remplir le plat" if _is_free_for(brought) else "Déjà au comptoir"
		return "E : remplir le plat" if food() == brought and count < Config.DISH_MAX else ""
	if Items.is_type(hand, "baked_pizza") and food() in ["", "pizza"] and "pizza" in game.service.foods():
		return "Pizza à couper"
	return "E : servir " + Menu.FOODS[food()].name if _can_serve(hand) else ""


func _use(peer: int, hand) -> void:
	var brought := _brought(hand)
	if brought != "":
		if food() == "" and _is_free_for(brought):
			_holds = brought
		elif food() != brought:
			return
		var added := mini(hand.n, Config.DISH_MAX - count)
		count += added
		hand.n -= added
		if hand.n <= 0:
			game.hands.empty(peer)
	elif _can_serve(hand):
		hand.on.append(food())
		count -= 1


## Food goes on a plate with a tool, see job.gd.
func serves_from(cook: Vector3) -> Vector3:
	return to_global(Vector3(0, FLOOR + 0.05, signf(to_local(cook).z) * size.z * 0.2))


func job(before, after, was: String) -> String:
	return "serve" if Items.is_type(after, "plate") else super(before, after, was)


## On any plate with room for it, even if no kid asked for it.
func _can_serve(hand) -> bool:
	return count > 0 and Items.is_type(hand, "plate") and Items.has_room_for(hand, food())


## A gastronorm pan, open: four walls, a rolled lip, two handles, and a floor well below.
func _build() -> void:
	Shapes.rbox(self, Vector3(size.x - 0.01, 0.01, size.z - 0.01), Vector3(0, FLOOR - 0.005, 0), Palette.STEEL, 0.002)
	Shapes.frame(self, Vector2(size.x, size.z), -top, WALL, size.y, Palette.STEEL)
	Shapes.frame(self, Vector2(size.x + 0.03, size.z + 0.03), top - 0.006, 0.036, 0.014, Palette.STEEL.lightened(0.25))
	# Shade along the foot of the walls.
	for side: float in [-1.0, 1.0]:
		Shapes.shadow(self, Vector2(size.x - 0.06, 0.005), Vector3(0, FLOOR + 0.002, side * (size.z / 2.0 - WALL)), 0.06, 0.4)
		Shapes.shadow(self, Vector2(0.005, size.z - 0.06), Vector3(side * (size.x / 2.0 - WALL), FLOOR + 0.003, 0), 0.06, 0.4)
		Shapes.rbox(self, Vector3(0.02, 0.018, 0.16), Vector3(side * (size.x / 2.0 + 0.026), top - 0.01, 0), Palette.STEEL_DARK, 0.007)
	_contents = Shapes.pivot(self, Vector3(0, FLOOR, 0))


## Each food of the day is made ready before anyone brings it.
func _process(_delta: float) -> void:
	_wait -= 1
	if _wait > 0 or not game.is_loaded:
		return
	_wait = APART * Config.DISHES_MAX + _index * APART
	var today: Array = game.service.foods()
	for old: String in _made.keys():
		if not old in today and old != food():
			_made[old][0].queue_free()
			_made.erase(old)
			if old == _filled_with:
				_filled_with = ""
				_heap = null
				units = []
	for each: String in today:
		if not _made.has(each):
			_make(each)
			return


func snapshot() -> Array:
	return super() + [_holds]


func apply_snapshot(data: Array) -> void:
	super(data)
	_holds = data[4]


func _look() -> Array:
	return [_holds, count]


func _update_look() -> void:
	if _filled_with != food() and food() != "":
		_filled_with = food()
		_fill()
	if _heap != null:
		_heap.show_part(count / float(Config.DISH_MAX))
	super()


## Shows the food it holds; `count` says how much of it.
func _fill() -> void:
	if not _made.has(food()):
		_make(food())
	for each: String in _made:
		_made[each][0].visible = each == food()
	_heap = _made[food()][1]
	units = _made[food()][2]


func _make(what: String) -> void:
	var all := Shapes.pivot(_contents)
	all.visible = false
	var heap: Food.Heap = null
	var pieces: Array[Node3D] = []
	if what in LOOSE:
		var look: Array = LOOSE[what]
		var room := Vector2(size.x, size.z) - Vector2.ONE * (WALL * 2.0 + 0.01)
		heap = Food.heap(all, Vector3.ZERO, what, look[1], look[0], room, false)
	else:
		for i in Config.DISH_MAX:
			pieces.append(_unit(all, what, Vector3(-0.27 + (i % 4) * 0.18, 0.003, -0.21 + int(i / 4.0) * 0.14), i))
			Settle.whole(pieces[-1])
	_made[what] = [all, heap, pieces]


func _unit(all: Node3D, what: String, at: Vector3, i: int) -> Node3D:
	match what:
		"fish":
			var fish := Food.fish(all, at + Vector3(0, 0.025, 0), Food.FISH_DONE, 0.16)
			fish.rotation.y = 0.35 + (i % 3) * 0.12
			return fish
		"chicken":
			var leg := Food.drumstick(all, at + Vector3(0, 0.03, 0), Food.CHICKEN_DONE, 0.16)
			leg.rotation.y = 0.4 if i % 2 == 0 else 0.4 + PI
			return leg
		"mash":
			return Food.mash(all, at, 0.078)
		"lasagna", "hachis", "dauphinois":  # one big gratin, cut into squares
			return Food.portion(all, Vector3(at.x * 0.98, at.y, at.z), what, Vector2(0.17, 0.134))
		"pizza":  # every other slice points the other way, so they fit
			var turned := i % 2 == 1
			var slice := Food.pizza_slice(all, at + Vector3(0, 0, 0.075 if turned else -0.075), 0.155)
			slice.rotation.y = PI if turned else 0.0
			return slice
		"steak":
			return Food.patty(all, at + Vector3(0, 0.02, 0), Food.STEAK_DONE, 0.075)
	return Dishes.in_dish(all, at, what, i)


## Whole dishes go in as they are.
func is_poured(thing: String) -> bool:
	return not thing in ["lasagna", "hachis", "dauphinois"]


func lands(now: Job, item: HandView) -> Vector3:
	return _above(now, item, Vector3(0, top + 0.02, -size.z / 2.0 + 0.06)) if is_poured(item.what()) else super(now, item)
