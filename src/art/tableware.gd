extends RefCounted
## Plates, glasses and trays, and a kid's whole meal tray.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Food = preload("res://src/art/food.gd")
const Settle = preload("res://src/art/settle.gd")

const TRAY := Vector3(0.48, 0.03, 0.32)
# From one to the next in a stack.
const PLATE_STEP := 0.0155
## Helpings that would leave much of a plate empty are bigger there.
const FULLER := {"chicken": 1.14, "fish": 1.08, "omelette": 1.08, "croque": 0.92, "pasta": 1.3, "tomato_pasta": 1.3, "carbonara": 1.3, "beans": 1.2, "peas": 1.2, "mash": 1.25, "carrots": 1.2, "broccoli": 1.0}
## How far what lies beside another food is turned, and moved: along the edge of the plate, clear of the other.
const BESIDE := {"fish": [1.8, Vector3.ZERO], "omelette": [1.3, Vector3(-0.001, 0, 0)], "quiche": [0.95, Vector3(0.008, 0, 0.004)], "croque": [-0.12, Vector3(-0.003, 0, 0)], "cordon": [0.45, Vector3(-0.006, 0, 0)]}
const ALONE := {"pizza": PI + 0.2}  # its tip toward who eats
const TRAY_STEP := 0.012
const TRAY_FLOOR := 0.004  # above its foot: trays are thin
const GLASS_STEP := 0.034
const SAUCE := Color(0.82, 0.36, 0.25)
const CRUMBS := [Color(0.7, 0.45, 0.22), Color(0.84, 0.62, 0.3)]
const CLEAR := Color(0.8, 0.93, 0.96, 0.28)
const CLEAR_EDGE := Color(0.88, 0.97, 1.0, 0.6)


## A kid's meal tray, the same in the line and in a cook's hands.
## Returns its pieces, to show or hide: {"tray", "cutlery", "plate", "glass", "food", "extras"}.
static func meal(parent: Node, foods: Array, pos := Vector3.ZERO) -> Dictionary:
	var whole := tray(parent, TRAY, pos)
	var base := Shapes.pivot(whole, Vector3(0, TRAY_FLOOR - TRAY.y, 0))  # what lies on it
	var cutlery := Shapes.pivot(base)
	# A fork and a knife on a folded napkin.
	Shapes.rbox(cutlery, Vector3(0.062, 0.006, 0.2), Vector3(-0.187, 0.018, 0), Palette.PAPER, 0.003, "fabric")
	for piece: Array in [["fork", -0.2], ["knife", -0.174]]:
		utensil(cutlery, piece[0], Vector3(piece[1], 0.0235, -0.085)).rotation.x = PI / 2.0
	Settle.whole(cutlery, "cutlery")
	var food := Shapes.pivot(base, Vector3(-0.015, 0.025, 0))
	put_food(food, foods)
	return {
		"tray": whole,
		"cutlery": cutlery,
		"plate": plate(base, Vector3(-0.015, 0.024, 0), 0.128),
		"glass": glass(base, Vector3(0.175, 0.06, 0.09)),
		"food": food,
		"extras": Shapes.pivot(base, Vector3(0.175, 0.017, -0.095)),
	}


## What is on the plate: one food in the middle, or two side by side.
static func put_food(food: Node3D, foods: Array) -> void:
	if "bread" in foods:  # on the edge
		Food.helping(food, Vector3(0.02, 0.004, 0.088), "bread")
		foods = foods.filter(func(one): return one != "bread")
	for i in foods.size():
		var x := 0.0 if foods.size() == 1 else (-0.044 if i == 0 else 0.047)
		var one := Shapes.pivot(food, Vector3(x, 0, 0))
		var key := "plate|%s|%.3f" % [foods[i], x]
		if not Settle.again(one, key):
			Food.helping(one, Vector3.ZERO, foods[i])
			Settle.whole(one, key)
		one.scale = Vector3.ONE * FULLER.get(foods[i], 1.0)
		if foods.size() == 1:
			one.rotation.y = ALONE.get(foods[i], 0.0)
		elif BESIDE.has(foods[i]):
			one.rotation.y = BESIDE[foods[i]][0]
			one.position += BESIDE[foods[i]][1]


