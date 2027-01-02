extends Node3D
## The robots bought with the savings (src/robots): one for the floor, the plates, the water, the crates, the toilets, the food
## that would burn and the fires, and one that lifts the fries out of the oil (robots/fry_arm.gd, on the fryer).

const Config = preload("res://src/game/config.gd")
const Items = preload("res://src/game/items.gd")
const Ways = preload("res://src/game/ways.gd")
const Robot = preload("res://src/robots/robot.gd")
const Carrier = preload("res://src/robots/carrier.gd")
const Sweeper = preload("res://src/robots/sweeper.gd")
const Saver = preload("res://src/robots/saver.gd")
const Yard = preload("res://src/world/yard.gd")
const DeliveryBay = preload("res://src/world/delivery_bay.gd")
const ON_WHEELS := {
	"sweeper": Sweeper, "washer": preload("res://src/robots/washer.gd"),
	"water": preload("res://src/robots/water.gd"), "carrier": Carrier, "refiller": preload("res://src/robots/refiller.gd"),
	"saver": Saver, "firefighter": preload("res://src/robots/firefighter.gd"),
	"sweeper_2": Sweeper, "sweeper_3": Sweeper, "hauler": preload("res://src/robots/hauler.gd"),
}

const AREA := Rect2(-13.6, -11.9, 33.2, 17.9)  # from the yard to the end of the kids' toilets beside the biggest hall, x and z
const KITCHEN_FRONT := -3.0  # z of its front wall
const TRUCK_BACK := -12.95  # x of its tail lift: no farther
const WIDE := 0.33  # half of the widest robot, with its corners
const TOWED := 0.43  # half of a trolley it pulls
const IN_TOILETS := 0.24  # the same there, where only small ones go
const IN_CORNER := 0.2  # the same for the toilet robot, which lives in a corner behind the shelves…
const FINE := 0.1  # …and looks for its way more closely
const PROBE := 0.4  # how high something must be in the way
const PARKED := 0.12  # how far a trolley moves before its place is looked at again
const SETTLE := 3  # frames before what moved can be found
## Where those that work in one room wait: beside which station.
const WAITS_BY := {"sweeper_2": "fryer", "washer": "sink", "saver": "grill", "firefighter": "oven", "carrier": "drop_off"}
const CARRIER_WAITS := Vector3(-7.7, 0.004, 4.0)  # in the corner of the delivery bay, away from its three doors
const BETWEEN := 0.75  # two robots that wait
const BESIDE_CRATES := 0.35  # where the driver leaves them
const FLOOR_TAKEN := 0.6  # what one covers when a cook places it
const TO_WALL := 0.3  # closer than that to a wall, it stands against it
const TOUCH := Vector3(0.5, 0.95, 0.5)  # what the crosshair finds of one while the kitchen is arranged
const HALL_FLOOR_FROM := -3.2  # z: the dining hall, seen from the kitchen
const IN_FRONT := Vector2(0.85, 0.6)  # where a cook stands for a station, and the room they need

var game: Node
var owned: Array = []:
	set(value):
		owned = value.filter(func(kind): return Config.ROBOTS.has(kind) or kind in Config.SWEEPERS)
		for kind: String in _moving:
			_moving[kind].visible = has(kind)
		look_again()
var places := {}  # kind -> where a cook wants it to wait: x, z and quarter turns. The others find their place.
var _held := ""  # the one in the hands of this cook…
var _place := []  # …and where it would go
var _touches := {}  # kind -> what the crosshair finds
var _moving := {}  # kind -> the robot, those on wheels
var _ways := Ways.new(AREA)
var _wide_ways := Ways.new(AREA)  # for who pulls a trolley
var _washroom: Ways  # in the kids' toilets
var _is_known := false  # are `_ways` and `_washroom` right?
var _parked := {}  # trolley -> where it stood when the ways were last looked at
var _settles := 0


func _ready() -> void:
	for kind: String in ON_WHEELS:
		var robot: Robot = ON_WHEELS[kind].new()
		robot.game = game
		if kind in Config.SWEEPERS:
			robot.room = Config.SWEEPERS.find(kind)
		robot.home = Config.ROBOTS.get(kind, {}).get("home", Vector3.ZERO)
		robot.visible = false
		add_child(robot)
		_moving[kind] = robot
		_touches[kind] = _touch(robot)
	reset()


## Where they wait: along the wall while the school is small.
func settle_in(_school: int) -> void:
	for kind: String in _moving:
		if Config.ROBOTS.get(kind, {}).has("home"):
			_moving[kind].home = _first_home(kind)
	look_again()
	if not game.service.started:
		reset()


