extends "res://src/robots/robot.gd"
## The cook robot. A cook chooses one of today's dishes (src/ui/robot_screen.gd): it fetches what goes in it, cooks a tray of it
## alone where it waits, puts it on a free counter, or holds it out when there is none, and starts again once that tray was taken. When something runs out, it
## waits, and shows what is missing.

const Menu = preload("res://src/game/menu.gd")
const Pages = preload("res://src/game/handbook_pages.gd")
const StockStation = preload("res://src/stations/stock_station.gd")
const FloatCard = preload("res://src/stations/float_card.gd")
const RobotTouch = preload("res://src/robots/robot_touch.gd")

const COOKS := 45.0  # seconds for a tray, without the ways
const PICKS := 0.8  # in front of each shelf, and at the counter
const TOP := 1.16  # of its bubble
const STIRS := 5.0

var rack: Node3D  # what it carries lies there: a drop like any other (hands.gd)
var dish := ""  # what it makes, one of Menu.FOODS
var missing: Array = []  # what it waits for
var _pile := 0  # its id
var _tools: Node3D  # the clock and the spatula, away while it carries something
var _card: FloatCard
var _shelves := []  # where it still goes before it cooks: the names of stations
var _taken := {}  # good -> how much of the stock it has
var _making := ""  # what that will be
var _share := 0.0  # how much of it is done
var _last := 0  # the tray it brought last


func reset() -> void:
	super()
	_pile = 0
	_last = 0
	_left = PICKS
	missing = []
	_shelves = []
	_taken = {}
	_making = ""
	_share = 0.0
	if not dish in dishes():
		dish = ""


## What it can be asked for: today's food, but what is served as it comes.
func dishes() -> Array:
	return (game.service.foods() + Menu.cold(game.service.rules())).filter(func(food): return food != "" and food != "fruit" and Pages.goods(food, game) != [food]) if game.service.started else []


## The same one twice: it stops.
func choose(food: String) -> void:
	dish = food if food in dishes() and food != dish else ""
	missing = []


## How much of this it took from the stock and did not cook yet.
func holds(good: String) -> int:
	return _taken.get(good, 0)


func _process(delta: float) -> void:
	super(delta)
	if not game.is_loaded:
		return
	if game.network.is_host() and _carries():
		game.hands.drops[_pile].p = rack.global_position
	_tools.visible = not game.hands.drops.values().any(func(drop): return drop.has("robot"))
	_tools.rotation.y = 0.12 * sin(Time.get_ticks_msec() / 1000.0 * STIRS) if is_working and _share > 0.0 else 0.0
	_show_card()


func _show_card() -> void:
	if dish == "" and _making == "" or not game.service.started:
		_card.visible = false
	elif not missing.is_empty():
		_card.show_dishes([[_icon(dish), missing.map(func(good): return [good, false])]])
	else:
		_card.show_progress(_icon(_making if _making != "" else dish), _share)


func _icon(food: String) -> String:
	return Items.icon_of(Menu.FOODS[food].ready)


func _carries() -> bool:
	return game.hands.drops.has(_pile)


func _think(delta: float) -> void:
	if _carries():
		_bring(delta)
	elif _making != "":
		_cook(delta)
	elif not _shelves.is_empty():
		_fetch(delta)
	else:
		is_working = false
		_start()


## Something new, once there is everything for it.
func _start() -> void:
	missing = []
	if dish == "" or game.hands.drops.has(_last):
		go_home()
		return
	var needs := _needs()
	missing = needs.keys().filter(func(good): return game.service.stock.get(good, 0) < needs[good])
	if not missing.is_empty():
		go_home()
		return
	for good: String in needs:
		game.service.stock[good] -= needs[good]
	_taken = needs
	_left = PICKS
	_shelves = game.stations.keys().filter(func(kind): return game.stations[kind] is StockStation and game.stations[kind].visible and needs.keys().any(func(good): return good in game.stations[kind].holds))
	if needs.keys().any(func(good): return good in game.stations.pantry.holds):
		_shelves = _shelves.filter(func(kind): return not kind in ["pantry_2", "pantry_3"])


## {good: how much a tray takes}
func _needs() -> Dictionary:
	var goods: Array = Pages.goods(dish, game)
	if dish == "fries":  # frozen ones, or potatoes on the days without
		goods = Menu.FOODS.fries.needs.filter(func(good): return good in game.service.goods())
		var there := goods.filter(func(good): return game.service.stock.get(good, 0) >= Config.BATCH)
		goods = [goods[0] if there.is_empty() else there[0]]
	var out := {}
	for good: String in goods:
		out[good] = Menu.lot(good, [dish]) * int(Config.BATCH / float(Config.LOT))
	return out


func _fetch(delta: float) -> void:
	var it: Node3D = game.stations[_shelves[0]]
	var place := before(it, 0.95)
	if not place.is_finite():
		_next_shelf()
		return
	if not is_by(place):
		_left = PICKS
		go(place)
		return
	is_working = true
	look_at_place(it.global_position)
	_left -= delta
	if _left <= 0.0:
		_next_shelf()


func _next_shelf() -> void:
	_left = PICKS
	_shelves.remove_at(0)
	if _shelves.is_empty():
		_making = dish if dish != "" and _needs() == _taken else _made_of_taken()
		_share = 0.0


