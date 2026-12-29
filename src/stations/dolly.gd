extends "res://src/stations/wheeled.gd"
## The flat trolley for deliveries: it takes crates from the back door to the fridges
## and the shelves, or the big box of a new machine (big_box.gd). Empty, it is also a toy: two cooks can get on it, one sitting
## in front and one standing behind them, and a third one pushes. Shoved, it rolls on for a while.

const Menu = preload("res://src/game/menu.gd")
const Crate = preload("res://src/art/crate.gd")
const BigBox = preload("res://src/art/big_box.gd")

const HOLDS := 6  # crates
const RIDE_HEIGHT := 0.235  # of the feet of who rides it
const WIDE := 0.54
const LONG := 1.06
const HIGH := 0.88  # its bar
const SEATS := [-0.43, 0.17]  # along it: who sits in front, who stands behind
const CLOSE_BEHIND := 0.82  # who pushes stays this far from the middle of it: another cook stands there
const HOP_REACH := 1.7  # how close to hop on
const SHOVE := 7.5  # m/s
const FRICTION := 2.6  # lost each second when it rolls alone
const BOUNCE := 0.45
const STACKS := [Vector2(0.01, -0.35), Vector2(-0.01, -0.02), Vector2(0.01, 0.31)]  # x and z of the piles
const TURNS := [0.04, -0.05, -0.06, 0.03, 0.05, -0.03]

var crates := []  # each one [good, how many]
var seats := [0, 0]  # who is in each place, 0 = nobody
var riders: Array:
	get:
		return seats.filter(func(peer): return peer != 0)
var _rolling := Vector3.ZERO  # its speed when nobody holds it (host)
var _load: Node3D
var _upper: CollisionShape3D  # of the crates on the others: cooks aim at them too


func _init() -> void:
	bar = Vector3(0.17, HIGH - 0.24, LONG / 2.0 + 0.04)
	ahead = 0.93
	close = 0.66
	through_walls = true
	home_yaw = PI / 2.0


func reset() -> void:
	crates = []
	seats = [0, 0]
	_rolling = Vector3.ZERO
	super()


func prompt(hand) -> String:
	if hand == null:
		return "E : pousser le chariot" if not game.network.my_id() in riders else ""
	return "E : poser sur le chariot" if hand.t == "crate" and room() > 0 else ""


func _use(peer: int, hand) -> void:
	if pusher() != null or peer in riders:
		return
	if hand == null:
		_rolling = Vector3.ZERO
		game.hands.give(peer, {"t": kind})
	elif hand.t == "crate" and room() > 0:
		put_on([hand.good, hand.n])
		game.hands.empty(peer)


## How many more crates it takes.
func room() -> int:
	return HOLDS - crates.size() if riders.is_empty() and not game.stations.big_box.is_here() else 0


func put_on(crate: Array) -> void:
	crates.append(crate)
	_uses += 1
	refresh()


## Takes away the crates of these goods.
func unload(goods: Array) -> Array:
	var out := crates.filter(func(crate): return crate[0] in goods)
	crates = crates.filter(func(crate): return not crate[0] in goods)
	refresh()
	return out


## Takes away one of its crates.
func take_off(crate: Array) -> void:
	crates.remove_at(crates.rfind(crate))
	_uses += 1
	refresh()


func words_to_take(hand, what: String) -> String:
	return "Prendre · " + Menu.GOODS[crates[_looked_at(what)][0]].name if hand == null and not crates.is_empty() else ""


func hand_over(_hand, what: String) -> Dictionary:
	var i := _looked_at(what)
	var crate: Array = crates[i]
	crates[i] = crates[-1]  # so that none hangs in the air
	crates.pop_back()
	_uses += 1
	refresh()
	return {"t": "crate", "good": crate[0], "n": crate[1]}


func _looked_at(what: String) -> int:
	return clampi(int(what), 0, crates.size() - 1) if what != "" else crates.size() - 1


## The number of the crate the crosshair is on, or closest to.
func look_in(eye: Vector3, way: Vector3, hand) -> String:
	var best := ""
	var near := INF
	for i in crates.size() if hand == null else 0:
		var at: Vector3 = to_global(_place_of(i) + Vector3(0, Crate.SIZE.y / 2.0 - top, 0))
		var away := (at - eye).cross(way.normalized()).length() + 0.1 * (at - eye).length()  # the nearest one hides the others
		if away < near:
			near = away
			best = str(i)
	return best


## Where a crate is on it, from the floor.
static func _place_of(i: int) -> Vector3:
	var at: Vector2 = STACKS[i % 3]
	return Vector3(at.x, RIDE_HEIGHT + int(i / 3.0) * Crate.SIZE.y, at.y)


## Is it where the driver can load it?
func is_parked() -> bool:
	return pusher() == null and riders.is_empty() and position.distance_to(_home) < 1.0


# --- Playing with it (host) ---

func is_free() -> bool:
	return 0 in seats and crates.is_empty() and not game.stations.big_box.is_here()


