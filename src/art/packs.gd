extends RefCounted
## What food is sold in: paper bags, film bags, tins, jars, cartons and tubs. Each stands
## around `parent`, its picture facing +z, at the size it has in the hands of a cook.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Food = preload("res://src/art/food.gd")
const Dishes = preload("res://src/art/dishes.gd")

const FILM := Color(0.55, 0.78, 1.0)  # of frozen food
## What is inside -> [its pack, its colour, the colour of the food].
const KINDS := {
	"flour": ["paper", Palette.BLUE, Palette.MUSTARD],
	"raw_pasta": ["film", Food.PASTA_RAW, Palette.BLUE], "raw_lentils": ["film", Food.LEAF, Palette.PAPER], "semolina": ["film", Palette.MUSTARD, Palette.PAPER],
	"red_beans": ["film", Palette.RED, Palette.PAPER], "raw_rice": ["film", Palette.BLUE, Palette.PAPER],
	"raw_fries": ["film", FILM, Palette.PAPER], "raw_beans": ["film", FILM, Palette.PAPER], "raw_broccoli": ["film", FILM, Palette.PAPER],
	"raw_peas": ["film", FILM, Palette.PAPER], "prawns": ["film", FILM, Palette.PAPER],
	"sauce": ["tin", Food.TOMATO, Palette.STEEL], "ragu": ["jar", Palette.YELLOW, Food.RAGU], "curry_sauce": ["jar", Palette.RED, Dishes.CURRY],
	"carbo": ["carton", Food.BACON, Palette.BLUE], "cream": ["carton", Palette.BLUE, Palette.BLUE], "batter": ["carton", Palette.YELLOW, Palette.YELLOW],
	"frangipane": ["tub", Palette.MUSTARD, Dishes.FRANGIPANE],
}
## How small each pack is on the shelves, and whether it lies on its back there.
const STORED := {"paper": 0.62, "film": 0.62, "tin": 0.5, "jar": 0.52, "carton": 0.46, "tub": 0.5}
const LYING := ["paper", "film"]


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
			_paper_bag(parent, look[1], look[2])
		"film":
			_film_bag(parent, good, look[1], look[2])
		"tin":
			_tin(parent, look[1], look[2])
		"jar":
			_jar(parent, look[1], look[2])
		"carton":
			_carton(parent, look[1], look[2])
		"tub":
			_tub(parent, look[1], look[2])


## The same, small, as it is put away.
static func stored(parent: Node, good: String) -> void:
	var kind: String = KINDS[good][0]
	var it := Shapes.pivot(parent)
	build(it, good)
	it.scale = Vector3.ONE * STORED[kind]
	if kind in LYING:
		it.rotation.x = -PI / 2.0


## Flat at the bottom, its top folded over twice.
static func _paper_bag(parent: Node, band: Color, wheat: Color) -> void:
	var levels := [[-0.16, 0.0, 0.0], [-0.16, 0.108, 0.058], [-0.156, 0.114, 0.063], [-0.08, 0.119, 0.069], [0.02, 0.12, 0.07], [0.075, 0.117, 0.062], [0.115, 0.115, 0.04], [0.135, 0.114, 0.022], [0.15, 0.114, 0.018], [0.15, 0.0, 0.0]]
	Shapes.part(parent, Shapes.sack("paper_bag", levels, 6.0), Vector3.ZERO, Palette.PAPER, "fabric")
	Shapes.rbox(parent, Vector3(0.232, 0.042, 0.046), Vector3(0, 0.142, 0.006), Palette.PAPER.darkened(0.05), 0.012, "fabric")
	Shapes.part(parent, Shapes.sack("paper_band", [[-0.085, 0.1205, 0.0705], [-0.03, 0.1225, 0.0725], [0.03, 0.1225, 0.0722], [0.052, 0.1205, 0.068]], 6.0), Vector3.ZERO, band)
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
	Shapes.part(parent, Shapes.sack("carton_band", [[-0.075, 0.0925, 0.0925], [-0.072, 0.0936, 0.0936], [0.012, 0.0936, 0.0936], [0.015, 0.0925, 0.0925]], 14.0), Vector3.ZERO, band)
	var on_slope := Shapes.pivot(parent, Vector3(0, 0.094, 0.052))
	on_slope.rotation.x = 0.85
	Shapes.part(on_slope, Shapes.lathe(PackedVector2Array([Vector2(0, 0.026), Vector2(0.021, 0.026), Vector2(0.026, 0.022), Vector2(0.027, 0.004), Vector2(0.033, 0.003), Vector2(0.034, -0.006), Vector2(0, -0.006)]), 96, 24, 0.012), Vector3.ZERO, stopper)
	var drop := Shapes.part(parent, Shapes.lathe(PackedVector2Array([Vector2(0, 0.03), Vector2(0.004, 0.022), Vector2(0.012, 0.006), Vector2(0.0165, -0.006), Vector2(0.0145, -0.017), Vector2(0.008, -0.023), Vector2(0, -0.025)]), 28), Vector3(0, -0.03, 0.0925), Palette.CHINA)
	drop.scale.z = 0.35


## An oval printed on something round, `half` its size, turned by `turn`.
static func _spot(parent: Node, around: float, half: Vector2, y: float, color: Color, turn := 0.0) -> void:
	Shapes.part(parent, Shapes.printed(around, half, turn), Vector3(0, y, 0), color)


static func _tub(parent: Node, band: Color, inside: Color) -> void:
	bowl(parent, 0.15, 0.12, Palette.CHINA)
	Shapes.part(parent, Shapes.lathe(PackedVector2Array([Vector2(0.142, 0.02), Vector2(0.144, 0.018), Vector2(0.1355, -0.026), Vector2(0.1325, -0.028)]), 64), Vector3.ZERO, band)
	var line := PackedVector2Array([Vector2(0, 0.062), Vector2(0.012, 0.058), Vector2(0.03, 0.05), Vector2(0.044, 0.054), Vector2(0.06, 0.046), Vector2(0.078, 0.05), Vector2(0.096, 0.042), Vector2(0.115, 0.045), Vector2(0.138, 0.036), Vector2(0, 0.036)])
	Shapes.part(parent, Shapes.lathe(line, 48), Vector3.ZERO, inside)


## A round bowl with a thick edge, hollow. Its middle is at half its height.
static func bowl(parent: Node, radius: float, high: float, color: Color) -> void:
	var h := high / 2.0
	var line := PackedVector2Array([Vector2(0, -h * 0.78), Vector2(radius * 0.6, -h * 0.74), Vector2(radius * 0.78, -h * 0.5), Vector2(radius * 0.88, h * 0.2), Vector2(radius * 0.93, h * 0.98), Vector2(radius * 0.97, h * 1.06), Vector2(radius, h), Vector2(radius, h * 0.88), Vector2(radius * 0.96, h * 0.8), Vector2(radius * 0.93, h * 0.2), Vector2(radius * 0.84, -h * 0.6), Vector2(radius * 0.74, -h * 0.92), Vector2(radius * 0.62, -h), Vector2(0, -h)])
	Shapes.part(parent, Shapes.lathe(line, 64), Vector3.ZERO, color, "enamel")
