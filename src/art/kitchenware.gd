extends RefCounted
## What cooks hang on the kitchen's walls, sold in the shop (config.gd), and the shelf over the sink, in
## the styles players choose from.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Utensils = preload("res://src/art/utensils.gd")

const WOOD := Color(0.74, 0.53, 0.35)
const PALE_WOOD := Color(0.86, 0.69, 0.48)
const COPPER := Color(0.83, 0.49, 0.32)
const BRASS := Color(0.86, 0.66, 0.3)
const ENAMEL := Color(0.96, 0.92, 0.84)
const BLUE := Color(0.3, 0.5, 0.75)
const IRON := Color(0.37, 0.31, 0.35)

## `metal`: the brackets; `board`: the shelf.
const STYLES := [
	{"kind": "copper", "metal": BRASS, "board": WOOD, "dots": [BRASS, COPPER]},
	{"kind": "enamel", "metal": BLUE, "board": PALE_WOOD, "dots": [BLUE, ENAMEL]},
	{"kind": "country", "metal": Palette.DARK, "board": PALE_WOOD, "dots": [Palette.DARK, PALE_WOOD]},
]
const IN_FRONT := 0.028  # of the wall
const MIDDLE := -0.145  # of the shelf, in front of the wall

var _style: Dictionary
var _metal: Color  # of the rail and its hooks
var _on: Node3D


func _init(parent: Node3D, style: int) -> void:
	_style = STYLES[style]
	_metal = _style.metal
	_on = Shapes.pivot(parent)


# --- On a wall ---

## `kind`: one of the DECOR of config.gd. The wall is at z = 0 and the kitchen toward -z; what hangs starts at the origin and goes down.
static func hang(parent: Node3D, kind: String) -> void:
	var it := new(parent, 0)
	match kind:
		"pans":
			it._bar(1.24)
			var x := 0.44
			for r: float in [0.14, 0.12, 0.1]:  # smaller and smaller
				it._pan(x, r, 0.09, COPPER, BRASS)
				x -= r * 1.9 + 0.05
			it._pan(-0.46, 0.13, 0.04, IRON, Palette.DARK)
		"tools":
			it._bar(1.0)
			Utensils.metal(it._on, IN_FRONT)
		"wooden_tools":
			Utensils.wooden(it._on)
		"spices":
			it._spices()
		"herbs":
			it._metal = WOOD
			Shapes.rod(it._on, Vector3(-0.75, 0.012, -IN_FRONT), Vector3(0.75, 0.012, -IN_FRONT), 0.014, WOOD, "wood")
			for x: float in [-0.72, 0.72]:
				Shapes.rbox(it._on, Vector3(0.04, 0.06, 0.04), Vector3(x, 0.01, -0.018), WOOD.darkened(0.1), 0.01, "wood")
			for x: float in [0.55, 0.0]:
				it._garlic(x)
			it._herbs(0.27, Color(0.5, 0.62, 0.38))
			it._herbs(-0.27, Color(0.62, 0.56, 0.72))
			it._herbs(-0.55, Color(0.45, 0.58, 0.36))


func _bar(long: float) -> void:
	const HIGH := 0.012
	var end := long / 2.0
	Shapes.rod(_on, Vector3(-end, HIGH, -IN_FRONT), Vector3(end, HIGH, -IN_FRONT), 0.0095, _metal)
	for side: float in [-1.0, 1.0]:
		var x := side * (end - 0.05)
		Shapes.rod(_on, Vector3(x, HIGH, -IN_FRONT), Vector3(x, HIGH, 0), 0.008, _metal)
		Shapes.cylinder(_on, 0.022, 0.01, Vector3(x, HIGH, -0.005), _metal, "smooth").rotation.x = PI / 2.0
		Shapes.sphere(_on, 0.017, 0.034, Vector3(side * end, HIGH, -IN_FRONT), _metal, "smooth")


