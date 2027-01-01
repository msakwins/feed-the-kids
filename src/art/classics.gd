extends "res://src/art/dishes.gd"
## The classics of French canteens: quiche, tartiflette, ratatouille, soup, tarts… and what goes in
## them. Same rules as food.gd; dishes.gd asks for what it does not know from here.

const Settle = preload("res://src/art/settle.gd")

const MARKET := "res://src/art/market.gd"
const HAM_FAT := Color(0.98, 0.83, 0.79)
const BEEF_RAW := Color(0.79, 0.29, 0.27)
const BEEF_DONE := Color(0.47, 0.27, 0.17)
const GRAVY := Color(0.52, 0.26, 0.12)
const COURGETTE := Color(0.84, 0.92, 0.62)
const COURGETTE_SKIN := Color(0.36, 0.6, 0.34)
const AUBERGINE := Color(0.95, 0.87, 0.69)
const AUBERGINE_SKIN := Color(0.53, 0.36, 0.62)
const CUT_TOMATO := Color(1.0, 0.56, 0.4)  # its pale parts, see round_of
const ONION := Color(0.9, 0.78, 0.92)
const SOUP := Color(0.96, 0.56, 0.17)
const MAYO := Color(1.0, 0.92, 0.62)
const YOLK := Color(1.0, 0.68, 0.18)
const WHITE := Color(1.0, 0.98, 0.94)  # of an egg
const FLESH := Color(1.0, 0.92, 0.66)  # of an apple
const COMPOTE := Color(0.93, 0.74, 0.33)
const CORDON_RAW := Color(0.95, 0.87, 0.66)
const CORDON_DONE := Color(0.8, 0.5, 0.2)
const MELT := Color(1.0, 0.83, 0.42)
const BROWN := Color(0.87, 0.55, 0.22)
const TART_HALF := 0.42  # half the angle of a slice alone on a plate
const BACON_RAW := Color(0.98, 0.68, 0.64)
const BACON_DONE := Color(0.8, 0.38, 0.28)
const SPONGE := Color(1.0, 0.86, 0.5)
const PINK := Color(0.95, 0.6, 0.6)  # on the bags of sugar


# --- Vegetables and fruit ---

## Flat rounds. `kind`: "courgette", "aubergine" or "tomato"; 1 = their radius.
static func round_of(kind: String) -> ArrayMesh:
	var skin: Color = {"courgette": _over(COURGETTE_SKIN.darkened(0.2), COURGETTE), "aubergine": _over(AUBERGINE_SKIN.darkened(0.2), AUBERGINE), "tomato": Color(0.8, 0.42, 0.4)}[kind]
	const THICK := 0.15
	var line := PackedVector2Array([Vector2(0, THICK)])
	for r: float in [0.18, 0.32, 0.46, 0.6, 0.72, 0.84]:
		line.append(Vector2(r, THICK))
	line.append_array([Vector2(0.93, THICK * 0.95), Vector2(0.99, THICK * 0.5), Vector2(1.0, 0), Vector2(0.99, -THICK * 0.5), Vector2(0.93, -THICK * 0.95), Vector2(0.84, -THICK), Vector2(0, -THICK)])
	return Shapes.painted("round_" + kind, Shapes.lathe(line, 30), func(p: Vector3) -> Color:
		var r := Vector2(p.x, p.z).length()
		if r > 0.88:
			return skin
		var turn := atan2(p.z, p.x)
		if kind == "tomato":  # its seeds, in five pockets
			return Color(0.89, 0.55, 0.53).lerp(Color.WHITE, smoothstep(0.0, 0.5, cos(turn * 5.0)) * smoothstep(0.2, 0.34, r) * (1.0 - smoothstep(0.7, 0.84, r)))
		var seeds := smoothstep(0.3, 0.8, sin(turn * 7.0)) * smoothstep(0.3, 0.42, r) * (1.0 - smoothstep(0.54, 0.66, r))
		return Color.WHITE.lerp(Color(0.86, 0.9, 0.76) if kind == "courgette" else Color(0.84, 0.76, 0.66), seeds))


## What `color` is multiplied by to give the other one.
static func _over(wanted: Color, color: Color) -> Color:
	return Color(wanted.r / color.r, wanted.g / color.g, wanted.b / color.b)


const ROUNDS := {"courgette": COURGETTE, "aubergine": AUBERGINE, "tomato": CUT_TOMATO}


static func round_piece(parent: Node, pos: Vector3, kind: String, radius := 0.022) -> MeshInstance3D:
	var one := _plain(Shapes.part(parent, round_of(kind), pos, ROUNDS[kind]), 0.0)
	one.scale = Vector3.ONE * radius
	return one


## In a dish: with its own colours, brighter than those that cook.
static func fresh_round(parent: Node, pos: Vector3, kind: String, radius: float) -> MeshInstance3D:
	var one := Shapes.part(parent, Shapes.kept("fresh_" + kind, func() -> ArrayMesh:
		var arrays := round_of(kind).surface_get_arrays(0)
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i in colors.size():
			colors[i] *= ROUNDS[kind]
		arrays[Mesh.ARRAY_COLOR] = colors
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return out), pos, Color.WHITE)
	one.scale = Vector3.ONE * radius
	return one


## A few rounds together, floating in the pot.
static func round_pile(parent: Node, pos: Vector3, kind: String, n: int, spread: float, seed: int) -> Node3D:
	var pile := Shapes.pivot(parent, pos)
	for i in n:
		var one := round_piece(pile, _around(i * 2.4 + seed, spread * sqrt((i + 0.4) / n), 0.006 + 0.005 * (i % 3)), kind, 0.026)
		one.rotation = Vector3(0.3 * sin(i * 2.1 + seed), i * 1.3, 0.3 * cos(i * 1.7 + seed))
	return pile


## Lying along x, with its stem.
static func courgette(parent: Node, pos: Vector3, length := 0.17) -> Node3D:
	var rings := []
	for i in 11:
		var t := i / 5.0 - 1.0
		var r := (0.12 + 0.018 * t) * pow(maxf(0.0, 1.0 - pow(absf(t), 5.0)), 0.5)
		rings.append([Vector3(t * 0.45, 0, 0), Vector3(0, 0, r), Vector3(0, r, 0)])
	var skin := Shapes.painted("courgette", Shapes.loft("courgette", rings, 3, 24), func(p: Vector3) -> Color:
		return Color(0.72, 0.8, 0.74).lerp(Color.WHITE, 0.55 * smoothstep(0.2, 0.9, sin(atan2(p.y, p.z) * 6.0)) + 0.25 * smoothstep(-0.05, 0.12, p.y)))
	var whole := Shapes.pivot(parent, pos)
	whole.scale = Vector3.ONE * length
	Shapes.part(whole, skin, Vector3.ZERO, COURGETTE_SKIN)
	Shapes.cylinder(whole, 0.05, 0.1, Vector3(-0.47, 0, 0), LEAF.lerp(CRUST, 0.35)).rotation.z = PI / 2.0
	return whole


## Lying along x: plump at one end, its green cap at the other.
static func aubergine(parent: Node, pos: Vector3, length := 0.17) -> Node3D:
	const SHAPE := [[0.5, 0.0], [0.485, 0.08], [0.42, 0.155], [0.28, 0.195], [0.12, 0.185], [-0.06, 0.14], [-0.2, 0.115], [-0.33, 0.105], [-0.38, 0.0]]
	var skin := Shapes.painted("aubergine", Shapes.loft("aubergine", SHAPE.map(func(r): return [Vector3(r[0], 0.02 * cos(r[0] * 4.0), 0), Vector3(0, 0, r[1]), Vector3(0, r[1], 0)]), 4, 24), func(p: Vector3) -> Color:
		return Color(0.74, 0.72, 0.77).lerp(Color.WHITE, 0.9 * smoothstep(0.04, 0.19, p.y)))
	var whole := Shapes.pivot(parent, pos)
	whole.scale = Vector3.ONE * length
	Shapes.part(whole, skin, Vector3.ZERO, AUBERGINE_SKIN)
	var cap := Shapes.part(whole, Shapes.lathe(PackedVector2Array([Vector2(0, 0.03), Vector2(0.05, 0.028), Vector2(0.115, 0.0), Vector2(0.15, -0.06), Vector2(0.15, -0.09), Vector2(0.125, -0.06), Vector2(0, -0.04)]), 40, 5, 0.1), Vector3(-0.35, 0.004, 0), LEAF)
	cap.rotation.z = PI / 2.0
	Shapes.cylinder(whole, 0.032, 0.14, Vector3(-0.43, 0.012, 0), LEAF.darkened(0.12)).rotation.z = PI / 2.0
	return whole


