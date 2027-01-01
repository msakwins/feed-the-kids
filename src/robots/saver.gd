extends "res://src/robots/robot.gd"
## The cook robot. A cook chooses one of today's dishes (src/ui/robot_screen.gd): it fetches what goes in it, cooks a tray of it
## alone where it waits, puts it on a free counter, or holds it out when there is none, and starts again once that tray was taken. When something runs out, it
## waits, and shows what is missing.

const Menu = preload("res://src/game/menu.gd")
const Pages = preload("res://src/game/handbook_pages.gd")
const StockStation = preload("res://src/stations/stock_station.gd")
const FloatCard = preload("res://src/stations/float_card.gd")
const Fittings = preload("res://src/art/fittings.gd")
const RobotTouch = preload("res://src/robots/robot_touch.gd")

const COOKS := [45.0, 45.0, 30.0]  # seconds for a tray, without the ways: at first, improved once and twice
const PICKS := 0.8  # in front of each shelf, and at the counter
const TOP := 1.16  # of its bubble
const STIRS := 5.0
const DREAMS := 3.6  # seconds for a z to go up
const POT := Color(0.88, 0.47, 0.32)
const HELD := Vector3(0.12, 0, -0.1)  # how the whisk is turned

var rack: Node3D  # what it carries lies there: a drop like any other (hands.gd)
var dish := ""  # what it makes, one of Menu.FOODS
var missing: Array = []  # what it waits for
var _pile := 0  # its id
var _open: Node3D  # its eyes
var _shut: Node3D  # the same, closed
var _zs: Array[Label3D] = []
var _tools: Node3D  # the whisk, away while it carries something
var _stirred := 0.0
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


## Until the day has started: nobody can ask it for anything.
func is_asleep() -> bool:
	return not game.service.started or game.service.preparing


## The same one twice: it stops.
func choose(food: String) -> void:
	if is_asleep():
		return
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
	_stirred += delta * charge * STIRS
	_tools.rotation = HELD + (Vector3(sin(_stirred), 0, cos(_stirred)) * 0.16 if is_working and _share > 0.0 else Vector3.ZERO)
	_show_card()
	_sleep()


## Its eyes are closed, and z after z goes up from its lid.
func _sleep() -> void:
	var asleep := is_asleep()
	_open.visible = not asleep
	_shut.visible = asleep
	for i in _zs.size():
		var z := _zs[i]
		var share := fposmod(Time.get_ticks_msec() / 1000.0 / DREAMS - i / float(_zs.size()), 1.0)
		z.visible = asleep
		z.position = Vector3(0.1 + 0.16 * share + 0.02 * sin(share * TAU), 0.66 + 0.36 * share, 0)
		z.scale = Vector3.ONE * lerpf(0.45, 1.0, share)
		z.modulate.a = smoothstep(0.0, 0.15, share) * (1.0 - smoothstep(0.75, 1.0, share))


func _show_card() -> void:
	if dish == "" and _making == "" or is_asleep():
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
	if dish == "" or is_asleep() or game.hands.drops.has(_last):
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
		_shelves = _shelves.filter(func(kind): return not kind in ["pantry_2", "pantry_3", "pantry_4"])


## With its improvement, always 8 helpings: two of each pack for the dishes one pack makes 4 of.
func _batches(food: String) -> int:
	return 2 if is_better("saver") and _makes(food) < Config.TRAY else 1


## With one pack of each thing.
func _makes(food: String) -> int:
	return Config.TRAY if food == "cordon" else Menu.helpings(Menu.FOODS[food].ready, Config.BATCH, [food])


## {good: how much a tray takes}
func _needs() -> Dictionary:
	var goods: Array = Pages.goods(dish, game)
	var out := {}
	for good: String in goods:
		out[good] = Menu.lot(good, [dish]) * _batches(dish)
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
	_share = minf(1.0, _share + delta / COOKS[level("saver")])
	if _share < 1.0:
		return
	_pile = game.hands.put_down({"t": Menu.FOODS[_making].ready, "n": _makes(_making) * _batches(_making)}, rack.global_position)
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


