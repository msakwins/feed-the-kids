extends Node3D
## A robot on wheels: it drives around furniture and cooks. What each one does is in its own file: sweeper.gd, washer.gd…
## The host drives it; friends' games follow the snapshots. Like the kids, it faces +z.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Config = preload("res://src/game/config.gd")
const Items = preload("res://src/game/items.gd")
const Messes = preload("res://src/game/messes.gd")
const Ways = preload("res://src/game/ways.gd")
const Blocks = preload("res://src/world/blocks.gd")

const SPEED := 1.0
const RESTS := 0.2  # seconds between two looks around, when there is nothing to do
const BODY := Color(0.8, 0.75, 0.67)
const TEAL := Color(0.27, 0.5, 0.55)
const RUNS_DOWN := 2.5  # seconds without power before it stops
const ORANGE := Color(0.95, 0.45, 0.2)  # what the improved ones wear
const GLASS := Color(0.17, 0.2, 0.27)
const EYE := Color(0.62, 0.93, 0.88)
const ROOM := 0.65  # how close to a cook it stops…
const BY_TABLE := 1.45  # from its middle: past the benches
const PATIENCE := 1.5  # …for this many seconds at most

const LAST_STEP := 0.95  # its place can be closer to furniture than where it drives, or between two pieces

var game: Node
var is_held := false  # by a cook who arranges the kitchen
var home := Vector3.ZERO
var home_yaw := 0.0
var speed := SPEED
var charge := 1.0  # how fast it goes: in a power cut it slows down, then stops
var is_working := false  # at what it came for
var _path: Array[Vector3] = []
var _waited := 0.0
var _left := 0.0  # seconds of work left
var _rest := 0.0
var _went := false  # somewhere, today
var _yaw := 0.0  # which way it turns once it stopped
var _net_pos := Vector3.ZERO
var _net_yaw := 0.0
var _model := ""  # in Config.ROBOTS, and…
var _extras: Array[Node3D] = []  # …what it wears once it is improved, then twice


func reset() -> void:
	charge = 1.0
	is_working = false
	_path.clear()
	_left = 0.0
	_rest = 0.0
	_went = false
	stand_home()


func stand_home() -> void:
	position = home
	_yaw = home_yaw
	_net_pos = home
	_net_yaw = home_yaw
	rotation.y = home_yaw


## Did the shop improve this one?
func is_better(kind: String) -> bool:
	return level(kind) > 0


## How many times.
func level(kind: String) -> int:
	return game.robots.level(kind) if game != null and game.robots != null and game.layout != null else 0


## Did it not start anything yet?
func is_resting() -> bool:
	return game.network.is_host() and _path.is_empty() and not is_working and not _went


## Host only, when it stands still: decide what is next.
func _think(_delta: float) -> void:
	pass


## Where it can drive.
func _ways() -> Ways:
	return game.robots.ways()


func go(to: Vector3) -> void:
	is_working = false
	if not _ways().leads_near(position, to):
		return  # it waits: route() would go straight there, through walls
	_went = true
	_path = _ways().route(position, to)


## Can it stop close enough to clean this, or to take it?
func can_reach(at: Vector3) -> bool:
	return _ways().leads_near(position, at) and _ways().route(position, at)[-1].distance_to(Vector3(at.x, 0, at.z)) < Config.ROBOT_REACH


func is_at(at: Vector3) -> bool:
	return _path.is_empty() and Vector2(position.x - at.x, position.z - at.z).length() < Config.ROBOT_REACH


## Where to stand in front of a station, or Vector3.INF when there is no way to it.
func before(it: Node3D, far := 0.85) -> Vector3:
	return _closest_to(it.global_position - it.global_basis.z.normalized() * far)


## The same beside a table.
func beside(at: Vector3) -> Vector3:
	var best := Vector3.INF
	for way in 8:
		var there := at + Vector3(BY_TABLE, 0, 0).rotated(Vector3.UP, way * PI / 4.0)
		if (not best.is_finite() or there.distance_to(position) < best.distance_to(position)) and _ways().leads(position, there):
			best = there
	return best