## A narrow shelf with jars and two herbs in pots.
func _spices() -> void:
	const TOP := -0.2
	const DEEP := -0.078
	Shapes.rbox(_on, Vector3(1.5, 0.032, 0.15), Vector3(0, TOP - 0.016, -0.075), PALE_WOOD, 0.01, "wood")
	for x: float in [-0.56, 0.56]:
		Shapes.rbox(_on, Vector3(0.03, 0.09, 0.09), Vector3(x, TOP - 0.07, -0.05), WOOD, 0.012, "wood")
	var inside := [Color(0.88, 0.62, 0.28), Color(0.78, 0.35, 0.26), Color(0.6, 0.66, 0.4), Color(0.95, 0.88, 0.72), Color(0.6, 0.42, 0.3)]
	for i in inside.size():
		var at := Vector3(0.52 - i * 0.15, TOP, DEEP)
		Shapes.cylinder(_on, 0.052, 0.1, at + Vector3(0, 0.052, 0), inside[i], "grain")
		Shapes.cylinder(_on, 0.054, 0.014, at + Vector3(0, 0.104, 0), ENAMEL, "enamel")
		Shapes.cylinder(_on, 0.05, 0.026, at + Vector3(0, 0.122, 0), Color(0.82, 0.64, 0.44), "wood")
	var pot := Shapes.turned([Vector2(0, 0.09), Vector2(0.056, 0.09), Vector2(0.066, 0.1), Vector2(0.068, 0.085), Vector2(0.056, 0.03), Vector2(0.046, 0), Vector2(0, 0)])
	for green: Array in [[-0.34, Color(0.42, 0.62, 0.36)], [-0.56, Color(0.53, 0.65, 0.42)]]:
		var at := Vector3(green[0], TOP, DEEP)
		Shapes.part(_on, pot, at, Color(0.8, 0.48, 0.36), "grain")
		for n in 22:
			var a := n * 2.4
			var r := 0.012 + 0.011 * sqrt(n)
			var leaf := Shapes.sphere(_on, 0.019, 0.036, at + Vector3(cos(a) * r, 0.17 - r * 0.9 + 0.01 * (n % 3), sin(a) * r), green[1].lightened(0.05 * (n % 3)), "smooth")
			leaf.rotation = Vector3(sin(a) * 0.7, a, -cos(a) * 0.7)


## Something that hangs there, by a hook.
func _hung(x: float) -> Node3D:
	const ROUND := 0.016
	const STEPS := 7
	var it := Shapes.pivot(_on, Vector3(x, 0, -IN_FRONT))
	for i in STEPS:
		var ends := [i, i + 1].map(func(k): return -0.4 + k * 0.62).map(func(a): return Vector3(0, 0.012 + cos(a) * ROUND, sin(a) * ROUND))
		Shapes.rod(it, ends[0], ends[1], 0.0035, _metal)
	return it


## Its bottom toward the kitchen.
func _pan(x: float, r: float, deep: float, color: Color, grip: Color) -> void:
	var it := _hung(x)
	var long := 0.17 + r * 0.35
	Shapes.rbox(it, Vector3(0.026, long, 0.012), Vector3(0, -0.015 - long / 2.0, 0), grip, 0.006, "smooth")
	var body := Shapes.pivot(it, Vector3(0, -long - r + 0.012, 0.012))
	body.rotation.x = -PI / 2.0
	Shapes.part(body, Shapes.lathe(PackedVector2Array([Vector2(0, deep), Vector2(r * 0.86, deep), Vector2(r * 0.94, deep - 0.006), Vector2(r * 0.975, deep - 0.02), Vector2(r, 0.004), Vector2(r + 0.006, 0), Vector2(r, -0.004), Vector2(r - 0.008, 0), Vector2(r * 0.95, deep - 0.02), Vector2(0, deep - 0.008)]), 56), Vector3.ZERO, color, "smooth")
	Shapes.ring(body, r * 0.6, r * 0.63, Vector3(0, deep + 0.0005, 0), color.darkened(0.1), "smooth")


func _garlic(x: float) -> void:
	var it := _hung(x)
	Shapes.rod(it, Vector3(0, -0.01, 0), Vector3(0, -0.36, 0), 0.01, Color(0.85, 0.78, 0.58))
	var bulb := Shapes.turned([Vector2(0, 0.045), Vector2(0.007, 0.04), Vector2(0.012, 0.024), Vector2(0.03, 0.006), Vector2(0.033, -0.01), Vector2(0.022, -0.024), Vector2(0, -0.027)], 7)
	for i in 9:
		var side := i % 3  # left, right, in front
		var one := Shapes.part(it, bulb, Vector3([-0.026, 0.028, 0.0][side], -0.1 - i * 0.032, [0.0, 0.0, -0.012][side]), Color(0.97, 0.93, 0.86), "smooth")
		one.rotation.z = [-0.7, 0.7, 0.1][side]


