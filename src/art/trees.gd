extends RefCounted
## The trees outside: a trunk that spreads at its foot and parts in limbs, and one soft crown. Bare in winter, with snow
## on the branches. Their shapes are made once, for a tree one metre high.

const Shapes = preload("res://src/art/shapes.gd")
const Seasons = preload("res://src/art/seasons.gd")

const TRUNK := Color(0.5, 0.35, 0.25)
const TIPS := [Vector3(0.2, 0.62, 0.05), Vector3(-0.13, 0.6, 0.16), Vector3(-0.1, 0.62, -0.17)]  # where the limbs end
const FINE := 56  # the crown of a tree seen from close by
const ROUGH := 26  # and from afar


## `n`: which one it is, for its colour and the way it is turned.
static func tree(parent: Node, at: Vector3, h: float, season: int, n := 0, close := false) -> void:
	var it := Shapes.pivot(parent, at)
	it.rotation.y = n * 1.3
	it.scale = Vector3.ONE * h
	if season == Seasons.WINTER:
		Shapes.part(it, Shapes.kept("tree|bare", _bare), Vector3.ZERO, TRUNK, "smooth")
		Shapes.part(it, Shapes.kept("tree|snow", _snow), Vector3.ZERO, Seasons.SNOW, "smooth")
		return
	Shapes.part(it, Shapes.kept("tree|wood", func(): return _together(TIPS.map(_stem))), Vector3.ZERO, TRUNK, "smooth")
	var fine := FINE if close else ROUGH
	Shapes.part(it, Shapes.kept("tree|crown%d" % fine, _crown.bind(fine)), Vector3.ZERO, _color(season, n), "smooth")


static func _color(season: int, n: int) -> Color:
	match season:
		Seasons.SPRING:
			return Color(0.97, 0.8, 0.84) if n % 2 == 0 else Color(0.68, 0.83, 0.47)
		Seasons.SUMMER:
			return Color(0.47, 0.69, 0.38)
	return [Color(0.95, 0.66, 0.3), Color(0.9, 0.52, 0.3), Color(0.96, 0.8, 0.4)][n % 3]


static func _crown(fine: int) -> ArrayMesh:
	var balls := [[Vector3(0, 0.8, 0), 0.2]]
	for i in 6:
		var a := i * TAU / 6.0
		balls.append([Vector3(cos(a) * 0.23, 0.63 + 0.03 * (i % 2), sin(a) * 0.23), 0.155 + 0.02 * (i % 2)])
	for i in 4:
		var a := i * TAU / 4.0 + 0.5
		balls.append([Vector3(cos(a) * 0.14, 0.8 + 0.03 * (i % 2), sin(a) * 0.14), 0.15])
	return _cloud(Vector3(0, 0.7, 0), balls, 0.022, fine)


# --- In winter ---

static func _winter_tips() -> Array:
	return range(6).map(func(i): return Vector3(cos(i * TAU / 6.0) * (0.27 - 0.07 * (i % 2)), 0.72 + 0.1 * (i % 2), sin(i * TAU / 6.0) * (0.27 - 0.07 * (i % 2))))


## The two twigs of a limb: [from, to].
static func _twigs(tip: Vector3) -> Array:
	var fork := Vector3(0.02, 0.36, 0.0)
	var out := tip - fork
	var from := fork + Vector3(out.x * 0.5, out.y * 0.66, out.z * 0.5)
	return [-0.75, 0.75].map(func(turn): return [from, from + (out * 0.42).rotated(Vector3.UP, turn) + Vector3(0, 0.03, 0)])


static func _bare() -> ArrayMesh:
	var all := []
	for tip: Vector3 in _winter_tips():
		all.append(_stem(tip))
		for twig: Array in _twigs(tip):
			all.append(_limb(twig[0], twig[0].lerp(twig[1], 0.5) - Vector3(0, 0.02, 0), twig[1], 0.017, 0.008))
	return _together(all)