## Which one the shop sells next, "" once there are all: a cleaning robot for each room, one of the others.
func next_of(kind: String) -> String:
	var left := (Config.SWEEPERS if kind == "sweeper" else [kind]).filter(func(one): return not has(one))
	return "" if left.is_empty() else left[0]


func sweepers() -> Array:
	return Config.SWEEPERS.filter(has).map(func(kind): return _moving[kind])


## A cook chose what the cook robot makes.
func choose(dish: String) -> void:
	_choose.rpc_id(1, dish)


@rpc("any_peer", "call_local", "reliable")
func _choose(dish: String) -> void:
	if game.network.is_host() and has("saver"):
		saver().choose(dish)


func has(kind: String) -> bool:
	return kind in owned


## Did the shop improve it? The cleaning robots are improved together.
func is_better(kind: String) -> bool:
	return level(kind) > 0


## How many times.
func level(kind: String) -> int:
	return game.layout.upgrades.get(kind, 0)


func reset() -> void:
	look_again()
	for robot: Robot in _moving.values():
		robot.reset()


## Furniture moved, or there is a new robot.
func look_again() -> void:
	_is_known = false
	_settles = SETTLE


func carrier() -> Carrier:
	return _moving.carrier


func saver() -> Saver:
	return _moving.saver


func firefighter() -> Robot:
	return _moving.firefighter


## The cabin of the toilets a robot is in, or -1.
func cabin() -> int:
	return _moving.refiller.cabin


## How many of `good` a robot carries.
func in_crates(good: String) -> int:
	return carrier().crates.reduce(func(n, crate): return n + (crate[1] if crate[0] == good else 0), 0)


func _physics_process(_delta: float) -> void:
	for kind: String in _touches:
		_touches[kind].collision_layer = 4 if game.layout.editing and _moving[kind].visible and kind != _held else 0
	if _settles == 0 or not game.is_loaded:
		return
	_settles -= 1
	if _settles == 0 and _moving.values().any(func(robot): return robot.visible):
		_find_homes()


# --- Where they drive ---

## Looked at once a day, or when furniture moved; trolleys are where they are now.
func ways() -> Ways:
	_look()
	_look_at_trolleys()
	return _ways


func wide_ways() -> Ways:
	_look()
	_look_at_trolleys()
	return _wide_ways


func washroom_ways() -> Ways:
	_look()
	return _washroom


func _look() -> void:
	if _is_known:
		return
	_is_known = true
	_parked.clear()
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = SphereShape3D.new()
	query.shape.radius = WIDE
	query.collision_mask = 1
	for cook in game.network.players.values():
		query.exclude += [cook.get_rid()]
	for kind: String in _trolleys() + ["truck", "cabin_1", "cabin_2"]:
		query.exclude += [game.stations[kind].get_rid()]
	var space := get_world_3d().direct_space_state
	var is_taken := func(at: Vector3, wide := WIDE, in_toilets := IN_TOILETS) -> bool:
		query.shape.radius = in_toilets if game.canteen.hall.toilets.holds(at) else wide
		query.transform.origin = at + Vector3(0, maxf(PROBE, wide + 0.03), 0)  # not in the floor
		return not space.intersect_shape(query, 1).is_empty()
	var right: float = game.layout.kitchen_right()
	var back: float = game.layout.kitchen_back()
	var hall_right: float = game.layout.hall_right()
	_ways.block(func(at: Vector3) -> bool: return not _is_inside(at, right, back, hall_right) or is_taken.call(at))
	if has("hauler"):
		_wide_ways.block(func(at: Vector3) -> bool: return not _is_inside(at, right, back, hall_right) or is_taken.call(at, TOWED))
	var toilets: Node3D = game.canteen.hall.toilets
	_washroom = Ways.new(toilets.floor_area(), FINE)
	_washroom.block(func(at: Vector3) -> bool: return not toilets.is_before_cabins(at) or is_taken.call(at, WIDE, IN_CORNER))


## In a room, or on the way to the truck.
func _is_inside(at: Vector3, right: float, back: float, hall_right: float) -> bool:
	if at.z <= KITCHEN_FRONT:
		var toilets: Node3D = game.canteen.hall.toilets
		return at.x > DeliveryBay.RIGHT and at.x < hall_right or toilets.is_before_cabins(at) or toilets.is_way_in(at)
	if at.x < DeliveryBay.LEFT:
		return at.x > TRUCK_BACK + WIDE and absf(at.z - Yard.LANE) < DeliveryBay.OUT.x / 2.0 - WIDE
	if at.x < DeliveryBay.RIGHT:
		return at.z > DeliveryBay.FRONT and at.z < DeliveryBay.BACK
	return at.z < back if at.x < right else game.layout.is_by_stock(at)


func _trolleys() -> Array:
	return Items.CARTS + ["trolley_1", "trolley_2"]


