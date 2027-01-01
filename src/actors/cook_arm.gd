extends RefCounted
## The pieces of a cook's arm, hanging from a joint toward -y. The same on
## friends' cooks and on the arms the local cook sees.

const Shapes = preload("res://src/art/shapes.gd")

const LEFT = preload("res://assets/hand_left.res")
const RIGHT = preload("res://assets/hand_right.res")
const LEFT_FIST = preload("res://assets/fist_left.res")
const RIGHT_FIST = preload("res://assets/fist_right.res")
const LEFT_UNDER = preload("res://assets/under_left.res")
const RIGHT_UNDER = preload("res://assets/under_right.res")
const LEFT_AROUND = preload("res://assets/around_left.res")
const RIGHT_AROUND = preload("res://assets/around_right.res")
const LEFT_PAN = preload("res://assets/pan_left.res")
const RIGHT_PAN = preload("res://assets/pan_right.res")

const WRIST := LOWER - 0.05  # elbow to wrist, where the hand turns
const ROUND := Vector3(0.039, -0.052, 0)  # from the wrist, what a closed hand goes round
const PAN := Vector3(0.034, -0.032, 0)  # from the wrist, a handle that goes ahead…
const LEAN := 0.85  # …and how it lies across the palm, as in tools/make_hands.mjs
const RIM := Vector3(0.018, -0.052, 0)  # from the wrist, the edge of a plate between the thumb and the fingers…
const FLAT := Vector2(0.95, 0.3)  # …and how the forearm goes to it: along the fingers, and up
const ACROSS := Vector3(0.2, -0.25, -1.0)  # how that lies in it, toward the thumb: under it, not through it
const BENDS := 0.3  # how far a wrist turns, at most
const TURNED := 0.6  # its back a little to the front, like an arm that hangs
const UPPER := 0.2  # shoulder to elbow
const LOWER := 0.218  # elbow to the middle of the hand
## The top of the sleeve, from the shoulder down: [radius, height].
const CAP := [Vector2(0, 0.07), Vector2(0.028, 0.063), Vector2(0.053, 0.043), Vector2(0.071, 0.01), Vector2(0.08, -0.03), Vector2(0.079, -0.08)]


## The sleeve from the shoulder to the elbow: full at the top, like a jacket's.
## `wears`: what an outfit says about its sleeves (cook_clothes.gd).
## `more`: how far it goes on past the shoulder, to where eyes do not see it any more.
static func upper(parent: Node3D, sleeve: Color, wears := {}, more := 0.0) -> void:
	_rings(parent, wears, [[0.0, 0.0745], [-0.052, 0.0805], [-0.104, 0.0785], [-0.156, 0.0725]])
	if more > 0.0:
		_rings(parent, wears, range(1, int(more / 0.052)).map(func(i): return [i * 0.052, 0.0805]))
		Shapes.cylinder(parent, 0.079, more + 0.03, Vector3(0, (more - 0.03) / 2.0, 0), sleeve, wears.get("weave", "fabric"))
	if wears.has("side"):  # two lines down the side
		for z: float in [-0.017, 0.017]:
			for x: float in [-1.0, 1.0]:
				var line := Shapes.rbox(parent, Vector3(0.006, 0.17, 0.013), Vector3(x * 0.08, -0.085, z), wears.side, 0.003, "fabric")
				line.rotation.z = x * -0.11
	Shapes.part(parent, Shapes.lathe(PackedVector2Array(CAP + [Vector2(0.073, -0.14), Vector2(0.069, -UPPER), Vector2(0.05, -UPPER - 0.045), Vector2(0, -UPPER - 0.064)]), 32), Vector3.ZERO, sleeve, wears.get("weave", "fabric"))


## From the elbow: the sleeve, its turned-up cuff, and the hand with its wrist.
## `side`: -1 = left, 1 = right. Returns its wrist.
static func lower(parent: Node3D, side: float, sleeve: Color, cuff: Color, skin: Color, wears := {}) -> Node3D:
	_rings(parent, wears, [[-0.03, 0.0695], [-0.076, 0.0665]])
	Shapes.part(parent, Shapes.lathe(PackedVector2Array([Vector2(0, 0.066), Vector2(0.045, 0.052), Vector2(0.067, 0.015), Vector2(0.069, -0.02),
		Vector2(0.065, -0.07), Vector2(0.063, -0.115), Vector2(0, -0.118)]), 32), Vector3.ZERO, sleeve, wears.get("weave", "fabric"))
	if wears.has("fur"):
		Shapes.part(parent, Shapes.lathe(PackedVector2Array([Vector2(0, -0.074), Vector2(0.066, -0.078), Vector2(0.086, -0.092), Vector2(0.093, -0.112),
			Vector2(0.086, -0.133), Vector2(0.066, -0.145), Vector2(0, -0.146)]), 60, 11, 0.03), Vector3.ZERO, cuff, "fleece")
	else:
		Shapes.part(parent, Shapes.lathe(PackedVector2Array([Vector2(0, -0.09), Vector2(0.066, -0.092), Vector2(0.074, -0.1), Vector2(0.075, -0.122),
			Vector2(0.072, -0.132), Vector2(0.066, -0.137), Vector2(0.059, -0.135), Vector2(0.056, -0.128), Vector2(0.055, -0.112), Vector2(0, -0.11)]), 32), Vector3.ZERO, cuff, wears.get("weave", "fabric"))
	# The wrist itself does not turn: the hand does, around a ball at its end (tools/round_wrists.gd).
	Shapes.cylinder(parent, 0.0435, WRIST - 0.1, Vector3(0, -(WRIST + 0.1) / 2.0, 0), skin).set_meta("hand", true)
	return hand(parent, side, skin)


