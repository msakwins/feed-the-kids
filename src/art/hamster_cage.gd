extends Node3D
## The hamsters' cage, on its cupboard: two boxes of straw joined by a tube. `build` makes all that stays still;
## the node itself is the wheel, which turns under the one who runs in it, and the one who lives upstairs.

const Shapes = preload("res://src/art/shapes.gd")
const Hamster = preload("res://src/art/hamster.gd")

const CREAM := Color(0.97, 0.93, 0.85)
const YEL := Color(0.99, 0.78, 0.2)
const BLU := Color(0.16, 0.5, 0.8)
const OAK := Color(0.87, 0.68, 0.45)
const CHROME := Color(0.86, 0.87, 0.88)
const RED := Color(0.93, 0.36, 0.2)
const TOP := 0.624  # of the cupboard
const WHEEL := Vector3(-0.375, TOP + 0.215, 0)
const UPSTAIRS := Vector3(0.36, TOP + 0.335, -0.06)
const NEAR := 0.03  # how far the other one walks to the glass…
const AT_GLASS := 0.075  # …and where it is once it stands
const GLASS := 0.497  # where its paws touch it
const ROUND := 15.0  # seconds: what the other one does, again and again
const SPEED := 2.6  # turns of the wheel, in radians each second

var _wheel: Node3D
var _runner: Hamster
var _other: Hamster  # upstairs: it nibbles a seed, looks around, then stands up and scratches the glass
var _clock := 0.0


func _ready() -> void:
	_wheel = Shapes.pivot(self, WHEEL)
	wheel(_wheel, 0.108, YEL)
	_runner = Hamster.new()
	_runner.rotation.y = PI / 2.0
	_runner.scale = Vector3.ONE * 0.95
	_runner.eat(false)
	add_child(_runner)
	_other = Hamster.new()
	add_child(_other)


func _process(delta: float) -> void:
	_clock += delta
	_wheel.rotation.z = -_clock * SPEED
	_runner.position = WHEEL + Vector3(0, -0.1 + 0.004 * absf(sin(_clock * 9.0)), 0.012)
	_runner.rotation.z = 0.05 * sin(_clock * 9.0)
	_runner.pose(0.0, [_step(_clock * 18.0), _step(_clock * 18.0 + PI)])
	for i in 2:
		_runner.step(i, 0.014 * sin(_clock * 18.0 + PI * (1 - i)))
	_live_upstairs(fmod(_clock, ROUND))


static func _step(phase: float) -> Vector3:
	return Hamster.WALKS + Vector3(0, 0.008 * maxf(0.0, cos(phase)), 0.016 * sin(phase))


## First it eats, sitting up; then it looks left and right; then it goes to the glass, stands up and scratches it.
func _live_upstairs(t: float) -> void:
	var eats := _between(t, 0.0, 5.0)
	var looks := _between(t, 5.6, 8.4)
	var there := _between(t, 8.8, 13.8)
	var stands := _between(t, 9.6, 13.0)
	var walks := there > 0.0 and there < 1.0
	_other.rotation.y = lerpf(-0.25, PI / 2.0, there)
	_other.position = UPSTAIRS + Vector3(lerpf(NEAR * there, AT_GLASS, stands), 0, 0)
	_other.eat(eats > 0.5)
	var paws := []
	for i in 2:
		var at: Vector3 = _step(_clock * 16.0 + PI * i) if walks else Hamster.WALKS
		at = at.lerp(_other.mouth(), eats)
		# one paw after the other, down the glass
		paws.append(at.lerp(Vector3(0.022, 0.104 + 0.013 * sin(_clock * 15.0 + PI * i), GLASS - UPSTAIRS.x - AT_GLASS), stands))
	_other.pose(0.75 * eats + 1.15 * stands, paws, 0.05 * eats * sin(_clock * 16.0), 0.5 * sin((t - 5.6) * 2.2) * looks)


## 0, then 1 from `from` to `to`.
static func _between(t: float, from: float, to: float) -> float:
	return smoothstep(from, from + 0.6, t) * (1.0 - smoothstep(to, to + 0.6, t))


