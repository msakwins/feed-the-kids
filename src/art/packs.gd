extends RefCounted
## What food is sold in: paper bags, film bags, tins, jars, cartons and tubs. Each stands
## around `parent`, its picture facing +z.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Materials = preload("res://src/art/materials.gd")
const Food = preload("res://src/art/food.gd")
const Dishes = preload("res://src/art/dishes.gd")

const FILM := Color(0.55, 0.78, 1.0)  # of frozen food
const COW := Color(0.31, 0.19, 0.27)  # the dark of her coat: her face is on the milk
const BUTTER := Color(1.0, 0.85, 0.42)
const ALMOND := Color(0.72, 0.45, 0.24)
## What is inside -> [its pack, its colour, the colour of the food].
const KINDS := {
	"flour": ["paper", Palette.BLUE],
	"raw_pasta": ["film", Food.PASTA_RAW], "raw_spaghetti": ["film", Palette.ORANGE], "raw_lentils": ["film", Food.LEAF], "semolina": ["film", Palette.MUSTARD],
	"red_beans": ["film", Palette.RED], "raw_rice": ["film", Palette.BLUE],
	"raw_fries": ["film", FILM], "raw_beans": ["film", FILM], "raw_broccoli": ["film", FILM],
	"raw_peas": ["film", FILM], "prawns": ["film", FILM],
	"sauce": ["tin", Food.TOMATO, Palette.STEEL], "ragu": ["jar", Palette.YELLOW, Food.RAGU], "curry_sauce": ["jar", Palette.RED, Dishes.CURRY],
	"milk": ["carton", COW, Palette.BLUE], "cream": ["carton", Color(0.56, 0.74, 0.9), Palette.BLUE], "butter": ["block", Palette.BLUE, BUTTER],
	"mayo": ["jar", Palette.BLUE, Color(1.0, 0.92, 0.62)], "sugar": ["paper", Color(0.95, 0.6, 0.6)],
	"almonds": ["film", Palette.MUSTARD], "breadcrumbs": ["paper", Palette.ORANGE],
	"bacon": ["punnet", Food.BACON, Palette.PAPER],
}
## How small each pack is on the shelves, and whether it lies on its back there.
const STORED := {"paper": 0.62, "film": 0.62, "tin": 0.55, "jar": 0.57, "carton": 0.52, "block": 0.6, "punnet": 0.62}
const HELD := 0.7  # …and in the hands of a cook: hardly bigger, or it would seem to grow
const LYING := ["paper", "film"]
const FROZEN := ["raw_fries", "raw_beans", "raw_broccoli", "raw_peas", "prawns"]  # in packets that fill their box

## Half its size at each height: [height, wide, deep].
const FILM_BAG := [[-0.15, 0.094, 0.05], [-0.143, 0.101, 0.058], [-0.1, 0.106, 0.067], [-0.04, 0.107, 0.063], [0.02, 0.107, 0.048], [0.07, 0.108, 0.025], [0.103, 0.109, 0.007], [0.115, 0.11, 0.0045], [0.15, 0.11, 0.004]]
const SQUARE := 3.4  # how square it is, seen from above


static func has(good: String) -> bool:
	return KINDS.has(good)


static func build(parent: Node, good: String) -> void:
	var whole := Shapes.pivot(parent)
	_build(whole, good)
	Shapes.merge(whole, "pack|" + good)


static func _build(parent: Node, good: String) -> void:
	var look: Array = KINDS[good]
	match look[0]:
		"paper":
			_paper_bag(parent, good, look[1])
		"film":
			_film_bag(parent, good, look[1])
		"tin":
			_tin(parent, look[1], look[2])
		"jar":
			_jar(parent, look[1], look[2])
		"carton":
			_carton(parent, look[1], look[2])
		"block":
			_block(parent, look[1], look[2])
		"punnet":
			_punnet(parent, look[1])


## The same, in the hands of a cook.
static func held(parent: Node, good: String) -> void:
	var it := Shapes.pivot(parent)
	build(it, good)
	it.scale = Vector3.ONE * HELD