## A bunch that dries, its leaves down.
func _herbs(x: float, green: Color) -> void:
	var it := _hung(x)
	var tie := Vector3(0, -0.06, 0)
	for i in 11:
		var a := i * 2.4
		var end := Vector3(cos(a) * 0.05, -0.24 - 0.03 * (i % 3), sin(a) * 0.026)
		Shapes.rod(it, tie, end, 0.0035, green.darkened(0.15))
		for j in 6:
			var around := a + j * 2.1
			var leaf := Shapes.sphere(it, 0.014, 0.03, tie.lerp(end, 0.4 + j * 0.12) + Vector3(cos(around), 0, sin(around)) * 0.011, green.lightened(0.06 * (j % 2)), "smooth")
			leaf.rotation = Vector3(0.5, j, cos(a) * 0.5)
	Shapes.cylinder(it, 0.016, 0.02, tie + Vector3(0, -0.015, 0), Color(0.85, 0.72, 0.5))


# --- On the shelf ---

## Its top at the origin, the wall at z = 0 and the kitchen toward -z.
static func shelf(parent: Node3D, style: int) -> void:
	var it := new(parent, style)
	it._board()
	match it._style.kind:
		"copper":
			for pot: Array in [[-0.66, 0.115], [-0.4, 0.095], [-0.18, 0.075]]:
				it._stew_pot(pot[0], pot[1])
			it._spoon_jar(0.2, ENAMEL)
			it._bowls(ENAMEL)
		"enamel":
			for tin: Array in [[-0.7, 0.085, 0.23], [-0.5, 0.075, 0.19], [-0.33, 0.065, 0.15]]:
				it._tin(tin[0], tin[1], tin[2])
			it._jug(0.0)
			it._spoon_jar(0.32, ENAMEL)
			it._bowls(Color(0.62, 0.75, 0.86))
		"country":
			var inside := [Color(0.93, 0.78, 0.45), Color(0.62, 0.42, 0.28), Color(0.95, 0.9, 0.78), Color(0.78, 0.42, 0.3), Color(0.63, 0.68, 0.42)]
			for i in inside.size():
				it._glass_jar(-0.74 + i * 0.17, [0.22, 0.17, 0.2, 0.15, 0.18][i], inside[i])
			it._spoon_jar(0.27, Color(0.8, 0.72, 0.62))
			it._bowls(ENAMEL)
	Shapes.merge(it._on, "shelf|" + it._style.kind)


func _board() -> void:
	Shapes.rbox(_on, Vector3(1.75, 0.036, 0.27), Vector3(0, -0.018, MIDDLE), _style.board, 0.012, "wood")
	for x: float in [-0.62, 0.62]:
		Shapes.rod(_on, Vector3(x, -0.036, -0.25), Vector3(x, -0.215, -0.012), 0.008, _style.metal)
		Shapes.rod(_on, Vector3(x, -0.03, -0.012), Vector3(x, -0.23, -0.012), 0.008, _style.metal)


func _stew_pot(x: float, r: float) -> void:
	Shapes.part(_on, Shapes.lathe(PackedVector2Array([Vector2(0, r * 1.2), Vector2(r * 0.4, r * 1.18), Vector2(r * 0.8, r * 1.1), Vector2(r * 1.03, r * 1.02), Vector2(r * 1.05, r * 0.98), Vector2(r, r * 0.95), Vector2(r, 0.02), Vector2(r * 0.93, 0), Vector2(0, 0)])), Vector3(x, 0, MIDDLE), COPPER, "smooth")
	Shapes.sphere(_on, r * 0.13, r * 0.26, Vector3(x, r * 1.27, MIDDLE), BRASS, "smooth")
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(_on, Vector3(0.035, 0.012, 0.05), Vector3(x + side * (r + 0.012), r * 0.72, MIDDLE), BRASS, 0.005, "smooth")


## For flour, sugar and coffee, with a blue line under the lid.
func _tin(x: float, r: float, high: float) -> void:
	var at := Vector3(x, 0, MIDDLE)
	Shapes.cylinder(_on, r, high, at + Vector3(0, high / 2.0, 0), ENAMEL, "enamel")
	Shapes.cylinder(_on, r + 0.003, 0.02, at + Vector3(0, high - 0.005, 0), BLUE, "enamel")
	Shapes.part(_on, Shapes.lathe(PackedVector2Array([Vector2(0, 0.024), Vector2(r * 0.6, 0.02), Vector2(r * 0.88, 0.012), Vector2(r, 0.003), Vector2(r, 0), Vector2(0, 0)])), at + Vector3(0, high + 0.005, 0), ENAMEL, "enamel")
	Shapes.sphere(_on, 0.013, 0.022, at + Vector3(0, high + 0.036, 0), BLUE, "enamel")