## An apple of one colour that peels: `color` = its skin, then its flesh.
static func bare_apple(parent: Node, pos: Vector3, radius: float, color: Color) -> Node3D:
	var line := PackedVector2Array([Vector2(0, 0.6), Vector2(0.12, 0.66), Vector2(0.32, 0.86), Vector2(0.58, 0.88), Vector2(0.84, 0.66), Vector2(0.98, 0.3), Vector2(1.0, 0.0),
		Vector2(0.9, -0.4), Vector2(0.68, -0.74), Vector2(0.42, -0.9), Vector2(0.2, -0.86), Vector2(0, -0.78)])
	var whole := Shapes.pivot(parent, pos)
	whole.scale = Vector3.ONE * radius
	_plain(Shapes.part(whole, Shapes.lathe(line, 28), Vector3.ZERO, color), 0.0)
	Shapes.cylinder(whole, 0.06, 0.4, Vector3(0.03, 0.85, 0), Palette.WOOD.darkened(0.45)).rotation.z = -0.2
	return whole


## A slice of apple: a crescent around the origin on the +z side, red where its skin is. 1 = how far that is.
static func moon() -> ArrayMesh:
	var rings := []
	for i in 11:
		var t := i / 5.0 - 1.0
		var a := t * 1.15
		var out := Vector3(sin(a), 0, cos(a))
		var r := sqrt(maxf(0.0, 1.0 - pow(absf(t), 2.6)))
		rings.append([out * 0.74 - Vector3(0, 0, 0.5), out * 0.26 * r, Vector3(0, 0.12 * r, 0)])
	return Shapes.painted("moon", Shapes.loft("moon", rings, 2, 14), func(p: Vector3) -> Color:
		return Color.WHITE.lerp(_over(APPLE, FLESH), smoothstep(0.88, 0.96, Vector2(p.x, p.z + 0.5).length())))


static func moon_piece(parent: Node, pos: Vector3, size: float) -> MeshInstance3D:
	var one := _plain(Shapes.part(parent, moon(), pos, FLESH), 0.0)
	one.scale = Vector3.ONE * size
	return one


# --- Meat ---

## A chunk of beef with its fat. `size`: how wide.
static func beef(parent: Node, pos: Vector3, color: Color, size := 0.05) -> Node3D:
	var whole := Shapes.pivot(parent, pos)
	whole.scale = Vector3.ONE * size
	_plain(Shapes.rbox(whole, Vector3(1.0, 0.5, 0.78), Vector3.ZERO, color, 0.19), 0.0)
	for i in 2:  # its grain
		_plain(Shapes.rbox(whole, Vector3(0.52, 0.03, 0.07), Vector3(-0.06 + 0.14 * i, 0.245, -0.14 + i * 0.24), color, 0.014), 0.16).rotation.y = 0.35
	paint(whole, color)
	Shapes.shadow(whole, Vector2(0.9, 0.7), Vector3(0, -0.24, 0), 0.15, 0.4, true)
	return whole


## Breaded, plump in the middle, lying along x.
static func cordon(parent: Node, pos: Vector3, color: Color, length := 0.12) -> Node3D:
	var rings := []
	for i in 17:
		var t := sin((i / 8.0 - 1.0) * PI / 2.0)
		var r := sqrt(maxf(0.0, 1.0 - pow(absf(t), 2.4)))
		rings.append([Vector3(t * 0.5, 0, 0.03 * sin(t * 3.0)), Vector3(0, 0, 0.36 * r), Vector3(0, 0.15 * r, 0)])
	var skin := Shapes.painted("cordon", Shapes.loft("cordon", rings, 3, 28), func(p: Vector3) -> Color:
		var k := 0.8 + 0.2 * smoothstep(-0.08, 0.11, p.y)
		return Color(k, k * 0.96, k * 0.9))
	var whole := Shapes.pivot(parent, pos)
	whole.scale = Vector3.ONE * length
	_plain(Shapes.part(whole, skin, Vector3.ZERO, color), 0.0, "breaded")
	paint(whole, color)
	Shapes.shadow(whole, Vector2(0.9, 0.62), Vector3(0, -0.14, 0), 0.15, 0.4, true)
	return whole


## The pieces of a slice of ham. It keeps its colour in the oven, unless it burns (see bake_pizza).
static func _dice(parent: Node, pos: Vector3, px: float, i := 0) -> void:
	var one := Shapes.rbox(parent, Vector3(px * 1.2, px * 0.7, px), pos, HAM, px * 0.18)
	one.rotation = Vector3(0.25 * sin(i * 2.0), i * 1.3, 0.25 * cos(i * 3.0))
	one.set_meta(OWN, HAM)


# --- From the oven ---

## A slice of bread as wide as 1, lying flat, its crust around it.
static func _toast() -> ArrayMesh:
	var line := PackedVector2Array([Vector2(-0.45, -0.5), Vector2(0.45, -0.5), Vector2(0.45, 0.2)])
	for i in 7:
		line.append(Vector2(0.4, 0.33) + Vector2.from_angle(-0.7 + i * 0.36) * Vector2(0.1, 0.14))
	for i in 7:
		line.append(Vector2(-0.4, 0.33) + Vector2.from_angle(PI + 0.7 - (6 - i) * 0.36) * Vector2(0.1, 0.14))
	line.append(Vector2(-0.45, 0.2))
	return Shapes.painted("toast", Shapes.slab("toast", line, 0.11, 0.025), func(p: Vector3) -> Color:
		return Color.WHITE if absf(p.z) > 0.0535 else Color(0.82, 0.62, 0.42))


static func _toast_part(parent: Node, y: float, color := DOUGH) -> MeshInstance3D:
	var one := Shapes.part(parent, _toast(), Vector3(0, y, 0), color)
	one.rotation.x = -PI / 2.0
	return one


## `layers`: 1 = a slice of bread, 2 = with ham, 3 = closed, with cheese. See bake_pizza for `baked`.
static func croque(parent: Node, pos: Vector3, size: float, layers := 3, baked := 1.0) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	it.scale = Vector3.ONE * size
	it.set_meta("croque", true)
	_toast_part(it, 0.056).add_to_group(PIZZA_DOUGH)
	if layers >= 2:
		var ham := Shapes.rbox(it, Vector3(0.99, 0.045, 1.04), Vector3(0, 0.13, 0), HAM, 0.02)
		ham.set_meta(OWN, HAM)
	if layers >= 3:
		Shapes.rbox(it, Vector3(1.0, 0.035, 1.02), Vector3(0, 0.165, 0), CHEESE, 0.016).add_to_group(PIZZA_CHEESE)
		_toast_part(it, 0.235).add_to_group(PIZZA_DOUGH)
		Shapes.rbox(it, Vector3(0.78, 0.045, 0.8), Vector3(0, 0.3, 0.04), CHEESE, 0.022).add_to_group(PIZZA_CHEESE)
		for i in 4:  # it runs over the edge
			var drip := Shapes.sphere(it, 0.09, 0.2, Vector3([-0.27, 0.12, 0.3, -0.05][i], 0.262, [0.45, 0.46, 0.44, -0.35][i]), CHEESE)
			drip.scale.z = 0.45
			drip.add_to_group(PIZZA_CHEESE)
			drip.add_to_group(GRATIN_MELTED)
		for i in 5:
			var spot := Shapes.sphere(it, 0.07 + 0.02 * (i % 3), 0.03, Vector3(0.3 * sin(i * 2.4), 0.322, 0.3 * cos(i * 2.9)), CHEESE_DONE)
			spot.add_to_group(GRATIN_SPOT)
			spot.add_to_group(GRATIN_MELTED)
		_once_baked(it, "croque", func(on: Node3D): baked_croque(on, Vector3.ZERO, 1.04))
	bake_pizza(it, baked)
	return it


## What is seen instead of the rest once it is baked: the same as on a plate.
static func _once_baked(it: Node3D, key: String, put: Callable) -> void:
	it.set_meta(DONE, true)
	Settle.copy(it, Vector3.ZERO, "once_baked|" + key, put).add_to_group(DONE)


## Up to eight on a baking tray, `wide` for all of it. `is_carried`: the left half first, otherwise four are in the middle.
static func croques(parent: Node, pos: Vector3, wide: float, n := 8, layers := 3, baked := 1.0, is_carried := false) -> Node3D:
	var whole := Shapes.pivot(parent, pos)
	Shapes.rbox(whole, Vector3(wide, 0.01, wide * 0.68), Vector3(0, 0.005, 0), Palette.STEEL_DARK, 0.004, "steel")
	Shapes.frame(whole, Vector2(wide, wide * 0.68), 0.0, 0.014, 0.024, Palette.STEEL_DARK)
	for i in mini(n, 8):
		var at := Shapes.from_left(i) if is_carried else Shapes.in_rows(i, n)
		croque(whole, Vector3(at.x * wide * 0.238, 0.01, at.y * wide * 0.31), wide * 0.215, layers, baked)
	return whole