## The same, small, as it is put away.
static func stored(parent: Node, good: String) -> void:
	var kind: String = KINDS[good][0]
	var it := Shapes.pivot(parent)
	build(it, good)
	it.scale = Vector3.ONE * STORED[kind] if not good in FROZEN else Vector3(0.57, 0.486, 0.66)
	if kind in LYING:
		it.rotation.x = -PI / 2.0


## Flat at the bottom, its top folded over twice, a coloured band around it.
static func _paper_bag(parent: Node, good: String, band: Color) -> void:
	var levels := [[-0.16, 0.0, 0.0], [-0.16, 0.108, 0.058], [-0.156, 0.114, 0.063], [-0.08, 0.119, 0.069], [0.02, 0.12, 0.07], [0.075, 0.117, 0.062], [0.115, 0.115, 0.04], [0.135, 0.114, 0.022], [0.15, 0.114, 0.018], [0.15, 0.0, 0.0]]
	Shapes.part(parent, Shapes.sack("paper_bag", levels, 6.0), Vector3.ZERO, Palette.PAPER, "fabric")
	Shapes.rbox(parent, Vector3(0.232, 0.042, 0.046), Vector3(0, 0.142, 0.006), Palette.PAPER.darkened(0.05), 0.012, "fabric")
	var around := [[-0.095, 0.1205, 0.0705], [-0.03, 0.1225, 0.0725], [0.03, 0.1225, 0.0722], [0.055, 0.1205, 0.068]]
	Shapes.part(parent, Shapes.sack("printed_band", around, 6.0), Vector3.ZERO, band)
	_print(parent, good, around, 6.0, -0.02, Vector2(0.056, 0.0506))


## Stands on its flat bottom, welded at the top.
static func _film_bag(parent: Node, good: String, film: Color) -> void:
	var levels := _soft(FILM_BAG)
	Shapes.part(parent, Shapes.sack("standing_bag", [[levels[0][0], 0.0, 0.0]] + levels + [[levels[-1][0], 0.0, 0.0]], SQUARE), Vector3.ZERO, film, "smooth")
	for y: float in [0.12, 0.132, 0.144]:  # where it is welded
		Shapes.rbox(parent, Vector3(0.219, 0.005, 0.0125), Vector3(0, y, 0), film.darkened(0.1), 0.002)
	_print(parent, good, levels, SQUARE, -0.038, Vector2(0.076, 0.0686))


## The same outline with soft curves between its levels.
static func _soft(levels: Array) -> Array:
	var out := []
	for i in levels.size() - 1:
		var a: Array = levels[maxi(i - 1, 0)]
		var b: Array = levels[i]
		var c: Array = levels[i + 1]
		var d: Array = levels[mini(i + 2, levels.size() - 1)]
		for s in 3:
			var k := s / 3.0
			out.append([lerpf(b[0], c[0], k), cubic_interpolate(b[1], c[1], a[1], d[1], k), maxf(0.003, cubic_interpolate(b[2], c[2], a[2], d[2], k))])
	out.append(levels[-1])
	return out


## The front of a bag (Shapes.sack), that far from its middle.
static func _front(levels: Array, square: float, x: float, y: float) -> Vector3:
	var i := 0
	while i < levels.size() - 2 and y > levels[i + 1][0]:
		i += 1
	var k := clampf(inverse_lerp(levels[i][0], levels[i + 1][0], y), 0.0, 1.0)
	var wide := lerpf(levels[i][1], levels[i + 1][1], k)
	return Vector3(x, y, lerpf(levels[i][2], levels[i + 1][2], k) * pow(1.0 - pow(minf(1.0, absf(x) / wide), square), 1.0 / square))