## Robots go round those that stand somewhere.
func _look_at_trolleys() -> void:
	var there := {}
	for kind: String in _trolleys():
		var it: Node3D = game.stations[kind]
		if it.visible and it.pusher() == null and not ("towed" in it and it.towed):
			there[kind] = it.global_transform
	if there.size() == _parked.size() and there.keys().all(func(kind): return _parked.has(kind) and _parked[kind].origin.distance_to(there[kind].origin) < PARKED):
		return
	_parked = there
	_ways.park(there.keys().map(func(kind): return [there[kind], game.stations[kind].size, WIDE]))
	_wide_ways.park(there.keys().map(func(kind): return [there[kind], game.stations[kind].size, TOWED]))


# --- Where they wait ---

## The place of each in a corner or along a wall, close to its work, and out of the way.
func _find_homes() -> void:
	var chosen := places.keys().filter(func(kind): return _moving[kind].visible and can_wait(kind, places[kind]) and _has_way(places[kind]))
	var taken := chosen.map(func(kind): return _point(places[kind]))
	for kind: String in _moving:
		var robot: Robot = _moving[kind]
		if not robot.visible:
			continue
		if kind in chosen:
			robot.home = _point(places[kind])
			robot.home_yaw = places[kind][2] * PI / 2.0
		elif kind == "refiller":
			var there: Transform3D = game.canteen.hall.toilets.robot_place()
			robot.home = there.origin
			robot.home_yaw = there.basis.get_euler().y
		elif kind == "sweeper_3":
			var there: Transform3D = game.canteen.hall.toilets.sweeper_place()
			robot.home = there.origin
			robot.home_yaw = there.basis.get_euler().y
		elif kind == "carrier" and ways().is_free(CARRIER_WAITS) and not _is_near(CARRIER_WAITS, taken):
			robot.home = CARRIER_WAITS
			robot.home_yaw = PI
		elif WAITS_BY.has(kind):
			var by: Vector3 = game.stations[WAITS_BY[kind]].global_position
			var place: Array = ways().corner(by, _is_free_home.bind(taken))
			if place.is_empty():
				continue
			robot.home = place[0]
			robot.home_yaw = place[1]
		else:  # in the dining hall: at its first place, or close to it when something stands there now
			var first := _first_home(kind)
			robot.home = first
			robot.home_yaw = 0.0
			if _is_near(first, taken) or not can_wait(kind, [first.x, first.z, 0]):
				var place: Array = ways().corner(first, func(at): return not _is_near(at, taken) and can_wait(kind, [at.x, at.z, 0]) and at.z < HALL_FLOOR_FROM)
				if not place.is_empty():
					robot.home = place[0]
					robot.home_yaw = place[1]
		taken.append(robot.home)
		if kind != _held and (not game.service.started or robot.is_resting()):
			robot.stand_home()


func _is_near(at: Vector3, others: Array) -> bool:
	return others.any(func(other): return Vector2(other.x - at.x, other.z - at.z).length() < BETWEEN)


func _is_free_home(at: Vector3, taken: Array) -> bool:
	if _is_near(at, taken):
		return false
	if at.x < DeliveryBay.LEFT or at.z <= KITCHEN_FRONT or game.layout.is_passage(at):
		return false
	var crates: Node3D = game.stations.drop_off
	if Rect2(crates.position.x - crates.size.x / 2.0, crates.position.z - crates.size.z / 2.0, crates.size.x, crates.size.z).grow(BESIDE_CRATES).has_point(Vector2(at.x, at.z)):
		return false
	return not game.stations.values().any(func(it):
		var ahead: Vector3 = it.global_position - it.global_basis.z.normalized() * (IN_FRONT.x if it.kind != "sink" else 0.7)
		return it.visible and Vector2(ahead.x - at.x, ahead.z - at.z).length() < IN_FRONT.y)


func _first_home(kind: String) -> Vector3:
	return Config.ROBOTS[kind].home if Config.is_big(game.layout.school) else Config.ROBOTS[kind].small


func _point(place: Array) -> Vector3:
	return Vector3(place[0], 0.004, place[1])


func _floor_at(place: Array) -> Rect2:
	return Rect2(Vector2(place[0], place[1]) - Vector2.ONE * FLOOR_TAKEN / 2.0, Vector2.ONE * FLOOR_TAKEN)


# --- When a cook places one ---

