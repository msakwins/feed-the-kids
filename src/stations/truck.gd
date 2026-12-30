extends "res://src/stations/station.gd"
## The delivery truck: it backs into the yard with what was ordered, opens, and leaves once it is empty.
## Cooks take the crates one by one, or load them on the flat trolley. When it has to fetch something else,
## the driver leaves the last crates by the back door (drop_off.gd).

const Crate = preload("res://src/art/crate.gd")
const Menu = preload("res://src/game/menu.gd")
const Truck = preload("res://src/art/truck.gd")
const Yard = preload("res://src/world/yard.gd")
const BigBox = preload("res://src/art/big_box.gd")

const SIZE := Vector3(1.9, 2.3, 3.65)
const PLACE := Vector3(-15.62, 1.15, Yard.LANE)
const COMES := 3.0  # seconds to come…
const LEAVES := 2.6  # …and to go
const OPENS := 0.6
const EMPTY := 1.2  # seconds it stays with nothing in it
const PATIENCE := 4.0  # …and with crates left, when another order waits
const FAR := 15.0
const HOLDS := 27
const ACROSS := 3
const HIGH := 3
const OPENING := 1.44  # z of the crates by the opening…
const CARTON := 1.1  # z of the big box of a new machine…
const CARTON_HIGH := Truck.FLOOR
const BEHIND_CARTON := 0.33  # …and of the crates that come with it
const HOLDS_WITH_CARTON := 18
const BEHIND := 0.44  # …and how much further back those behind them are
const ASIDE := 1.35  # from the middle of its lane: where there is room for who is in its way

var crates := []  # each one [good, how many]
var waiting := []  # for the next time it comes
var carton := false  # the big box of the new machine is in it: it is unloaded first (big_box.gd)
var _with_carton := false  # it came with one: the crates are behind
var _carton: Node3D
var _rows := 2  # of crates, one behind the other
var _load: Node3D
var _parts := []


func _init() -> void:
	takes = Items.CARTS


func reset() -> void:
	crates = []
	waiting = []
	carton = false
	_with_carton = false
	super()


## Host: what was ordered is ready.
func deliver(more: Array) -> void:
	waiting.append_array(more)


## Host: it comes even with nothing to unload: the new machine is on it.
func visit() -> void:
	if state == "idle":
		_set_off()


## With what was ordered.
func _set_off() -> void:
	_go("coming")
	crates = waiting.slice(0, _most())
	_rows = _rows_for(crates.size())
	waiting = waiting.slice(_most())
	refresh()


func all_crates() -> Array:
	return crates + waiting


func is_here() -> bool:
	return state == "here"


func used_today() -> bool:
	return state != "idle"


func refresh() -> void:
	super()
	collision_layer = 1 if is_here() else 0  # nobody is run over
	collision_mask = 0


func prompt(hand) -> String:
	if not is_here():
		return ""
	if hand == null and not crates.is_empty():
		return "E : prendre la caisse · %s" % Menu.GOODS[crates.back()[0]].name
	if Items.is_type(hand, "crate") and crates.size() < _most():
		return "E : poser"
	var n := mini(crates.size(), game.stations[hand.t].room()) if hand != null and hand.t in Items.CARTS else 0
	return "E : charger %d caisse%s" % [n, "s" if n > 1 else ""] if n > 0 else ""


func _most() -> int:
	return HOLDS_WITH_CARTON if _with_carton else HOLDS


func _use(peer: int, hand) -> void:
	if not is_here():
		return
	if hand == null and not crates.is_empty():
		var one: Array = crates.pop_back()
		game.hands.give(peer, {"t": "crate", "good": one[0], "n": one[1]})
	elif Items.is_type(hand, "crate") and crates.size() < _most():
		crates.append([hand.good, hand.n])
		_rows = maxi(_rows, _rows_for(crates.size()))
		game.hands.empty(peer)
	elif hand != null and hand.t in Items.CARTS:
		while not crates.is_empty() and game.stations[hand.t].room() > 0:
			game.stations[hand.t].put_on(crates.pop_back())


## Host: the robot takes the last crate that `is_good`.
func give_one(is_good: Callable) -> Array:
	var it: Array = crates.pop_at(crates.rfind_custom(is_good))
	refresh()
	return it


static func _rows_for(n: int) -> int:
	return maxi(2, ceili(n / float(ACROSS * HIGH)))


func _process(delta: float) -> void:
	if state == "idle" and waiting.is_empty():
		return
	timer += delta
	if game.network.is_host():
		_drive()
	_move()


func _drive() -> void:
	if state != "idle":
		for cart: String in Items.CARTS:
			_push_aside(cart)
	match state:
		"idle":
			_set_off()
		"coming":
			if timer >= COMES:
				_go("here")
				if not crates.is_empty():
					game.network.announce("Livraison arrivée")
		"here":
			if not waiting.is_empty() and timer > (EMPTY if crates.is_empty() and not carton else PATIENCE):
				for crate: Array in crates:
					game.stations.drop_off.leave(crate)
				crates = []
				_go("leaving")
			elif waiting.is_empty() and (carton or not crates.is_empty()):
				timer = minf(timer, OPENS)  # until it is empty
			elif crates.is_empty() and timer >= OPENS + EMPTY:
				_go("leaving")
		"leaving":
			if timer >= LEAVES:
				_go("idle")