## The picture of what is inside, printed flat on the front: an oval, `half` its size.
static func _print(parent: Node, good: String, levels: Array, square: float, y: float, half: Vector2) -> void:
	const AROUND := 48
	const RINGS := 6
	const INK := 0.0009  # above the bag, not to flicker
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for ring in RINGS:
		for s in AROUND:
			for p: Vector2 in [Vector2(ring, s), Vector2(ring + 1, s + 1), Vector2(ring + 1, s), Vector2(ring, s), Vector2(ring, s + 1), Vector2(ring + 1, s + 1)]:
				var at := Vector2.from_angle(TAU * p.y / AROUND) * p.x / RINGS
				st.set_uv(Vector2(0.5 + at.x / 2.0, 0.5 - at.y / 2.0))
				st.set_color(Color.WHITE * lerpf(0.88, 1.0, inverse_lerp(-0.15, 0.15, y + at.y * half.y)))
				st.add_vertex(_front(levels, square, at.x * half.x, y + at.y * half.y) + Vector3(0, 0, INK))
	st.generate_normals()
	Shapes.part(parent, Shapes.shared(st), Vector3.ZERO, Color.WHITE).material_override = Materials.printed("print_" + good)


## With a rim at both ends, ribs, and a tomato on its label.
static func _tin(parent: Node, label: Color, metal: Color) -> void:
	var side := PackedVector2Array([Vector2(0, 0.093), Vector2(0.047, 0.093), Vector2(0.051, 0.097), Vector2(0.056, 0.097), Vector2(0.06, 0.093), Vector2(0.087, 0.093), Vector2(0.091, 0.097), Vector2(0.096, 0.097), Vector2(0.1, 0.093), Vector2(0.117, 0.093), Vector2(0.119, 0.1), Vector2(0.128, 0.104), Vector2(0.134, 0.1), Vector2(0.134, 0.093), Vector2(0.127, 0.088), Vector2(0.127, -0.088), Vector2(0.134, -0.093), Vector2(0.134, -0.1), Vector2(0.128, -0.104), Vector2(0.118, -0.1), Vector2(0, -0.1)])
	Shapes.part(parent, Shapes.lathe(side, 64), Vector3.ZERO, metal, "enamel")
	Shapes.part(parent, Shapes.lathe(PackedVector2Array([Vector2(0.127, 0.072), Vector2(0.1295, 0.07), Vector2(0.1295, -0.07), Vector2(0.127, -0.072)]), 64), Vector3.ZERO, label)
	for y: float in [-0.057, 0.057]:
		_stripe(parent, 0.1299, y, Palette.PAPER)
	_spot(parent, 0.1302, Vector2(0.052, 0.045), 0.0, Palette.PAPER)
	_spot(parent, 0.1308, Vector2(0.032, 0.028), -0.006, label)
	for i in 3:
		_spot(parent, 0.1314, Vector2(0.014, 0.0045), 0.02, Food.LEAF, (i - 1) * 0.8)


## Glass, with a neck and a ribbed lid.
static func _jar(parent: Node, lid: Color, inside: Color) -> void:
	var glass := PackedVector2Array([Vector2(0, 0.088), Vector2(0.092, 0.088), Vector2(0.1, 0.08), Vector2(0.115, 0.066), Vector2(0.12, 0.045), Vector2(0.12, -0.085), Vector2(0.112, -0.1), Vector2(0.092, -0.106), Vector2(0, -0.106)])
	Shapes.part(parent, Shapes.lathe(glass, 64), Vector3.ZERO, inside, "enamel")
	Shapes.part(parent, Shapes.lathe(PackedVector2Array([Vector2(0.119, 0.032), Vector2(0.1225, 0.029), Vector2(0.1225, -0.065), Vector2(0.119, -0.068)]), 64), Vector3.ZERO, Palette.PAPER)
	for y: float in [-0.055, 0.019]:
		_stripe(parent, 0.1229, y, lid)
	var cap := PackedVector2Array([Vector2(0, 0.133), Vector2(0.078, 0.133), Vector2(0.084, 0.136), Vector2(0.094, 0.135), Vector2(0.102, 0.128), Vector2(0.104, 0.12), Vector2(0.104, 0.092), Vector2(0.1, 0.087), Vector2(0, 0.087)])
	Shapes.part(parent, Shapes.lathe(cap, 144, 36, 0.007), Vector3.ZERO, lid)
	_spot(parent, 0.1231, Vector2(0.036, 0.026), -0.018, inside)


