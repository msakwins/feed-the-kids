extends "res://src/art/dishes.gd"
## The classics of French canteens: quiche, tartiflette, ratatouille, soup, tarts… and what goes in
## them. Same rules as food.gd; dishes.gd asks for what it does not know from here.

const HAM := Color(0.95, 0.6, 0.58)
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
const PINK := Color(0.95, 0.6, 0.6)  # on the bags of sugar

const CROQUES := Vector2(0.158, 0.185)  # the room each one takes on its tray, 4 across and 2 deep, compared with the width of a tray of 0.66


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


## Lying flat: ham and melted cheese inside.
static func _cordon_round(parent: Node, pos: Vector3, radius: float) -> Node3D:
	var whole := Shapes.pivot(parent, pos)
	whole.scale = Vector3(1.2, 1.0, 0.92) * radius
	for look: Array in [[1.0, 0.42, CORDON_DONE], [0.84, 0.44, Color(0.98, 0.85, 0.68)], [0.62, 0.46, Color(0.94, 0.5, 0.5)], [0.36, 0.48, CHEESE_DONE]]:
		Shapes.cylinder(whole, look[0], look[1], Vector3.ZERO, look[2], "breaded" if look[0] == 1.0 else "")
	Shapes.shadow(whole, Vector2.ONE * 1.7, Vector3(0, -0.2, 0), 0.4, 0.4, true)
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
	bake_pizza(it, baked)
	return it


## Up to eight on a baking tray, `wide` for all of it.
static func croques(parent: Node, pos: Vector3, wide: float, n := 8, layers := 3, baked := 1.0) -> Node3D:
	var whole := Shapes.pivot(parent, pos)
	Shapes.rbox(whole, Vector3(wide, 0.01, wide * 0.68), Vector3(0, 0.005, 0), Palette.STEEL_DARK, 0.004, "steel")
	Shapes.frame(whole, Vector2(wide, wide * 0.68), 0.0, 0.014, 0.024, Palette.STEEL_DARK)
	for i in mini(n, 8):
		croque(whole, Vector3((i % 4 - 1.5) * wide * 0.238, 0.01, (int(i / 4.0) - 0.5) * wide * 0.31), wide * 0.215, layers, baked)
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


## Its point at the origin and its edge toward +z, like a pizza. `kind`: "quiche" (1 = pastry, 2 = with
## ham, 3 = with eggs, 4 = with cream) or "tart" (1 = pastry, 2 = with apples, 3 = with sugar).
static func tart_slice(parent: Node, pos: Vector3, radius: float, kind: String, layers := 4, baked := 1.0) -> Node3D:
	const ANGLE := TAU / SLICES
	const FULL := 0.125  # how high the filling comes
	var slice := Shapes.pivot(parent, pos)
	slice.scale = Vector3.ONE * radius
	Shapes.part(slice, Shapes.wedge(0.94, ANGLE, 0.04), Vector3.ZERO, DOUGH).add_to_group(PIZZA_DOUGH)
	Shapes.part(slice, _tart_edge(ANGLE), Vector3.ZERO, DOUGH).add_to_group(PIZZA_DOUGH)
	if kind == "quiche":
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
	elif layers >= 2:
		Shapes.part(slice, Shapes.wedge(0.9, ANGLE, 0.06), Vector3(0, 0.04, 0), FLESH).add_to_group(PIZZA_CHEESE)
		for i in 5:  # apples in two rings, each slice on the next one
			var outside := i < 3
			var turn := (i - 1) * ANGLE / 3.0 if outside else (i - 3.5) * ANGLE / 2.0
			var away := 0.66 if outside else 0.33
			var one := Shapes.part(slice, moon(), Vector3(sin(turn) * away, 0.125, cos(turn) * away), FLESH)
			one.add_to_group(PIZZA_CHEESE)
			one.scale = Vector3.ONE * (0.2 if outside else 0.15)
			one.basis = Basis(Vector3.UP, turn + PI / 2.0 + 0.35) * Basis(Vector3.RIGHT, -0.35) * Basis.from_scale(one.scale)
		if layers >= 3:
			for i in 9:
				Shapes.rbox(slice, Vector3.ONE * 0.022, Vector3((0.1 + i * 0.012) * sin(i * 2.4), 0.158, 0.3 + 0.06 * i), CHEESE, 0.005).add_to_group(PIZZA_CHEESE)
	bake_pizza(slice, baked)
	return slice