static func build(to: Node3D) -> void:
	const W := 1.12
	const D := 0.46
	const H := TOP - 0.004
	Shapes.rbox(to, v(W - 0.06, 0.07, D - 0.05), v(0, 0.035, -0.01), OAK.darkened(0.25), 0.012, "wood")
	Shapes.rbox(to, v(W, H - 0.1, D), v(0, 0.06 + (H - 0.1) / 2.0, 0), OAK, 0.028, "wood")
	Shapes.rbox(to, v(W + 0.05, 0.05, D + 0.05), v(0, H - 0.02, 0), OAK.lightened(0.12), 0.024, "wood")
	for x: float in [-1.0, 1.0]:
		Shapes.rbox(to, v(W / 2.0 - 0.055, H - 0.18, 0.03), v(x * (W / 4.0 - 0.008), 0.31, D / 2.0), OAK.lightened(0.14), 0.014, "wood")
		Shapes.rbox(to, v(W / 2.0 - 0.17, H - 0.29, 0.02), v(x * (W / 4.0 - 0.008), 0.31, D / 2.0 + 0.012), OAK.lightened(0.05), 0.009, "wood")
		turned(to, [Vector2(0, 0.03), Vector2(0.018, 0.028), Vector2(0.023, 0.018), Vector2(0.012, 0.006), Vector2(0.012, 0.0), Vector2(0, 0.0)], v(x * 0.045, 0.38, D / 2.0 + 0.014), BLU).rotation.x = PI / 2.0
	var top := Shapes.pivot(to, v(0, H + 0.004, 0))
	for it: Array in [[-0.235, 0.56, 0.31], [0.345, 0.32, 0.53]]:  # where, how wide, how high
		var box := Shapes.pivot(top, v(it[0], 0, 0))
		Shapes.rbox(box, v(it[1] + 0.03, 0.085, 0.4), v(0, 0.045, 0), BLU, 0.034, "smooth")
		straw(box, Vector2(it[1] / 2.0 - 0.015, 0.175), 0.075)
		clear(box, v(it[1], it[2] - 0.085, 0.37), v(0, 0.085 + (it[2] - 0.085) / 2.0, 0))
		Shapes.rbox(box, v(it[1] + 0.03, 0.036, 0.4), v(0, it[2] + 0.012, 0), BLU, 0.017, "smooth")
	for i in 5:  # air
		Shapes.rbox(top, v(0.11, 0.006, 0.014), v(-0.4, 0.341, -0.08 + i * 0.04), BLU.darkened(0.3), 0.003)
	# the tube, from the roof of the low one into the side of the high one
	var path := [v(-0.12, 0.325, 0)]
	for i in 15:
		var a := PI / 2.0 * i / 14.0
		path.append(v(-0.01 - cos(a) * 0.11, 0.345 + sin(a) * 0.11, 0))
	path.append(v(0.186, 0.455, 0))
	pipe(top, path, 0.058, Color(0.99, 0.78, 0.2, 0.5))
	for it: Array in [[v(-0.12, 0.338, 0), Vector3.UP], [path[8], v(0.7, 0.7, 0)], [v(0.0, 0.455, 0), Vector3.RIGHT], [v(0.09, 0.455, 0), Vector3.RIGHT], [v(0.18, 0.455, 0), Vector3.RIGHT]]:
		Shapes.ring(top, 0.054, 0.069, it[0], YEL).quaternion = Quaternion(Vector3.UP, it[1].normalized())
	# a lookout on the roof
	var dome := []
	for i in 13:
		var a := PI / 2.0 * i / 12.0
		dome.append(Vector2(sin(a) * 0.105, cos(a) * 0.105))
	Shapes.part(top, Shapes.turned(dome), v(0.345, 0.56, 0), Color(0.99, 0.78, 0.2, 0.45), "smooth")
	Shapes.ring(top, 0.098, 0.118, v(0.345, 0.562, 0), YEL)
	# low: the wheel, someone running in it, the bowl and the house
	_wheel_feet(top)
	house(top, v(-0.075, 0.1, -0.075), CREAM.lightened(0.2), RED, -0.25)
	dish(top, v(-0.19, 0.103, 0.115), RED)
	# high: a floor, its ladder, the bottle
	Shapes.rbox(top, v(0.3, 0.018, 0.2), v(0.345, 0.325, -0.075), CREAM, 0.007, "smooth")
	for x: float in [0.215, 0.285]:
		Shapes.rod(top, v(x, 0.098, 0.13), v(x, 0.335, 0.025), 0.007, OAK)
	for i in 6:
		Shapes.rod(top, v(0.215, 0.125 + i * 0.036, 0.118 - i * 0.016), v(0.285, 0.125 + i * 0.036, 0.118 - i * 0.016), 0.006, OAK.lightened(0.15))
	bottle(top, v(0.538, 0.27, 0.07))
	Shapes.rod(top, v(0.535, 0.17, 0.05), v(0.47, 0.15, 0.05), 0.0055, CHROME)
	Shapes.ring(top, 0.026, 0.034, v(0.538, 0.29, 0.07), YEL)


static func _wheel_feet(top: Node3D) -> void:
	for x: float in [-1.0, 1.0]:
		Shapes.rod(top, v(-0.375, 0.215, -0.045), v(-0.375 + x * 0.067, 0.089, -0.045), 0.006, YEL.darkened(0.15))


static func wheel(w: Node3D, r: float, color: Color) -> void:
	for z: float in [-0.03, 0.03]:
		Shapes.ring(w, r - 0.007, r + 0.007, Vector3(0, 0, z), color).rotation.x = PI / 2.0
	for i in 28:
		var a := i * TAU / 28.0
		Shapes.rod(w, Vector3(cos(a) * r, sin(a) * r, -0.03), Vector3(cos(a) * r, sin(a) * r, 0.03), 0.003, color.lightened(0.25))
	for i in 3:
		var a := i * PI / 3.0
		Shapes.rod(w, Vector3(cos(a) * r, sin(a) * r, -0.032), Vector3(-cos(a) * r, -sin(a) * r, -0.032), 0.0045, color)
	Shapes.cylinder(w, 0.014, 0.02, Vector3(0, 0, -0.032), color).rotation.x = PI / 2.0


