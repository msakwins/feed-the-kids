extends RefCounted
## What food is sold in: paper bags, film bags, tins, jars, cartons and tubs. Each stands
## around `parent`, its picture facing +z.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Food = preload("res://src/art/food.gd")
const Dishes = preload("res://src/art/dishes.gd")

const FILM := Color(0.55, 0.78, 1.0)  # of frozen food
const COW := Color(0.31, 0.19, 0.27)  # the dark of her coat: her face is on the milk
const BUTTER := Color(1.0, 0.85, 0.42)
const ALMOND := Color(0.72, 0.45, 0.24)
## What is inside -> [its pack, its colour, the colour of the food].
const KINDS := {
	"flour": ["paper", Palette.BLUE, Palette.MUSTARD],
	"raw_pasta": ["film", Food.PASTA_RAW, Palette.BLUE], "raw_lentils": ["film", Food.LEAF, Palette.PAPER], "semolina": ["film", Palette.MUSTARD, Palette.PAPER],
	"red_beans": ["film", Palette.RED, Palette.PAPER], "raw_rice": ["film", Palette.BLUE, Palette.PAPER],
	"raw_fries": ["film", FILM, Palette.PAPER], "raw_beans": ["film", FILM, Palette.PAPER], "raw_broccoli": ["film", FILM, Palette.PAPER],
	"raw_peas": ["film", FILM, Palette.PAPER], "prawns": ["film", FILM, Palette.PAPER],
	"sauce": ["tin", Food.TOMATO, Palette.STEEL], "ragu": ["jar", Palette.YELLOW, Food.RAGU], "curry_sauce": ["jar", Palette.RED, Dishes.CURRY],
	"milk": ["carton", COW, Palette.BLUE], "cream": ["carton", Color(0.56, 0.74, 0.9), Palette.BLUE], "butter": ["block", Palette.BLUE, BUTTER],
	"mayo": ["jar", Palette.BLUE, Color(1.0, 0.92, 0.62)], "sugar": ["paper", Color(0.95, 0.6, 0.6), Palette.CHINA],
	"almonds": ["film", Palette.MUSTARD, Palette.PAPER], "breadcrumbs": ["paper", Palette.ORANGE, Palette.MUSTARD],
	"bacon": ["punnet", Food.BACON, Palette.PAPER],
}
## How small each pack is on the shelves, and whether it lies on its back there.
const STORED := {"paper": 0.62, "film": 0.62, "tin": 0.55, "jar": 0.57, "carton": 0.52, "block": 0.6, "punnet": 0.62}
const HELD := 0.7  # …and in the hands of a cook: hardly bigger, or it would seem to grow
const LYING := ["paper", "film"]
const FROZEN := ["raw_fries", "raw_beans", "raw_broccoli", "raw_peas", "prawns"]  # in packets that fill their box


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
			_paper_bag(parent, look[1], look[2], good)
		"film":
			_film_bag(parent, good, look[1], look[2])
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


## Flat at the bottom, its top folded over twice. Ears of wheat on it, or sugar cubes.
static func _paper_bag(parent: Node, band: Color, wheat: Color, good := "flour") -> void:
	var levels := [[-0.16, 0.0, 0.0], [-0.16, 0.108, 0.058], [-0.156, 0.114, 0.063], [-0.08, 0.119, 0.069], [0.02, 0.12, 0.07], [0.075, 0.117, 0.062], [0.115, 0.115, 0.04], [0.135, 0.114, 0.022], [0.15, 0.114, 0.018], [0.15, 0.0, 0.0]]
	Shapes.part(parent, Shapes.sack("paper_bag", levels, 6.0), Vector3.ZERO, Palette.PAPER, "fabric")
	Shapes.rbox(parent, Vector3(0.232, 0.042, 0.046), Vector3(0, 0.142, 0.006), Palette.PAPER.darkened(0.05), 0.012, "fabric")
	Shapes.part(parent, Shapes.sack("paper_band", [[-0.085, 0.1205, 0.0705], [-0.03, 0.1225, 0.0725], [0.03, 0.1225, 0.0722], [0.052, 0.1205, 0.068]], 6.0), Vector3.ZERO, band)
	if good == "breadcrumbs":
		for i in 11:
			var crumb := Shapes.sphere(parent, 0.0062 + 0.0022 * (i % 3), 0.0124 + 0.0044 * (i % 3), Vector3(0.017 * sqrt(i) * cos(i * 2.4), -0.017 + 0.0145 * sqrt(i) * sin(i * 2.4), 0.0725), Palette.PAPER)
			crumb.scale.z = 0.5
		return
	if good == "sugar":
		for i in 3:
			var cube := Shapes.rbox(parent, Vector3(0.036, 0.036, 0.012), Vector3([-0.024, 0.024, 0.001][i], -0.042 if i < 2 else -0.001, 0.073), wheat, 0.005)
			cube.rotation.z = [0.08, -0.1, 0.2][i]
		return
	for side: float in [-1.0, 0.0, 1.0]:  # ears of wheat
		var ear := Shapes.pivot(parent, Vector3(side * 0.012, -0.072, 0.076))
		ear.rotation.z = -side * 0.42
		Shapes.rbox(ear, Vector3(0.0045, 0.075, 0.004), Vector3(0, 0.035, 0), wheat, 0.002)
		for i in 7:
			var grain := Shapes.sphere(ear, 0.5, 1.0, Vector3((0.0 if i == 6 else 0.0085 * (-1 if i % 2 else 1)), 0.052 + int(i / 2.0) * 0.0135, 0.001), wheat)
			grain.scale = Vector3(0.0125, 0.021, 0.008)
			grain.rotation.z = 0.0 if i == 6 else 0.45 * (1 if i % 2 else -1)