## The first `n` slices, side by side.
static func tart(parent: Node, pos: Vector3, radius: float, kind: String, layers := 4, baked := 1.0, n := SLICES) -> Node3D:
	var whole := Shapes.pivot(parent, pos)
	for i in n:
		tart_slice(whole, Vector3.ZERO, radius, kind, layers, baked).rotation.y = i * TAU / SLICES
	return whole


# --- From the pot ---

## Vegetables standing in a ring in their sauce.
static func ratatouille(parent: Node, pos: Vector3, radius := 0.06, turned := 0.0) -> Node3D:
	var whole := Shapes.pivot(parent, pos)
	whole.rotation.y = turned
	whole.scale = Vector3.ONE * radius
	Shapes.sphere(whole, 0.98, 0.5, Vector3(0, 0.02, 0), TOMATO.darkened(0.08))
	for ring: Array in [[12, 0.66, 0.29, 0.29], [6, 0.29, 0.38, 0.26]]:  # each round on the next one
		for i: int in ring[0]:
			var a: float = i * TAU / ring[0]
			var one := round_piece(whole, _around(a, ring[1], ring[2]), ROUNDS.keys()[i % 3], ring[3])
			one.basis = Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, 0.28) * Basis(Vector3.BACK, -0.22) * Basis.from_scale(one.scale)
	for i in 2:
		_petal(whole, Vector3(0.05 - 0.1 * i, 0.47, 0.0), 0.2, i * 2.2 + 0.4)
	Shapes.shadow(whole, Vector2.ONE * 1.7, Vector3(0, 0.01, 0), 0.4, 0.4, true)
	return whole


static func _petal(parent: Node, pos: Vector3, size: float, turn: float) -> void:
	var one := Shapes.sphere(parent, 0.5, 0.24, pos, LEAF)
	one.scale = Vector3(size, size, size * 0.5)
	one.rotation = Vector3(0, turn, 0.25)


## Beef and carrots in their gravy.
static func beef_stew(parent: Node, pos: Vector3, radius := 0.06, turned := 0.0) -> Node3D:
	var whole := Shapes.pivot(parent, pos)
	whole.rotation.y = turned
	whole.scale = Vector3.ONE * radius
	Shapes.sphere(whole, 1.0, 0.42, Vector3(0, 0.02, 0), GRAVY)
	for i in 6:
		var a := i * TAU / 6.0 + 0.5
		var one := Shapes.part(whole, _carrot_round(1.0), _around(a, 0.72, 0.21), CARROT_DONE)
		one.scale = Vector3.ONE * 13.5
		one.rotation = Vector3(0.35 * sin(a), 0, -0.35 * cos(a)) + Vector3(0.15 * sin(i * 2.0), i, 0.1)
	for i in 4:
		var one := beef(whole, _around(i * TAU / 3.0, 0.33, 0.33) if i < 3 else Vector3(0.04, 0.56, 0.0), BEEF_DONE.darkened(0.06 * (i % 2)), 0.52)
		one.rotation = Vector3(0.1, i * 1.3 + 0.4, 0.08)
	for i in 3:
		_petal(whole, _around(i * 2.1 + 0.9, 0.5, 0.42), 0.16, i * 1.9)
	Shapes.shadow(whole, Vector2.ONE * 1.7, Vector3(0, 0.01, 0), 0.4, 0.4, true)
	return whole


static func soup(parent: Node, pos: Vector3) -> Node3D:
	var bowl := _bowl(parent, pos)
	Shapes.cylinder(bowl, 0.0435, 0.006, Vector3(0, 0.0265, 0), SOUP)
	Shapes.ring(bowl, 0.0125, 0.0165, Vector3(-0.012, 0.0302, 0.006), CREAM)
	for i in 4:
		var one := Shapes.rbox(bowl, Vector3(0.012, 0.009, 0.011), _around(i * 1.35 - 0.7, 0.022 + 0.005 * (i % 2), 0.032), CRUST.lightened(0.12), 0.003, "bread")
		one.rotation = Vector3(0.15, i * 1.3, 0.12)
	for i in 2:
		_petal(bowl, Vector3(-0.012 + 0.011 * i, 0.032, 0.007 * (1 - 2 * i)), 0.015, i * 2.0 + 0.5)
	return bowl