## A cook jumps on it, in the free place next to them, or off it.
func ride(peer: int, on: bool) -> void:
	if on and is_free() and not peer in riders:
		if Items.is_type(game.hands.of(peer), kind):
			game.hands.empty(peer)
		var cook: Node3D = game.network.players.get(peer)
		var near := 0 if cook == null or to_local(cook.global_position).z < (SEATS[0] + SEATS[1]) / 2.0 else 1
		seats[near if seats[near] == 0 else 1 - near] = peer
	elif not on and peer in riders:
		seats[seats.find(peer)] = 0
	else:
		return
	_uses += 1
	refresh()


func shove(way: Vector3) -> void:
	_rolling = Vector3(way.x, 0, way.z).normalized() * SHOVE
	_uses += 1
	refresh()


## Shoved: it rolls, slows down, and bounces off what it meets.
func _roll(delta: float) -> void:
	add_collision_exception_with(get_tree().get_first_node_in_group("secret_way"))
	_rolling = _rolling.move_toward(Vector3.ZERO, FRICTION * delta)
	var hit := move_and_collide(_rolling * delta)
	if hit != null:
		var wall := hit.get_normal()
		wall.y = 0.0
		if wall.length() > 0.1:
			_rolling = _rolling.bounce(wall.normalized()) * BOUNCE
	position.y = _home.y
	_place = position


## The big box is wider than it.
func bulk() -> Vector3:
	return size.max(BigBox.SIZE + Vector3(0, 0, 0.12)) if game.stations.big_box.is_here() else size


func closest() -> float:
	return CLOSE_BEHIND if seats[1] != 0 else close


func _is_ridden() -> bool:
	return not riders.is_empty()


## Where this cook is on it, in the room.
func seat_of(peer: int) -> Vector3:
	return to_global(Vector3(0, 0, SEATS[maxi(0, seats.find(peer))]))


## With each picture, not 60 times a second: who rides it would see it shake.
func _moves_alone(delta: float) -> bool:
	if not game.network.is_host() or _rolling == Vector3.ZERO:
		return false
	_roll(delta)
	return true


func snapshot() -> Array:
	return super() + [crates, seats]


func apply_snapshot(data: Array) -> void:
	super(data)
	crates = data[6]
	seats = data[7]


## A low platform on four wheels, and a tall bar on the cook's side.
func _build() -> void:
	var it := Shapes.pivot(self, Vector3(0, -top, 0))
	Shapes.shadow(it, Vector2(WIDE + 0.04, LONG), Vector3(0, 0.026, 0), 0.12, 0.45)
	Shapes.rbox(it, Vector3(WIDE, 0.07, LONG), Vector3(0, 0.2, 0), Palette.COUNTER_BLUE, 0.03, "smooth")
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.39, 0.39]:
			_wheel(it, Vector3(x * 0.19, 0.08, z), 0.08)
		_tube(it, Vector3(x * 0.22, 0.22, LONG / 2.0 - 0.04), Vector3(x * 0.22, HIGH, LONG / 2.0 + 0.04), 0.022)
	_tube(it, Vector3(-0.22, HIGH, LONG / 2.0 + 0.04), Vector3(0.22, HIGH, LONG / 2.0 + 0.04), 0.026)
	_load = Shapes.pivot(it)
	var shape := CollisionShape3D.new()  # of the bar
	var box := BoxShape3D.new()
	box.size = Vector3(0.48, 0.42, 0.06)
	shape.shape = box
	shape.position = Vector3(0, 0.44, LONG / 2.0)
	add_child(shape)
	_upper = CollisionShape3D.new()
	_upper.shape = BoxShape3D.new()
	_upper.disabled = true
	add_child(_upper)


func _wheel(parent: Node3D, at: Vector3, r: float) -> void:
	var tyre := PackedVector2Array([Vector2(0, 0.025), Vector2(r * 0.7, 0.025), Vector2(r * 0.95, 0.017), Vector2(r, 0.0), Vector2(r * 0.95, -0.017), Vector2(r * 0.7, -0.025), Vector2(0, -0.025)])
	Shapes.part(parent, Shapes.lathe(tyre), at, Palette.DARK, "smooth").rotation.z = PI / 2.0
	Shapes.cylinder(parent, r * 0.45, 0.06, at, Palette.CREAM, "smooth").rotation.z = PI / 2.0


func _tube(parent: Node3D, a: Vector3, b: Vector3, r: float) -> void:
	var pipe := CapsuleMesh.new()
	pipe.radius = r
	pipe.height = a.distance_to(b) + r * 2.0
	Shapes.part(parent, pipe, (a + b) / 2.0, Palette.COUNTER_BLUE, "smooth").quaternion = Quaternion(Vector3.UP, (b - a).normalized())


func _look() -> Array:
	return crates.duplicate()


func _update_look() -> void:
	var above := crates.size() - STACKS.size()
	_upper.disabled = above <= 0
	if above > 0:
		var first := _place_of(STACKS.size())
		var last := _place_of(crates.size() - 1)
		_upper.shape.size = Vector3(Crate.SIZE.x, Crate.SIZE.y, last.z - first.z + Crate.SIZE.z)
		_upper.position = (first + last) / 2.0 + Vector3(0, Crate.SIZE.y / 2.0 - top, 0)
	Crate.pile(_load, crates, func(i: int) -> Array:
		return [_place_of(i), TURNS[i]])
