extends "res://src/playground/toy.gd"
## A scooter. A cook rides it wherever they can walk, and it stays where they get off.

const FASTEST := 10.5
const GETS_GOING := 9.0
const SLOWS := 2.2  # when nobody pushes on…
const BRAKES := 14.0  # …and when they brake
const TURNS_WITH := 9.0  # how quickly it goes where they look
const HIGH_UP := 0.13  # its deck
const COLORS := [Palette.RED, Palette.BLUE, Palette.YELLOW]
const HIGH := 0.68  # the handlebar, under the chin
const BAR := -0.36
const FROM_EYES := Vector3(1.25, 1.6, 1.55)  # how much bigger for who rides it: their eyes are higher than those of the small cooks others see
## What it takes of room around who rides it: [radius, from, to (heights), ahead]. Its front, up to the handlebar, and its back wheel.
const ROOM := [[0.26, 0.2, 1.1, 0.6], [0.14, 0.12, 0.42, -0.5]]
const BEHIND := -0.07  # the middle of it, from the cook
const FOLLOWS := 18.0

var _place := Vector3.ZERO
var _yaw := 0.0
var _stem: Node3D  # and its handlebar
var _home := Transform3D.IDENTITY


func _init() -> void:
	rolls = true
	lifts = HIGH_UP


func _ready() -> void:
	_home = transform
	super()


func reset() -> void:
	_place = _home.origin
	_yaw = _home.basis.get_euler().y
	transform = _home
	super()


func snapshot() -> Array:
	return super() + [_place, _yaw]


func apply_snapshot(data: Array) -> void:
	super(data)
	_place = data[5]
	_yaw = data[6]


func _build_toy(on: Node3D) -> void:
	var color: Color = COLORS[int(kind.right(1)) % COLORS.size()]
	Shapes.shadow(on, Vector2(0.18, 0.8), Vector3(0, 0.03, 0), 0.1)
	for z: float in [-0.4, 0.4]:
		var wheel := Shapes.pivot(on, Vector3(0, 0.085, z))
		Shapes.cylinder(wheel, 0.085, 0.045, Vector3.ZERO, Palette.DARK, "smooth").rotation.z = PI / 2.0
		Shapes.cylinder(wheel, 0.045, 0.05, Vector3.ZERO, Palette.CHINA, "smooth").rotation.z = PI / 2.0
	Shapes.rbox(on, Vector3(0.2, 0.03, 0.66), Vector3(0, 0.115, 0.04), color, 0.012, "smooth")
	_stem = Shapes.pivot(on)
	Shapes.rod(_stem, Vector3(0, 0.1, -0.4), Vector3(0, HIGH, BAR), 0.022, color)
	Shapes.rod(_stem, Vector3(-0.2, HIGH, BAR), Vector3(0.2, HIGH, BAR), 0.017, Palette.STEEL)
	for x: float in [-0.17, 0.17]:
		Shapes.rod(_stem, Vector3(x - 0.05, HIGH, BAR), Vector3(x + 0.05, HIGH, BAR), 0.025, Palette.DARK)


func refresh() -> void:
	super()
	collision_layer = 1 if riders.is_empty() else 0


## Every game rolls it under the cook it sees on it; only its last place is shared.
func _process(delta: float) -> void:
	var cook: Node3D = game.network.players.get(riders[0]) if not riders.is_empty() else null
	collision_layer = 1 if cook == null else 0
	look.scale = FROM_EYES if cook != null and cook.is_local else Vector3.ONE  # all of it, or its front would come off
	if cook == null:
		var near := 1.0 - exp(-FOLLOWS * delta)
		position = position.lerp(_place, near)
		rotation.y = lerp_angle(rotation.y, _yaw, near)
		return
	position = cook.seen() + cook.basis.z * BEHIND + Vector3(0, top, 0)
	rotation.y = cook.rotation.y
	if game.network.is_host():
		_place = Vector3(position.x, _home.origin.y, position.z)
		_yaw = rotation.y


## On the side where there is room.
func way_off(cook: Node3D) -> Vector3:
	for side: float in [0.45, -0.45]:
		if not cook.test_move(cook.global_transform, cook.basis.x * side):
			return cook.position + cook.basis.x * side
	return cook.position


## Solid in front and behind, for the cook of this game while they ride one: it stops at furniture and walls.
static func bumpers() -> Array:
	return ROOM.map(func(room):
		var it := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = room[0]
		shape.height = room[2] - room[1]
		it.shape = shape
		it.position = Vector3(0, (room[1] + room[2]) / 2.0, -room[3])
		it.disabled = true
		return it)


## The speed of the cook of this game on it, from the one they have.
static func speed(now: Vector3, ahead: Vector3, way: Vector2, delta: float) -> Vector3:
	var flat := Vector3(now.x, 0, now.z)
	var was := flat.dot(ahead)
	var fast := was
	if way.y < -0.1:
		fast = move_toward(fast, FASTEST, GETS_GOING * delta)
	elif way.y > 0.1:
		fast = move_toward(fast, -1.5, BRAKES * delta)
	else:
		fast = move_toward(fast, 0.0, SLOWS * delta)
	return flat.lerp(ahead * was, 1.0 - exp(-TURNS_WITH * delta)) + ahead * (fast - was)


func pose_at(_place_of_theirs: Vector3) -> int:
	return ROLLING


func facing(_cook: Node3D) -> Variant:
	return Quaternion(Vector3.UP, rotation.y)


func grips(_cook: Node3D) -> Array:
	return [_stem.to_global(Vector3(-0.17, HIGH, BAR)), _stem.to_global(Vector3(0.17, HIGH, BAR))]