static func bake_croques(whole: Node3D, baked: float) -> void:
	for one in whole.get_children():
		if one.has_meta("croque"):
			bake_pizza(one, baked)


## The fluted edge of a tart, standing up.
static func _tart_edge(angle: float) -> ArrayMesh:
	const STEPS := 24
	var rings := []
	for i in STEPS + 1:
		var a := angle * (i / float(STEPS) - 0.5)
		var out := Vector3(sin(a), 0, cos(a))
		var wave := cos(i * TAU / 8.0)
		rings.append([out * (0.945 + 0.018 * wave) + Vector3(0, 0.095, 0), (out * 0.052 + Vector3(0, 0.03, 0)), Vector3(0, 0.095 + 0.008 * wave, 0)])
	rings.push_front([rings[0][0], Vector3.ZERO, Vector3.ZERO])
	rings.append([rings.back()[0], Vector3.ZERO, Vector3.ZERO])
	return Shapes.painted("tart_edge", Shapes.loft("tart_edge", rings, 1, 16), func(p: Vector3) -> Color:
		var k := 1.0 - 0.17 * smoothstep(0.13, 0.19, p.y)
		return Color(k, k * 0.94, k * 0.85))


## Its point at the origin and its edge toward +z, like a pizza. 1 = pastry, 2 = with ham, 3 = with eggs,
## 4 = with cream.
static func quiche_slice(parent: Node, pos: Vector3, radius: float, layers := 4, baked := 1.0) -> Node3D:
	const ANGLE := TAU / SLICES
	const FULL := 0.125  # how high the filling comes
	var slice := Shapes.pivot(parent, pos)
	slice.scale = Vector3.ONE * radius
	Shapes.part(slice, Shapes.wedge(0.94, ANGLE, 0.04), Vector3.ZERO, DOUGH).add_to_group(PIZZA_DOUGH)
	Shapes.part(slice, _tart_edge(ANGLE), Vector3.ZERO, DOUGH).add_to_group(PIZZA_DOUGH)
	if layers >= 3:
		Shapes.part(slice, Shapes.wedge(0.9, ANGLE, FULL - 0.04), Vector3(0, 0.04, 0), EGG_RAW).add_to_group(PIZZA_CHEESE if layers >= 4 else PLAIN)
	var high := FULL if layers >= 3 else 0.05
	if layers >= 2:
		for i in 5:
			_dice(slice, Vector3([0.0, 0.13, -0.15, 0.17, -0.03][i], high + 0.012, [0.36, 0.52, 0.62, 0.74, 0.8][i]), 0.075, i)
	if layers >= 4:
		for i in 4:
			Shapes.rbox(slice, Vector3(0.036, 0.008, 0.02), Vector3([0.05, -0.08, 0.04, -0.2][i], high + 0.004, [0.28, 0.46, 0.66, 0.76][i]), LEAF, 0.004).rotation.y = i * 1.4
		for i in 3:
			var spot := Shapes.sphere(slice, 0.055 + 0.015 * i, 0.014, Vector3([0.0, 0.08, -0.1][i], high, [0.48, 0.63, 0.72][i]), CHEESE_DONE)
			spot.add_to_group(GRATIN_SPOT)
			spot.add_to_group(GRATIN_MELTED)
		_once_baked(slice, "quiche", func(on: Node3D): quiche(on, Vector3.ZERO, 1.0))
	bake_pizza(slice, baked)
	return slice


## `kind`: "quiche", in `n` slices, or "tart", which is not cut before it is served.
static func tart(parent: Node, pos: Vector3, radius: float, kind: String, layers := 4, baked := 1.0, n := SLICES) -> Node3D:
	var whole := Shapes.pivot(parent, pos)
	if kind == "tart":
		_whole_apple_tart(whole, radius, layers, baked)
		return whole
	for i in n:
		quiche_slice(whole, Vector3.ZERO, radius, layers, baked).rotation.y = i * TAU / SLICES
	return whole


## Melted cheese, browned here and there. `size`: of its spots.
static func _browned(size: float, seed: int, much := 0.0) -> Callable:
	return func(p: Vector3, side: bool) -> Color:
		return MELT.lerp(BROWN, smoothstep(0.0, 0.55, Sculpt.noise(p.x, p.z, size, seed) + much) * (0.45 if side else 0.85))


## A slice of bread as wide as 1, seen from above, its round corners at the back.
static func _bread_line(n: int) -> PackedVector2Array:
	var line := PackedVector2Array([Vector2(-0.44, 0.5), Vector2(0.44, 0.5), Vector2(0.44, -0.18)])
	for i in 8:
		line.append(Vector2(0.36, -0.32) + Vector2.from_angle(0.75 - i * 0.33) * Vector2(0.14, 0.17))
	for i in 8:
		line.append(Vector2(-0.36, -0.32) + Vector2.from_angle(-1.57 - i * 0.33) * Vector2(0.14, 0.17))
	line.append(Vector2(-0.44, -0.18))
	return Sculpt.line_of(line, 0.04, n)


## Where the cheese of a croque runs over the edge, from 0 to 1: [angle, width, how far down].
static func _runs(at: Vector2) -> float:
	var most := 0.0
	for run: Array in [[58.0, 7.0, 0.8], [80.0, 6.0, 0.7], [99.0, 8.0, 1.0], [124.0, 7.0, 0.65], [168.0, 9.0, 0.9], [200.0, 8.0, 0.5], [12.0, 9.0, 0.8], [338.0, 9.0, 0.6]]:
		var off := rad_to_deg(angle_difference(at.angle(), deg_to_rad(run[0]))) / float(run[1])
		most = maxf(most, run[2] * exp(-off * off))
	return most


## Out of the oven: the cheese has browned, and runs down the sides.
static func baked_croque(parent: Node, pos: Vector3, size: float) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	it.scale = Vector3.ONE * size
	var line := _bread_line(112)
	for i in 2:
		Sculpt.cut(it, "croque_bread%d" % i, Vector3(0, i * 0.205, 0), line, 0.14, func(p: Vector3, side: bool) -> Color:
			if side:
				return Color(0.78, 0.5, 0.25).lerp(Color(0.88, 0.63, 0.35), p.y / 0.14)
			return Color(0.97, 0.82, 0.55).lerp(Color(0.86, 0.6, 0.3), smoothstep(-0.2, 0.6, Sculpt.noise(p.x, p.z, 0.3, i + 1))), 0.035)
	Sculpt.cut(it, "croque_ham", Vector3(0, 0.135, 0), Sculpt.circle(0.53, 0.02, 7, 90), func(at: Vector2) -> float: return 0.045 + 0.02 * sin(at.angle() * 9.0) * at.length(), func(_p: Vector3, side: bool) -> Color: return HAM_FAT if side else HAM, 0.02)
	Sculpt.cut(it, "croque_inside", Vector3(0, 0.175, 0), Sculpt.circle(0.515, 0.035, 9, 90), 0.04, MELT, 0.018)
	var cover := _bread_line(200)
	var reach := {}  # how far the bread goes, by angle
	for i in cover.size():
		reach[roundi(rad_to_deg(cover[i].angle()))] = cover[i].length()
		cover[i] *= 1.012 + 0.05 * _runs(cover[i])
	Sculpt.cut(it, "croque_cheese", Vector3(0, 0.333, 0), cover, func(at: Vector2) -> float:
		var way := roundi(rad_to_deg(at.angle()))
		while not reach.has(way):
			way = way + 1 if way < 180 else -180
		return 0.055 + 0.01 * Sculpt.noise(at.x, at.y, 0.25, 5) - 0.17 * _runs(at) * smoothstep(0.985, 1.04, at.length() / reach[way]), _browned(0.34, 3, -0.02), 0.022, -0.03, 14, 5)
	Shapes.shadow(it, Vector2(0.95, 1.0), Vector3(0, 0.01, 0), 0.2, 0.4, true)
	return it


## A slice without its edge: its point at the origin, its back toward +z.
static func _tart_line() -> PackedVector2Array:
	var line := PackedVector2Array([Vector2.ZERO])
	for i in 13:
		line.append(Vector2.from_angle(PI / 2.0 - lerpf(-TART_HALF, TART_HALF, i / 12.0)) * 0.93)
	return line


