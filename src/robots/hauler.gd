extends "res://src/robots/robot.gd"
## The little train: once a trolley is full of trays, it pulls it to the kitchen, empties the leftovers over the bin, puts the
## trays in the dishwasher, or in the sink of a canteen that has none, and brings the trolley back to its place.
## While it pulls it, cooks cannot take it. The trolley goes exactly where the train went.

const GAP := 0.84  # from its middle to the middle of the trolley behind it
const SIDE := 0.5  # how far from where it should be it can still hook the trolley
const EACH := 0.6  # seconds to empty a tray
const LOADS := 1.0  # seconds to put them in the machine
const STEP := 0.04  # between two points of its track
const WIDE_OF := 0.62  # how close to a cook the trolley stops
const SLIDES := 1.4  # m/s, the last steps of the trolley to its place

var cart: Node3D = null  # the trolley behind it
var _from := Vector3.ZERO  # where that one stood…
var _from_yaw := 0.0  # …and how
var _track: Array[Vector3] = []  # where the train went, from the trolley on
var _returns := false


func reset() -> void:
	super()
	_let_go()


func _ways() -> Ways:
	return game.robots.wide_ways()


func _pace() -> float:
	return 1.0 / (1 + level("hauler"))


func _think(delta: float) -> void:
	if cart == null:
		_fetch()
	elif cart.to_scrape() > 0:
		_empty(delta)
	elif cart.count > 0:
		_wash(delta)
	else:
		_bring_back()


func _fetch() -> void:
	is_working = false
	_left = EACH * _pace()
	var it := _ready_one()
	if it == null:
		go_home()
		return
	var place := _beside(it)
	if not place.is_finite():
		return
	if not is_by(place):
		go(place)
		return
	look_at_place(it.position + (place - it.position) * 3.0)  # its back to it
	is_working = true
	if is_turned():
		cart = it
		_from = it._place
		_from_yaw = it._yaw
		_track = [Vector3(it.position.x, 0, it.position.z), Vector3(position.x, 0, position.z)]
		_returns = false
		is_working = false


## A trolley to bring to the kitchen now: it is full, or the last kids are gone, and there is room for what is on it.
func _ready_one() -> Node3D:
	var bin: Node3D = game.stations.bin
	for kind: String in Items.TRAY_CARTS:
		var it: Node3D = game.stations[kind]
		if not it.used_today() or not it.is_here() or it.count == 0 or it.count < Config.TROLLEY_MAX and not _are_kids_done():
			continue
		if game.stations[game.layout.washer()].room() < it.count or bin.count + it.to_scrape() > Config.BIN_HOLDS and game.service.happens("rubbish"):
			continue
		return it
	return null


func _are_kids_done() -> bool:
	return not game.kids.get_children().any(func(kid): return "has_tray" in kid and kid.state != "leaving")


## Where it hooks it: on one of its four sides, the closest it can drive to.
func _beside(it: Node3D) -> Vector3:
	var best := Vector3.INF
	for quarter in 4:
		var there := _closest_to(it.position + Vector3(0, 0, -GAP).rotated(Vector3.UP, it.rotation.y + quarter * PI / 2.0), SIDE)
		if there.is_finite() and Vector2(there.x - it.position.x, there.z - it.position.z).length() > GAP * 0.75 and there.distance_to(position) < best.distance_to(position):
			best = there
	return best


## Is it in front of this one? If not, it goes there.
func _is_there(it: Node3D) -> bool:
	var place := before(it, 1.0)
	if not place.is_finite():
		is_working = false
		return false
	if not is_by(place):
		go(place)
		return false
	look_at_place(it.position)
	is_working = true
	return true


func _empty(delta: float) -> void:
	var bin: Node3D = game.stations.bin
	if bin.is_full() or not _is_there(bin):
		_left = EACH * _pace()
		return
	_left -= delta
	if _left <= 0.0:
		_left = (EACH if cart.to_scrape() > 1 else LOADS) * _pace()
		bin.count = mini(bin.count + 1, Config.BIN_HOLDS)
		bin.refresh()
		cart.scrape()


func _wash(delta: float) -> void:
	var machine: Node3D = game.stations[game.layout.washer()]
	if machine.room() == 0 or not _is_there(machine):
		_left = LOADS * _pace()
		return
	_left -= delta
	if _left > 0.0:
		return
	_left = LOADS * _pace()
	var n: int = cart.take(machine.room()).n
	if machine.kind == "sink":
		machine.plates += n
	else:
		machine.load_up("dirty", n)
		machine.start_batch("dirty", machine.count)
	machine.refresh()