static func straw(to: Node3D, half: Vector2, y: float) -> void:
	Shapes.rbox(to, Vector3(half.x * 2.0, 0.05, half.y * 2.0), Vector3(0, y, 0), Color(0.93, 0.8, 0.55), 0.02, "fabric")
	for i in 60:
		var it := Shapes.rbox(to, Vector3(0.03, 0.004, 0.007), Vector3(half.x * 0.92 * sin(i * 2.4), y + 0.027, half.y * 0.88 * cos(i * 3.7)), Color(0.96, 0.86, 0.62) if i % 2 else Color(0.86, 0.7, 0.44), 0.0015)
		it.rotation.y = i * 1.7


static func house(to: Node3D, at: Vector3, color: Color, roof: Color, turn := 0.0) -> void:
	var h := Shapes.pivot(to, at)
	h.rotation.y = turn
	Shapes.rbox(h, Vector3(0.17, 0.11, 0.13), Vector3(0, 0.055, 0), color, 0.012, "smooth")
	for x: float in [-1.0, 1.0]:
		Shapes.rbox(h, Vector3(0.13, 0.016, 0.16), Vector3(x * 0.047, 0.14, 0), roof, 0.006, "smooth").rotation.z = -x * 0.62
	Shapes.rbox(h, Vector3(0.1, 0.06, 0.12), Vector3(0, 0.115, 0), color, 0.02, "smooth").rotation.z = PI / 4.0
	egg(h, Vector3(0.075, 0.08, 0.012), Vector3(0, 0.047, 0.066), Color(0.3, 0.2, 0.17))


static func bottle(to: Node3D, at: Vector3) -> void:
	Shapes.cylinder(to, 0.026, 0.11, at, Color(0.55, 0.82, 0.96, 0.55))
	Shapes.cylinder(to, 0.028, 0.022, at + Vector3(0, 0.062, 0), BLU)
	Shapes.cylinder(to, 0.02, 0.016, at - Vector3(0, 0.062, 0), BLU)
	Shapes.rod(to, at - Vector3(0, 0.07, 0), at + Vector3(0, -0.105, -0.022), 0.0045, CHROME)


static func dish(to: Node3D, at: Vector3, color: Color) -> void:
	turned(to, [Vector2(0, 0.012), Vector2(0.03, 0.013), Vector2(0.039, 0.026), Vector2(0.044, 0.024), Vector2(0.046, 0.0), Vector2(0, 0.0)], at, color)
	for i in 14:
		egg(to, Vector3(0.012, 0.009, 0.017), at + Vector3(0.024 * sin(i * 2.4) * sqrt(i / 14.0), 0.02 + 0.004 * (i % 2), 0.024 * cos(i * 2.4) * sqrt(i / 14.0)), Color(0.55, 0.4, 0.25) if i % 3 else Color(0.95, 0.85, 0.6), Vector3(0, i * 1.1, 0))


static func egg(to: Node3D, size: Vector3, pos: Vector3, color: Color, turn := Vector3.ZERO, surface := "smooth") -> MeshInstance3D:
	var it := Shapes.sphere(to, 0.5, 1.0, pos, color, surface)
	it.scale = size
	it.rotation = turn
	return it


static func turned(to: Node3D, points: Array, pos: Vector3, color: Color, surface := "smooth") -> MeshInstance3D:
	return Shapes.part(to, Shapes.turned(points), pos, color, surface)


static func clear(to: Node3D, size: Vector3, at: Vector3) -> void:  # four panes, and their corners
	for x: float in [-1.0, 1.0]:
		Shapes.rbox(to, v(0.006, size.y, size.z), at + v(x * size.x / 2.0, 0, 0), Color(0.78, 0.92, 0.98, 0.2), 0.002)
		for z: float in [-1.0, 1.0]:
			Shapes.rod(to, at + v(x * size.x / 2.0, -size.y / 2.0, z * size.z / 2.0), at + v(x * size.x / 2.0, size.y / 2.0, z * size.z / 2.0), 0.0085, BLU)
	for z: float in [-1.0, 1.0]:
		Shapes.rbox(to, v(size.x, size.y, 0.006), at + v(0, 0, z * size.z / 2.0), Color(0.78, 0.92, 0.98, 0.14), 0.002)


static func pipe(to: Node3D, path: Array, r: float, color: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in path.size():
		var way: Vector3 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var side := Vector3(-way.y, way.x, 0)
		for k in 25:
			var n := side * cos(TAU * k / 24.0) + Vector3.BACK * sin(TAU * k / 24.0)
			st.set_normal(n)
			st.add_vertex(path[i] + n * r)
	for i in path.size() - 1:
		for k in 24:
			for v: int in [0, 25, 1, 1, 25, 26]:
				st.add_index(i * 25 + k + v)
	var it := MeshInstance3D.new()
	it.mesh = st.commit()
	var look := StandardMaterial3D.new()
	look.albedo_color = color
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.roughness = 0.9
	it.material_override = look
	to.add_child(it)


static func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)
