extends "res://src/robots/robot.gd"
## The little train: once a trolley is full of trays, it pulls it to the kitchen, empties the leftovers over the bin, puts the
## trays in the dishwasher, or in the sink of a canteen that has none, and brings the trolley back to its place.
## While it pulls it, cooks cannot take it. One of the two leads, the other goes exactly where that one went: the train never
## turns around with a trolley, it pushes it instead.

const GAP := 0.84  # from its middle to the middle of the trolley behind it
const SIDE := 0.5  # how far from where it should be it can still hook the trolley
const EACH := 0.6  # seconds to empty a tray
const LOADS := 1.0  # seconds to put them in the machine
const WIDE_OF := 0.62  # how close to a cook the trolley stops
const SLIDES := 1.4  # m/s, the last steps of the trolley to its place
const STARTS := 2.2  # m/s², and how it stops
const CURVE := 0.5  # how far from a corner it starts to turn
const TIGHT := 1.9  # radians: the train would meet its trolley…
const NO_WAY := 8.0  # …which is worth that many metres to avoid
const AHEAD := 0.3  # how far it looks to slow down in curves
const TURNS := 4.0  # radians a second, alone

var cart: Node3D = null  # the trolley behind it
var _from := Vector3.ZERO  # where that one stood…
var _from_yaw := 0.0  # …and how
var _track: Array[Vector3] = []  # where the one that leads went, from the other one on
var _pushes := false  # does the trolley lead?
var _gap := GAP  # from one to the other, along their track
var _hitch := 0.0  # on which side of the trolley it is: quarter turns, in radians
var _pace_now := 0.0  # m/s
var _net_cart := ""  # friends: what it pulls, where…
var _net_at := Vector3.ZERO
var _net_cart_yaw := 0.0
var _net_from := Vector3.ZERO  # …and as it is shown
var _net_turned := 0.0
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
		_pace_now = 0.0
		_track = [_flat(it.position), _flat(position)]
		_gap = _track[0].distance_to(_track[1])
		_pushes = false
		_hitch = snappedf(wrapf(it.rotation.y - _yaw_of(_track[1] - _track[0]), -PI, PI), PI / 2.0)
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


## Over the place of the trolley and a little farther, or the other way round: then the trolley is on it.
func _bring_back() -> void:
	is_working = false
	if _returns:
		if Vector2(cart._place.x - _from.x, cart._place.z - _from.z).length() < 0.02 and absf(angle_difference(cart._yaw, _from_yaw)) < 0.02:
			_let_go()
		return
	_returns = true
	if not _ways().leads_near(position, _from):
		return
	var over := _ways().route(position, _from)[-1]
	if over.distance_to(Vector3(_from.x, over.y, _from.z)) < LAST_STEP:
		over = Vector3(_from.x, over.y, _from.z)
	var choices := [[true, _ways().route(_flat(cart._place), over) + [over], NO_WAY]]
	for quarter in 4:
		var beyond: Vector3 = over + Vector3(0, 0, -GAP).rotated(Vector3.UP, _from_yaw - _hitch + quarter * PI / 2.0)
		var way := _ways().route(over, beyond)
		if way[-1].distance_to(beyond) >= SIDE:
			continue
		var turned: float = [0.0, 1.5, 3.0, 1.5][quarter]  # the trolley would have to
		choices.append([false, _ways().route(_flat(position), over) + [over] + way, turned])
		choices.append([true, _ways().route(_flat(cart._place), way[-1]) + [over], turned])
	_set_off(choices)


func _let_go() -> void:
	if cart != null and is_instance_valid(cart):
		cart.towed = false
		_yaw = rotation.y
	cart = null
	_pace_now = 0.0
	_returns = false
	_track.clear()


static func _flat(at: Vector3) -> Vector3:
	return Vector3(at.x, 0, at.z)


static func _yaw_of(way: Vector3) -> float:
	return atan2(way.x, way.z)


func go(to: Vector3) -> void:
	if cart == null:
		super(to)
		_path = _rounded(_flat(position), _path)
		return
	is_working = false
	if not _ways().leads_near(position, to):
		return
	_went = true
	_set_off([[false, _ways().route(_flat(position), to), 0.0], [true, _ways().route(_flat(cart._place), to), 0.0]])