## The pastry behind a slice, pinched all along. `middle`, `thick`: where it is and half of how high.
static func _pinched_edge(parent: Node, key: String, middle: float, thick: float) -> void:
	var rings := []
	for i in 37:
		var a := lerpf(-TART_HALF - 0.012, TART_HALF + 0.012, i / 36.0)
		var out := Vector3(sin(a), 0, cos(a))
		var wave := cos(i * TAU / 4.5)
		rings.append([out * (0.965 + 0.014 * wave) + Vector3(0, middle, 0), out * 0.037, Vector3(0, thick * (1.0 + 0.055 * wave), 0)])
	Sculpt.close_ends(rings, 1.0)
	Shapes.part(parent, Shapes.painted(key, Shapes.loft(key, rings, 1, 16), func(p: Vector3) -> Color:
		return Color(0.96, 0.75, 0.45) * Color.WHITE.lerp(Color(0.86, 0.74, 0.6), smoothstep(middle + thick * 0.4, middle + thick * 0.95, p.y))), Vector3.ZERO, Color.WHITE, "clean")


## A slice, its cuts showing what is in it. `radius`: how long it is.
static func quiche(parent: Node, pos: Vector3, radius: float) -> Node3D:
	const HIGH := 0.24
	var it := Shapes.pivot(parent, pos)
	it.scale = Vector3.ONE * radius
	Sculpt.cut(it, "quiche", Vector3.ZERO, Sculpt.line_of(_tart_line(), 0.012, 110), func(at: Vector2) -> float: return HIGH + 0.012 * Sculpt.noise(at.x, at.y, 0.2, 4), func(p: Vector3, side: bool) -> Color:
		if side:
			return Color(0.86, 0.62, 0.33) if p.y < HIGH * 0.17 else Color(1.0, 0.92, 0.66)
		return Color(1.0, 0.82, 0.4).lerp(BROWN, 0.8 * smoothstep(0.05, 0.6, Sculpt.noise(p.x, p.z, 0.24, 8) + 0.35 * smoothstep(0.7, 0.95, Vector2(p.x, p.z).length()))), 0.02, 0.0, 14, 12)
	_pinched_edge(it, "pinched_quiche", HIGH * 0.56, HIGH * 0.62)
	for i in 6:
		var at := Vector3([0.01, 0.1, -0.12, 0.21, -0.02, -0.24][i], HIGH + 0.012, [0.33, 0.5, 0.56, 0.72, 0.75, 0.77][i])
		var one := Shapes.rbox(it, Vector3(0.095, 0.07, 0.075), at, HAM if i % 2 == 0 else HAM.lerp(HAM_FAT, 0.45), 0.02, "clean")
		one.rotation = Vector3(0.2 * sin(i * 2.0), i * 1.3, 0.2 * cos(i * 3.0))
	for i in 4:  # ham in the cuts
		var turn := TART_HALF if i < 2 else -TART_HALF
		var away: float = [0.45, 0.68, 0.38, 0.62][i]
		var one := Shapes.rbox(it, Vector3(0.012, 0.055, 0.1), Vector3(sin(turn) * away, HIGH * [0.4, 0.56, 0.55, 0.38][i], cos(turn) * away), HAM, 0.005, "clean")
		one.rotation.y = turn
	return it


## Its point at the origin and its edge toward +z: thin slices of apple, each on the next one.
static func apple_tart(parent: Node, pos: Vector3, radius: float) -> Node3D:
	const HIGH := 0.15
	const WIDE := 0.17  # a slice of apple
	const STEP := 0.105  # from one to the next
	const LEAN := 0.24
	const LAST := 0.3  # the first one is that far from the cut, in steps
	var it := Shapes.pivot(parent, pos)
	it.scale = Vector3.ONE * radius
	Sculpt.cut(it, "tart", Vector3.ZERO, Sculpt.line_of(_tart_line(), 0.012, 90), HIGH, func(p: Vector3, side: bool) -> Color:
		return Color(0.88, 0.63, 0.34) if side and p.y < HIGH * 0.42 else Color(1.0, 0.86, 0.5), 0.015, 0.0, 3, 8)
	_pinched_edge(it, "pinched_tart", HIGH * 0.72, HIGH * 0.78)
	for ring: Array in [[0.27, 0.25, 0.0], [0.69, 0.245, 0.035]]:  # [how far, half as long as a slice, higher]
		var far: float = ring[0]
		var turn := STEP / far
		for i in ceili(2.0 * TART_HALF / turn) + 2:
			var way := Vector2.from_angle(PI / 2.0 + TART_HALF - (i + LAST) * turn)  # to its middle
			var aside := way.orthogonal()  # its peel is on that side
			var apple := PackedVector2Array()
			for k in 25:
				var t := PI * k / 24.0
				apple.append(way * (far + cos(t) * ring[1]) + aside * (sin(t) * WIDE - WIDE * 0.3))
			var room := PackedVector2Array([Vector2(0, 0.04)])  # they stop at the cuts, each at its own place
			for k in 13:
				room.append(Vector2.from_angle(PI / 2.0 - lerpf(-TART_HALF, TART_HALF, k / 12.0) * (0.98 - 0.012 * (i % 3))) * 0.925)
			var seen := Geometry2D.intersect_polygons(Transform2D(0.0, Vector2.ONE * Sculpt.BIG, 0.0, Vector2.ZERO) * apple, Transform2D(0.0, Vector2.ONE * Sculpt.BIG, 0.0, Vector2.ZERO) * room)
			if seen.is_empty():
				continue
			var line: PackedVector2Array = Transform2D(0.0, Vector2.ONE / Sculpt.BIG, 0.0, Vector2.ZERO) * seen[0]
			var area := 0.0
			for k in line.size():
				area += line[k].cross(line[(k + 1) % line.size()]) / 2.0
			if absf(area) < 0.2 * ring[1] * WIDE:  # not enough of it left
				continue
			var up: float = HIGH + ring[2]
			Sculpt.cut(it, "tart_apple%.2f|%d" % [far, i], Vector3.ZERO, Sculpt.line_of(line, 0.004, 56), func(at: Vector2) -> float:
				return up + 0.03 + LEAN * ((at - way * far).dot(aside) + WIDE * 0.3), func(p: Vector3, _side: bool) -> Color:
				var at := Vector2(p.x, p.z) - way * far
				var part := Vector2(at.dot(way) / ring[1], (at.dot(aside) + WIDE * 0.3) / WIDE)
				var out := part.length()
				if out > 0.9 and part.y > 0.3:
					return Color(0.87, 0.37, 0.25)
				return Color(1.0, 0.9, 0.58).lerp(Color(0.98, 0.74, 0.36), smoothstep(0.45, 0.88, out) * 0.85), 0.012, HIGH - 0.01, 8, 1)
	return it


## 1 = its pastry, 2 = with apples, 3 = with sugar. The slices of apple turn around it, each on the next one.
static func _whole_apple_tart(parent: Node, radius: float, layers: int, baked: float) -> void:
	const HIGH := 0.15
	const WIDE := 0.17  # a slice of apple
	const LEAN := 0.24
	var raw := baked < 1.0
	var name := "raw_tart" if raw else "tart"
	var it := Shapes.pivot(parent)
	it.scale = Vector3.ONE * radius
	var pastry := Color(0.95, 0.82, 0.6) if raw else Color(0.96, 0.75, 0.45)
	var inside := Color(0.93, 0.81, 0.6) if raw else Color(1.0, 0.86, 0.5)
	Sculpt.cut(it, name + "_whole", Vector3.ZERO, Sculpt.circle(0.95, 0.0, 5, 72), HIGH if layers >= 2 else HIGH * 0.5, inside, 0.015)
	const WAVES := 58
	var rings := []
	for i in WAVES * 5 + 1:
		var a := TAU * i / (WAVES * 5.0)
		var out := Vector3(sin(a), 0, cos(a))
		var wave := cos(a * WAVES)
		rings.append([out * (0.965 + 0.014 * wave) + Vector3(0, HIGH * 0.72, 0), out * 0.037, Vector3(0, HIGH * 0.78 * (1.0 + 0.055 * wave), 0)])
	Shapes.part(it, Shapes.painted(name + "_around", Shapes.loft("tart_around", rings, 1, 12), func(p: Vector3) -> Color:
		return pastry * Color.WHITE.lerp(Color(0.86, 0.74, 0.6), smoothstep(HIGH, HIGH * 1.45, p.y) * (0.2 if raw else 1.0))), Vector3.ZERO, Color.WHITE, "clean")
	if layers >= 2:
		for ring: Array in [[0.69, 0.245, 0.035, 41], [0.285, 0.235, 0.0, 17]]:  # [how far, half as long as a slice, higher, how many]
			var far: float = ring[0]
			var apple := PackedVector2Array()
			for k in 25:
				var t := PI * k / 24.0
				apple.append(Vector2(sin(t) * WIDE - WIDE * 0.3, far + cos(t) * ring[1]))
			var up: float = HIGH + ring[2]
			for i: int in ring[3]:
				Sculpt.cut(it, "%s_slice%.2f" % [name, far], Vector3.ZERO, Sculpt.line_of(apple, 0.004, 56), func(at: Vector2) -> float:
					return up + 0.03 + LEAN * (at.x + WIDE * 0.3), func(p: Vector3, _side: bool) -> Color:
					var part := Vector2((p.z - far) / ring[1], (p.x + WIDE * 0.3) / WIDE)
					var away := part.length()
					if away > 0.9 and part.y > 0.3:
						return Color(0.93, 0.45, 0.36) if raw else Color(0.87, 0.37, 0.25)
					if raw:
						return Color(0.96, 0.9, 0.68).lerp(Color(0.93, 0.81, 0.52), smoothstep(0.45, 0.88, away))
					return Color(1.0, 0.9, 0.58).lerp(Color(0.98, 0.74, 0.36), smoothstep(0.45, 0.88, away) * 0.85), 0.012, HIGH - 0.01, 8, 1).rotation.y = TAU * i / ring[3]
	if raw and layers >= 3:
		for i in 60:
			var at := Vector2.from_angle(i * 2.4) * 0.86 * sqrt((i + 0.5) / 60.0)
			Shapes.rbox(it, Vector3.ONE * 0.022, Vector3(at.x, HIGH + 0.085, at.y), Color.WHITE, 0.005, "clean").rotation = Vector3(i, i * 2.0, 0)
	for piece in it.get_children():
		piece.set_meta(BROWNS, Color(1.0, 0.9, 0.7))
	bake_pizza(it, baked if raw or baked > 1.0 else 0.0)  # once baked it has its own colours


