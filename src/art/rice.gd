extends RefCounted
## Cooked rice: long plump grains lying every way, over a soft bed.

const Shapes = preload("res://src/art/shapes.gd")
const Sculpt = preload("res://src/art/sculpt.gd")

const GRAIN := Vector2(0.0118, 0.0044)  # half its length, half its thickness, in a tray
const APART := 0.0112  # in a tray
const AROUND := 6
const ALONG := 4
const HIGH := 0.42  # of a mound, compared with its radius


## A whole tray, up to `high`. `px`: how big its grains are. None lie where `is_covered` says so.
static func bed(parent: Node, key: String, area: Vector2, high: float, color: Color, px: float, is_covered := Callable()) -> void:
	var top := func(at: Vector2) -> float: return high + 0.006 * px * Sculpt.noise(at.x, at.y, 0.07, 6)
	Sculpt.cut(parent, key, Vector3.ZERO, Sculpt.box(area, 0.02, 72), func(at: Vector2) -> float: return top.call(at) - 0.0045 * px, color.darkened(0.3), 0.004, 0.0, 24)
	Shapes.part(parent, Shapes.kept(key + "_grains", func() -> ArrayMesh:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(key)  # two that take up the very same room would pass for one, see settle.gd
		var step := APART * px
		var n := Vector2i(((area - Vector2.ONE * 0.016) / step).floor())
		var places := []
		for y in n.y:
			for x in n.x:
				var at := (Vector2(x, y) - Vector2(n - Vector2i.ONE) / 2.0) * step + Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5)) * step
				if not is_covered.is_valid() or not is_covered.call(at):
					places.append([Vector3(at.x, top.call(at) - 0.002 * px, at.y), Vector3.UP])
		return _grains(places, GRAIN * px, color, rng)), Vector3.ZERO, Color.WHITE, "clean")


## A helping on a plate, standing on `parent`.
static func mound(parent: Node, radius: float, color: Color) -> void:
	var key := "rice_mound_" + color.to_html(false)
	var on := Shapes.pivot(parent)
	on.scale = Vector3.ONE * radius
	var profile := PackedVector2Array([Vector2(0, HIGH)])
	for i in 9:
		var a := (i + 1) / 9.0 * PI / 2.0
		profile.append(Vector2(sin(a) * 0.96, HIGH * cos(a)))
	profile.append(Vector2.ZERO)
	Shapes.part(on, Shapes.lathe(profile, 28), Vector3.ZERO, color.darkened(0.22), "clean")
	Shapes.part(on, Shapes.kept(key, func() -> ArrayMesh:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(key)
		var places := []
		const MANY := 400
		for i in MANY:
			var part := (i + 0.5) / MANY
			var away := lerpf(sqrt(part), sqrt(1.0 - pow(1.0 - part, 2.0)), 0.4)  # more of them where it is steep
			var up := sqrt(1.0 - away * away)
			var a := i * 2.39996 + rng.randf_range(-0.06, 0.06)
			places.append([Vector3(cos(a) * away, HIGH * up + 0.012, sin(a) * away), Vector3(cos(a) * away * HIGH, up + 0.05, sin(a) * away * HIGH).normalized()])
		return _grains(places, Vector2(0.115, 0.044), color, rng)), Vector3.ZERO, Color.WHITE, "clean")


## `places`: [where, which way is out] of each grain.
static func _grains(places: Array, size: Vector2, color: Color, rng: RandomNumberGenerator) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for place: Array in places:
		var out: Vector3 = place[1]
		var side := out.cross(Vector3.FORWARD if absf(out.z) < 0.9 else Vector3.RIGHT).normalized()
		var turn := Basis(side, out, side.cross(out)) * Basis.from_euler(Vector3(0, rng.randf_range(0.0, TAU), rng.randf_range(-0.38, 0.38)))
		var middle: Vector3 = place[0] + out * size.y * rng.randf_range(-0.2, 0.9)
		var long := size.x * rng.randf_range(0.85, 1.12)
		var tint := color.darkened(0.05).lerp(color.lightened(0.3), rng.randf())
		var first := points.size()
		for i in ALONG + 1:
			var a := PI * i / ALONG
			var thick := size.y * pow(sin(a), 0.75) if i % ALONG != 0 else 0.0
			var bend := size.y * 0.55 * cos(a) * cos(a)
			for k in AROUND:
				var b := TAU * k / AROUND
				var round := Vector3(0, cos(b), sin(b))
				points.append(middle + turn * (Vector3(-cos(a) * long, -bend, 0) + round * thick))
				normals.append(turn * Vector3(-cos(a) / long, round.y * sin(a) / size.y, round.z * sin(a) / size.y).normalized())
				colors.append(tint.darkened(0.2 * smoothstep(0.5, -0.8, round.y * sin(a))))
		for i in ALONG:
			for k in AROUND:
				if cos(TAU * (k + 0.5) / AROUND) < -0.6:  # underneath: never seen
					continue
				var a := first + i * AROUND + k
				var b := first + i * AROUND + (k + 1) % AROUND
				if i > 0:
					indices.append_array([a, a + AROUND, b])
				if i < ALONG - 1:
					indices.append_array([b, a + AROUND, b + AROUND])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