## The best of these ways: [does the trolley lead?, its points, what it costs besides].
func _set_off(choices: Array) -> void:
	var costs := choices.map(func(it): return it[2] + _cost(it[0], it[1]))
	var best: Array = choices[costs.find(costs.min())]
	if best[0] != _pushes:
		_track.reverse()
		_pushes = best[0]
	var on := _track[-1] + (_track[-1] - _track[0]).normalized() * CURVE * 0.7  # straight on first, when there is room: no sharp turn
	var points: Array = best[1]
	if (points[0] - _track[-1]).angle_to(on - _track[-1]) > 0.5 and points[0].distance_to(on) > 0.2 and _ways().sees(_track[-1], on) and _ways().sees(on, points[0]):
		points = [on] + points
	_path = _rounded(_track[-1], points)


## Metres, and more when it has to turn.
func _cost(pushes: bool, points: Array) -> float:
	var train := _flat(position)
	var trolley := _flat(cart._place)
	var at := trolley if pushes else train
	var was := at - (train if pushes else trolley)
	var out := 0.0
	for point: Vector3 in points:
		var way := _flat(point) - at
		if way.length() < 0.05:
			continue
		var turn := was.angle_to(way)
		out += way.length() + turn * 0.5 + (NO_WAY if turn > TIGHT else 0.0)
		was = way
		at = _flat(point)
	return out


## The same way with its corners cut, where there is room.
func _rounded(from: Vector3, points: Array) -> Array[Vector3]:
	var corners: Array[Vector3] = [from]
	for point: Vector3 in points:
		if _flat(point).distance_to(corners[-1]) > 0.03:
			corners.append(_flat(point))
	var ways := _ways()
	var out: Array[Vector3] = []
	for i in range(1, corners.size()):
		if i == corners.size() - 1:
			out.append(corners[i])
			break
		var back := corners[i - 1] - corners[i]
		var on := corners[i + 1] - corners[i]
		var curve: Array[Vector3] = [corners[i]]
		for share: float in [1.0, 0.6, 0.35]:
			var far := minf(CURVE, minf(back.length(), on.length()) / 2.0) * share
			var a := corners[i] + back.normalized() * far
			var b := corners[i] + on.normalized() * far
			var bend: Array[Vector3] = []
			for k in 9:
				bend.append(a.lerp(corners[i], k / 8.0).lerp(corners[i].lerp(b, k / 8.0), k / 8.0))
			if bend.all(ways.is_free):
				curve = bend
				break
		out.append_array(curve)
	return out


## One of the two is enough.
func is_by(place: Vector3) -> bool:
	return super(place) or cart != null and _path.is_empty() and _flat(cart._place).distance_to(_flat(place)) < 0.3


## With a trolley it only turns in curves.
func _turn(to: float, share: float) -> void:
	if cart == null:
		super(to, share)


func _process(delta: float) -> void:
	super(delta)
	if not game.is_loaded:
		return
	if not game.network.is_host():
		if _net_cart != "":  # as late as the train is: they stay together
			_show_cart(delta)
		return
	if cart == null:
		return
	if cart.pusher() != null:  # a cook took it while there was no power
		_let_go()
		_path.clear()
		return
	cart.towed = charge > 0.0
	if charge > 0.0:
		_line_up(delta)


