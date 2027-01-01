extends Node3D
## A hamster that can sit up and stand: its back feet stay on the floor, its body turns around its hips, and its
## front legs reach for where its paws are. Its body and head are one skin, which bends at the neck. It looks towards +z.

const Shapes = preload("res://src/art/shapes.gd")

const FUR := Color(0.93, 0.66, 0.36)
const WHITE := Color(1.0, 0.95, 0.86)
const PINK := Color(0.98, 0.7, 0.66)
const HIPS := Vector3(0, 0.046, -0.03)
const NECK := Vector3(0, 0.016, 0.056)  # from the hips
const SHOULDER := Vector3(0.03, -0.014, 0.046)
const WALKS := Vector3(0.024, 0.008, 0.036)  # where a front paw is on the floor
const ARM := 0.026  # how thick
const SEED := Vector3(0, -0.022, 0.05)  # from the neck

var _body: Node3D
var _head: Node3D
var _bones: Skeleton3D
static var _skin: ArrayMesh
var _seed: Node3D
var _arms: Array[Node3D] = []
var _paws: Array[Node3D] = []
var _feet: Array[Node3D] = []


func _init() -> void:
	for x: float in [-1.0, 1.0]:
		_feet.append(_egg(self, Vector3(0.024, 0.014, 0.038), Vector3(x * 0.032, 0.007, 0), PINK))
	_body = Shapes.pivot(self, HIPS)
	_build_skin()
	_egg(_body, Vector3(0.086, 0.074, 0.118), Vector3(0, -0.0125, 0.026), WHITE, Vector3.ZERO, "smooth")
	_egg(_body, Vector3(0.016, 0.016, 0.018), Vector3(0, -0.012, -0.052), PINK)
	_head = Shapes.pivot(_body, NECK)
	_egg(_head, Vector3(0.02, 0.05, 0.03), Vector3(0, 0.029, 0.0385), WHITE, Vector3(-0.55, 0, 0), "smooth")
	for x: float in [-1.0, 1.0]:
		_egg(_head, Vector3(0.05, 0.042, 0.046), Vector3(x * 0.024, -0.002, 0.034), WHITE, Vector3.ZERO, "smooth")
		_egg(_head, Vector3(0.034, 0.034, 0.014), Vector3(x * 0.035, 0.048, 0.008), FUR.darkened(0.12), Vector3(-0.15, x * 0.3, x * -0.5), "smooth")
		_egg(_head, Vector3(0.022, 0.022, 0.01), Vector3(x * 0.0355, 0.048, 0.0125), PINK, Vector3(-0.15, x * 0.3, x * -0.5))
		Shapes.sphere(_head, 0.0082, 0.0164, Vector3(x * 0.027, 0.0215, 0.0415), Color(0.14, 0.1, 0.12))
		Shapes.sphere(_head, 0.0026, 0.0052, Vector3(x * 0.027 + 0.0025, 0.025, 0.0485), Color.WHITE)
		_arms.append(_egg(_body, Vector3.ONE * ARM, Vector3.ZERO, FUR, Vector3.ZERO, "smooth"))
		_paws.append(_egg(_body, Vector3(0.016, 0.013, 0.02), Vector3.ZERO, PINK))
	_egg(_head, Vector3(0.012, 0.009, 0.009), Vector3(0, 0.008, 0.0585), PINK.darkened(0.15))
	_seed = _egg(_head, Vector3(0.016, 0.024, 0.011), SEED, Color(0.55, 0.4, 0.25), Vector3(0.1, 0, 0.25))
	pose(0.0, [WALKS, WALKS])


## `up`: how far its body is raised, in radians. `reach`: where its left and right paws are, `x` always positive.
## `nods` and `looks`: its head, down and to the side.
func pose(up: float, reach: Array, nods := 0.0, looks := 0.0) -> void:
	_body.rotation.x = -up
	_head.rotation = Vector3(up * 0.85 + nods, looks, 0)
	_bones.set_bone_pose_rotation(1, _head.quaternion)
	for i in 2:
		var side := i * 2.0 - 1.0
		var from := SHOULDER * Vector3(side, 1, 1)
		var to: Vector3 = _body.transform.affine_inverse() * (reach[i] * Vector3(side, 1, 1))
		var way := to - from
		_arms[i].transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())) * Basis.from_scale(Vector3(ARM, way.length() + 0.014, ARM)), (from + to) / 2.0)
		_paws[i].position = to


func _build_skin() -> void:
	_bones = Skeleton3D.new()
	_body.add_child(_bones)
	for it: Array in [["body", Vector3.ZERO], ["head", NECK]]:
		var bone := _bones.add_bone(it[0])
		_bones.set_bone_rest(bone, Transform3D(Basis.IDENTITY, it[1]))
		_bones.reset_bone_pose(bone)
	if _skin == null:
		_skin = _make_skin()
	var fur := Shapes.part(_bones, _skin, Vector3.ZERO, FUR, "smooth")
	fur.skin = _bones.create_skin_from_rest_transforms()
	fur.skeleton = NodePath("..")


## Rings from its bottom to its nose.
static func _make_skin() -> ArrayMesh:
	const RINGS := 36
	const ROUND := 32
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in RINGS + 1:
		var along := -cos(PI * i / RINGS)
		var z := 0.03 + along * 0.084
		var to_head := smoothstep(-0.01, 0.085, z)
		var thin := sqrt(maxf(0.0, 1.0 - pow(absf(along), 2.5)))
		var wide := lerpf(0.06, 0.053, to_head) * thin
		var high := lerpf(0.05, 0.049, to_head) * thin
		var turns := smoothstep(0.015, 0.07, z)  # how much it follows the head
		for k in ROUND + 1:
			var a := TAU * k / ROUND
			st.set_uv(Vector2(float(k) / ROUND, float(i) / RINGS))
			st.set_bones(PackedInt32Array([0, 1, 0, 0]))
			st.set_weights(PackedFloat32Array([1.0 - turns, turns, 0.0, 0.0]))
			st.add_vertex(Vector3(cos(a) * wide, 0.026 * to_head + sin(a) * high, z))
	for i in RINGS:
		for k in ROUND:
			var at := i * (ROUND + 1) + k
			for v: int in [0, ROUND + 1, 1, 1, ROUND + 1, ROUND + 2]:
				st.add_index(at + v)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


func step(i: int, by: float) -> void:
	_feet[i].position.z = by


func eat(does: bool) -> void:
	_seed.visible = does


## Where the paws hold what it eats.
func mouth() -> Vector3:
	return _body.transform * (_head.transform * (SEED + Vector3(0.012, -0.002, -0.002)))


static func _egg(to: Node3D, size: Vector3, pos: Vector3, color: Color, turn := Vector3.ZERO, surface := "smooth") -> MeshInstance3D:
	var it := Shapes.sphere(to, 0.5, 1.0, pos, color, surface)
	it.scale = size
	it.rotation = turn
	return it
