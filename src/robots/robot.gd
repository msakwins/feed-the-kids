extends Node3D
## A robot on wheels: it drives around furniture and cooks. What it does is in sweeper.gd and carrier.gd.
## The host drives it; friends' games follow the snapshots. Like the kids, it faces +z.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Config = preload("res://src/game/config.gd")
const Items = preload("res://src/game/items.gd")
const Messes = preload("res://src/game/messes.gd")
const Blocks = preload("res://src/world/blocks.gd")

const SPEED := 1.0
const BODY := Color(0.8, 0.75, 0.67)
const TEAL := Color(0.27, 0.5, 0.55)
const GLASS := Color(0.17, 0.2, 0.27)
const EYE := Color(0.62, 0.93, 0.88)
const ROOM := 0.65  # how close to a cook it stops…
const PATIENCE := 1.5  # …for this many seconds at most

var game: Node
var home := Vector3.ZERO
var is_working := false  # at what it came for
var _path: Array[Vector3] = []
var _waited := 0.0
var _net_pos := Vector3.ZERO
var _net_yaw := 0.0


func reset() -> void:
	is_working = false
	_path.clear()
	position = home
	_net_pos = home
	rotation.y = 0.0


## Host only, when it stands still: decide what is next.
func _think(_delta: float) -> void:
	pass


func go(to: Vector3) -> void:
	is_working = false
	_path = game.robots.ways().route(position, to)


## Can it stop close enough to clean this, or to take it?
func can_reach(at: Vector3) -> bool:
	return game.robots.ways().route(position, at)[-1].distance_to(Vector3(at.x, 0, at.z)) < Config.ROBOT_REACH


func is_at(at: Vector3) -> bool:
	return _path.is_empty() and Vector2(position.x - at.x, position.z - at.z).length() < Config.ROBOT_REACH


func go_home() -> void:
	if Vector2(position.x - home.x, position.z - home.z).length() > 0.3:
		go(home)
	else:
		_turn(0.0, 0.05)


func _process(delta: float) -> void:
	if not visible or not game.is_loaded:
		return
	if not game.network.is_host():
		position = position.lerp(_net_pos, minf(1.0, 10.0 * delta))
		rotation.y = lerp_angle(rotation.y, _net_yaw, minf(1.0, 10.0 * delta))
	elif game.service.started:
		if _path.is_empty():
			_think(delta)
		else:
			_drive(delta)


func _drive(delta: float) -> void:
	var way := _path[0] - position
	way.y = 0.0
	if way.length() < 0.03:
		_path.remove_at(0)
		return
	var facing := atan2(way.x, way.z)
	_turn(facing, delta * 6.0)
	if _is_someone_ahead(way.normalized()) and _waited < PATIENCE:
		_waited += delta
		return
	if not _is_someone_ahead(way.normalized()):
		_waited = 0.0
	if absf(angle_difference(rotation.y, facing)) < 0.6:
		position += way.limit_length(SPEED * delta)
	position.y = Blocks.KITCHEN_FLOOR if position.z > Messes.KITCHEN else Blocks.HALL_FLOOR


func _turn(to: float, share: float) -> void:
	rotation.y = lerp_angle(rotation.y, to, minf(1.0, share))


func _is_someone_ahead(way: Vector3) -> bool:
	return game.network.players.values().any(func(cook):
		var there: Vector3 = cook.position - position
		there.y = 0.0
		return there.length() < ROOM and there.dot(way) > 0.0)


func snapshot() -> Array:
	return [position, rotation.y, is_working]


func apply_snapshot(data: Array) -> void:
	_net_pos = data[0]
	_net_yaw = data[1]
	is_working = data[2]


# --- Shared pieces ---

## Two lit eyes on a dark screen.
func _face(at: Vector3, screen: Vector3, apart: float, tall: float) -> void:
	Shapes.rbox(self, screen, at, GLASS, minf(screen.y, screen.z) * 0.45, "smooth")
	for x: float in [-1.0, 1.0]:
		Shapes.rbox(self, Vector3(0.024, tall, 0.012), at + Vector3(x * apart, 0.002, screen.z / 2.0), EYE, 0.0055, "smooth")


static func round_shape(points: Array) -> ArrayMesh:
	return Shapes.lathe(_smooth(points))


## A soft curve through some points, from the bottom to the top.
static func _smooth(points: Array) -> PackedVector2Array:
	const STEPS := 5
	var out := PackedVector2Array()
	for i in points.size() - 1:
		var near := []
		for k in range(-1, 3):
			var p: Array = points[clampi(i + k, 0, points.size() - 1)]
			near.append(Vector2(p[0], p[1]))
		for s in STEPS:
			var at: Vector2 = near[1].cubic_interpolate(near[2], near[0], near[3], s / float(STEPS))
			out.append(Vector2(maxf(0.0, at.x), at.y))
	out.append(Vector2(points[-1][0], points[-1][1]))
	out.reverse()
	return out