## Puffy, welded at both ends, with a picture of what is inside.
static func _film_bag(parent: Node, good: String, film: Color, label: Color) -> void:
	var levels := [[-0.152, 0.0, 0.0], [-0.152, 0.113, 0.003], [-0.132, 0.113, 0.004], [-0.124, 0.111, 0.012], [-0.1, 0.108, 0.036], [-0.05, 0.106, 0.056], [0.0, 0.106, 0.06], [0.05, 0.106, 0.055], [0.1, 0.108, 0.034], [0.124, 0.111, 0.012], [0.132, 0.113, 0.004], [0.152, 0.113, 0.003], [0.152, 0.0, 0.0]]
	Shapes.part(parent, Shapes.sack("film_bag", levels, 3.2, 0.13), Vector3.ZERO, film, "enamel")
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(parent, Vector3(0.224, 0.017, 0.01), Vector3(0, side * 0.143, 0), film.darkened(0.12), 0.004)
	Shapes.part(parent, Shapes.sack("film_label", [[-0.057, 0.0, 0.0], [-0.057, 0.066, 0.004], [-0.05, 0.072, 0.007], [0.05, 0.072, 0.007], [0.057, 0.066, 0.004], [0.057, 0.0, 0.0]], 5.0), Vector3(0, 0, 0.057), label)
	var food := Shapes.pivot(parent, Vector3(0, 0, 0.0635))
	food.rotation.x = PI / 2.0
	food.scale = Vector3(1, 0.5, 1)
	match good:
		"raw_pasta":
			Food.pasta_pile(food, Vector3.ZERO, Food.PASTA_RAW).scale *= 0.95
		"raw_fries":
			Food.fries_pile(food, Vector3.ZERO, Food.FRIES_DONE).scale *= 0.85
		"raw_beans":
			Food.bean_pile(food, Vector3.ZERO, Food.BEANS_DONE).scale *= 0.85
		"raw_broccoli":
			Food.broccoli_pile(food, Vector3.ZERO, Food.BROCCOLI_DONE).scale *= 0.95
		"raw_peas":
			Food.pea_pile(food, Vector3.ZERO, Food.PEAS_DONE).scale *= 0.95
		"prawns":
			for i in 2:
				Dishes.prawn(food, Vector3((i - 0.5) * 0.056, 0.004, 0.012 * (i - 0.5)), 0.062)
		"almonds":
			for i in 9:
				var nut := Shapes.sphere(food, 0.5, 1.0, Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.0145 * sqrt(i) + Vector3(0, 0.01, 0), ALMOND, "smooth")
				nut.scale = Vector3(0.02, 0.016, 0.034)
				nut.rotation.y = i * 1.9
		_:
			var served: Color = {"raw_lentils": Dishes.LENTILS, "semolina": Dishes.SEMOLINA, "red_beans": Dishes.KIDNEY, "raw_rice": Dishes.RICE}[good]
			Dishes.mound(food, Vector3.ZERO, good, 0.05, served)


## With a rim at both ends, ribs, and a tomato on its label.
static func _tin(parent: Node, label: Color, metal: Color) -> void:
	var side := PackedVector2Array([Vector2(0, 0.093), Vector2(0.047, 0.093), Vector2(0.051, 0.097), Vector2(0.056, 0.097), Vector2(0.06, 0.093), Vector2(0.087, 0.093), Vector2(0.091, 0.097), Vector2(0.096, 0.097), Vector2(0.1, 0.093), Vector2(0.117, 0.093), Vector2(0.119, 0.1), Vector2(0.128, 0.104), Vector2(0.134, 0.1), Vector2(0.134, 0.093), Vector2(0.127, 0.088), Vector2(0.127, -0.088), Vector2(0.134, -0.093), Vector2(0.134, -0.1), Vector2(0.128, -0.104), Vector2(0.118, -0.1), Vector2(0, -0.1)])
	Shapes.part(parent, Shapes.lathe(side, 64), Vector3.ZERO, metal, "enamel")
	Shapes.part(parent, Shapes.lathe(PackedVector2Array([Vector2(0.127, 0.072), Vector2(0.1295, 0.07), Vector2(0.1295, -0.07), Vector2(0.127, -0.072)]), 64), Vector3.ZERO, label)
	for y: float in [-0.057, 0.057]:
		Shapes.ring(parent, 0.1275, 0.1308, Vector3(0, y, 0), Palette.PAPER)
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
		Shapes.ring(parent, 0.1205, 0.1238, Vector3(0, y, 0), lid)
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
		var drop := Shapes.part(parent, Shapes.lathe(PackedVector2Array([Vector2(0, 0.03), Vector2(0.004, 0.022), Vector2(0.012, 0.006), Vector2(0.0165, -0.006), Vector2(0.0145, -0.017), Vector2(0.008, -0.023), Vector2(0, -0.025)]), 28), Vector3(0, -0.03, 0.0925), Palette.CHINA)
		drop.scale.z = 0.35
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
	var it := Shapes.part(parent, Shapes.lathe(PackedVector2Array([Vector2(0, 0.0), Vector2(0.5, 0.0), Vector2(0.5, -1.0)]), 40), Vector3(at.x, at.y, 0.0922 + layer * 0.0004), color)
	it.basis = Basis(Vector3.BACK, turn) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(size.x, 0.0004, size.y))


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