## A square cut out of the dish: potatoes, then cheese that runs down. `size`: how wide and deep.
static func tartiflette(parent: Node, pos: Vector3, size := Vector2(0.124, 0.107)) -> Node3D:
	const HALF := 0.062
	var it := Shapes.pivot(parent, pos)
	it.scale = Vector3(size.x / 0.124, 1.0, size.y / 0.107)
	var square := func(way: Vector2) -> Vector2:  # the edge of a soft square
		return way * HALF / pow(pow(way.x, 4.0) + pow(way.y, 4.0), 0.25)
	for row in 3:
		for i in 14:
			var at: Vector2 = square.call(Vector2.from_angle(i * TAU / 14.0 + row * 0.22)) * (0.8 - row * 0.015)
			var one := Shapes.cylinder(it, 0.0185, 0.0062, Vector3(at.x, 0.005 + row * 0.0085, at.y * 0.86), Color(1.0, 0.86, 0.5).lerp(Color(0.93, 0.69, 0.3), float((i + row) % 2)), "clean")
			one.rotation = Vector3(0.16 * sin(i * 2.3 + row), i, 0.16 * cos(i * 1.7 + row))
	Sculpt.cut(it, "tartiflette", Vector3.ZERO, Sculpt.box(Vector2(2.0, 1.72) * HALF, HALF * 0.4), 0.024, Color(1.0, 0.94, 0.78))
	var cover := PackedVector2Array()
	for i in 110:
		var a := TAU * i / 110.0
		cover.append(square.call(Vector2.from_angle(a)) * (1.0 + 0.05 * sin(a * 7.0 + 1.0) + 0.035 * sin(a * 11.0)) * Vector2(1.0, 0.88))
	Sculpt.cut(it, "tartiflette_top", Vector3(0, 0.0225, 0), cover, func(at: Vector2) -> float:
		var out := maxf(absf(at.x) / HALF, absf(at.y) / (HALF * 0.88))
		return 0.0125 + 0.0025 * Sculpt.noise(at.x, at.y, 0.02, 9) - 0.012 * smoothstep(0.86, 1.06, out), _browned(0.026, 11, 0.08), 0.0045, -0.001, 14, 2)
	for i in 7:
		var one := Shapes.rbox(it, Vector3(0.0135, 0.006, 0.0075), _around(i * 2.4 + 0.5, 0.047 * sqrt((i + 0.4) / 7.0), 0.0365), Color(0.9, 0.5, 0.42) if i % 2 == 0 else HAM, 0.0022, "clean")
		one.rotation = Vector3(0.15 * sin(i * 2.0), i * 1.9, 0.15 * cos(i * 3.0))
		_chive(it, _around(i * 2.4 + 1.6, 0.05 * sqrt((i + 0.6) / 7.0), 0.037), 0.0036).rotation = Vector3(0.3 * sin(i), 0, 0.3 * cos(i))
	Shapes.shadow(it, Vector2(0.115, 0.1), Vector3(0, 0.002, 0), 0.03, 0.4, true)
	return it


static func _chive(parent: Node, pos: Vector3, radius: float) -> MeshInstance3D:
	var one := Shapes.part(parent, Shapes.lathe(PackedVector2Array([Vector2(0.6, 0.18), Vector2(0.9, 0.22), Vector2(1.0, 0.0), Vector2(0.9, -0.22), Vector2(0.6, -0.18), Vector2(0.6, 0.18)]), 12), pos, LEAF, "clean")
	one.scale = Vector3.ONE * radius
	return one


## Half of one, cut open toward +x. `oozes`: the cheese runs out.
static func _half_cordon(parent: Node, long: float, oozes: bool) -> Node3D:
	var it := Shapes.pivot(parent)
	it.scale = Vector3.ONE * long
	var rings := []
	for i in 14:
		var t := i / 13.0
		var r := sqrt(maxf(0.0, 1.0 - pow(1.0 - t, 2.6)))
		rings.append([Vector3(t - 1.0, 0.36, 0), Vector3(0, 0, 0.62 * r), Vector3(0, 0.36 * r, 0)])
	rings.append([rings.back()[0], Vector3.ZERO, Vector3.ZERO])
	Shapes.part(it, Shapes.painted("half_cordon", Shapes.loft("half_cordon", rings, 2, 32), func(p: Vector3) -> Color:
		var spots := smoothstep(-0.25, 0.4, Sculpt.noise(p.x + p.y * 0.6, p.z - p.y * 0.4, 0.28, 12))
		return Color(0.95, 0.66, 0.27).lerp(Color(0.84, 0.47, 0.13), spots) * lerpf(0.82, 1.0, smoothstep(0.0, 0.6, p.y))), Vector3.ZERO, Color.WHITE, "clean")
	for look: Array in [[0.9, 0.085, Color(1.0, 0.92, 0.78)], [0.6, 0.104, HAM], [0.4, 0.123, MELT]]:  # meat, ham, cheese
		var line := PackedVector2Array()
		for i in 44:
			line.append(Vector2.from_angle(TAU * i / 44.0) * Vector2(0.36, 0.62) * look[0])
		Sculpt.cut(it, "cordon_cut%.1f" % look[0], Vector3(0, 0.36, 0), line, look[1], look[2], 0.02).rotation.z = -PI / 2.0
	if oozes:
		var pool := Sculpt.cut(it, "cordon_pool", Vector3(0.16, 0, 0.02), Sculpt.circle(0.27, 0.08, 4), func(at: Vector2) -> float: return 0.07 * (1.0 - 0.5 * at.length() / 0.27), MELT, 0.03, 0.0, 6)
		pool.scale.z = 1.25
		Shapes.sphere(it, 0.15, 0.42, Vector3(0.05, 0.19, 0.02), MELT, "clean").scale.x = 0.75
	return it


## Cut in two, its cheese running out.
static func open_cordon(parent: Node, pos: Vector3) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	for i in 2:
		var half := _half_cordon(it, 0.056, i == 0)
		half.position = [Vector3(-0.012, 0, -0.018), Vector3(0.03, 0, 0.012)][i]
		half.rotation.y = [-0.95, -1.25][i]
		Shapes.shadow(it, Vector2(0.05, 0.055), half.position + Vector3(-0.012, 0.002, -0.012), 0.02, 0.35, true)
	return it


# --- From the pot ---

## Vegetables standing in a ring in their sauce.
static func ratatouille(parent: Node, pos: Vector3, radius := 0.06, turned := 0.0) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	it.rotation.y = turned
	it.scale = Vector3.ONE * radius / 0.06
	Sculpt.cut(it, "ratatouille", Vector3.ZERO, Sculpt.circle(0.06, 0.03), func(at: Vector2) -> float: return 0.011 - 0.006 * pow(at.length() / 0.062, 3.0), Color(0.9, 0.3, 0.17), 0.004, 0.0, 6)
	for ring: Array in [[15, 0.04, 0.0175, 0.0185, 0.62], [8, 0.0185, 0.023, 0.0165, 0.6]]:  # each round on the next one
		for i: int in ring[0]:
			var a: float = i * TAU / ring[0]
			var one := fresh_round(it, _around(a, ring[1], ring[2]), ROUNDS.keys()[i % 3], ring[3])
			one.basis = Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, ring[4]) * Basis(Vector3.BACK, -0.25) * Basis.from_scale(one.scale)
	for i in 3:
		petal(it, _around(i * 2.1, 0.005, 0.034 + 0.001 * i), 0.014, i * 2.1)
	Shapes.shadow(it, Vector2.ONE * 0.1, Vector3(0, 0.002, 0), 0.025, 0.4, true)
	return it