static func _snow() -> ArrayMesh:
	var all := [_cloud(Vector3(0.02, 0.41, 0), [[Vector3(0.02, 0.405, 0), 0.04], [Vector3(0.05, 0.4, 0.01), 0.03]], 0.008, 16)]
	for tip: Vector3 in _winter_tips():
		all.append(_cloud(tip, [[tip, 0.03], [tip - (tip - Vector3(0.02, 0.36, 0.0)) * 0.12, 0.026]], 0.008, 16))
		for twig: Array in _twigs(tip):
			all.append(_cloud(twig[1], [[twig[1], 0.02], [twig[1].lerp(twig[0], 0.25) + Vector3(0, 0.004, 0), 0.018]], 0.006, 14))
	return _together(all)


# --- Making shapes ---

static func _together(all: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	for mesh: ArrayMesh in all:
		st.append_from(mesh, 0, Transform3D.IDENTITY)
	return st.commit()


## Rings of points, from the top down, closed into one smooth skin.
static func _skin(rings: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in rings.size() - 1:
		var n: int = rings[i].size()
		for j in n:
			var k := (j + 1) % n
			for p: Vector3 in [rings[i][k], rings[i][j], rings[i + 1][j], rings[i][k], rings[i + 1][j], rings[i + 1][k]]:
				st.add_vertex(p)
	st.generate_normals()
	st.index()
	return st.commit()


## One soft shape around several balls ([middle, radius]), as seen from `heart`.
static func _cloud(heart: Vector3, balls: Array, soft: float, fine: int) -> ArrayMesh:
	var rings := []
	for i in fine + 1:
		var up := PI * i / fine
		var ring := []
		for j in fine * 2:
			var a := TAU * j / (fine * 2)
			ring.append(heart + _way(up, a) * _reach(heart, _way(up, a), balls, soft))
		rings.append(ring)
	return _skin(rings)


static func _way(up: float, a: float) -> Vector3:
	return Vector3(sin(up) * cos(a), cos(up), sin(up) * sin(a))


## How far the shape goes that way.
static func _reach(heart: Vector3, way: Vector3, balls: Array, soft: float) -> float:
	var sum := 0.0
	for b: Array in balls:
		var to: Vector3 = b[0] - heart
		var along := to.dot(way)
		var off := to.length_squared() - along * along
		var in_it: float = b[1] * b[1] - off
		var far := along + sqrt(maxf(in_it, 0.0)) if in_it > 0.0 else along - sqrt(-in_it) * 1.6
		sum += exp(far / soft)
	return soft * log(sum)


## A limb along a bent path.
static func _limb(from: Vector3, by: Vector3, to: Vector3, r0: float, r1: float) -> ArrayMesh:
	const N := 8
	var rings := []
	for i in range(N, -1, -1):
		var t := i / float(N)
		var at := from.lerp(by, t).lerp(by.lerp(to, t), t)
		var ahead := (by.lerp(to, t) - from.lerp(by, t)).normalized()
		var x := ahead.cross(Vector3(0.13, 0.05, 1.0)).normalized()
		var z := x.cross(ahead)
		var ring := []
		for j in 12:
			var a := TAU * j / 12.0
			var r := lerpf(r0, r1, pow(t, 0.8))
			ring.append(at + (x * cos(a) - z * sin(a)) * r)
		rings.append(ring)
	return _skin(rings)


## From the ground up: all with the same path up to the fork, so nothing shows where they part.
static func _stem(tip: Vector3) -> ArrayMesh:
	const N := 30
	const FORK := 0.27
	var rings := []
	for i in range(N, -1, -1):
		var y := tip.y * i / N
		var out := clampf((y - FORK) / (tip.y - FORK), 0.0, 1.0)
		var side := Vector3(0.015 * sin(y * 7.0), 0, 0.008 * sin(y * 5.0)) + Vector3(tip.x, 0, tip.z) * out * out * (1.8 - 0.8 * out)
		var r := lerpf(0.058, 0.043, minf(1.0, y / FORK)) * lerpf(1.0, 0.36, smoothstep(0.0, 0.75, out))
		var ring := []
		for j in 24:
			var a := TAU * j / 24.0
			var spread := 1.0 + exp(-y * 26.0) * (0.75 + 0.2 * cos(5.0 * a + 0.6))
			ring.append(side + Vector3(cos(a) * r * spread, y, sin(a) * r * spread))
		rings.append(ring)
	return _skin(rings)
