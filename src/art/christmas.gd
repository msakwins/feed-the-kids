extends RefCounted
## The pieces of the Christmas decor: garlands of fir with lamps and bows, wreaths, trees and gifts.

const Shapes = preload("res://src/art/shapes.gd")
const Materials = preload("res://src/art/materials.gd")

const FIR := Color(0.2, 0.44, 0.31)
const OAK := Color(0.84, 0.65, 0.44)
const GOLD := Color(0.95, 0.72, 0.22)
const RED := Color(0.86, 0.36, 0.28)
const RIBBON := Color(0.8, 0.23, 0.2)
const IVORY := Color(0.94, 0.9, 0.82)
const BLUE := Color(0.3, 0.53, 0.8)
const BERRY := Color(0.82, 0.2, 0.18)
const PAPER := Color(0.97, 0.98, 1.0)
const LAMPS := [Color(0.92, 0.3, 0.25), Color(1.0, 0.78, 0.3), Color(0.35, 0.6, 0.95), Color(0.45, 0.8, 0.5)]
const TREE_LAMPS := [Color(1, 0.84, 0.48), Color(1, 0.5, 0.4), Color(0.5, 0.75, 1)]
const BAUBLES := [Color(0.85, 0.25, 0.22), GOLD, BLUE, Color(0.95, 0.91, 0.83)]
const WAVE := 1.7  # metres between two bows
const PER_WAVE := 10  # lamps

static var _glow: StandardMaterial3D
static var _lamps := {}


## From one point to the other, sagging between its bows. `into`: the side of the room.
static func garland(to: Node3D, a: Vector3, b: Vector3, into: Vector3, sag := 0.2) -> void:
	var waves := maxi(1, roundi(a.distance_to(b) / WAVE))
	var path := PackedVector3Array()
	for i in waves * PER_WAVE + 1:
		path.append(a.lerp(b, i / float(waves * PER_WAVE)) - Vector3(0, sag * sin(fmod(i / float(PER_WAVE), 1.0) * PI), 0))
	_needles(to, path, 0.085, FIR, waves, 24)
	var lights := []
	for i in path.size():
		var at := path[i] + into * 0.075 - Vector3(0, 0.035, 0)
		var color: Color = LAMPS[i % LAMPS.size()]
		Shapes.sphere(to, 0.027, 0.066, at, color).material_override = _lamp(color.lightened(0.15), 1.1)
		lights.append([at + into * 0.03, color, 0.26])
		if i % PER_WAVE == 0:
			_bow(to, path[i] + into * 0.09, atan2(into.x, into.z), 0.95, RIBBON)
	_halos(to, lights)


## Looks at +z.
static func wreath(to: Node3D, r: float) -> void:
	var path := PackedVector3Array()
	for i in 33:
		path.append(_around(i / 32.0, r, 0.05))
	_needles(to, path, r * 0.42, FIR, 9, 30)
	for i in 9:
		var at := _around(i / 9.0 + 0.056, r, 0.11)
		if i % 3 == 0:
			Shapes.sphere(to, r * 0.12, r * 0.24, at, GOLD, "enamel")
			continue
		for k in 3:
			Shapes.sphere(to, r * 0.065, r * 0.13, at + _around(k / 3.0, r * 0.08, 0.0), BERRY, "smooth")
	_bow(to, Vector3(0, -r, 0.12), 0.0, r * 4.6, RIBBON)


static func _around(share: float, r: float, z: float) -> Vector3:
	return Vector3(cos(share * TAU) * r, sin(share * TAU) * r, z)


