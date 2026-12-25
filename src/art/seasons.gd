extends RefCounted
## What changes with the time of the year: skies, trees, flowers, leaves on the ground.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Materials = preload("res://src/art/materials.gd")

enum { SPRING, SUMMER, AUTUMN, WINTER }

const SKIES := [Color(0.7, 0.86, 0.94), Color(0.5, 0.76, 0.94), Color(0.92, 0.84, 0.7), Color(0.68, 0.82, 0.92)]
const GRASS := [Color(0.46, 0.62, 0.38), Color(0.4, 0.55, 0.32), Color(0.58, 0.53, 0.34), Color(0.8, 0.84, 0.9)]
const FAR := [Color(0.62, 0.78, 0.5), Color(0.46, 0.64, 0.38), Color(0.8, 0.58, 0.34), Color(0.78, 0.82, 0.88)]
const HEDGES := [Color(0.5, 0.72, 0.4), Color(0.32, 0.55, 0.36), Color(0.62, 0.55, 0.32), Color(0.3, 0.52, 0.38)]
const SNOW := GRASS[WINTER]
const PINK := Color(0.95, 0.72, 0.78)
const YELLOW := Color(0.95, 0.74, 0.3)
const BLUE := Color(0.27, 0.52, 0.72)
const IVORY := Color(0.95, 0.93, 0.88)
const LEAVES := [Color(0.92, 0.6, 0.28), Color(0.82, 0.42, 0.28), Color(0.95, 0.76, 0.34)]  # in autumn
const BARK := Color(0.42, 0.3, 0.22)
const FIR := Color(0.22, 0.46, 0.32)

const SHOWS_SEASONS := "shows_seasons"

static var now := AUTUMN
static var _balls := {}
static var _glows := {}


## Tells everything in the group SHOWS_SEASONS, which has a function show_season.
static func change(tree: SceneTree, season: int) -> void:
	if season != now:
		now = season
		tree.call_group(SHOWS_SEASONS, "show_season", season)


## Always the same for the same `i`, from 0 to 1.
static func scattered(i: int) -> float:
	return fposmod(sin(i * 12.9898) * 43758.5453, 1.0)


## With fewer sides than Shapes.sphere: there are many, seen from afar.
static func ball(parent: Node, radius: float, height: float, pos: Vector3, color: Color, surface := "smooth") -> MeshInstance3D:
	var key := Vector2(snappedf(radius, 0.001), snappedf(height, 0.001))
	if not _balls.has(key):
		var mesh := SphereMesh.new()
		mesh.radius = radius
		mesh.height = height
		mesh.radial_segments = 14 if radius < 0.08 else 28
		mesh.rings = 7 if radius < 0.08 else 14
		_balls[key] = mesh
	return Shapes.part(parent, _balls[key], pos, color, surface)


static func glow(piece: GeometryInstance3D, color: Color, energy: float) -> void:
	var key := [color, energy]
	if not _glows.has(key):
		_glows[key] = Materials.glowing(color, color, energy)
	piece.material_override = _glows[key]


static func flat(parent: Node, key: String, outline: Array, thick: float, bevel: float, at: Vector3, color: Color) -> MeshInstance3D:
	return Shapes.part(parent, Shapes.slab("season_" + key, PackedVector2Array(outline), thick, bevel), at, color, "smooth")


# --- Trees and plants ---