func _drive(delta: float) -> void:
	var at := _track[-1] if cart != null else _flat(position)
	while not _path.is_empty() and _flat(_path[0]).distance_to(at) < 0.005:
		_path.remove_at(0)
	if _path.is_empty():
		_pace_now = 0.0
		return
	var way := _flat(_path[0]) - at
	if _is_someone_ahead(way.normalized()):
		if _waited < PATIENCE:
			_waited += delta
			_pace_now = 0.0
			return
	else:
		_waited = 0.0
	var left := 0.0
	var ahead := Vector3.ZERO
	var from := at
	for point in _path:
		left += _flat(point).distance_to(from)
		from = _flat(point)
		if ahead == Vector3.ZERO and left > AHEAD:
			ahead = from - at
	var wanted := speed * clampf(1.15 - 0.6 * way.angle_to(ahead if ahead != Vector3.ZERO else way), 0.5, 1.0)
	if cart == null:
		var facing := _yaw_of(way)
		rotation.y = rotate_toward(rotation.y, facing, TURNS * delta * clampf(absf(angle_difference(rotation.y, facing)) * 2.0 + 0.15, 0.0, 1.0))
		if absf(angle_difference(rotation.y, facing)) > 0.5:
			wanted = 0.0
	wanted = minf(wanted, sqrt(2.0 * STARTS * left) + 0.05)
	_pace_now = move_toward(_pace_now, wanted, STARTS * (1.0 if wanted > _pace_now else 3.0) * delta)
	var step := _pace_now * delta
	while step > 0.0 and not _path.is_empty():
		var next := _flat(_path[0])
		var far := at.distance_to(next)
		at = at.move_toward(next, step)
		step -= far
		if step >= 0.0:
			_path.remove_at(0)
		if cart != null:
			_track.append(at)
	if cart == null:
		_put(at)
	else:
		_gap = move_toward(_gap, GAP, _pace_now * 0.4 * delta)
		_follow()


func _put(at: Vector3) -> void:
	position = Vector3(at.x, Blocks.KITCHEN_FLOOR if at.z > Messes.KITCHEN else Blocks.HALL_FLOOR, at.z)


## The one behind comes along the track.
func _follow() -> void:
	var left := _gap
	for i in range(_track.size() - 1, 0, -1):
		var long := _track[i].distance_to(_track[i - 1])
		if long >= left:
			_track = _track.slice(i - 1)
			_track[0] = _track[1].move_toward(_track[0], left)
			break
		left -= long
	_put(_track[0] if _pushes else _track[-1])
	var there := _track[-1] if _pushes else _track[0]
	cart._place = Vector3(there.x, cart._home.y, there.z)


## Both in line, and the trolley as it stood once it is back.
func _line_up(delta: float) -> void:
	var share := 1.0 - exp(-12.0 * delta)
	if _returns and _path.is_empty():
		var at := _flat(cart._place).move_toward(_flat(_from), SLIDES * delta)
		cart._place = Vector3(at.x, cart._home.y, at.z)
		cart._yaw = _eased(cart._yaw, _from_yaw, 1.0 - exp(-5.0 * delta), delta)
	else:
		var facing := _yaw_of(_flat(position) - _flat(cart._place))
		rotation.y = _eased(rotation.y, facing, share, delta)
		cart._yaw = _eased(cart._yaw, facing + _hitch, share, delta)
	cart.position = cart._place
	cart.rotation.y = cart._yaw


func _eased(from: float, to: float, share: float, delta: float) -> float:
	return rotate_toward(from, lerp_angle(from, to, share), TURNS * delta)


## Friends: after the trolley moved on its own.
func _show_cart(delta: float) -> void:
	if cart == null:
		cart = game.stations[_net_cart]
		_net_from = cart.position
		_net_turned = cart.rotation.y
	_net_from = _net_from.lerp(_net_at, minf(1.0, 10.0 * delta))
	_net_turned = lerp_angle(_net_turned, _net_cart_yaw, minf(1.0, 10.0 * delta))
	cart.position = _net_from
	cart.rotation.y = _net_turned


func snapshot() -> Array:
	return super() + ([cart.kind, cart._place, cart._yaw] if cart != null else ["", Vector3.ZERO, 0.0])


func apply_snapshot(data: Array) -> void:
	super(data)
	_net_cart = data[3]
	_net_at = data[4]
	_net_cart_yaw = data[5]
	if _net_cart == "":
		cart = null


## Nor where the other one goes.
func _is_someone_ahead(way: Vector3) -> bool:
	if cart == null:
		return super(way)
	return [[_track[-1], way, WIDE_OF if _pushes else ROOM], [_track[0], _track[mini(1, _track.size() - 1)] - _track[0], ROOM if _pushes else WIDE_OF]].any(func(end):
		return game.network.players.values().any(func(cook):
			var there: Vector3 = _flat(cook.position) - end[0]
			return there.length() < end[2] and there.dot(end[1]) > 0.0))


func _ready() -> void:
	process_priority = 1  # after the trolley: they move as one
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