static func petal(parent: Node, pos: Vector3, size: float, turn: float) -> void:
	var one := Shapes.sphere(parent, 0.5, 0.24, pos, LEAF)
	one.scale = Vector3(size, size, size * 0.5)
	one.rotation = Vector3(0, turn, 0.25)


## Beef and carrots in their gravy.
static func beef_stew(parent: Node, pos: Vector3, radius := 0.083, turned := 0.0) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	it.rotation.y = turned
	it.scale = Vector3.ONE * radius / 0.083
	Sculpt.cut(it, "gravy", Vector3.ZERO, Sculpt.circle(0.083, 0.035, 4, 72), func(at: Vector2) -> float: return 0.012 - 0.007 * pow(at.length() / 0.086, 3.0), func(p: Vector3, _side: bool) -> Color:
		return Color(0.5, 0.24, 0.11).lerp(Color(0.68, 0.36, 0.16), smoothstep(0.055, 0.088, Vector2(p.x, p.z).length()) + 0.25 * Sculpt.noise(p.x, p.z, 0.025, 2)), 0.004, 0.0, 10)
	for i in 6:
		var one := Shapes.pivot(it, [Vector3(-0.034, 0.024, -0.02), Vector3(0.01, 0.024, -0.034), Vector3(0.04, 0.023, -0.004), Vector3(-0.012, 0.025, 0.012), Vector3(0.022, 0.024, 0.032), Vector3(0.0, 0.046, -0.01)][i])
		one.rotation = Vector3(0.22 * sin(i * 2.1), i * 1.2 + 0.3, 0.22 * cos(i * 1.7))
		one.scale = Vector3.ONE * (0.033 + 0.003 * (i % 3))
		chunk(one, Vector3(0, -0.36, 0))
	for i in 8:
		var a: float = [0.35, 1.05, 1.75, 2.5, 3.2, 4.0, 4.75, 5.6][i]
		var one := Shapes.part(it, _carrot_round(1.0), _around(a, 0.058 + 0.005 * (i % 2), 0.0165), CARROT_DONE, "clean")
		one.scale = Vector3(0.86, 1.0, 0.86) * (1.0 + 0.1 * (i % 2))
		one.rotation = Vector3(0.45 * sin(a), 0, -0.45 * cos(a)) + Vector3(0.12 * sin(i * 2.0), 0, 0.1)
	for i in 9:
		petal(it, _around(i * 2.4, 0.055 * sqrt((i + 0.5) / 9.0), [0.063, 0.045, 0.043, 0.024, 0.044, 0.02, 0.042, 0.02, 0.02][i]), 0.0085, i * 1.9)
	Shapes.shadow(it, Vector2.ONE * 0.13, Vector3(0, 0.002, 0), 0.03, 0.35, true)
	return it


## Braised beef, about 1 wide, standing on `pos`.
static func chunk(parent: Node, pos: Vector3) -> void:
	var line := Sculpt.line_of(PackedVector2Array([Vector2(-0.5, -0.4), Vector2(0.42, -0.42), Vector2(0.5, 0.38), Vector2(-0.42, 0.42)]), 0.2, 48)
	Sculpt.cut(parent, "chunk", pos, line, func(at: Vector2) -> float: return 0.72 + 0.035 * sin(at.y * 26.0), func(p: Vector3, side: bool) -> Color:
		var grain := 0.35 if side else 0.5 + 0.5 * sin(p.z * 26.0 + 0.6 * sin(p.x * 7.0))
		return Color(0.46, 0.25, 0.15).lerp(Color(0.63, 0.37, 0.23), grain * 0.75), 0.17, 0.0, 10)


## White with a blue rim. What is in it comes up to 0.034.
static func _rimmed_bowl(parent: Node, pos: Vector3) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	Shapes.part(it, Shapes.turned([Vector2(0, 0.012), Vector2(0.024, 0.0125), Vector2(0.038, 0.021), Vector2(0.0445, 0.034), Vector2(0.0465, 0.0365), Vector2(0.049, 0.035), Vector2(0.047, 0.026), Vector2(0.036, 0.008), Vector2(0.027, 0.003), Vector2(0.026, 0.0), Vector2(0, 0.0)]), Vector3.ZERO, Palette.CHINA)
	Shapes.part(it, Shapes.turned([Vector2(0.0455, 0.0362), Vector2(0.0468, 0.0373), Vector2(0.0493, 0.0357), Vector2(0.049, 0.0325), Vector2(0.0478, 0.031)]), Vector3.ZERO, Palette.COUNTER_BLUE.darkened(0.1), "smooth")
	Shapes.shadow(it, Vector2.ONE * 0.07, Vector3(0, 0.001, 0), 0.025, 0.4, true)
	return it


static func soup(parent: Node, pos: Vector3) -> Node3D:
	const CRUMB := 0.0105
	var it := _rimmed_bowl(parent, pos)
	Sculpt.cut(it, "soup", Vector3(0, 0.02, 0), Sculpt.circle(0.0425), 0.0105, func(p: Vector3, _side: bool) -> Color:
		return Color(1.0, 0.62, 0.2).lerp(Color(0.95, 0.52, 0.14), smoothstep(0.03, 0.043, Vector2(p.x, p.z).length())), 0.002, 0.0, 6)
	var swirl := []
	for i in 61:
		var t := i / 60.0
		var out := Vector3.RIGHT.rotated(Vector3.DOWN, t * TAU * 2.1 + 0.8)
		swirl.append([out * (0.003 + 0.0205 * t) + Vector3(-0.005, 0.0303, 0.003), out * (0.0021 * sin(PI * pow(t, 0.8)) + 0.0001), Vector3(0, 0.0009, 0)])
	Shapes.part(it, Shapes.loft("soup_swirl", swirl, 1, 8), Vector3.ZERO, Color(1.0, 0.97, 0.9), "clean")
	for i in 5:  # croutons
		var one := Sculpt.cut(it, "crouton%d" % i, Vector3([0.028, 0.017, -0.012, 0.012, -0.03][i], [0.0293, 0.0298, 0.0293, 0.0298, 0.0293][i], [-0.006, -0.019, -0.027, 0.024, 0.012][i]), Sculpt.box(Vector2.ONE * CRUMB, CRUMB * 0.12), CRUMB * 0.9, func(p: Vector3, _side: bool) -> Color:
			return Color(0.97, 0.78, 0.46).lerp(Color(0.84, 0.55, 0.25), smoothstep(-0.2, 0.5, Sculpt.noise(p.x + i, p.z + p.y, CRUMB * 0.5, i))), CRUMB * 0.1, 0.0, 5, 3)
		one.rotation = Vector3(0.25 * sin(i * 2.2), i * 1.3, 0.25 * cos(i * 1.6))
	for i in 6:
		petal(it, _around(i * 1.05 + 2.2, 0.03 + 0.004 * (i % 2), 0.0312), 0.0055, i * 1.9)
	return it


# --- Cold ---

## `layers`: 1 = salad, 2 = with eggs, 3 = with mayonnaise.
static func egg_mayo(parent: Node, pos: Vector3, layers := 3) -> Node3D:
	var it := _rimmed_bowl(parent, pos)
	var line := PackedVector2Array()
	for k in 63:
		var t := TAU * k / 63.0
		line.append(Vector2(cos(t) * 0.0215, sin(t) * 0.0225) * (1.0 + 0.06 * sin(t * 9.0)))
	for i in 5:
		var a := i * TAU / 5.0 + 0.2
		var leaf := Sculpt.cut(it, "salad_leaf", _around(a, 0.0235, 0.0245), line, func(at: Vector2) -> float: return 0.003 + 0.0045 * pow(at.length() / 0.022, 2.0) * (1.0 + 0.45 * sin(at.angle() * 9.0)), func(p: Vector3, _side: bool) -> Color:
			var rib := 1.0 - smoothstep(0.0006, 0.002, absf(p.z))
			return Color(0.72, 0.88, 0.42).lerp(Color(0.45, 0.72, 0.28), smoothstep(0.006, 0.022, Vector2(p.x, p.z).length())).lerp(Color(0.86, 0.95, 0.62), rib * 0.8), 0.001, 0.001, 8)
		leaf.basis = Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.42)
	for i in 3 if layers > 1 else 0:  # halves of eggs, fanned out
		var half := half_egg(it, [Vector3(0.012, 0.041, -0.019), Vector3(-0.006, 0.0415, -0.0015), Vector3(-0.0175, 0.041, 0.0185)][i])
		half.basis = Basis(Vector3.UP, -2.6 - i * 0.12) * Basis(Vector3.BACK, 0.12)
	if layers > 2:
		_piped(it, Vector3(0.0185, 0.034, 0.0105), 0.0128, MAYO)
		for i in range(3, 8):
			_chive(it, Vector3(-0.003 + 0.004 * i * cos(i * 2.4), 0.0425, 0.004 * i * sin(i * 2.4)), 0.0019)
	return it


