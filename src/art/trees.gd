extends RefCounted
## The trees outside: a trunk that spreads at its foot and parts in limbs, and one soft crown. In winter, under a thick
## cap of snow. Their shapes are made once, for a tree one metre high.

const Shapes = preload("res://src/art/shapes.gd")
const Seasons = preload("res://src/art/seasons.gd")

const TRUNK := Color(0.5, 0.35, 0.25)
const TIPS := [Vector3(0.2, 0.62, 0.05), Vector3(-0.13, 0.6, 0.16), Vector3(-0.1, 0.62, -0.17)]  # where the limbs end
const WHITE := Color(0.95, 0.97, 1.0)  # snow in the light
const HEART := Vector3(0, 0.7, 0)  # of the crown
const FINE := 56  # the crown of a tree seen from close by
const ROUGH := 26  # and from afar


## `n`: which one it is, for its colour and the way it is turned.
static func tree(parent: Node, at: Vector3, h: float, season: int, n := 0, close := false) -> void:
	var it := Shapes.pivot(parent, at)
	it.rotation.y = n * 1.3
	it.scale = Vector3.ONE * h
	Shapes.part(it, Shapes.kept("tree|wood", func(): return _together(TIPS.map(_stem))), Vector3.ZERO, TRUNK, "smooth")
	var fine := FINE if close else ROUGH
	Shapes.part(it, Shapes.kept("tree|crown%d" % fine, _crown.bind(fine)), Vector3.ZERO, _color(season, n), "smooth")
	if season == Seasons.WINTER:
		Shapes.part(it, Shapes.kept("tree|cap%d" % fine, _cap.bind(fine)), Vector3.ZERO, WHITE, "smooth")
		Shapes.sphere(it, 0.5, 1.0, Vector3.ZERO, WHITE, "smooth").scale = Vector3(0.36, 0.07, 0.34)


static func _color(season: int, n: int) -> Color:
	match season:
		Seasons.SPRING:
			return Color(0.97, 0.8, 0.84) if n % 2 == 0 else Color(0.68, 0.83, 0.47)
		Seasons.SUMMER:
			return Color(0.47, 0.69, 0.38)
		Seasons.WINTER:
			return Color(0.36, 0.55, 0.42)
	return [Color(0.95, 0.66, 0.3), Color(0.9, 0.52, 0.3), Color(0.96, 0.8, 0.4)][n % 3]


static func _crown(fine: int) -> ArrayMesh:
	return _cloud(HEART, _balls(), 0.022, fine)


## What the crown is made of: [middle, radius].
static func _balls() -> Array:
	var balls := [[Vector3(0, 0.8, 0), 0.2]]
	for i in 6:
		var a := i * TAU / 6.0
		balls.append([Vector3(cos(a) * 0.23, 0.63 + 0.03 * (i % 2), sin(a) * 0.23), 0.155 + 0.02 * (i % 2)])
	for i in 4:
		var a := i * TAU / 4.0 + 0.5
		balls.append([Vector3(cos(a) * 0.14, 0.8 + 0.03 * (i % 2), sin(a) * 0.14), 0.15])
	return balls


## Snow all over the top of the crown, down to a wavy edge that is thick, then turns under.
static func _cap(fine: int) -> ArrayMesh:
	var balls := _balls()
	var rings := []
	for i in fine:
		var down := i / (fine * 0.85)
		var ring := []
		for j in fine * 2:
			var a := PI * j / fine
			var way := _way((1.68 + 0.15 * sin(a * 5.0) + 0.07 * sin(a * 8.0 + 1.0)) * minf(1.0, down), a)
			var thick := 0.028 * sqrt(1.0 - pow(down, 6.0)) if down < 1.0 else -0.12 * (down - 1.0)
			ring.append(HEART + way * (_reach(HEART, way, balls, 0.03) + thick))
		rings.append(ring)
	return _skin(rings)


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