## Another dish was chosen meanwhile: what it took goes back.
func _made_of_taken() -> String:
	for good: String in _taken:
		game.service.stock[good] += _taken[good]
	_taken = {}
	return ""


func _cook(delta: float) -> void:
	if not is_by(home):
		is_working = false
		go_home()
		if not _path.is_empty():
			return
	is_working = true
	_yaw = home_yaw
	_share = minf(1.0, _share + delta / COOKS)
	if _share < 1.0:
		return
	_pile = game.hands.put_down({"t": Menu.FOODS[_making].ready, "n": Menu.helpings(Menu.FOODS[_making].ready, Config.BATCH)}, rack.global_position)
	game.hands.drops[_pile].robot = true
	_taken = {}
	_making = ""
	_share = 0.0


## To a counter.
func _bring(delta: float) -> void:
	var spot = _free_spot()
	if spot == null:
		is_working = false
		go_home()
		return
	if not is_at(spot):
		_left = PICKS
		go(spot)
		return
	is_working = true
	look_at_place(spot)
	_left -= delta
	if _left > 0.0:
		return
	_left = PICKS
	var hand: Dictionary = game.hands.drops[_pile].h
	game.hands.drops.erase(_pile)
	_last = game.hands.put_down(hand, spot)


func _free_spot():
	var free: Array = game.hands.free_spots()
	free.sort_custom(func(a, b): return a.distance_to(position) < b.distance_to(position))
	for spot: Vector3 in free:
		if is_at(spot) or can_reach(spot):
			return spot
	return null


func snapshot() -> Array:
	return super() + [dish, missing, _making, _share]


func apply_snapshot(data: Array) -> void:
	super(data)
	dish = data[3]
	missing = data[4]
	_making = data[5]
	_share = data[6]


func _ready() -> void:
	_wheels(0.17, 0.08)
	Shapes.part(self, round_shape([[0, 0.07], [0.12, 0.07], [0.16, 0.1], [0.165, 0.18], [0.12, 0.26], [0.075, 0.32], [0.07, 0.46], [0.075, 0.5]]), Vector3.ZERO, Color(0.8, 0.45, 0.36), "smooth")
	Shapes.part(self, round_shape([[0.16, 0.13], [0.172, 0.14], [0.172, 0.165], [0.16, 0.175]]), Vector3.ZERO, Palette.YELLOW, "smooth")
	Shapes.part(self, round_shape([[0, 0.49], [0.13, 0.49], [0.17, 0.52], [0.18, 0.59], [0.165, 0.66], [0.11, 0.71], [0.05, 0.725], [0, 0.727]]), Vector3.ZERO, BODY, "smooth")
	_face(Vector3(0, 0.6, 0.155), Vector3(0.23, 0.115, 0.08), 0.046, 0.05)
	Shapes.part(self, round_shape([[0.1, 0.72], [0.105, 0.76], [0.13, 0.79], [0.14, 0.83], [0.11, 0.865], [0.05, 0.875], [0, 0.876]]), Vector3.ZERO, Palette.CHINA, "smooth")
	_arm(Vector3(0.08, 0.42, 0.02), Vector3(0.22, 0.33, 0.08), Vector3(0.26, 0.37, 0.24))
	_arm(Vector3(-0.08, 0.42, 0.02), Vector3(-0.25, 0.34, 0.1), Vector3(-0.19, 0.33, 0.25))
	_settle()
	_tools = Shapes.pivot(self)
	Shapes.rod(_tools, Vector3(0.255, 0.33, 0.22), Vector3(0.34, 0.5, 0.38), 0.011, Palette.WOOD, "wood")
	var blade := Shapes.rbox(_tools, Vector3(0.11, 0.012, 0.13), Vector3(0.36, 0.52, 0.42), Palette.STEEL, 0.005, "smooth")
	blade.rotation.x = -0.25
	Shapes.part(_tools, round_shape([[0, 0.0], [0.05, 0.0], [0.062, 0.012], [0.06, 0.03], [0.04, 0.036], [0, 0.036]]), Vector3(0.36, 0.527, 0.42), Color(0.52, 0.33, 0.24), "smooth")
	Shapes.cylinder(_tools, 0.075, 0.03, Vector3(-0.16, 0.36, 0.33), Palette.YELLOW, "smooth").rotation.x = PI / 2.0 - 0.2
	Shapes.cylinder(_tools, 0.06, 0.034, Vector3(-0.16, 0.36, 0.332), Palette.CHINA, "smooth").rotation.x = PI / 2.0 - 0.2
	Shapes.rod(_tools, Vector3(-0.16, 0.36, 0.353), Vector3(-0.16, 0.4, 0.345), 0.005, Palette.DARK)
	Shapes.rod(_tools, Vector3(-0.16, 0.36, 0.353), Vector3(-0.135, 0.35, 0.355), 0.005, Palette.DARK)
	Shapes.merge(_tools, "robot_cook_tools")
	rack = Shapes.pivot(self, Vector3(0.03, 0.4, 0.42))
	_card = FloatCard.new()
	_card.position.y = TOP
	_card.points = true
	add_child(_card)
	add_child(RobotTouch.new(self))