## A boiled egg cut in two, its yolk on top.
static func half_egg(parent: Node, pos: Vector3) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	var line := PackedVector2Array()
	for k in 40:
		var t := TAU * k / 40.0
		line.append(Vector2(cos(t) * 0.0165, sin(t) * 0.0122 * (1.0 - 0.14 * cos(t))))
	Sculpt.cut(it, "egg_white", Vector3(0, -0.009, 0), line, 0.0095, Color(1.0, 0.985, 0.95), 0.0014)
	Sculpt.cut(it, "yolk", Vector3(0.0015, 0, 0), Sculpt.circle(0.0073, 0.0, 5, 32), func(at: Vector2) -> float: return 0.0022 * (1.0 - 0.5 * pow(at.length() / 0.0073, 2.0)), func(p: Vector3, _side: bool) -> Color:
		return Color(1.0, 0.76, 0.2).lerp(Color(1.0, 0.68, 0.14), Vector2(p.x, p.z).length() / 0.0073), 0.0008, 0.0, 4)
	return it


## Cream or mayonnaise out of a piping bag. 1 = how wide it is at the bottom.
static func _piped(parent: Node, pos: Vector3, size: float, color: Color) -> void:
	Shapes.part(parent, Shapes.turned([Vector2(0, 1.42), Vector2(0.1, 1.17), Vector2(0.37, 0.9), Vector2(0.61, 0.79), Vector2(0.65, 0.65), Vector2(0.59, 0.57), Vector2(0.92, 0.39), Vector2(0.97, 0.22), Vector2(0.86, 0.02), Vector2(0, 0)], 9), pos, color, "clean").scale = Vector3.ONE * size


static func tomato_salad(parent: Node, pos: Vector3) -> Node3D:
	var it := _rimmed_bowl(parent, pos)
	Shapes.sphere(it, 0.036, 0.024, Vector3(0, 0.022, 0), Color(0.86, 0.26, 0.16), "clean")
	for ring: Array in [[8, 0.0275, 0.0355, 0.0165, 0.42], [5, 0.0115, 0.0405, 0.0155, 0.4]]:
		for i: int in ring[0]:
			var a: float = i * TAU / ring[0] + ring[4]
			var one := fresh_round(it, _around(a, ring[1], ring[2]), "tomato", ring[3])
			one.basis = Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, 0.3) * Basis(Vector3.BACK, -0.18) * Basis.from_scale(one.scale)
	for i in 4:
		var one := Shapes.ring(it, 0.0072 + 0.001 * (i % 2), 0.0086 + 0.001 * (i % 2), _around(i * 1.6 + 0.9, 0.0195, 0.0435), ONION, "clean")
		one.rotation = Vector3(0.22 * sin(i * 1.6 + 0.9), 0, -0.22 * cos(i * 1.6 + 0.9))
	for i in 3:
		petal(it, _around(i * 2.1 + 0.3, 0.0055, 0.0465 + 0.0008 * i), 0.0155, -i * 2.1 - 0.3)
	return it


## A white pot with ribs. What is in it comes up to 0.034.
static func _ramekin(parent: Node, pos: Vector3) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	Shapes.part(it, Shapes.lathe(PackedVector2Array([Vector2(0.035, 0.03), Vector2(0.032, 0.003), Vector2(0.03, 0.0), Vector2(0, 0.0)]), 96, 24, 0.035), Vector3.ZERO, Palette.CHINA)
	Shapes.part(it, Shapes.lathe(PackedVector2Array([Vector2(0.0325, 0.028), Vector2(0.0335, 0.036), Vector2(0.0355, 0.038), Vector2(0.037, 0.036), Vector2(0.0365, 0.03), Vector2(0.033, 0.028)]), 40), Vector3.ZERO, Palette.CHINA)
	Shapes.shadow(it, Vector2.ONE * 0.055, Vector3(0, 0.001, 0), 0.022, 0.4, true)
	return it


## Chocolate, with whipped cream.
static func mousse(parent: Node, pos: Vector3) -> Node3D:
	var it := _ramekin(parent, pos)
	Sculpt.cut(it, "mousse", Vector3(0, 0.026, 0), Sculpt.circle(0.0328), func(at: Vector2) -> float: return 0.0135 + 0.0035 * (1.0 - pow(at.length() / 0.033, 2.0)) + 0.0009 * sin(at.length() / 0.0012 + at.angle()), func(p: Vector3, _side: bool) -> Color:
		return Color(0.44, 0.27, 0.18).lerp(Color(0.55, 0.35, 0.24), 0.5 + 0.8 * Sculpt.noise(p.x, p.z, 0.012, 4)), 0.003, 0.0, 26)
	_piped(it, Vector3(0, 0.0415, 0), 0.0155, Color(1.0, 0.97, 0.91))
	for i in 9:  # shavings of chocolate
		var far := i % 3 != 0
		var one := Shapes.rbox(it, Vector3(0.0075, 0.0014, 0.003), _around(i * 2.4 + 0.4, 0.0225 if far else 0.0085, 0.0432 if far else 0.0555), CHOCOLATE, 0.0006, "clean")
		one.rotation = Vector3(0.3 * sin(i * 2.0), i * 1.1, 0.3 * cos(i * 1.4))
	return it


## Where the mousse is mixed. `layers`: 1 = chocolate, 2 = with eggs.
static func mixing_bowl(parent: Node, pos: Vector3, layers: int) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	load("res://src/art/packs.gd").bowl(it, 0.2, 0.11, Palette.CHINA)
	Shapes.cylinder(it, 0.18, 0.012, Vector3(0, 0.02, 0), CHOCOLATE)
	if layers < 2:
		Shapes.ring(it, 0.09, 0.1, Vector3(0, 0.0275, 0), CHOCOLATE.lightened(0.12))
	for i in 5 if layers > 1 else 0:
		var at := _around(i * TAU / 5.0 + 0.3, 0.095, 0.026)
		Shapes.sphere(it, 0.042, 0.01, at, WHITE)
		Shapes.sphere(it, 0.021, 0.03, at, YOLK)
	return it


## What comes out of the mixer (mixer.gd), and its colour.
const MIXED := {"beaten_eggs": Color(1.0, 0.8, 0.33), "batter": Color(0.99, 0.88, 0.62), "dough": Color(0.96, 0.85, 0.62), "mash": Color(1.0, 0.83, 0.46), "pizza_dough": Color(0.92, 0.79, 0.57), "white_sauce": WHITE_SAUCE, "frangipane": Color(0.96, 0.82, 0.48),
	"log_batter": SPONGE, "ragu": Color(0.62, 0.22, 0.13), "sauce": TOMATO, "carbo": Color(1.0, 0.92, 0.68)}


## A big bowl of it.
static func mixed_bowl(parent: Node, pos: Vector3, what: String) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	var color: Color = MIXED[what]
	load("res://src/art/packs.gd").bowl(it, 0.2, 0.11, Palette.CHINA)
	Shapes.ring(it, 0.183, 0.1955, Vector3(0, 0.024, 0), Color(0.16, 0.5, 0.8))  # as on the bowl of the mixer
	if what == "pizza_dough":
		Shapes.sphere(it, 0.142, 0.25, Vector3(0, 0.05, 0), color, "smooth")
		return it
	Shapes.cylinder(it, 0.18, 0.012, Vector3(0, 0.02, 0), color)
	for i in 2:
		Shapes.ring(it, 0.05 + 0.055 * i, 0.06 + 0.055 * i, Vector3(0, 0.0275, 0), color.lightened(0.3))
	if what in ["ragu", "carbo"]:  # meat in it
		for i in 18:
			var bit := Shapes.rbox(it, Vector3(0.026, 0.016, 0.02), Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * 0.036 * sqrt(i + 0.6) + Vector3(0, 0.028, 0), BEEF_DONE if what == "ragu" else BACON_DONE.lightened(0.12), 0.006)
			bit.rotation.y = i * 1.3
	return it


