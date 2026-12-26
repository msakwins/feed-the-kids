extends Node3D
## The robots bought with the savings: one cleans the floor, one
## brings back the dirty trays, and one lifts the fries out of the oil (robots/fry_arm.gd, on the fryer).

const Config = preload("res://src/game/config.gd")
const Ways = preload("res://src/game/ways.gd")
const Robot = preload("res://src/robots/robot.gd")
const Sweeper = preload("res://src/robots/sweeper.gd")
const Carrier = preload("res://src/robots/carrier.gd")

const AREA := Rect2(-7.0, -11.9, 19.6, 17.9)  # the biggest hall and the kitchen, x and z
const KITCHEN_FRONT := -3.0  # z of its front wall. Robots stay out of the stock room
const WIDE := 0.24  # half of the widest robot
const PROBE := 0.4  # how high something must be in the way

var game: Node
var owned: Array = []:
	set(value):
		owned = value.filter(func(kind): return Config.ROBOTS.has(kind))
		for kind: String in _moving:
			_moving[kind].visible = has(kind)
var _moving := {}  # kind -> the robot, those on wheels
var _ways := Ways.new(AREA)
var _is_known := false  # is `_ways` right?


func _ready() -> void:
	for it: Array in [["sweeper", Sweeper], ["carrier", Carrier]]:
		var robot: Robot = it[1].new()
		robot.game = game
		robot.home = Config.ROBOTS[it[0]].home
		robot.visible = false
		add_child(robot)
		_moving[it[0]] = robot
	reset()


## Where they wait: along the wall while the school is small.
func settle_in(school: int, hall_right: float) -> void:
	for kind: String in _moving:
		_moving[kind].home = Config.ROBOTS[kind].small + Vector3(hall_right - Config.SCHOOLS[0].right, 0, 0) if school == 0 else Config.ROBOTS[kind].home
	if not game.service.started:
		reset()


func has(kind: String) -> bool:
	return kind in owned


func reset() -> void:
	_is_known = false
	for robot: Robot in _moving.values():
		robot.reset()


func carrier() -> Carrier:
	return _moving.carrier


## Where robots can drive, looked at once a day: furniture and machines only move between two days.
func ways() -> Ways:
	if not _is_known:
		_is_known = true
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = SphereShape3D.new()
		query.shape.radius = WIDE
		query.collision_mask = 1
		for cook in game.network.players.values():
			query.exclude += [cook.get_rid()]
		for kind: String in ["trolley_1", "trolley_2", "cart", "dolly"]:
			query.exclude += [game.stations[kind].get_rid()]
		var space := get_world_3d().direct_space_state
		_ways.block(func(at: Vector3) -> bool:
			if at.z > game.layout.kitchen_back() or at.x > (game.layout.kitchen_right() if at.z > KITCHEN_FRONT else game.layout.hall_right()):
				return true
			query.transform.origin = at + Vector3(0, PROBE, 0)
			return not space.intersect_shape(query, 1).is_empty())
	return _ways


func snapshot() -> Array:
	return _moving.values().map(func(robot): return robot.snapshot() if robot.visible else [])


func apply_snapshot(list: Array) -> void:
	for i in list.size():
		if not list[i].is_empty():
			_moving.values()[i].apply_snapshot(list[i])