## Its top folded into a ridge, a round stopper on the slope.
static func _carton(parent: Node, band: Color, stopper: Color) -> void:
	var levels := [[-0.125, 0.0, 0.0], [-0.125, 0.088, 0.088], [-0.12, 0.092, 0.092], [0.055, 0.092, 0.092], [0.06, 0.091, 0.09], [0.128, 0.091, 0.012], [0.132, 0.091, 0.008], [0.158, 0.091, 0.007], [0.16, 0.089, 0.005], [0.16, 0.0, 0.0]]
	Shapes.part(parent, Shapes.sack("carton", levels, 14.0), Vector3.ZERO, Palette.CHINA)
	if band == COW:
		_cow(parent)
	else:
		Shapes.part(parent, Shapes.sack("carton_band", [[-0.075, 0.0925, 0.0925], [-0.072, 0.0936, 0.0936], [0.012, 0.0936, 0.0936], [0.015, 0.0925, 0.0925]], 14.0), Vector3.ZERO, band)
		var drop := PackedVector2Array()
		for k in 40:
			var a := TAU * k / 40.0
			drop.append(Vector2(sin(a) * 0.0185 * pow(sin(a / 2.0), 1.6), cos(a) * 0.0275 - 0.0005))
		_ink(parent, drop, Vector3(0, -0.03, 0.0945), Palette.CHINA)
	var on_slope := Shapes.pivot(parent, Vector3(0, 0.094, 0.052))
	on_slope.rotation.x = 0.85
	Shapes.part(on_slope, Shapes.lathe(PackedVector2Array([Vector2(0, 0.026), Vector2(0.021, 0.026), Vector2(0.026, 0.022), Vector2(0.027, 0.004), Vector2(0.033, 0.003), Vector2(0.034, -0.006), Vector2(0, -0.006)]), 96, 24, 0.012), Vector3.ZERO, stopper)


## Her face, printed on the front of the carton.
static func _cow(parent: Node) -> void:
	var face := Shapes.pivot(parent, Vector3(0, -0.028, 0))
	for side: float in [-1.0, 1.0]:
		_dab(face, Vector2(side * 0.057, 0.018), Vector2(0.042, 0.023), 1, COW, -side * 0.35)
		_dab(face, Vector2(side * 0.031, 0.05), Vector2(0.014, 0.03), 1, Color(0.93, 0.8, 0.58), -side * 0.4)
	_dab(face, Vector2.ZERO, Vector2(0.088, 0.098), 2, Palette.PAPER)
	_dab(face, Vector2(0.022, 0.017), Vector2(0.038, 0.052), 3, COW, 0.25)
	_dab(face, Vector2(0, -0.032), Vector2(0.082, 0.05), 4, Color(0.96, 0.62, 0.6))
	for side: float in [-1.0, 1.0]:
		_dab(face, Vector2(side * 0.016, -0.032), Vector2(0.011, 0.015), 5, Color(0.78, 0.4, 0.41))
		_dab(face, Vector2(side * 0.021, 0.013), Vector2(0.013, 0.018), 5, COW if side < 0.0 else Palette.PAPER)


## A flat oval of colour there, over those of a lower `layer`.
static func _dab(parent: Node, at: Vector2, size: Vector2, layer: int, color: Color, turn := 0.0) -> void:
	var oval := PackedVector2Array()
	for k in 40:
		oval.append((Vector2.from_angle(TAU * k / 40.0) * size / 2.0).rotated(turn))
	_ink(parent, oval, Vector3(at.x, at.y, 0.0922 + layer * 0.0002), color)