## `h`: how tall, without its star.
static func tree(to: Node3D, h: float) -> void:
	var pot := h * 0.115
	_turned(to, [Vector2(0, pot * 1.35), Vector2(pot * 1.02, pot * 1.35), Vector2(pot * 1.1, pot * 1.45), Vector2(pot * 1.18, pot * 1.38), Vector2(pot * 0.92, 0.01), Vector2(0, 0)], Color(0.8, 0.62, 0.42))
	Shapes.cylinder(to, h * 0.028, h * 0.2, Vector3(0, h * 0.2, 0), OAK.darkened(0.45))
	_turned(to, [Vector2(0, h), Vector2(h * 0.2, h * 0.24), Vector2(0, h * 0.24)], FIR.darkened(0.22))  # so that nothing shows through
	var tips := _branches(to, h)
	var lights := []
	for i in tips.size():
		var tip: Vector3 = tips[i]
		if i % 3 == 0:
			var at := tip - Vector3(0, h * 0.032, 0)
			Shapes.sphere(to, h * 0.024, h * 0.048, at, BAUBLES[i / 3 % BAUBLES.size()], "enamel")
			Shapes.cylinder(to, h * 0.007, h * 0.012, at + Vector3(0, h * 0.027, 0), GOLD, "enamel")
			continue
		var color: Color = TREE_LAMPS[i % 3]
		Shapes.sphere(to, h * 0.009, h * 0.02, tip * Vector3(0.95, 1, 0.95) + Vector3(0, h * 0.008, 0), color).material_override = _lamp(color, 1.3)
		lights.append([tip, color, h * 0.1])
	var top := Vector3(0, h * 1.03, 0)
	var points := PackedVector2Array()
	for i in 10:
		var a := PI / 2.0 + i * PI / 5.0
		points.append(Vector2(cos(a), sin(a)) * h * (0.075 if i % 2 == 0 else 0.036))
	for yaw: float in [0.6, 0.6 + PI / 2.0]:
		Shapes.part(to, Shapes.slab("star%.2f" % h, points, h * 0.03, h * 0.012), top, GOLD, "enamel").rotation.y = yaw
	_halos(to, lights + [[top, TREE_LAMPS[0], h * 0.3]])


## In rings, shorter toward the top. Returns their tips.
static func _branches(to: Node3D, h: float) -> Array:
	const RINGS := 9
	const BENDS := 4
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var tips := []
	for level in RINGS:
		var y := h * (0.24 + 0.74 * level / RINGS)
		var wide := h * 0.36 * pow(1.0 - level / 9.4, 0.9)
		var count := maxi(5, 15 - level)
		for k in count:
			var a := (k + 0.5 * (level % 2)) * TAU / count + rng.randf_range(-0.07, 0.07)
			var long := wide * rng.randf_range(0.92, 1.06)
			var path := PackedVector3Array()
			for bend in BENDS + 1:
				var out := bend / float(BENDS)
				path.append(Vector3(cos(a) * long * out, y + h * (0.05 - 0.075 * out + 0.03 * out * out), sin(a) * long * out))
			_needles(to, path, h * 0.052, FIR.lightened(0.05 * (level % 3)), level * 20 + k, 30)
			tips.append(path[BENDS])
	return tips


## On the floor at the origin: a box, its lid, two ribbons and a bow.
static func gift(to: Node3D, size: Vector3, color: Color, ribbon: Color) -> void:
	Shapes.rbox(to, size * Vector3(1, 0.8, 1), Vector3(0, size.y * 0.4, 0), color, 0.014, "fabric")
	Shapes.rbox(to, Vector3(size.x + 0.02, size.y * 0.24, size.z + 0.02), Vector3(0, size.y * 0.88, 0), color.lightened(0.08), 0.014, "fabric")
	Shapes.rbox(to, Vector3(size.x * 0.15, size.y + 0.01, size.z + 0.028), Vector3(0, size.y / 2.0, 0), ribbon, 0.006, "smooth")
	Shapes.rbox(to, Vector3(size.x + 0.028, size.y + 0.01, size.z * 0.15), Vector3(0, size.y / 2.0, 0), ribbon, 0.006, "smooth")
	_bow(to, Vector3(0, size.y + 0.03, 0), 0.3, 0.75, ribbon)


## Cut out of paper, on a thread that goes up to `ceiling`.
static func snowflake(to: Node3D, at: Vector3, r: float, ceiling: float) -> void:
	Shapes.rod(to, at, Vector3(at.x, ceiling, at.z), 0.003, PAPER)
	for i in 3:
		var arm := Shapes.pivot(to, at)
		arm.rotation.z = i * PI / 3.0
		Shapes.rbox(arm, Vector3(0.022, r * 2.0, 0.008), Vector3.ZERO, PAPER, 0.004)
		for side: float in [-0.62, 0.62]:
			Shapes.rbox(arm, Vector3(r * 0.6, 0.018, 0.008), Vector3(0, r * side, 0), PAPER, 0.004)


# --- Pieces ---

static func _turned(to: Node3D, line: Array, color: Color) -> void:
	Shapes.part(to, Shapes.lathe(PackedVector2Array(line), 40), Vector3.ZERO, color, "smooth")