func _jug(x: float) -> void:
	var at := Vector3(x, 0, MIDDLE)
	Shapes.part(_on, Shapes.turned([Vector2(0.05, 0.225), Vector2(0.066, 0.232), Vector2(0.07, 0.226), Vector2(0.058, 0.19), Vector2(0.06, 0.16), Vector2(0.088, 0.09), Vector2(0.09, 0.05), Vector2(0.075, 0.005), Vector2(0, 0)]), at, ENAMEL, "enamel")
	Shapes.ring(_on, 0.05, 0.073, at + Vector3(0, 0.231, 0), BLUE, "enamel")
	for i in 14:  # its handle
		var ends := [i, i + 1].map(func(k): return Vector2.from_angle(-1.2 + k * 0.183) * Vector2(0.05, 0.075) + Vector2(0.062, 0.13))
		Shapes.rod(_on, at + Vector3(ends[0].x, ends[0].y, 0), at + Vector3(ends[1].x, ends[1].y, 0), 0.008, BLUE, "enamel")


func _glass_jar(x: float, high: float, inside: Color) -> void:
	var at := Vector3(x, 0, MIDDLE)
	Shapes.part(_on, Shapes.lathe(PackedVector2Array([Vector2(0, high * 0.8), Vector2(0.056, high * 0.8), Vector2(0.063, high * 0.76), Vector2(0.063, 0.014), Vector2(0.055, 0.004), Vector2(0, 0.004)])), at, inside, "grain")
	Shapes.part(_on, Shapes.turned([Vector2(0.05, high), Vector2(0.056, high), Vector2(0.057, high * 0.93), Vector2(0.069, high * 0.85), Vector2(0.07, high * 0.5), Vector2(0.07, 0.012), Vector2(0.062, 0), Vector2(0, 0)]), at, Color(0.88, 0.95, 0.97, 0.3), "smooth")
	Shapes.cylinder(_on, 0.052, 0.03, at + Vector3(0, high + 0.008, 0), Color(0.82, 0.64, 0.44))


## A stoneware jar with wooden spoons in it.
func _spoon_jar(x: float, color: Color) -> void:
	var at := Vector3(x, 0, MIDDLE)
	Shapes.part(_on, Shapes.turned([Vector2(0, 0.1), Vector2(0.05, 0.1), Vector2(0.057, 0.12), Vector2(0.058, 0.14), Vector2(0.064, 0.145), Vector2(0.069, 0.138), Vector2(0.067, 0.12), Vector2(0.071, 0.06), Vector2(0.066, 0.01), Vector2(0.058, 0), Vector2(0, 0)]), at, color, "enamel")
	for i in 4:
		var a := i * TAU / 4.0 + 0.5
		var tip := at + Vector3(cos(a) * 0.07, 0.29 + 0.02 * (i % 2), sin(a) * 0.045)
		Shapes.rod(_on, at + Vector3(-cos(a) * 0.02, 0.05, 0), tip, 0.0075, WOOD.lightened(0.1 * (i % 2)))
		if i % 2 == 0:
			Shapes.sphere(_on, 0.024, 0.066, tip, WOOD, "smooth").scale.z = 0.4
		else:
			Shapes.rbox(_on, Vector3(0.036, 0.07, 0.01), tip, WOOD.lightened(0.1), 0.005, "wood")


## `between`: the colour of the second one.
func _bowls(between: Color) -> void:
	var bowl := Shapes.turned([Vector2(0, 0.012), Vector2(0.05, 0.016), Vector2(0.085, 0.045), Vector2(0.098, 0.08), Vector2(0.102, 0.084), Vector2(0.105, 0.078), Vector2(0.092, 0.04), Vector2(0.055, 0.006), Vector2(0.045, 0), Vector2(0, 0)])
	for i in 3:
		Shapes.part(_on, bowl, Vector3(0.62, i * 0.03, MIDDLE), between if i == 1 else ENAMEL, "enamel")