## A round tree. Bare under the snow in winter. `n`: no two look the same.
static func leafy(parent: Node, at: Vector3, h: float, season: int, n := 0) -> void:
	var tree := Shapes.pivot(parent, at)
	tree.rotation.y = n * 1.3
	Shapes.cylinder(tree, h * 0.045, h * 0.5, Vector3(0, h * 0.24, 0), BARK, "wood")
	for branch: Vector2 in [Vector2(0.2, 0.24), Vector2(2.3, 0.21), Vector2(4.3, 0.22)]:
		Shapes.rod(tree, Vector3(0, h * 0.38, 0), Vector3(cos(branch.x) * branch.y, 0.66, sin(branch.x) * branch.y) * h, h * 0.02, BARK)
	for i in 8:
		var a := i * 2.4
		var on_top := i == 7
		var r := h * (0.0 if on_top else 0.2 + 0.03 * (i % 2))
		var big := h * (0.42 if on_top else 0.38 - 0.02 * (i % 3))
		var there := Vector3(cos(a) * r, h * (0.88 if on_top else 0.58 + 0.085 * (i % 3) + 0.06 * (i % 2)), sin(a) * r)
		if season == WINTER:
			if i % 2 == 0:
				ball(tree, big * 0.3, big * 0.4, there, SNOW)
			continue
		var color: Color = LEAVES[(i + n) % 3]
		if season == SPRING:
			color = (PINK if n % 2 == 0 else Color(0.62, 0.8, 0.42)).lightened(0.05 * (i % 3))
		elif season == SUMMER:
			color = Color(0.33, 0.57, 0.33).lightened(0.05 * (i % 3))
		ball(tree, big / 2.0, big * 0.94, there, color, "fabric")


static func fir(parent: Node, at: Vector3, h: float, season: int) -> void:
	var tree := Shapes.pivot(parent, at)
	Shapes.cylinder(tree, h * 0.05, h * 0.25, Vector3(0, h * 0.1, 0), BARK, "wood")
	for i in 4:
		var r := h * (0.32 - i * 0.065)
		var y := h * (0.16 + i * 0.19)
		Shapes.part(tree, Shapes.folded([Vector3(0, y + h * 0.3, 0), Vector3(r * 0.35, y + h * 0.19, 0.4), Vector3(r * 0.95, y + h * 0.02, 1), Vector3(r, y, 1),
			Vector3(r * 0.85, y - h * 0.005, 0.8), Vector3(0, y + h * 0.02, 0)], 9, 0.13), Vector3.ZERO, FIR.lightened(0.05 * i), "fabric")
		if season == WINTER:
			Shapes.part(tree, Shapes.folded([Vector3(0, y + h * 0.31, 0), Vector3(r * 0.36, y + h * 0.2, 0.4), Vector3(r * 0.66, y + h * 0.115, 1)], 9, 0.13), Vector3.ZERO, SNOW)


## Petals or leaves on the ground, in `area` (x and z).
static func fallen(parent: Node, area: Rect2, n: int, season: int, y: float) -> void:
	if not season in [SPRING, AUTUMN]:
		return
	for i in n:
		var it := leaf(parent, 0.035 if season == SPRING else 0.075, Vector3(area.position.x + scattered(i * 3 + 1) * area.size.x, y + 0.002 * (i % 3), area.position.y + scattered(i * 3 + 2) * area.size.y),
			PINK if season == SPRING else LEAVES[i % 3])
		it.rotation = Vector3(-PI / 2.0, i * 1.7, 0)


static func leaf(parent: Node, r: float, at: Vector3, color: Color) -> MeshInstance3D:
	var outline := []
	for i in 14:
		var a := i * TAU / 14.0
		outline.append(Vector2(cos(a), sin(a) * 0.5 * (1.0 - 0.35 * cos(a))) * r)
	return flat(parent, "leaf%s" % r, outline, 0.008, 0.002, at, color)


## A leaf of paper, with its stalk.
static func big_leaf(parent: Node, r: float, at: Vector3, color: Color, turned: float) -> void:
	var outline := []
	for i in 48:
		var a := i * TAU / 48.0
		outline.append(Vector2(cos(a) * r * (0.55 + 0.12 * cos(6.0 * a)), sin(a) * r))
	var it := flat(parent, "big_leaf%s" % r, outline, 0.016, 0.004, at, color)
	it.rotation.z = turned
	Shapes.rbox(it, Vector3(0.008, r * 1.9, 0.02), Vector3(0, -r * 0.25, 0), color.darkened(0.2), 0.003, "smooth")