static func _bow(to: Node3D, at: Vector3, yaw: float, scale: float, color: Color) -> void:
	var bow := Shapes.pivot(to, at)
	bow.rotation.y = yaw
	bow.scale = Vector3.ONE * scale
	var loop := Shapes.loft("bow_loop", [[Vector3(0.01, 0, 0), Vector3(0, 0.018, 0), Vector3(0, 0, 0.018)], [Vector3(0.06, 0.022, 0), Vector3(0, 0.045, 0), Vector3(0, 0, 0.026)],
		[Vector3(0.12, 0.034, 0), Vector3(0, 0.055, 0), Vector3(0, 0, 0.03)], [Vector3(0.158, 0.03, 0), Vector3(0, 0.032, 0), Vector3(0, 0, 0.018)]], 5, 20)
	var end := Shapes.slab("bow_end", PackedVector2Array([Vector2(0.032, 0), Vector2(-0.018, 0), Vector2(-0.034, -0.2), Vector2(0.004, -0.17), Vector2(0.04, -0.2)]), 0.012, 0.004)
	for side: float in [-1.0, 1.0]:
		Shapes.part(bow, loop, Vector3.ZERO, color, "fabric").rotation.y = 0.0 if side > 0.0 else PI
		Shapes.part(bow, end, Vector3(side * 0.02, -0.01, -0.004), color.darkened(0.06), "fabric").rotation.z = side * 0.32
	Shapes.sphere(bow, 0.03, 0.06, Vector3(0, 0.005, 0.014), color.darkened(0.1), "fabric")


## A spray of fir along a line of points, `each` needles from one to the next, in two greens.
static func _needles(to: Node3D, path: PackedVector3Array, r: float, color: Color, number: int, each: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	for tone in 2:
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		for i in path.size() - 1:
			var way := (path[i + 1] - path[i]).normalized()
			var side := way.cross(Vector3(0.13, 0.9, 0.42)).normalized()
			var up := side.cross(way)
			for k in each:
				var a := rng.randf() * TAU
				var out := side * cos(a) + up * sin(a)
				var from := path[i].lerp(path[i + 1], rng.randf())
				var tip := from + (out + way * rng.randf_range(0.2, 0.9)).normalized() * r * rng.randf_range(0.75, 1.15)
				var wide := out.cross(way).normalized() * r * 0.11
				var normal := (out + Vector3(0, 0.5, 0)).normalized()
				for point: Vector3 in [from - wide, tip, from + wide, from - wide, from + wide, tip]:
					points.append(point)
					normals.append(normal)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		Shapes.part(to, mesh, Vector3.ZERO, color.lightened(0.14) if tone == 1 else color, "smooth")


static func _lamp(color: Color, energy: float) -> StandardMaterial3D:
	var key := "christmas_lamp|%s|%s" % [color, energy]
	if not _lamps.has(key):
		_lamps[key] = Materials.glowing(color, color, energy)
	return _lamps[key]


## Soft light around lamps, all drawn at once: [where, colour, how wide]. Shown after merge(), see src/world/christmas_decor.gd.
static func _halos(to: Node3D, lights: Array) -> void:
	to.set_meta("halos", to.get_meta("halos", []) + lights)


static func show_halos(to: Node3D) -> void:
	if _glow == null:
		var light := GradientTexture2D.new()
		light.fill = GradientTexture2D.FILL_RADIAL
		light.fill_from = Vector2(0.5, 0.5)
		light.fill_to = Vector2(0.5, 0.0)
		light.gradient = Gradient.new()
		light.gradient.set_color(0, Color(1, 1, 1, 0.45))
		light.gradient.set_color(1, Color(1, 1, 1, 0))
		light.gradient.add_point(0.35, Color(1, 1, 1, 0.17))
		_glow = StandardMaterial3D.new()
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_glow.billboard_keep_scale = true
		_glow.vertex_color_use_as_albedo = true
		_glow.albedo_texture = light
	var lights: Array = to.get_meta("halos", [])
	var all := MultiMesh.new()
	all.transform_format = MultiMesh.TRANSFORM_3D
	all.use_colors = true
	all.mesh = QuadMesh.new()
	all.instance_count = lights.size()
	for i in lights.size():
		all.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * lights[i][2]), lights[i][0]))
		all.set_instance_color(i, lights[i][1])
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = all
	shown.material_override = _glow
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(shown)