# --- Cold ---

## `layers`: 1 = salad, 2 = with eggs, 3 = with mayonnaise.
static func egg_mayo(parent: Node, pos: Vector3, layers := 3) -> Node3D:
	var bowl := _bowl(parent, pos)
	var leaf := _leaf_bed(bowl, Vector3(0, 0.02, 0), 0.043)
	leaf.rotation.y = 0.4
	if layers < 2:
		return bowl
	for i in 2:
		var half := half_egg(bowl, [Vector3(-0.0155, 0.036, 0.004), Vector3(0.013, 0.036, 0.0165)][i], 0.0165)
		half.rotation = Vector3(0.16, [0.5, 1.5][i], 0.1 - 0.2 * i)
	if layers > 2:
		_dollop(bowl, Vector3(0.0135, 0.03, -0.0155), 0.0145)
	return bowl


static func _leaf_bed(parent: Node, pos: Vector3, radius: float) -> MeshInstance3D:
	var line := PackedVector2Array([Vector2(0, 0.1), Vector2(0.45, 0.14), Vector2(0.8, 0.28), Vector2(1.04, 0.5), Vector2(1.08, 0.47), Vector2(0.86, 0.16), Vector2(0.45, 0.02), Vector2(0, 0)])
	var it := Shapes.part(parent, Shapes.lathe(line, 72, 9, 0.09), pos, Burger.SALAD, "smooth")
	it.scale = Vector3(1.0, 0.6, 1.0) * radius
	return it


## A boiled egg cut in two, its yolk on top. `size`: half its length.
static func half_egg(parent: Node, pos: Vector3, size: float) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	it.scale = Vector3.ONE * size
	var white := Shapes.part(it, Shapes.lathe(PackedVector2Array([Vector2(0, 0.0), Vector2(0.9, 0.0), Vector2(0.97, -0.04), Vector2(1.0, -0.12), Vector2(0.86, -0.46), Vector2(0.5, -0.7), Vector2(0, -0.78)]), 32), Vector3.ZERO, WHITE)
	white.scale = Vector3(0.8, 1.0, 1.0)
	Shapes.sphere(it, 0.42, 0.3, Vector3(0, 0.0, 0.08), YOLK)
	return it


static func _dollop(parent: Node, pos: Vector3, size: float) -> void:
	Shapes.part(parent, Shapes.turned([Vector2(0, 1.25), Vector2(0.1, 1.05), Vector2(0.42, 0.72), Vector2(0.5, 0.62), Vector2(0.78, 0.45), Vector2(0.84, 0.32), Vector2(1.0, 0.16), Vector2(0.94, 0.0), Vector2(0, 0)]), pos, MAYO).scale = Vector3.ONE * size


static func tomato_salad(parent: Node, pos: Vector3) -> Node3D:
	var bowl := _bowl(parent, pos)
	for i in 8:
		var a := i * TAU / 7.0
		var one := round_piece(bowl, _around(a, 0.024, 0.028) if i < 7 else Vector3(0, 0.036, 0), "tomato", 0.0185)
		one.rotation = Vector3(0.35 * sin(a), i * 1.1, -0.35 * cos(a)) if i < 7 else Vector3(0.1, 0, 0.08)
	for i in 3:
		var one := Shapes.ring(bowl, 0.0085, 0.0105, _around(i * 2.1 + 0.6, 0.019, 0.039), ONION)
		one.rotation = Vector3(0.3 * sin(i * 2.0), 0, 0.25)
	for i in 2:
		_petal(bowl, Vector3(0.006 - 0.012 * i, 0.0425, 0.004), 0.019, i * 2.3 + 0.5)
	return bowl