## A flower of paper, facing +z.
static func flower(parent: Node, r: float, petals: int, at: Vector3, color: Color, heart: Color) -> Node3D:
	var it := Shapes.pivot(parent, at)
	var outline := []
	for i in 60:
		var a := i * TAU / 60.0
		outline.append(Vector2(cos(a), sin(a)) * r * (0.74 + 0.26 * cos(petals * a)))
	flat(it, "flower%s_%d" % [r, petals], outline, r * 0.16, r * 0.05, Vector3.ZERO, color)
	Shapes.cylinder(it, r * 0.34, r * 0.3, Vector3.ZERO, heart, "smooth").rotation.x = PI / 2.0
	return it


## Tulips, geraniums, pumpkins or a small fir.
static func pot(parent: Node, at: Vector3, season: int, big := 1.0) -> void:
	var it := Shapes.pivot(parent, at)
	it.scale = Vector3.ONE * big
	if season == AUTUMN:
		pumpkin(it, Vector3.ZERO, 0.19, LEAVES[0])
		pumpkin(it, Vector3(0.32, 0, 0.1), 0.13, LEAVES[2])
		return
	Shapes.part(it, Shapes.lathe(PackedVector2Array([Vector2(0, 0.22), Vector2(0.13, 0.22), Vector2(0.14, 0.25), Vector2(0.17, 0.25), Vector2(0.17, 0.2), Vector2(0.15, 0.19), Vector2(0.11, 0), Vector2(0, 0)])), Vector3.ZERO, Palette.TERRACOTTA, "smooth")
	if season == WINTER:
		fir(it, Vector3(0, 0.2, 0), 0.6, WINTER)
		return
	for i in 6:
		var a := i * 1.05
		var top := Vector3(cos(a) * 0.12, 0.45 + 0.07 * (i % 3), sin(a) * 0.1)
		Shapes.rod(it, Vector3(cos(a) * 0.05, 0.2, sin(a) * 0.05), top, 0.009, Palette.GREEN.darkened(0.2))
		ball(it, 0.05, 0.22, Vector3(cos(a + 0.5) * 0.11, 0.33, sin(a + 0.5) * 0.1), Palette.GREEN.darkened(0.12))
		if season == SPRING:
			Shapes.part(it, Shapes.lathe(PackedVector2Array([Vector2(0, 0.05), Vector2(0.035, 0.075), Vector2(0.05, 0.01), Vector2(0.04, -0.035), Vector2(0, -0.05)]), 24, 3, 0.12), top, [Palette.RED, YELLOW, PINK][i % 3], "smooth")
		else:
			ball(it, 0.065, 0.1, top, Palette.RED.lightened(0.15 * (i % 2)), "fabric")


static func pumpkin(parent: Node, at: Vector3, r: float, color: Color) -> void:
	Shapes.part(parent, Shapes.lathe(PackedVector2Array([Vector2(0, r * 1.35), Vector2(r * 0.45, r * 1.42), Vector2(r * 0.85, r * 1.2), Vector2(r, r * 0.72), Vector2(r * 0.85, r * 0.22), Vector2(r * 0.4, 0), Vector2(0, 0)]), 72, 9, 0.09), at, color, "smooth")
	Shapes.cylinder(parent, r * 0.12, r * 0.42, at + Vector3(0, r * 1.5, 0), Palette.GREEN.darkened(0.3), "smooth").rotation.z = 0.2


## A basket and what the season puts in it.
static func basket(parent: Node, at: Vector3, colors: Array, big: float) -> void:
	Shapes.part(parent, Shapes.lathe(PackedVector2Array([Vector2(0, 0.02), Vector2(0.12, 0.03), Vector2(0.17, 0.1), Vector2(0.2, 0.1), Vector2(0.18, 0.02), Vector2(0.1, 0), Vector2(0, 0)])), at, Palette.BASKET, "fabric")
	for i in 7:
		ball(parent, big, big * 2.2, at + Vector3(cos(i * 1.05) * 0.09, 0.095, sin(i * 1.05) * 0.085) * Vector3(0.0 if i == 6 else 1.0, 1.3 if i == 6 else 1.0, 0.0 if i == 6 else 1.0), colors[i % colors.size()])