## "fork", "knife" or "spoon", standing: the handle is at the bottom.
static func utensil(parent: Node, kind: String, pos: Vector3) -> Node3D:
	var n := Shapes.pivot(parent, pos)
	var steel := Palette.STEEL.lightened(0.15)
	Shapes.rbox(n, Vector3(0.013, 0.1, 0.005), Vector3(0, 0.05, 0), steel, 0.0024)
	Shapes.rbox(n, Vector3(0.007, 0.03, 0.005), Vector3(0, 0.11, 0), steel, 0.002)
	match kind:
		"fork":
			Shapes.rbox(n, Vector3(0.022, 0.022, 0.005), Vector3(0, 0.13, 0), steel, 0.0024)
			for i in 3:
				Shapes.rbox(n, Vector3(0.0045, 0.036, 0.004), Vector3(-0.0085 + i * 0.0085, 0.155, 0), steel, 0.0015)
		"knife":
			Shapes.rbox(n, Vector3(0.016, 0.075, 0.004), Vector3(0.001, 0.145, 0), steel, 0.0019)
		_:
			Shapes.sphere(n, 0.5, 1.0, Vector3(0, 0.145, 0), steel).scale = Vector3(0.027, 0.045, 0.008)
	return n


## Four round bins full of forks, knives and spoons, on a wooden stand.
static func cutlery_bins(parent: Node, pos: Vector3) -> void:
	var stand := Shapes.pivot(parent, pos)
	Shapes.rbox(stand, Vector3(0.31, 0.03, 0.31), Vector3(0, 0.015, 0), Palette.WOOD, 0.014, "wood")
	for i in 4:
		var x := -0.071 + (i % 2) * 0.142
		var z := -0.071 + int(i / 2.0) * 0.142
		var color: Color = [Palette.CORAL, Palette.MUSTARD, Palette.SAGE, Palette.COUNTER_BLUE][i]
		var bin := Shapes.lathe(PackedVector2Array([Vector2(0, 0.012), Vector2(0.051, 0.012), Vector2(0.056, 0.14), Vector2(0.06, 0.148),
			Vector2(0.065, 0.143), Vector2(0.063, 0.13), Vector2(0.057, 0.008), Vector2(0.05, 0.0), Vector2(0, 0.0)]))
		Shapes.part(stand, bin, Vector3(x, 0.03, z), color, "enamel")
		Shapes.ring(stand, 0.058, 0.067, Vector3(x, 0.174, z), Palette.CHINA, "enamel")
		for j in 9:
			var a := j * 2.4
			var out := 0.034 * sqrt(j / 8.0)
			var one := utensil(stand, ["fork", "knife", "spoon", "fork"][i], Vector3(x + cos(a) * out * 0.7, 0.045 + (j % 3) * 0.008, z + sin(a) * out * 0.7))
			one.rotation = Vector3(sin(a) * out * 4.0, a * 0.35, -cos(a) * out * 4.0)
			one.scale = Vector3(1.25, 1.12, 1.25)
	Shapes.merge(stand)


## What a meal leaves on a plate: smears of sauce, and crumbs.
static func dirt(plate_node: Node3D, r: float, seed := 0) -> void:
	var it := Shapes.pivot(plate_node)
	it.rotation.y = seed * 2.1
	it.scale = Vector3(r, r, r)
	var blob := PackedVector2Array()
	for i in 24:  # a bean
		var a := i * TAU / 24.0
		blob.append(Vector2(cos(a) * 0.34, sin(a) * 0.19 - 0.13 * cos(a) * cos(a)))
	var smear := Shapes.part(it, Shapes.slab("smear", blob, 0.03, 0.012), Vector3(-0.08, 0.016, -0.08), SAUCE, "smooth")
	smear.rotation.x = -PI / 2.0
	var line := []
	for i in 9:
		var a := lerpf(0.5, 2.0, i / 8.0)
		var thick := 0.045 * sin((i + 1) * PI / 10.0)
		line.append([Vector3(cos(a), 0, sin(a)) * 0.42, Vector3(cos(a), 0, sin(a)) * thick, Vector3(0, 0.012, 0)])
	Shapes.part(it, Shapes.loft("smear_line", line, 2, 10), Vector3(0, 0.012, 0), SAUCE.lightened(0.28), "smooth")
	for i in 11:
		var a := i * 2.4 + 0.4
		var far := 0.5 + 0.28 * fposmod(i * 0.62, 1.0)
		var crumb := Shapes.rbox(it, Vector3(0.075, 0.04, 0.05) * (0.8 + 0.25 * (i % 3)), Vector3(cos(a) * far, 0.03 + maxf(0.0, far - 0.66) * 0.35, sin(a) * far), CRUMBS[i % 2], 0.015)
		crumb.rotation.y = i * 1.3
	Shapes.merge(it, "dirt")


## Leftovers on a dirty plate.
static func leftovers(plate_node: Node, seed: int) -> void:
	Shapes.sphere(plate_node, 0.03, 0.013, Vector3(0.03, 0.01, 0.02), Food.STEAK_DONE)
	if seed % 3 != 2:
		Food.fries_pile(plate_node, Vector3(-0.035, 0.006, -0.02), Food.FRIES_DONE, 2, 0.06, seed)