func _go(to: String) -> void:
	state = to
	timer = 0.0
	if to == "coming":
		carton = game.stations.big_box.state == "coming"
		_with_carton = carton
	refresh()


## Where it is, and how open.
func _move() -> void:
	var far := 0.0
	var is_open := 0.0
	match state:
		"coming":
			far = pow(1.0 - minf(1.0, timer / COMES), 2.0)
		"here":
			is_open = smoothstep(0.0, OPENS, timer)
		"leaving":
			is_open = 1.0 - smoothstep(0.0, OPENS, timer)
			far = pow(clampf((timer - OPENS) / (LEAVES - OPENS), 0.0, 1.0), 2.0)
	position.x = PLACE.x - far * FAR
	Truck.open(_parts, is_open)
	var cook: Node3D = game.network.local_player
	if cook != null and state in ["coming", "leaving"] and _is_in_the_way(cook.position):
		cook.position.z = move_toward(cook.position.z, _aside(cook.position.z), 0.08)


func _is_in_the_way(at: Vector3) -> bool:
	return absf(at.x - position.x) < SIZE.z / 2.0 + 1.0 and absf(at.z - Yard.LANE) < ASIDE


func _aside(z: float) -> float:
	return Yard.LANE + ASIDE * (1.0 if z >= Yard.LANE - 0.4 else -1.0)


## A trolley left where the truck goes: beside its lane, at the nearest place where nothing stands. By the door it is not
## in the way.
func _push_aside(cart: String) -> void:
	var it: Node3D = game.stations[cart]
	if not Yard.holds(it.position) or it.pusher() != null:
		return
	var half := _half(it)
	if absf(it.position.z - Yard.LANE) >= SIZE.x / 2.0 + half.y or it.position.x - half.x >= PLACE.x + SIZE.z / 2.0 + Truck.LIFT:
		return
	var beside := SIZE.x / 2.0 + half.y + 0.06
	var near := 1.0 if it.position.z >= Yard.LANE else -1.0
	for step in 24:
		for side: float in [near, -near]:
			for way: float in [-1.0, 1.0]:
				var at := Vector3(it.position.x + way * step * 0.25, it.position.y, Yard.LANE + side * beside)
				if at.x + half.x < Yard.WALL - 0.3 and _is_free(it, at):
					it.move_to(at)
					return


## Half of the room a trolley takes on the ground, along x and z, the way it is turned.
static func _half(it: Node3D) -> Vector2:
	var room: Vector3 = it.bulk() / 2.0
	var along := Vector2(absf(cos(it.rotation.y)), absf(sin(it.rotation.y)))
	return Vector2(room.x * along.x + room.z * along.y, room.x * along.y + room.z * along.x)


## Nothing else stands there, besides cooks.
func _is_free(it: Node3D, at: Vector3) -> bool:
	var feeler := PhysicsShapeQueryParameters3D.new()
	feeler.shape = BoxShape3D.new()
	feeler.shape.size = Vector3(it.bulk().x, 0.8, it.bulk().z)
	feeler.transform = Transform3D(Basis(Vector3.UP, it.rotation.y), Vector3(at.x, 0.55, at.z))
	feeler.collision_mask = 1
	var skip: Array[RID] = [get_rid(), it.get_rid()]
	for cook: PhysicsBody3D in game.network.players.values():
		skip.append(cook.get_rid())
	feeler.exclude = skip
	return get_world_3d().direct_space_state.intersect_shape(feeler, 1).is_empty()


func snapshot() -> Array:
	return super() + [crates, waiting, _rows, carton, _with_carton]


func apply_snapshot(data: Array) -> void:
	var was := timer
	super(data)
	if state == _shown_state() and absf(was - timer) < 0.4:
		timer = was  # it goes on smoothly
	crates = data[4]
	waiting = data[5]
	_rows = data[6]
	carton = data[7]
	_with_carton = data[8]


func _shown_state() -> String:
	return "" if _shown.is_empty() else _shown[0]


func _build() -> void:
	var it := Shapes.pivot(self, Vector3(0, -top, 0.025))
	_parts = Truck.build(it)
	_load = Shapes.pivot(it)
	Truck.open(_parts, 0.0)
	var lift := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(Truck.WIDE, 0.48, Truck.LIFT)
	lift.shape = box
	lift.position = Vector3(0, 0.24 - top, SIZE.z / 2.0 + Truck.LIFT / 2.0)
	add_child(lift)


func _look() -> Array:
	return [state, _rows, carton, _with_carton] + crates


func _update_look() -> void:
	var places := [_rows, _with_carton]
	if _load.get_meta("places", places) != places:  # they all move
		Crate.pile(_load, [], Callable())
	_load.set_meta("places", places)
	if carton and _carton == null:
		_carton = BigBox.build(_load.get_parent(), Vector3(0, CARTON_HIGH, CARTON), "at_" + game.service.new_machine())
	elif not carton and _carton != null:
		_carton.queue_free()
		_carton = null
	var first := BEHIND_CARTON if _with_carton else OPENING
	Crate.pile(_load, crates.slice(0, HOLDS), func(i: int) -> Array:
		var in_row := i % (ACROSS * HIGH)
		return [Vector3((in_row % ACROSS - 1) * 0.47, Truck.FLOOR + int(in_row / float(ACROSS)) * Crate.SIZE.y, first - BEHIND * (_rows - 1 - int(i / float(ACROSS * HIGH)))), 0.03 * sin(i * 2.0)])