## A white pot with ribs. What is in it comes up to 0.034.
static func _ramekin(parent: Node, pos: Vector3) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	Shapes.part(it, Shapes.lathe(PackedVector2Array([Vector2(0.035, 0.03), Vector2(0.032, 0.003), Vector2(0.03, 0.0), Vector2(0, 0.0)]), 96, 24, 0.035), Vector3.ZERO, Palette.CHINA)
	Shapes.part(it, Shapes.lathe(PackedVector2Array([Vector2(0.0325, 0.028), Vector2(0.0335, 0.036), Vector2(0.0355, 0.038), Vector2(0.037, 0.036), Vector2(0.0365, 0.03), Vector2(0.033, 0.028)]), 40), Vector3.ZERO, Palette.CHINA)
	Shapes.shadow(it, Vector2.ONE * 0.055, Vector3(0, 0.001, 0), 0.022, 0.4, true)
	return it


static func mousse(parent: Node, pos: Vector3) -> Node3D:
	var it := _ramekin(parent, pos)
	var swirl := [Vector2(0, 0.069), Vector2(0.003, 0.064), Vector2(0.0105, 0.056), Vector2(0.0125, 0.0535), Vector2(0.0125, 0.0515), Vector2(0.0185, 0.0475), Vector2(0.0215, 0.0445), Vector2(0.021, 0.0425),
		Vector2(0.0275, 0.0395), Vector2(0.0315, 0.0365), Vector2(0.0325, 0.034), Vector2(0.031, 0.031), Vector2(0, 0.031)]
	Shapes.part(it, Shapes.turned(swirl), Vector3.ZERO, CHOCOLATE.lightened(0.07))
	for i in 4:
		var one := Shapes.rbox(it, Vector3(0.0125, 0.0025, 0.0045), _around(i * 1.6 + 0.3, 0.0165 + 0.004 * (i % 2), 0.0505 - 0.004 * (i % 2)), CREAM, 0.001)
		one.rotation = Vector3(0, i * 1.7, -0.5)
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


static func compote(parent: Node, pos: Vector3) -> Node3D:
	var it := _ramekin(parent, pos)
	Shapes.part(it, Shapes.turned([Vector2(0, 0.0445), Vector2(0.007, 0.0435), Vector2(0.012, 0.0405), Vector2(0.016, 0.0415), Vector2(0.021, 0.041), Vector2(0.025, 0.038), Vector2(0.03, 0.0375), Vector2(0.033, 0.034), Vector2(0, 0.032)]), Vector3.ZERO, COMPOTE)
	for i in 2:
		var one := moon_piece(it, Vector3(-0.004, 0.046 + 0.001 * i, -0.013 + 0.012 * i), 0.026)
		one.rotation = Vector3(0.4, 0.25 - 0.5 * i, 0)
	_petal(it, Vector3(0.012, 0.046, 0.012), 0.017, 0.6)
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


# --- Where it goes ---

## See `helping` in food.gd.
static func on_plate(parent: Node, pos: Vector3, food: String) -> Node3D:
	match food:
		"croque":
			var one := croque(parent, pos, 0.098)
			one.rotation.y = 0.3
			return one
		"quiche":
			return tart_slice(parent, pos + Vector3(0, 0, -0.072), 0.148, "quiche")
		"tart":
			return tart_slice(parent, pos + Vector3(0, 0, -0.057), 0.115, "tart")
		"cordon":
			var pair := Shapes.pivot(parent, pos)
			cordon(pair, Vector3(0, 0.017, -0.018), CORDON_DONE, 0.108).rotation.y = 0.15
			for side: float in [-1.0, 1.0]:
				_cordon_round(pair, Vector3(side * 0.024, 0.008, 0.036 - 0.004 * side), 0.0205).rotation = Vector3(0.3, side * 0.3, 0)
			return pair
		"beef_carrots":
			return beef_stew(parent, pos, 0.068)
		"ratatouille":
			return ratatouille(parent, pos, 0.054)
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
			return croque(parent, at, 0.125)
		"quiche":
			var turned := i % 2 == 1
			var slice := tart_slice(parent, at + Vector3(0, 0, 0.07 if turned else -0.07), 0.148, "quiche")
			slice.rotation.y = PI if turned else 0.0
			return slice
		"cordon":
			var one := cordon(parent, at + Vector3(0, 0.023, 0), CORDON_DONE, 0.145)
			one.rotation.y = 0.3 + (i % 3) * 0.1
			return one
		"beef_carrots":
			return beef_stew(parent, at, 0.092, i * 1.7)
	return ratatouille(parent, at, 0.084, i * 1.1)