## A shape printed on something flat that faces +z. No thickness at all.
static func _ink(parent: Node, outline: PackedVector2Array, at: Vector3, color: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	for k in outline.size():
		var a := outline[k]
		var b := outline[(k + 1) % outline.size()]
		if a.cross(b) < 0.0:
			var c := a
			a = b
			b = c
		for p: Vector2 in [Vector2.ZERO, b, a]:
			st.add_vertex(Vector3(p.x, p.y, 0))
	Shapes.part(parent, Shapes.shared(st), at, color).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A thin line printed around something round.
static func _stripe(parent: Node, around: float, y: float, color: Color) -> void:
	Shapes.part(parent, Shapes.lathe(PackedVector2Array([Vector2(around, 0.0016), Vector2(around, -0.0016)]), 64), Vector3(0, y, 0), color)


## An oval printed on something round, `half` its size, turned by `turn`.
static func _spot(parent: Node, around: float, half: Vector2, y: float, color: Color, turn := 0.0) -> void:
	Shapes.part(parent, Shapes.printed(around, half, turn), Vector3(0, y, 0), color)


## A pat half out of its paper.
static func _block(parent: Node, band: Color, inside: Color) -> void:
	Shapes.rbox(parent, Vector3(0.27, 0.1, 0.14), Vector3.ZERO, inside, 0.014, "smooth")
	Shapes.rbox(parent, Vector3(0.17, 0.108, 0.148), Vector3(-0.054, 0, 0), Palette.PAPER, 0.012, "fabric")
	Shapes.rbox(parent, Vector3(0.09, 0.111, 0.151), Vector3(-0.062, 0, 0), band, 0.012)
	for i in 6:  # where it was torn
		Shapes.rbox(parent, Vector3(0.03, 0.109, 0.02), Vector3(0.029 + 0.006 * (i % 2), 0, (i - 2.5) * 0.0245), Palette.PAPER, 0.006, "fabric").rotation.y = 0.4 * (1 if i % 2 else -1)


## Meat in a white tray, a band of paper across it.
static func _punnet(parent: Node, band: Color) -> void:
	Shapes.rbox(parent, Vector3(0.28, 0.02, 0.2), Vector3(0, -0.03, 0), Palette.CHINA, 0.01)
	Shapes.frame(parent, Vector2(0.29, 0.21), -0.036, 0.014, 0.05, Palette.CHINA)
	for i in 60:
		var at := Vector3((i % 10 - 4.5) * 0.025, -0.008 + 0.012 * ((i * 7) % 3), (int(i / 10.0) - 2.5) * 0.029)
		Shapes.rbox(parent, Vector3(0.027, 0.02, 0.022), at, Color(0.98, 0.72, 0.68) if i % 3 else Food.BACON, 0.006).rotation.y = i * 1.7
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(parent, Vector3(0.075, 0.056, 0.006), Vector3(0, -0.008, side * 0.108), band, 0.002)
	Shapes.rbox(parent, Vector3(0.075, 0.006, 0.218), Vector3(0, 0.022, 0), band, 0.002)
	Shapes.rbox(parent, Vector3(0.05, 0.007, 0.1), Vector3(0, 0.0225, 0), Palette.PAPER, 0.002)


## A round bowl with a thick edge, hollow. Its middle is at half its height.
static func bowl(parent: Node, radius: float, high: float, color: Color) -> void:
	var h := high / 2.0
	var line := PackedVector2Array([Vector2(0, -h * 0.78), Vector2(radius * 0.6, -h * 0.74), Vector2(radius * 0.78, -h * 0.5), Vector2(radius * 0.88, h * 0.2), Vector2(radius * 0.93, h * 0.98), Vector2(radius * 0.97, h * 1.06), Vector2(radius, h), Vector2(radius, h * 0.88), Vector2(radius * 0.96, h * 0.8), Vector2(radius * 0.93, h * 0.2), Vector2(radius * 0.84, -h * 0.6), Vector2(radius * 0.74, -h * 0.92), Vector2(radius * 0.62, -h), Vector2(0, -h)])
	Shapes.part(parent, Shapes.lathe(line, 64), Vector3.ZERO, color, "enamel")