## A white canteen plate (Arcopal style) with a blue rim.
static func plate(parent: Node, pos: Vector3, radius := 0.1, dirty := false) -> Node3D:
	var n := Shapes.pivot(parent, pos)
	# Profile: a flat well, a raised rim with a rounded lip, a foot underneath.
	var r := radius
	var c := Shapes.lathe(PackedVector2Array([
		Vector2(0, -0.02 * r), Vector2(0.6 * r, -0.02 * r), Vector2(0.7 * r, 0.0), Vector2(0.86 * r, 0.05 * r),
		Vector2(0.97 * r, 0.1 * r), Vector2(1.0 * r, 0.085 * r), Vector2(0.97 * r, 0.06 * r), Vector2(0.84 * r, 0.0),
		Vector2(0.66 * r, -0.05 * r), Vector2(0.6 * r, -0.08 * r), Vector2(0.55 * r, -0.08 * r), Vector2(0, -0.075 * r)]))
	Shapes.part(n, c, Vector3.ZERO, Palette.CHINA)
	_blue_rim(n, r)
	if dirty:
		dirt(n, r)
	# Shade in the well of the plate, and a shadow under it.
	Shapes.shadow(n, Vector2.ONE * r * 1.3, Vector3(0, 0.003, 0), r * 0.25, 0.1, true)
	Shapes.shadow(n, Vector2.ONE * r * 1.8, Vector3(0, -0.05 * r, 0), r * 0.3, 0.45, true)
	return n


## The blue band along the edge of a plate.
static func _blue_rim(plate_node: Node, r: float) -> void:
	var band := Shapes.lathe(PackedVector2Array([Vector2(0.9 * r, 0.074 * r), Vector2(0.97 * r, 0.106 * r), Vector2(1.006 * r, 0.09 * r), Vector2(1.0 * r, 0.075 * r)]))
	Shapes.part(plate_node, band, Vector3.ZERO, Palette.COUNTER_BLUE.darkened(0.1), "smooth")


## A canteen tray: one thin sheet with round corners and a soft lip. `pos` is the
## middle of `size`, and its foot is at the bottom of it.
static func tray(parent: Node, size: Vector3, pos: Vector3) -> MeshInstance3D:
	const LIP := 0.013
	var foot := -size.y / 2.0
	var sheet := Shapes.shell(Vector2(size.x, size.z), 0.055, PackedVector2Array([Vector2(9, foot + TRAY_FLOOR), Vector2(0.03, foot + TRAY_FLOOR), Vector2(0.022, foot + 0.005), Vector2(0.012, foot + LIP - 0.002),
		Vector2(0.007, foot + LIP), Vector2(0.002, foot + LIP), Vector2(0.0, foot + LIP - 0.003), Vector2(0.004, foot + LIP - 0.006), Vector2(0.02, foot), Vector2(0.03, foot), Vector2(9, foot)]))
	return Shapes.part(parent, sheet, pos, Palette.TRAY, "smooth")


## An oven tray: thin light metal, low sides that open a little, a rolled rim. What lies on it stands at `on_tray` above `pos`.
const OVEN_TRAY := Color(0.55, 0.56, 0.58)
const ON_TRAY := 0.007


static func oven_tray(parent: Node, size: Vector2, pos := Vector3.ZERO) -> void:
	_open_dish(parent, size, pos, 0.024, 0.0, ON_TRAY, 0.03, OVEN_TRAY, OVEN_TRAY.lightened(0.18))


## The deep dish food is served from: cream, with a blue rim. `size`: of its rim; `inside`: how high its floor is.
static func deep_dish(parent: Node, size: Vector2, pos: Vector3, high: float, inside: float) -> void:
	_open_dish(parent, size, pos, high, 0.0, inside, 0.04, DISH_CREAM, DISH_BLUE)


const DISH_CREAM := Color(0.97, 0.93, 0.84)
const DISH_BLUE := Color(0.33, 0.58, 0.82)