## Apple, with a little cinnamon and a fan of three slices.
static func compote(parent: Node, pos: Vector3) -> Node3D:
	const SLICE := 0.0165
	var it := _ramekin(parent, pos)
	Sculpt.cut(it, "compote", Vector3(0, 0.026, 0), Sculpt.circle(0.0328), func(at: Vector2) -> float: return 0.0125 + 0.0042 * (1.0 - pow(at.length() / 0.033, 2.0)) + 0.0011 * Sculpt.noise(at.x, at.y, 0.0085, 3), func(p: Vector3, _side: bool) -> Color:
		var dust := smoothstep(0.25, 0.6, Sculpt.noise(p.x, p.z, 0.0028, 6)) * (1.0 - smoothstep(0.009, 0.02, Vector2(p.x + 0.008, p.z - 0.008).length()))
		return Color(1.0, 0.84, 0.45).lerp(Color(0.95, 0.72, 0.32), 0.5 + 0.7 * Sculpt.noise(p.x, p.z, 0.011, 4)).lerp(Color(0.72, 0.42, 0.2), dust * 0.75), 0.002, 0.0, 26)
	var line := PackedVector2Array()
	for k in 25:
		line.append((Vector2.from_angle(PI * k / 24.0) * Vector2(1.0, 0.95) - Vector2(0, 0.3)) * SLICE)
	line = Sculpt.line_of(line, SLICE * 0.06, 48)
	for i in 3:
		var one := Sculpt.cut(it, "compote_slice", Vector3(0.004 + 0.0065 * i, 0.0425 + 0.0012 * i, -0.0085 + 0.003 * i), line, 0.0028, func(p: Vector3, _side: bool) -> Color:
			return Color(0.89, 0.33, 0.27) if Vector2(p.x, p.z + SLICE * 0.3).length() / SLICE > 0.92 else Color(1.0, 0.95, 0.76), 0.0008, 0.0, 10)
		one.basis = Basis(Vector3.UP, 2.6 - 0.5 * i) * Basis(Vector3.RIGHT, -0.5)
	petal(it, Vector3(-0.006, 0.0455, -0.011), 0.014, 0.9)
	petal(it, Vector3(-0.011, 0.0445, -0.005), 0.012, 2.3)
	return it


# --- Bought ---

## A few slices of bread standing in their paper, along x. `size`: how high they are.
static func loaf(parent: Node, pos: Vector3, size: float) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	it.scale = Vector3.ONE * size
	for i in 9:
		var one := Shapes.part(it, _toast(), Vector3((i - 4) * 0.165, 0, 0), DOUGH.lerp(CRUST, 0.12))
		one.rotation = Vector3(0, PI / 2.0, 0)
		one.scale = Vector3(1.0, 1.0, 1.3)
	Shapes.rbox(it, Vector3(0.62, 1.09, 1.03), Vector3(0, 0.0, 0), Palette.BLUE, 0.09)
	Shapes.rbox(it, Vector3(0.36, 0.5, 1.05), Vector3(0, -0.02, 0), Palette.PAPER, 0.06)
	return it


## Slices of ham on a white tray.
static func ham(parent: Node, pos: Vector3, wide: float) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	it.scale = Vector3.ONE * wide
	Shapes.rbox(it, Vector3(1.0, 0.05, 0.76), Vector3(0, -0.1, 0), Palette.CHINA, 0.02)
	Shapes.frame(it, Vector2(1.0, 0.76), -0.12, 0.05, 0.1, Palette.CHINA)
	var slice := Shapes.painted("ham", Shapes.lathe(PackedVector2Array([Vector2(0, 0.5), Vector2(0.4, 0.5), Vector2(0.78, 0.5), Vector2(0.86, 0.5), Vector2(0.97, 0.4), Vector2(1.0, 0.0), Vector2(0.97, -0.4), Vector2(0, -0.5)]), 40), func(p: Vector3) -> Color:
		return Color.WHITE if Vector2(p.x, p.z).length() > 0.9 else _over(HAM.darkened(0.04), HAM_FAT))
	for i in 4:
		var one := Shapes.part(it, slice, Vector3(-0.17 + i * 0.115, -0.055 + i * 0.03, 0), HAM_FAT)
		one.scale = Vector3(0.27, 0.05, 0.31)
		one.rotation.z = -0.1
	return it


## A bar of chocolate lying flat, half out of its paper.
static func chocolate(parent: Node, pos: Vector3, length: float) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	it.scale = Vector3.ONE * length
	Shapes.rbox(it, Vector3(1.0, 0.07, 0.62), Vector3.ZERO, CHOCOLATE, 0.02)
	for x in 4:
		for z in 3:
			Shapes.rbox(it, Vector3(0.2, 0.05, 0.165), Vector3((x - 1.5) * 0.24, 0.04, (z - 1) * 0.195), CHOCOLATE.lightened(0.1), 0.018)
	Shapes.rbox(it, Vector3(0.52, 0.125, 0.66), Vector3(0.25, 0.012, 0), Palette.RED, 0.02)
	Shapes.rbox(it, Vector3(0.24, 0.13, 0.67), Vector3(0.27, 0.0125, 0), Palette.PAPER, 0.016)
	return it


## See `good_sample` in dishes.gd.
static func good(n: Node3D, what: String) -> void:
	match what:
		"raw_cordon":
			cordon(n, Vector3.ZERO, CORDON_RAW, 0.125)
		"raw_beef":
			beef(n, Vector3.ZERO, BEEF_RAW, 0.115)
			Shapes.rbox(n, Vector3(0.1, 0.05, 0.014), Vector3(0, 0, -0.042), HAM_FAT, 0.006)
		"raw_courgettes":
			courgette(n, Vector3.ZERO)
		"raw_aubergines":
			aubergine(n, Vector3.ZERO, 0.165)
		"toast":
			loaf(n, Vector3.ZERO, 0.115)
		"ham":
			ham(n, Vector3.ZERO, 0.19)
		"chocolate":
			chocolate(n, Vector3.ZERO, 0.17)
		"onions":
			load(MARKET).onion(n, Vector3.ZERO, 0.043)
		"peppers":
			load(MARKET).pepper(n, Vector3.ZERO, 0.046)
		"lemons":
			load(MARKET).lemon(n, Vector3.ZERO, 0.037)
		"garlic":
			load(MARKET).garlic(n, Vector3.ZERO, 0.055)
		"herbs":
			load(MARKET).herbs(n, Vector3(0, -0.02, 0), 0.2)
		"fillets":
			load(MARKET).fillet(n, Vector3.ZERO, 0.17)
		_:
			load("res://src/art/packs.gd").stored(n, what)


## See `whole` in dishes.gd.
static func carried(parent: Node, what: String) -> void:
	match what:
		"toast":
			loaf(parent, Vector3(0, 0.03, 0), 0.165)
		"ham":
			ham(parent, Vector3(0, 0.02, 0), 0.29)
		"chocolate":
			chocolate(parent, Vector3(0, 0.01, 0), 0.26)
		"garlic":
			load(MARKET).garlic(parent, Vector3(0, 0.02, 0), 0.075)
		"herbs":
			load(MARKET).herbs(parent, Vector3(0, 0, 0), 0.3)


# --- Where it goes ---

## See `helping` in food.gd.
static func on_plate(parent: Node, pos: Vector3, food: String) -> Node3D:
	match food:
		"croque":
			var one := baked_croque(parent, pos + Vector3(0.004, 0, 0.006), 0.112)
			one.rotation.y = 0.3
			return one
		"quiche":
			var slice := quiche(parent, pos + Vector3(0, 0, 0.062), 0.128)  # its tip toward who eats
			slice.rotation.y = PI
			return slice
		"tartiflette":
			return tartiflette(parent, pos)
		"tart":
			var slice := apple_tart(parent, pos + Vector3(-0.03, 0, 0.062), 0.142)
			slice.rotation.y = PI - 0.45
			return slice
		"cordon":
			return open_cordon(parent, pos + Vector3(0.004, 0, 0.012))
		"beef_carrots":
			return beef_stew(parent, pos)
		"ratatouille":
			return ratatouille(parent, pos, 0.083)
		"soup":
			return soup(parent, pos)
		"egg_mayo":
			return egg_mayo(parent, pos)
		"tomato_salad":
			return tomato_salad(parent, pos)
		"mousse":
			return mousse(parent, pos)
	return compote(parent, pos)


## See `in_dish` in dishes.gd.
static func served(parent: Node, at: Vector3, food: String, i: int) -> Node3D:
	match food:
		"croque":
			return baked_croque(parent, at, 0.125)
		"quiche":
			var turned := i % 2 == 1
			var slice := quiche(parent, at + Vector3(0, 0, 0.066 if turned else -0.066), 0.138)
			slice.rotation.y = PI if turned else 0.0
			return slice
		"cordon":
			var one := cordon(parent, at + Vector3(0, 0.023, 0), CORDON_DONE, 0.145)
			one.rotation.y = 0.3 + (i % 3) * 0.1
			return one
		"beef_carrots":
			return beef_stew(parent, at, 0.092, i * 1.7)
	return ratatouille(parent, at, 0.084, i * 1.1)