func _closest_to(wanted: Vector3, reach := 0.75) -> Vector3:
	var there: Vector3 = _ways().route(position, wanted)[-1]
	return there if Vector2(there.x - wanted.x, there.z - wanted.z).length() < reach and _ways().leads(position, there) else Vector3.INF


func is_by(place: Vector3) -> bool:
	return _path.is_empty() and Vector2(position.x - place.x, position.z - place.z).length() < 0.3


func look_at_place(at: Vector3) -> void:
	_yaw = atan2(at.x - position.x, at.z - position.z)


func is_turned() -> bool:
	return absf(angle_difference(rotation.y, _yaw)) < 0.25


func go_home() -> void:
	if Vector2(position.x - home.x, position.z - home.z).length() > 0.3:
		go(home)
		if not _path.is_empty() and _path[-1].distance_to(home) < LAST_STEP:
			_path.append(home)
	else:
		_yaw = home_yaw


func _process(delta: float) -> void:
	_show_extras(level(_model))
	if not visible or not game.is_loaded or is_held:
		return
	charge = move_toward(charge, 1.0 if game.service.powered else 0.0, delta / RUNS_DOWN)
	if not game.network.is_host():
		position = position.lerp(_net_pos, minf(1.0, 10.0 * delta))
		rotation.y = lerp_angle(rotation.y, _net_yaw, minf(1.0, 10.0 * delta))
	elif game.service.started and charge > 0.0:
		delta *= charge
		if _path.is_empty():
			_rest -= delta
			if is_working or _rest <= 0.0:
				_rest = RESTS
				_think(delta)
			if _path.is_empty():
				_turn(_yaw, delta * 6.0)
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
		position += way.limit_length(speed * delta)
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


func _wheels(x: float, r := 0.09, z := 0.0) -> void:
	for side: float in [-1.0, 1.0]:
		for wheel: Array in [[r, 0.07, Palette.DARK], [r * 0.5, 0.082, Palette.YELLOW]]:
			Shapes.cylinder(self, wheel[0], wheel[1], Vector3(side * x, r, z), wheel[2]).rotation.z = PI / 2.0


func _arm(from: Vector3, elbow: Vector3, hand: Vector3) -> void:
	Shapes.sphere(self, 0.036, 0.072, from, Palette.DARK, "smooth")
	Shapes.rod(self, from, elbow, 0.02, Palette.DARK)
	Shapes.sphere(self, 0.024, 0.048, elbow, Palette.DARK, "smooth")
	Shapes.rod(self, elbow, hand, 0.02, Palette.DARK)
	Shapes.sphere(self, 0.036, 0.072, hand, Palette.YELLOW, "smooth")


func _antenna(at: Vector3) -> void:
	Shapes.rod(self, at, at + Vector3(0, 0.07, 0), 0.008, Palette.DARK)
	Shapes.sphere(self, 0.02, 0.04, at + Vector3(0, 0.08, 0), Palette.YELLOW, "smooth")


## All that was built so far becomes one piece, with its shadow.
## What it wears once it is improved, and what comes with that the second time: each one puts it on a node.
func _dress(model: String, first: Callable, second: Callable) -> void:
	_model = model
	for puts: Callable in [first, second]:
		var extra := Shapes.pivot(self)
		puts.call(extra)
		Shapes.merge(extra)
		extra.visible = false
		_extras.append(extra)


func _show_extras(times: int) -> void:
	for i in _extras.size():
		_extras[i].visible = times > i


static func band(to: Node3D, r: float, y: float, tall: float) -> void:
	Shapes.part(to, round_shape([[r - 0.02, y - tall / 2.0], [r, y - tall / 2.0 + 0.004], [r, y + tall / 2.0 - 0.004], [r - 0.02, y + tall / 2.0]]), Vector3.ZERO, ORANGE, "smooth")


func _settle() -> void:
	var still := Shapes.pivot(self)
	for piece in get_children():
		if piece != still:
			piece.reparent(still, false)
	Shapes.merge(still)
	Shapes.shadow(self, Vector2(0.4, 0.36), Vector3(0, 0.003, 0), 0.12, 0.4)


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