## Lies on its lid.
static func _lid_ring(to: Node3D, r: float, y: float, tall: float) -> void:
	Shapes.part(to, round_shape([[r - 0.015 + tall * 0.55, y - tall * 0.5], [r + 0.004 + tall * 0.4, y - tall * 0.42], [r + 0.004 - tall * 0.4, y + tall * 0.42], [r - 0.03, y + tall * 0.4]]), Vector3.ZERO, ORANGE, "smooth")


func _ready() -> void:
	_wheels(0.2, 0.09)
	Shapes.part(self, round_shape([[0, 0.07], [0.15, 0.07], [0.215, 0.11], [0.235, 0.2], [0.235, 0.42], [0.25, 0.44], [0.25, 0.46], [0.22, 0.465]]), Vector3.ZERO, POT, "smooth")
	Shapes.part(self, round_shape([[0.0, 0.46], [0.235, 0.46], [0.24, 0.485], [0.2, 0.55], [0.1, 0.59], [0, 0.595]]), Vector3.ZERO, BODY, "smooth")
	Shapes.part(self, round_shape([[0.22, 0.442], [0.252, 0.448], [0.252, 0.476], [0.22, 0.482]]), Vector3.ZERO, Palette.YELLOW, "smooth")
	Shapes.sphere(self, 0.036, 0.066, Vector3(0, 0.62, 0), Palette.YELLOW, "smooth")
	Shapes.rbox(self, Vector3(0.25, 0.125, 0.08), Vector3(0, 0.3, 0.215), GLASS, 0.036, "smooth")
	_arm(Vector3(0.235, 0.36, 0.02), Vector3(0.35, 0.29, 0.1), Vector3(0.27, 0.235, 0.35))
	_arm(Vector3(-0.235, 0.36, 0.02), Vector3(-0.35, 0.29, 0.1), Vector3(-0.27, 0.235, 0.35))
	_settle()
	_dress("saver", func(to):
		_lid_ring(to, 0.222, 0.521, 0.024)
	, func(to):
		_lid_ring(to, 0.16, 0.573, 0.02)
		Shapes.sphere(to, 0.04, 0.074, Vector3(0, 0.62, 0), ORANGE, "smooth"))
	_open = Shapes.pivot(self, Vector3(0, 0.302, 0.255))
	_shut = Shapes.pivot(self, Vector3(0, 0.292, 0.255))
	for x: float in [-0.05, 0.05]:
		Shapes.rbox(_open, Vector3(0.024, 0.054, 0.012), Vector3(x, 0, 0), EYE, 0.0055, "smooth")
		for i in 7:  # closed, they are curved
			var share := (i - 3) / 3.0
			Shapes.rbox(_shut, Vector3(0.0135, 0.0115, 0.011), Vector3(x * 1.1 + share * 0.026, 0.004 - 0.013 * (1.0 - share * share), 0.001), EYE, 0.005, "smooth").rotation.z = share * 0.75
	_shut.visible = false
	for i in 3:
		var z := Fittings.count_text(0.12)
		z.text = "z"
		z.visible = false
		z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		z.modulate = Palette.CREAM.lightened(0.4)
		z.outline_size = 22
		z.outline_modulate = Palette.DARK
		_zs.append(z)
		add_child(z)
	_tools = Shapes.pivot(self, Vector3(0.27, 0.235, 0.35))
	_tools.rotation = HELD
	Shapes.rod(_tools, Vector3(0, -0.08, 0), Vector3(0, 0.07, 0), 0.016, Palette.WOOD, "wood")
	Shapes.cylinder(_tools, 0.018, 0.02, Vector3(0, 0.08, 0), Palette.STEEL, "smooth")
	for wire in 4:
		var last := Vector3(0, 0.08, 0)
		for i in range(1, 17):
			var a := TAU * i / 16.0
			var next := Basis(Vector3.UP, wire * PI / 4.0) * Vector3(0.062 * sin(a) * (0.75 - 0.25 * cos(a)), 0.18 - 0.1 * cos(a), 0)
			Shapes.rod(_tools, last, next, 0.0035, Palette.STEEL, "smooth")
			last = next
	Shapes.merge(_tools, "robot_cook_whisk")
	rack = Shapes.pivot(self, Vector3(0, 0.215, 0.4))
	_card = FloatCard.new()
	_card.position.y = TOP
	_card.points = true
	add_child(_card)
	add_child(RobotTouch.new(self))