## Stripes around a sleeve: [height, radius] of each.
static func _rings(parent: Node3D, wears: Dictionary, places: Array) -> void:
	if wears.has("one_ring"):  # above the elbow only
		places = places.slice(2, 3)
	for at: Array in places if wears.has("rings") else []:
		Shapes.part(parent, Shapes.lathe(PackedVector2Array([Vector2(at[1] - 0.012, at[0] + 0.01), Vector2(at[1] - 0.0005, at[0] + 0.01),
			Vector2(at[1], at[0]), Vector2(at[1] - 0.0005, at[0] - 0.01), Vector2(at[1] - 0.012, at[0] - 0.01)]), 32), Vector3.ZERO, wears.rings, "fabric")


## Open, closed around something, and under a plate with the thumb over it: only one of them shows. It turns at the wrist. Made by tools/make_hands.mjs.
static func hand(parent: Node3D, side: float, skin: Color) -> Node3D:
	var wrist := Shapes.pivot(parent, Vector3(0, -WRIST, 0))
	for mesh: Mesh in [LEFT, LEFT_FIST, LEFT_UNDER] if side < 0.0 else [RIGHT, RIGHT_FIST, RIGHT_UNDER]:
		Shapes.part(wrist, mesh, Vector3(0, WRIST - LOWER, 0), skin).set_meta("hand", true)
	rest(wrist, side)
	return wrist


## Open, as it hangs.
static func rest(wrist: Node3D, side: float) -> void:
	wrist.rotation = Vector3(0, side * TURNED, 0)
	close(wrist, false)


static func close(wrist: Node3D, closed: bool) -> void:
	wrist.get_child(0).visible = not closed
	wrist.get_child(1).visible = closed
	wrist.get_child(2).visible = false


## `round`: its fingers follow the curve of a dish.
static func pinch(wrist: Node3D, side: float, round: bool) -> void:
	wrist.get_child(2).mesh = (LEFT_AROUND if side < 0.0 else RIGHT_AROUND) if round else (LEFT_UNDER if side < 0.0 else RIGHT_UNDER)
	for i in 3:
		wrist.get_child(i).visible = i == 2


## Closed on a handle that goes ahead, the thumb along it; or else around a bar.
static func on_handle(wrist: Node3D, side: float, ahead: bool) -> void:
	wrist.get_child(1).mesh = (LEFT_PAN if side < 0.0 else RIGHT_PAN) if ahead else (LEFT_FIST if side < 0.0 else RIGHT_FIST)


## How a wrist turns on a handle that goes `ahead`, its thumb on the `top`.
static func along(forearm: Basis, ahead: Vector3, top: Vector3) -> Quaternion:
	top = (top - ahead * top.dot(ahead)).normalized()
	return (forearm.inverse() * Basis(ahead.cross(top), top * cos(LEAN) - ahead * sin(LEAN), -ahead * cos(LEAN) - top * sin(LEAN))).orthonormalized().get_rotation_quaternion()


## How a wrist turns under a plate. `forearm`: how it is turned, `fingers`: where they point, `up`: over the plate.
static func palm_up(forearm: Basis, fingers: Vector3, up: Vector3, side: float) -> Quaternion:
	var thumb := fingers.cross(up) * side
	return (forearm.inverse() * Basis(-up * side, -fingers, -thumb)).orthonormalized().get_rotation_quaternion()


## How a wrist turns to hold something that lies along `thumb`, the side where the thumb is.
## `forearm`: how it is turned, `inward`: toward the other hand; all seen from the same place.
static func grasp(forearm: Basis, thumb: Vector3, inward: Vector3, side: float, back := Vector3.ZERO, bends := BENDS) -> Quaternion:
	var out := back if back != Vector3.ZERO else -forearm.y + Vector3.DOWN * 0.4 + inward * 0.35  # where the back of the hand goes
	out = (out - thumb * out.dot(thumb)).normalized()
	var hanging := Quaternion(Vector3.UP, side * TURNED)
	if out == Vector3.ZERO:
		return hanging
	var there := (forearm.inverse() * Basis(out.cross(thumb), -out, -thumb)).orthonormalized().get_rotation_quaternion()
	there *= Quaternion((ACROSS * Vector3(-side, 1, 1)).normalized(), Vector3.FORWARD)
	var rolled := Quaternion(0, there.y, 0, there.w)  # along the forearm, as much as needed; aside, only a little
	rolled = rolled.normalized() if rolled.length() > 0.01 else hanging
	var bent := there * rolled.inverse()
	return Quaternion.IDENTITY.slerp(bent, minf(1.0, bends / maxf(0.01, bent.get_angle() if bent.w >= 0.0 else TAU - bent.get_angle()))) * rolled


## What the closed hand goes round, from the elbow.
static func inside(turned: Quaternion, side: float, held := ROUND) -> Vector3:
	return Vector3(0, -WRIST, 0) + turned * (held * Vector3(-side, 1, 1))