## Over the place of the trolley and a little farther: then the trolley is on it.
func _bring_back() -> void:
	is_working = false
	if _returns:
		if Vector2(cart._place.x - _from.x, cart._place.z - _from.z).length() < 0.02 and absf(angle_difference(cart._yaw, _from_yaw)) < 0.02:
			_let_go()
		return
	_returns = true
	if not _ways().leads_near(position, _from):
		return
	_path = _ways().route(position, _from)
	var over := _path[-1]
	if over.distance_to(Vector3(_from.x, over.y, _from.z)) < LAST_STEP:
		over = Vector3(_from.x, over.y, _from.z)
		_path.append(over)
	var best: Array[Vector3] = []
	for quarter in 4:
		var beyond: Vector3 = over + Vector3(0, 0, -GAP).rotated(Vector3.UP, _from_yaw + quarter * PI / 2.0)
		var way: Array[Vector3] = _ways().route(over, beyond)
		if way[-1].distance_to(beyond) < SIDE and (best.is_empty() or quarter == 0):
			best = way
	_path.append_array(best)


func _let_go() -> void:
	if cart != null and is_instance_valid(cart):
		cart.towed = false
	cart = null
	_returns = false
	_track.clear()


func _process(delta: float) -> void:
	super(delta)
	if cart == null or not game.network.is_host() or not game.is_loaded:
		return
	if cart.pusher() != null:  # a cook took it while there was no power
		_let_go()
		_path.clear()
		return
	cart.towed = charge > 0.0
	if charge > 0.0:
		_pull(delta)


## The trolley comes along its track.
func _pull(delta: float) -> void:
	var here := Vector3(position.x, 0, position.z)
	if here.distance_to(_track[-1]) > STEP:
		_track.append(here)
	var left := GAP - here.distance_to(_track[-1])
	var goal := _track[0]
	for i in range(_track.size() - 1, 0, -1):
		var long := _track[i].distance_to(_track[i - 1])
		if long >= left:
			goal = _track[i].move_toward(_track[i - 1], left)
			_track = _track.slice(i - 1)
			break
		left -= long
	var is_home := _returns and _path.is_empty()
	if is_home:
		goal = Vector3(_from.x, 0, _from.z)
	var at := Vector3(cart._place.x, 0, cart._place.z).move_toward(goal, SLIDES * delta)
	var way := here - at
	cart._place = Vector3(at.x, cart._home.y, at.z)
	cart._yaw = lerp_angle(cart._yaw, _from_yaw if is_home else atan2(-way.x, -way.z), 1.0 - exp(-5.0 * delta))


## Nor behind it, where the trolley goes.
func _is_someone_ahead(way: Vector3) -> bool:
	return super(way) or cart != null and game.network.players.values().any(func(cook):
		var there: Vector3 = cook.position - cart.position
		return Vector2(there.x, there.z).length() < WIDE_OF and there.dot(position - cart.position) > 0.0)


func _ready() -> void:
	_wheels(0.19, 0.085, 0.15)
	_wheels(0.2, 0.12, -0.13)
	Shapes.rbox(self, Vector3(0.34, 0.06, 0.58), Vector3(0, 0.15, 0.0), Palette.YELLOW, 0.025, "smooth")
	Shapes.part(self, round_shape([[0, -0.2], [0.12, -0.2], [0.135, -0.18], [0.135, 0.15], [0.115, 0.19], [0.05, 0.205], [0, 0.206]]), Vector3(0, 0.29, 0.1), TEAL, "smooth").rotation.x = PI / 2.0
	Shapes.rbox(self, Vector3(0.34, 0.34, 0.24), Vector3(0, 0.33, -0.15), TEAL, 0.05, "smooth")
	Shapes.rbox(self, Vector3(0.4, 0.06, 0.31), Vector3(0, 0.52, -0.14), BODY, 0.03, "smooth")
	Shapes.part(self, round_shape([[0, 0.0], [0.035, 0.0], [0.035, 0.09], [0.055, 0.12], [0.058, 0.145], [0, 0.145]]), Vector3(0, 0.41, 0.17), Palette.YELLOW, "smooth")
	_face(Vector3(0, 0.29, 0.3), Vector3(0.19, 0.1, 0.06), 0.042, 0.044)
	_hook()
	_settle()
	_dress("hauler", func(to):
		Shapes.part(to, round_shape([[0.0, 0.086], [0.042, 0.086], [0.061, 0.118], [0.064, 0.152], [0, 0.152]]), Vector3(0, 0.41, 0.17), ORANGE, "smooth")
	, func(to):
		for z: float in [0.03, 0.12]:
			Shapes.part(to, round_shape([[0.11, -0.014], [0.142, -0.011], [0.142, 0.011], [0.11, 0.014]]), Vector3(0, 0.29, z), ORANGE, "smooth").rotation.x = PI / 2.0)


## What the trolley hangs on.
func _hook() -> void:
	Shapes.rod(self, Vector3(0, 0.16, -0.2), Vector3(0, 0.15, -0.54), 0.02, Palette.DARK, "smooth")
	Shapes.rbox(self, Vector3(0.26, 0.05, 0.05), Vector3(0, 0.15, -0.54), Palette.YELLOW, 0.02, "smooth")