func _touch(robot: Node3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = TOUCH
	shape.position.y = TOUCH.y / 2.0
	body.add_child(shape)
	robot.add_child(body)
	return body


## The one the crosshair is on, at its place: not those at work.
func at(target: Node) -> String:
	for kind: String in _touches:
		var robot: Robot = _moving[kind]
		if target != null and robot.visible and robot.is_ancestor_of(target) and Vector2(robot.position.x - robot.home.x, robot.position.z - robot.home.z).length() < TO_WALL:
			return kind
	return ""


func is_holding() -> bool:
	return _held != ""


func pick_up(target: Node) -> void:
	_held = at(target)
	var robot: Robot = _moving[_held]
	robot.is_held = true
	_is_known = false  # furniture may have moved since
	_place = [robot.position.x, robot.position.z, posmod(roundi(robot.home_yaw / (PI / 2.0)), 4)]


func turn() -> void:
	_place = [_place[0], _place[1], (_place[2] + 1) % 4]


## In front of the cook, in the room they are in, and flat against a wall close to it.
func hold_at(spot: Vector2) -> void:
	var toilets: Node3D = game.canteen.hall.toilets
	var room: Rect2 = toilets.floor_area() if toilets.holds(game.network.local_player.position) else game.layout.waiting_room(spot.y < HALL_FLOOR_FROM)
	var inside := room.grow(-FLOOR_TAKEN / 2.0)
	spot = spot.clamp(inside.position, inside.end)
	for i in 2:
		if spot[i] - inside.position[i] < TO_WALL:
			spot[i] = inside.position[i]
		elif inside.end[i] - spot[i] < TO_WALL:
			spot[i] = inside.end[i]
	_place = [spot.x, spot.y, _place[2]]
	_moving[_held].position = _point(_place)
	_moving[_held].rotation.y = _place[2] * PI / 2.0


func held_floor() -> Rect2:
	return _floor_at(_place)


## Can what is held stay there?
func fits() -> bool:
	return can_wait(_held, _place) and not _is_near(_point(_place), _others(_held)) and not game.layout.has_cook(held_floor()) and _has_way(_place)


func put_down() -> void:
	if not fits():
		return
	var change := ["robot_place", _held, _place]
	var robot: Robot = _moving[_held]
	robot.home = _point(_place)
	robot.home_yaw = _place[2] * PI / 2.0
	_let_go()
	game.layout.ask(change)


## Back where it was.
func put_back() -> void:
	if _held != "":
		_let_go()


func _let_go() -> void:
	var robot: Robot = _moving[_held]
	robot.is_held = false
	robot.stand_home()
	_held = ""


func prompt(target: Node) -> String:
	if _held == "":
		return "E : déplacer : " + _name(at(target))
	return ("E : poser : " if fits() else "") + _name(_held)


func _name(kind: String) -> String:
	return name_of("sweeper" if kind in Config.SWEEPERS else kind)


## With its model, which changes when it is improved. `and_next`: the one after it too.
func name_of(kind: String, and_next := false) -> String:
	var it: Dictionary = Config.ROBOTS[kind]
	if not it.has("models"):
		return it.name
	var now := mini(level(kind), it.models.size() - 1)
	return "%s %s" % [it.name, it.models[now]] + (" › " + it.models[now + 1].trim_prefix("GT ") if and_next and now + 1 < it.models.size() else "")


## Host: this one waits there from now on.
func place(kind: String, there: Array) -> void:
	if not has(kind) or not _touches.has(kind) or there.size() != 3 or not can_wait(kind, there) or _is_near(_point(there), _others(kind)):
		return
	places[kind] = there
	var robot: Robot = _moving[kind]
	robot.home = _point(there)
	robot.home_yaw = there[2] * PI / 2.0
	if not game.service.started or not robot.is_working and robot._path.is_empty():
		robot.stand_home()


func _others(kind: String) -> Array:
	return _moving.keys().filter(func(other): return other != kind and _moving[other].visible).map(func(other): return _moving[other].home)


## Is there room for it: on the floor of the kitchen, of the dining hall or of the toilets, which two never leave, out of the ways, and not in furniture?
func can_wait(kind: String, there: Array) -> bool:
	if kind in ["refiller", "sweeper_3"] or game.canteen.hall.toilets.holds(_point(there)):
		return game.canteen.hall.toilets.has_room_for(_floor_at(there).grow(-0.02))
	return game.layout.has_room_to_wait(_floor_at(there).grow(-0.02), there[1] < HALL_FLOOR_FROM)


## Can it drive away from there? Close to a wall it starts from the free place beside it.
func _has_way(there: Array) -> bool:
	var from := _point(there)
	return ways().route(from, from)[-1].distance_to(from) < Robot.LAST_STEP and ways().leads_near(from, Config.ENTRANCE)


func snapshot() -> Array:
	return _moving.values().map(func(robot): return robot.snapshot() if robot.visible else [])


func apply_snapshot(list: Array) -> void:
	for i in list.size():
		if not list[i].is_empty():
			_moving.values()[i].apply_snapshot(list[i])