static func _open_dish(parent: Node, size: Vector2, pos: Vector3, high: float, foot: float, inside: float, corner: float, color: Color, rim: Color) -> void:
	var lean := high * 0.22
	Shapes.part(parent, Shapes.shell(size, corner, PackedVector2Array([Vector2(9, inside), Vector2(lean + 0.014, inside), Vector2(lean + 0.007, inside + 0.004), Vector2(0.01, high - 0.002),
		Vector2(0.004, high - 0.002), Vector2(0.004, high - 0.004), Vector2(lean + 0.002, foot + 0.003), Vector2(lean + 0.01, foot), Vector2(9, foot)])), pos, color, "smooth")
	Shapes.part(parent, Shapes.shell(size, corner, PackedVector2Array([Vector2(0.012, high - 0.001), Vector2(0.009, high + 0.003), Vector2(0.003, high + 0.003), Vector2(0.0, high),
		Vector2(0.001, high - 0.005), Vector2(0.007, high - 0.006), Vector2(0.012, high - 0.004)])), pos, rim, "smooth")


## `n` plates nested in each other, all straight: only their thick rims show.
## Returns them from the bottom up, to show or hide.
static func plate_stack(parent: Node, pos: Vector3, radius: float, n: int, dirty := false) -> Array[Node3D]:
	var r := radius
	var nested := Shapes.lathe(PackedVector2Array([
		Vector2(0, 0.0), Vector2(0.6 * r, 0.0), Vector2(0.74 * r, 0.03 * r), Vector2(0.95 * r, 0.1 * r),
		Vector2(0.99 * r, 0.1 * r), Vector2(1.005 * r, 0.07 * r), Vector2(r, 0.03 * r), Vector2(0.94 * r, 0.0), Vector2(0.6 * r, -0.05 * r), Vector2(0, -0.05 * r)]))
	var plates: Array[Node3D] = []
	Shapes.shadow(parent, Vector2.ONE * r * 2.1, pos + Vector3(0, -0.045 * r, 0), r * 0.35, 0.4, true)
	for i in n:
		var one := Shapes.pivot(parent, pos + Vector3(0, i * PLATE_STEP, 0))
		Shapes.part(one, nested, Vector3.ZERO, Palette.CHINA)
		_blue_rim(one, r)
		if dirty:
			dirt(one, r, i)
		Shapes.shadow(one, Vector2.ONE * r * 1.3, Vector3(0, 0.002, 0), r * 0.25, 0.1, true)
		plates.append(one)
	return plates


## `n` trays nested in each other; the top one is a whole tray. Returns it.
static func tray_stack(parent: Node, size: Vector2, n: int) -> MeshInstance3D:
	var top: MeshInstance3D
	for i in n:
		top = tray(parent, Vector3(size.x, 0.02, size.y), Vector3(0, i * TRAY_STEP, 0))
	return top


## `n` glasses upside down, slipped over each other.
static func glass_stack(parent: Node, pos: Vector3, n: int) -> void:
	for i in n:
		var one := glass(parent, pos + Vector3(0, 0.045 + i * GLASS_STEP, 0), true)


## A faceted canteen glass, clear, a little wider at the top. Its thick foot and its rim catch the light.
static func glass(parent: Node, pos: Vector3, upside_down := false) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = 0.032 if upside_down else 0.04
	c.bottom_radius = 0.04 if upside_down else 0.032
	c.height = 0.09
	c.radial_segments = 12  # the facets
	c.rings = 1
	var g := Shapes.part(parent, c, pos, CLEAR)
	Shapes.shadow(g, Vector2.ONE * 0.075, Vector3(0, -0.043, 0), 0.022, 0.22, true)
	var up := -1.0 if upside_down else 1.0
	var edges := Shapes.pivot(g)
	Shapes.ring(edges, 0.037, 0.0415, Vector3(0, up * 0.044, 0), CLEAR_EDGE)
	Shapes.cylinder(edges, 0.029, 0.01, Vector3(0, up * -0.039, 0), CLEAR_EDGE)
	Shapes.merge(edges, "glass%d" % up)
	return g


## Its blade lies flat around the origin; its handle goes up toward the cook.
static func spatula(parent: Node) -> Node3D:
	var it := Shapes.pivot(parent)
	Shapes.rbox(it, Vector3(0.12, 0.005, 0.13), Vector3.ZERO, Palette.STEEL, 0.002)
	Shapes.rod(it, Vector3(0, 0.002, -0.06), Vector3(0, 0.05, -0.13), 0.007, Palette.STEEL)
	Shapes.rod(it, Vector3(0, 0.05, -0.13), Vector3(0, 0.105, -0.27), 0.014, Palette.DARK, "")
	return it


## Yellow, with a green side that scrubs.
static func sponge(parent: Node) -> Node3D:
	var it := Shapes.pivot(parent)
	Shapes.rbox(it, Vector3(0.115, 0.03, 0.075), Vector3(0, 0.022, 0), Palette.YELLOW, 0.01)
	Shapes.rbox(it, Vector3(0.115, 0.011, 0.075), Vector3(0, 0.004, 0), Palette.GREEN, 0.005)
	return it
