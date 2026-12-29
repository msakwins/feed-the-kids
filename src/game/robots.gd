extends Node3D
## The robots bought with the savings (src/robots): one for the floor, the plates, the water, the crates, the toilets, the food
## that would burn and the fires, and one that lifts the fries out of the oil (robots/fry_arm.gd, on the fryer).

const Config = preload("res://src/game/config.gd")
const Items = preload("res://src/game/items.gd")
const Ways = preload("res://src/game/ways.gd")
const Robot = preload("res://src/robots/robot.gd")
const Carrier = preload("res://src/robots/carrier.gd")
const Saver = preload("res://src/robots/saver.gd")
const Yard = preload("res://src/world/yard.gd")
const DeliveryBay = preload("res://src/world/delivery_bay.gd")
const ON_WHEELS := {
	"sweeper": preload("res://src/robots/sweeper.gd"), "washer": preload("res://src/robots/washer.gd"),
	"water": preload("res://src/robots/water.gd"), "carrier": Carrier, "refiller": preload("res://src/robots/refiller.gd"),
	"saver": Saver, "firefighter": preload("res://src/robots/firefighter.gd"),
}

const AREA := Rect2(-13.6, -11.9, 26.2, 17.9)  # from the yard to the right wall of the biggest hall, x and z
const KITCHEN_FRONT := -3.0  # z of its front wall
const TRUCK_BACK := -12.95  # x of its tail lift: no farther
const WIDE := 0.24  # half of the widest robot
const PROBE := 0.4  # how high something must be in the way
const PARKED := 0.12  # how far a trolley moves before its place is looked at again
const SETTLE := 3  # frames before what moved can be found
## Where those that work in one room wait: beside which station.
const WAITS_BY := {"washer": "sink", "saver": "grill", "firefighter": "oven", "carrier": "drop_off"}
const BETWEEN := 0.75  # two robots that wait
const BESIDE_CRATES := 0.35  # where the driver leaves them
const IN_FRONT := Vector2(0.85, 0.6)  # where a cook stands for a station, and the room they need

var game: Node
var owned: Array = []:
	set(value):
		owned = value.filter(func(kind): return Config.ROBOTS.has(kind))
		for kind: String in _moving:
			_moving[kind].visible = has(kind)
		look_again()
var _moving := {}  # kind -> the robot, those on wheels
var _ways := Ways.new(AREA)
var _washroom: Ways  # in the kids' toilets
var _is_known := false  # are `_ways` and `_washroom` right?
var _parked := {}  # trolley -> where it stood when the ways were last looked at
var _settles := 0


func _ready() -> void:
	for kind: String in ON_WHEELS:
		var robot: Robot = ON_WHEELS[kind].new()
		robot.game = game
		robot.home = Config.ROBOTS[kind].get("home", Vector3.ZERO)
		robot.visible = false
		add_child(robot)
		_moving[kind] = robot
	reset()


## Where they wait: along the wall while the school is small.
func settle_in(school: int) -> void:
	for kind: String in _moving:
		if Config.ROBOTS[kind].has("home"):
			_moving[kind].home = Config.ROBOTS[kind].home if Config.is_big(school) else Config.ROBOTS[kind].small
	look_again()
	if not game.service.started:
		reset()


func has(kind: String) -> bool:
	return kind in owned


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
	var is_taken := func(at: Vector3) -> bool:
		query.transform.origin = at + Vector3(0, PROBE, 0)
		return not space.intersect_shape(query, 1).is_empty()
	var right: float = game.layout.kitchen_right()
	var back: float = game.layout.kitchen_back()
	var hall_right: float = game.layout.hall_right()
	_ways.block(func(at: Vector3) -> bool: return not _is_inside(at, right, back, hall_right) or is_taken.call(at))
	var toilets: Node3D = game.canteen.hall.toilets
	_washroom = Ways.new(toilets.floor_area())
	_washroom.block(func(at: Vector3) -> bool: return not toilets.is_before_cabins(at) or is_taken.call(at))


## In a room, or on the way to the truck.
func _is_inside(at: Vector3, right: float, back: float, hall_right: float) -> bool:
	if at.z <= KITCHEN_FRONT:
		return at.x > DeliveryBay.RIGHT and at.x < hall_right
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
		if it.visible and it.pusher() == null:
			there[kind] = it.global_transform
	if there.size() == _parked.size() and there.keys().all(func(kind): return _parked.has(kind) and _parked[kind].origin.distance_to(there[kind].origin) < PARKED):
		return
	_parked = there
	_ways.park(there.keys().map(func(kind): return [there[kind], game.stations[kind].size, WIDE]))


# --- Where they wait ---

## The place of each in a corner or along a wall, close to its work, and out of the way.
func _find_homes() -> void:
	var taken := []
	for kind: String in _moving:
		var robot: Robot = _moving[kind]
		if not robot.visible:
			continue
		if kind == "refiller":
			var there: Transform3D = game.canteen.hall.toilets.robot_place()
			robot.home = there.origin
			robot.home_yaw = there.basis.get_euler().y
		elif WAITS_BY.has(kind):
			var by: Vector3 = game.stations[WAITS_BY[kind]].global_position
			var place: Array = ways().corner(by, _is_free_home.bind(taken))
			if place.is_empty():
				continue
			robot.home = place[0]
			robot.home_yaw = place[1]
		taken.append(robot.home)
		if not game.service.started or robot.is_resting():
			robot.stand_home()


func _is_free_home(at: Vector3, taken: Array) -> bool:
	if taken.any(func(other): return Vector2(other.x - at.x, other.z - at.z).length() < BETWEEN):
		return false
	if at.x < DeliveryBay.LEFT or at.z <= KITCHEN_FRONT or game.layout.is_passage(at):
		return false
	var crates: Node3D = game.stations.drop_off
	if Rect2(crates.position.x - crates.size.x / 2.0, crates.position.z - crates.size.z / 2.0, crates.size.x, crates.size.z).grow(BESIDE_CRATES).has_point(Vector2(at.x, at.z)):
		return false
	return not game.stations.values().any(func(it):
		var ahead: Vector3 = it.global_position - it.global_basis.z.normalized() * (IN_FRONT.x if it.kind != "sink" else 0.7)
		return it.visible and Vector2(ahead.x - at.x, ahead.z - at.z).length() < IN_FRONT.y)


func snapshot() -> Array:
	return _moving.values().map(func(robot): return robot.snapshot() if robot.visible else [])


func apply_snapshot(list: Array) -> void:
	for i in list.size():
		if not list[i].is_empty():
			_moving.values()[i].apply_snapshot(list[i])
