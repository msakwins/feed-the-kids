extends RefCounted
## Every food, raw and cooked, and how it changes colour.

const Shapes = preload("res://src/art/shapes.gd")
const GratinDish = preload("res://src/art/gratin_dish.gd")
const Steak = preload("res://src/art/steak.gd")
const Burnt = preload("res://src/art/burnt.gd")
const Palette = preload("res://src/art/palette.gd")
const Materials = preload("res://src/art/materials.gd")
const Heap = preload("res://src/art/heap.gd")

const STEAK_RAW := Color(0.96, 0.55, 0.55)
const STEAK_DONE := Color(0.55, 0.3, 0.15)
const BURNT := Color(0.16, 0.11, 0.09)
const FRIES_RAW := Color(1.0, 0.95, 0.72)
const FRIES_DONE := Color(0.98, 0.74, 0.3)
const POTATO_SKIN := Color(0.72, 0.52, 0.32)
const POTATO_PEELED := Color(0.98, 0.9, 0.6)
const FISH_RAW := Color(0.97, 0.88, 0.7)
const FISH_DONE := Color(0.78, 0.47, 0.19)
const CARROT_RAW := Color(0.9, 0.42, 0.14)
const CARROT_PEELED := Color(1.0, 0.55, 0.24)
const CARROT_DONE := Color(0.93, 0.36, 0.08)
const BEANS_RAW := Color(0.6, 0.78, 0.5)
const BEANS_DONE := Color(0.36, 0.62, 0.24)
const DOUGH := Color(0.98, 0.9, 0.74)
const CRUST := Color(0.86, 0.6, 0.32)
const TOMATO := Color(0.86, 0.25, 0.16)
const CHEESE := Color(1.0, 0.92, 0.66)
const GOLDEN := Color(0.8, 0.52, 0.22)  # the top of a gratin
const GRILLED := Color(0.62, 0.35, 0.14)
const CHEESE_DONE := Color(1.0, 0.77, 0.34)
const LEAF := Color(0.42, 0.66, 0.32)
const CHICKEN_RAW := Color(0.97, 0.76, 0.66)
const CHICKEN_DONE := Color(0.78, 0.45, 0.18)
const PASTA_RAW := Color(0.94, 0.77, 0.42)
const PASTA_DONE := Color(1.0, 0.87, 0.58)
const PASTA_SAUCED := Color(0.93, 0.55, 0.27)
const RAGU := Color(0.68, 0.25, 0.15)
const FRIES_GOLD := Color(0.96, 0.58, 0.13)  # the same, painted on points: they come out paler
const CUCUMBER := Color(0.8, 0.92, 0.62)
const CUCUMBER_SKIN := Color(0.3, 0.52, 0.27)
const APPLE := Color(0.87, 0.3, 0.26)
const ORANGE := Color(0.95, 0.56, 0.17)
const PEAR := Color(0.75, 0.78, 0.36)
const PASTA_TOMATO := Color(0.93, 0.4, 0.26)
const PASTA_CREAM := Color(1.0, 0.9, 0.7)
const BACON := Color(0.88, 0.45, 0.4)
const MASH := Color(1.0, 0.83, 0.46)
const BROCCOLI_RAW := Color(0.55, 0.74, 0.5)
const BROCCOLI_DONE := Color(0.3, 0.58, 0.22)
const PEAS_RAW := Color(0.68, 0.84, 0.5)
const PEAS_DONE := Color(0.48, 0.74, 0.26)
## What is sold loose, in crates -> [see `loose`, its colour, how many make a little heap]. See `poured`.
const HEAPS := {"raw_beans": ["beans", BEANS_DONE, 26], "raw_peas": ["peas", PEAS_DONE, 70], "prawns": ["", Color(0.98, 0.66, 0.52), 0]}

const CLASSICS := "res://src/art/classics.gd"
const GratinTop = preload("res://src/art/gratin_top.gd")
const Sculpt = preload("res://src/art/sculpt.gd")
const GRATIN_RAW := "gratin_raw"  # until it melts
const DONE := "done"  # what is only seen once it is baked, instead of the rest
const SLICES := 8  # in a pizza

# Groups that tell `paint` what each piece is.
const MEAT := "meat"
const POTATO := "potato"
const FRY := "fry"
const PLAIN := "plain"
const PIZZA_DOUGH := "pizza_dough"
const PIZZA_CHEESE := "pizza_cheese"
const GRATIN_TOP := "gratin_top"
const GRATIN_SPOT := "gratin_spot"
const OWN := "own_color"  # what keeps its colour in the oven, until it burns
const BROWNS := "browns_to"  # what is raw in its own colours, and how they change once it is baked
const GRATIN_MELTED := "gratin_melted"  # only there once the oven did something
const MELTS := 0.3  # when

static var _sticks := {}


## Recolours food already in the scene: a steak browning, fries turning golden…
static func paint(food: Node3D, color: Color) -> void:
	Burnt.undo(food)
	for node in [food] + food.get_children():
		if node.is_in_group(MEAT):
			Steak.cook(node, inverse_lerp(STEAK_RAW.r, STEAK_DONE.r, color.r), false)
		elif node.is_in_group(POTATO):
			node.material_override = Materials.of(Materials.snapped_color(color.lightened(0.06)), "peeled" if color.r > 0.9 else "potato")
		elif node.is_in_group(FRY):
			node.material_override = Materials.of(Materials.shaded(color, node.get_meta("shade")))
		elif node.is_in_group(PLAIN):
			node.material_override = Materials.of(Materials.snapped_color(Materials.shaded(color, node.get_meta("shade", 0.0))), node.get_meta("surface", ""))


## A steak haché of rough minced beef, with grill marks once it is cooked.
static func patty(parent: Node, pos: Vector3, color: Color, radius := 0.075) -> Node3D:
	var p := Shapes.pivot(parent, pos)
	var h := absi(int(pos.x * 1000.0 + pos.z * 7000.0))
	var steak := Steak.build(p, radius, h)
	steak.rotation.y = (h % 11) * 0.5
	steak.position.y = radius * 0.05
	steak.add_to_group(MEAT)
	paint(p, color)
	Shapes.shadow(p, Vector2.ONE * radius * 1.8, Vector3(0, -radius * 0.23, 0), radius * 0.4, 0.5, true)
	return p


## A potato: a little lumpy. Brown with a few eyes, or peeled, pale and shiny.
static func potato(parent: Node, radius: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var h := absi(int(pos.x * 997.0 + pos.z * 7919.0 + pos.y * 131.0))
	var p := Shapes.part(parent, _potato_mesh(h % 3), pos, color)
	p.scale = Vector3.ONE * radius
	p.rotation = Vector3((h % 4) * 0.4, (h % 9) * 0.7, 0)
	p.add_to_group(POTATO)
	paint(p, color)
	return p


## An uneven, rounded potato, 1 = its radius. Three different ones.
static func _potato_mesh(which: int) -> ArrayMesh:
	var r: Array = [[0.62, 0.88, 0.8, 0.52], [0.5, 0.78, 0.9, 0.66], [0.66, 0.8, 0.74, 0.6]][which]
	var rings := [[Vector3(-1.12, 0, 0), Vector3.ZERO, Vector3.ZERO]]
	for i in 4:
		var x: float = [-0.92, -0.38, 0.34, 0.9][i]
		rings.append([Vector3(x, 0.05 * sin(i * 2.0 + which), 0.06 * cos(i * 1.7 + which)), Vector3(0, 0, r[i]), Vector3(0, r[i] * 0.82, 0)])
	rings.append([Vector3(1.1, 0, 0), Vector3.ZERO, Vector3.ZERO])
	return Shapes.loft("potato%d" % which, rings, 5, 24)


## Loose food filling a container. `kind`: "fries", "carrots", "beans", "pasta",
## "tomato_pasta", "carbonara", "broccoli", "peas", "grated" or "cucumber".
## `area`: the room inside; the pieces lie at `pos` and above.
static func heap(parent: Node, pos: Vector3, kind: String, color: Color, n: int, area: Vector2, is_round := false, seed := 1) -> Heap:
	var pile := Heap.new()
	pile.position = pos
	parent.add_child(pile)
	pile.fill(loose(kind), n, area, is_round, seed)
	pile.add_to_group(PLAIN)
	paint(pile, color)
	return pile


## Beans or peas poured in a crate: flat, a little higher in the middle, and none goes through its boards. `pos`: the middle of the
## underside, `room`: x and z inside the boards.
static func poured(parent: Node, pos: Vector3, good: String, room: Vector2) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	var color: Color = HEAPS[good][1]
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	Shapes.rbox(it, Vector3(room.x, 0.03, room.y), Vector3(0, 0.015, 0), color.darkened(0.25), 0.004, "smooth")
	var top := func(x: float, z: float) -> float: return 0.032 + 0.022 * (1.0 - pow(absf(x) * 2.0 / room.x, 2.0)) * (1.0 - pow(absf(z) * 2.0 / room.y, 2.0))
	if good == "raw_peas":
		const APART := 0.0172
		var across := int(room.x / APART)
		var deep := int(room.y / (APART * 0.87))
		for i in across * deep:
			var row := int(i / float(across))
			var x := (i % across + (0.75 if row % 2 else 0.25) - across / 2.0) * room.x / across
			var z := (row + 0.5 - deep / 2.0) * room.y / deep
			var one := Shapes.part(it, _pea(), Vector3(x, top.call(x, z) + rng.randf_range(-0.004, 0.004), z), color)
			_plain(one, rng.randf_range(-0.1, 0.12))
	elif good == "prawns":  # whole ones, close together, on their side
		var across := roundi(room.x / 0.066)
		var deep := roundi(room.y / 0.062)
		for layer in 2:
			for i in (across - layer) * (deep - layer):
				var x := (i % (across - layer) + 0.5 - (across - layer) / 2.0) * (room.x - 0.02) / across
				var z := (int(i / float(across - layer)) + 0.5 - (deep - layer) / 2.0) * (room.y - 0.02) / deep
				var one: Node3D = load("res://src/art/dishes.gd").prawn(it, Vector3(x, 0.034 + 0.016 * layer, z), 0.082)
				one.rotation = Vector3(rng.randf_range(-0.2, 0.2), i * 2.4 + layer, rng.randf_range(-0.2, 0.2))
		return it
	else:
		const HALF := 0.06
		var deep := int(room.y / 0.0115)
		var across := maxi(2, roundi(room.x / 0.105))
		for layer in 2:
			for i in across * deep:
				var x := (i % across + 0.5 - across / 2.0) * room.x / across + rng.randf_range(-0.03, 0.03)
				var turn := rng.randf_range(-0.42, 0.42)
				var z := (int(i / float(across)) + 0.5 - deep / 2.0) * room.y / deep
				x = clampf(x, HALF - room.x / 2.0, room.x / 2.0 - HALF)
				var most := room.y / 2.0 - HALF * absf(sin(turn)) - 0.006
				z = clampf(z, -most, most)
				var one := Shapes.part(it, _bean(1.15), Vector3(x, top.call(x, z) - 0.004 + 0.008 * layer + rng.randf_range(-0.003, 0.003), z), color)
				one.rotation = Vector3(rng.randf_range(-0.3, 0.3), turn + (PI if i % 2 else 0.0), rng.randf_range(-0.05, 0.05))
				_plain(one, rng.randf_range(-0.1, 0.12))
	paint(it, color)
	return it


## One piece of it, and how it lies, see heap.gd.
static func loose(kind: String) -> Dictionary:
	var piece := {}
	match kind:
		"fries":
			piece = {"mesh": fry_stick(0.105, 2), "turn": Basis(Vector3.BACK, PI / 2.0), "half": 0.05, "thick": 0.018, "roll": 0.5}
		"carrots":
			piece = {"mesh": _carrot_round(1.35), "turn": Basis.IDENTITY, "half": 0.022, "thick": 0.0135, "roll": 0.3}
		"beans":
			piece = {"mesh": _bean(1.15), "turn": Basis.IDENTITY, "half": 0.048, "thick": 0.013, "roll": 0.5}
		"broccoli":
			piece = {"mesh": _floret(1.15), "turn": Basis.IDENTITY, "half": 0.026, "thick": 0.036, "roll": 0.7}
		"peas":
			piece = {"mesh": _pea(), "turn": Basis.IDENTITY, "half": 0.008, "thick": 0.017, "roll": 0.5}
		"pasta", "tomato_pasta", "carbonara":
			piece = {"mesh": _penne(1.15), "turn": Basis.IDENTITY, "half": 0.027, "thick": 0.016, "roll": 0.4}
		"grated":
			piece = {"mesh": _shred(), "turn": Basis.IDENTITY, "half": 0.026, "thick": 0.006, "roll": 0.5}
		"cucumber":
			piece = {"mesh": _cucumber_round(1.2), "turn": Basis.IDENTITY, "half": 0.024, "thick": 0.008, "roll": 0.35}
		"bread":
			piece = {"mesh": _bread_round(), "turn": Basis.from_scale(Vector3(1.35, 1.1, 1.1)), "half": 0.036, "thick": 0.018, "roll": 0.4}
		"courgette", "aubergine", "tomato":
			piece = {"mesh": load(CLASSICS).round_of(kind), "turn": Basis.from_scale(Vector3.ONE * 0.026), "half": 0.024, "thick": 0.01, "roll": 0.35}
		"apple":
			piece = {"mesh": load(CLASSICS).moon(), "turn": Basis.from_scale(Vector3.ONE * 0.036), "half": 0.028, "thick": 0.014, "roll": 0.5}
		"ham":
			piece = {"mesh": Shapes.rounded_box(Vector3(0.022, 0.016, 0.019), 0.004, 2), "turn": Basis.IDENTITY, "half": 0.011, "thick": 0.019, "roll": 0.6}
		"onion":
			piece = {"mesh": load(CLASSICS).moon(), "turn": Basis.from_scale(Vector3(0.034, 0.022, 0.028)), "half": 0.026, "thick": 0.01, "roll": 0.6}
		"pepper":
			piece = {"mesh": fry_stick(0.055, 2), "turn": Basis(Vector3.BACK, PI / 2.0), "half": 0.026, "thick": 0.014, "roll": 0.5}
	return piece


## Fries served the French canteen way: a little heap lying on the plate.
static func fries_pile(parent: Node, pos: Vector3, color: Color, sticks := 11, length := 0.095, seed := 1) -> Node3D:
	var pile := Shapes.pivot(parent, pos)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var stick := fry_stick(length)
	var short := fry_stick(length * 0.7)
	for i in sticks:
		var shade := rng.randf_range(-0.1, 0.1)
		var layer := 0 if i < 5 else 1
		var m := Shapes.part(pile, stick if i % 3 else short, Vector3(rng.randf_range(-0.012, 0.012), 0.012 + layer * 0.017, ((i % 5) - 2) * 0.017 * (1.0 if layer == 0 else 0.75)), Materials.shaded(color, shade))
		m.set_meta("shade", shade)
		m.add_to_group(FRY)
		m.rotation = Vector3(PI / 2.0 + rng.randf_range(-0.12, 0.12), PI / 2.0 + rng.randf_range(-0.55, 0.55) + layer * 0.5, 0)
	return pile


## A fries stick: slightly bent, golden, crisp and darker at both ends (vertex colours).
static func fry_stick(length: float, detail := 4) -> ArrayMesh:
	var key := "fry|%.3f|%d" % [length, detail]
	if _sticks.has(key):
		return _sticks[key]
	var thick := clampf(length * 0.17, 0.013, 0.022)
	var arrays := Shapes.rounded_box(Vector3(thick, length, thick), thick * 0.28, detail).surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors := PackedColorArray()
	for i in verts.size():
		var v := verts[i]
		var t := absf(v.y) / (length * 0.5)  # 0 middle, 1 tip
		verts[i].x += length * 0.05 * t * t
		var k := 1.06 - 0.3 * smoothstep(0.55, 1.0, t)
		colors.append(Color(k, k * 0.92, k * 0.78))
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_sticks[key] = mesh
	return mesh


## A breaded fish: one smooth shape from the nose to the notch in the tail.
static func fish(parent: Node, pos: Vector3, color: Color, length := 0.15) -> Node3D:
	const SHAPE := [[-0.5, 0.0, 0.0], [-0.485, 0.05, 0.035], [-0.42, 0.13, 0.085], [-0.28, 0.2, 0.12], [-0.08, 0.225, 0.13], [0.1, 0.165, 0.105],
		[0.22, 0.085, 0.075], [0.29, 0.07, 0.06], [0.38, 0.14, 0.055], [0.47, 0.215, 0.045], [0.5, 0.205, 0.02], [0.43, 0.0, 0.0]]
	var rings := SHAPE.map(func(r): return [Vector3(r[0], 0, 0), Vector3(0, 0, r[1]), Vector3(0, r[2], 0)])
	var skin := Shapes.painted("fish", Shapes.loft("fish", rings, 4, 28), func(p: Vector3) -> Color:
		var k := 0.8 + 0.2 * smoothstep(-0.06, 0.09, p.y) - 0.14 * smoothstep(0.32, 0.5, p.x)  # crisper tail and underside
		return Color(k, k * 0.96, k * 0.9))
	var whole := Shapes.pivot(parent, pos)
	whole.scale = Vector3.ONE * length
	_plain(Shapes.part(whole, skin, Vector3.ZERO, color), 0.0, "breaded")
	paint(whole, color)
	Shapes.shadow(whole, Vector2(0.85, 0.42), Vector3(0, -0.125, 0), 0.15, 0.4, true)
	return whole


## A whole carrot with its leaves, lying along x.
static func carrot(parent: Node, pos: Vector3, color: Color, length := 0.16, leaves := true) -> Node3D:
	var root := Shapes.lathe(PackedVector2Array([Vector2(0, 0.49), Vector2(0.07, 0.5), Vector2(0.13, 0.47), Vector2(0.165, 0.4), Vector2(0.17, 0.3),
		Vector2(0.15, 0.1), Vector2(0.122, -0.1), Vector2(0.09, -0.28), Vector2(0.055, -0.42), Vector2(0.025, -0.49), Vector2(0, -0.5)]), 28)
	var skin := Shapes.painted("carrot", root, func(p: Vector3) -> Color:
		var k := 0.86 + 0.14 * smoothstep(-0.5, 0.3, p.y)
		return Color(k, k * 0.97, k * 0.92))
	var whole := Shapes.pivot(parent, pos)
	whole.scale = Vector3.ONE * length
	_plain(Shapes.part(whole, skin, Vector3.ZERO, color), 0.0).rotation.z = PI / 2.0
	for i in 5:  # the little creases, on one side then the other
		var x := -0.32 + i * 0.15
		var r := lerpf(0.166, 0.085, i / 4.0)
		var crease := _plain(Shapes.sphere(whole, 1.0, 2.0, Vector3(x, r * 0.86, r * (0.35 if i % 2 == 0 else -0.35)), color), 0.22)
		crease.scale = Vector3(0.009, 0.02, r * 0.5)
	if leaves:
		var leaf := Shapes.loft("carrot_leaf", [[Vector3.ZERO, Vector3.ZERO, Vector3.ZERO], [Vector3(-0.04, 0, 0), Vector3(0, 0, 0.02), Vector3(0, 0.02, 0)],
			[Vector3(-0.17, 0.01, 0), Vector3(0, 0, 0.022), Vector3(0, 0.018, 0)], [Vector3(-0.28, 0.02, 0), Vector3(0, 0, 0.055), Vector3(0, 0.025, 0)],
			[Vector3(-0.38, 0.02, 0), Vector3(0, 0, 0.04), Vector3(0, 0.02, 0)], [Vector3(-0.43, 0.015, 0), Vector3.ZERO, Vector3.ZERO]], 3, 12)
		for i in 5:
			Shapes.part(whole, leaf, Vector3(-0.47, 0, 0), Materials.shaded(LEAF, 0.08 * (i % 2))).rotation = Vector3(0, (i - 2) * 0.32, 0.12 * (i % 2))
	paint(whole, color)
	return whole


## A heap of carrot rounds, each with a paler heart.
static func carrot_pile(parent: Node, pos: Vector3, color: Color, n := 13, spread := 0.05, seed := 1) -> Node3D:
	return _heap(parent, pos, color, n, spread, seed, _carrot_round(), 0.42)


static func _carrot_round(size := 1.0) -> ArrayMesh:
	var profile := PackedVector2Array()
	for p: Vector2 in [Vector2(0, 0.005), Vector2(0.007, 0.0052), Vector2(0.0085, 0.0052), Vector2(0.0145, 0.005), Vector2(0.0175, 0.0028),
			Vector2(0.018, 0), Vector2(0.0175, -0.0028), Vector2(0.0145, -0.005), Vector2(0.0085, -0.0052), Vector2(0.007, -0.0052), Vector2(0, -0.005)]:
		profile.append(p * size)
	return Shapes.painted("carrot_round%.2f" % size, Shapes.lathe(profile, 20), func(p: Vector3) -> Color:
		var away := Vector2(p.x, p.z).length() / size
		return Color(1.0, 1.25, 1.5) if away < 0.0078 else (Color.WHITE if away < 0.016 else Color(0.9, 0.84, 0.8)))


## A heap of green beans: thin, bent, with pointed ends.
static func bean_pile(parent: Node, pos: Vector3, color: Color, n := 15, spread := 0.03, seed := 1) -> Node3D:
	return _heap(parent, pos, color, n, spread, seed, _bean(), 0.14)


static func _bean(size := 1.0) -> ArrayMesh:
	var rings := []
	for i in 9:
		var t := i / 8.0 * 2.0 - 1.0
		var thick := 0.0058 * (1.0 - pow(absf(t), 5.0)) * (1.0 + 0.1 * cos(i * PI)) * size
		rings.append([Vector3(t * 0.045, 0, 0.011 * (1.0 - t * t)) * size, Vector3(0, 0, thick), Vector3(0, thick * 0.92, 0)])
	return Shapes.painted("bean%.2f" % size, Shapes.loft("bean%.2f" % size, rings, 2, 10), func(p: Vector3) -> Color:
		var k := 0.86 + 0.14 * smoothstep(-0.004, 0.005, p.y)
		return Color(k, k, k).lerp(Color(1.2, 1.15, 1.1), smoothstep(0.034, 0.044, absf(p.x) / size)))


## A heap of penne.
static func pasta_pile(parent: Node, pos: Vector3, color: Color, n := 16, spread := 0.05, seed := 1) -> Node3D:
	return _heap(parent, pos, color, n, spread, seed, _penne(), 0.3)


static func broccoli_pile(parent: Node, pos: Vector3, color: Color, n := 6, spread := 0.05, seed := 1) -> Node3D:
	return _heap(parent, pos + Vector3(0, 0.012, 0), color, n, spread, seed, _floret(), 0.5)


## A whole one, lying on its side a little: about 0.13 wide.
static func head_of_broccoli(parent: Node, pos: Vector3, size := 1.0) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	it.scale = Vector3.ONE * size
	Shapes.cylinder(it, 0.018, 0.06, Vector3(0, -0.028, 0), Color(0.6, 0.74, 0.4), "smooth")
	for i in 8:
		var a := i * TAU / 7.0
		var at := Vector3(cos(a) * 0.036, 0.008, sin(a) * 0.036) if i < 7 else Vector3(0, 0.026, 0)
		var one := Shapes.part(it, _floret(1.15), at, BROCCOLI_DONE)
		one.rotation = Vector3(sin(a) * 0.5, i * 1.3, -cos(a) * 0.5) if i < 7 else Vector3.ZERO
	return it


static func pea_pile(parent: Node, pos: Vector3, color: Color, n := 34, spread := 0.05, seed := 1) -> Node3D:
	return _heap(parent, pos, color, n, spread, seed, _pea(), 0.3)


static func _pea() -> SphereMesh:
	if not _sticks.has("pea"):
		var ball := SphereMesh.new()
		ball.radius = 0.0095
		ball.height = 0.019
		ball.radial_segments = 12
		ball.rings = 6
		_sticks["pea"] = ball
	return _sticks["pea"]


## A small tree: a pale stem under a bunch of round buds.
static func _floret(size := 1.0) -> ArrayMesh:
	var key := "floret%.2f" % size
	if _sticks.has(key):
		return _sticks[key]
	var st := SurfaceTool.new()
	var stem := Shapes.lathe(PackedVector2Array([Vector2(0, 0.01), Vector2(0.012, 0.008), Vector2(0.008, -0.008), Vector2(0.0085, -0.02), Vector2(0, -0.021)]), 10)
	st.append_from(stem, 0, Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO))
	for i in 9:
		var bud := SphereMesh.new()
		bud.radius = 0.0115 if i < 8 else 0.015
		bud.height = bud.radius * 2.0
		bud.radial_segments = 10
		bud.rings = 5
		var a := i * TAU / 5.0 if i < 5 else i * TAU / 3.0
		var at := Vector3(cos(a), 0, sin(a)) * (0.018 if i < 5 else 0.009) + Vector3(0, 0.008 if i < 5 else 0.018, 0)
		st.append_from(bud, 0, Transform3D(Basis.from_scale(Vector3.ONE * size), (Vector3(0, 0.014, 0) if i == 8 else at) * size))
	_sticks[key] = Shapes.painted(key, Shapes.shared(st), func(p: Vector3) -> Color:
		var bumpy := 0.9 + 0.1 * sin(p.x * 900.0 / size) * sin(p.z * 900.0 / size)
		return Color(1.9, 1.35, 2.0) if p.y < 0.0 and Vector2(p.x, p.z).length() < 0.0125 * size else Color.WHITE * bumpy * (0.82 + 0.18 * smoothstep(0.0, 0.025 * size, p.y)))
	return _sticks[key]


## A scoop of purée with the swirl of the spoon, standing on `pos`.
static func mash(parent: Node, pos: Vector3, radius := 0.05) -> Node3D:
	var profile := PackedVector2Array([Vector2(0, 0.62)])
	for i in 15:
		var a := i / 14.0 * PI / 2.0
		var ridge := 1.0 + 0.045 * sin(i * 1.9)
		profile.append(Vector2(maxf(0.05, sin(a)), 0.6 * cos(a)) * ridge)
	profile.append(Vector2(0.94, -0.02))
	profile.append(Vector2(0, -0.02))
	var skin := Shapes.painted("mash", Shapes.lathe(profile, 32), func(p: Vector3) -> Color:
		var k := 0.9 + 0.1 * smoothstep(0.0, 0.45, p.y)
		return Color(k, k * 0.98, k * 0.92))
	var scoop := Shapes.pivot(parent, pos)
	scoop.scale = Vector3.ONE * radius
	Shapes.part(scoop, skin, Vector3.ZERO, MASH)
	Shapes.rbox(scoop, Vector3(0.3, 0.12, 0.26), Vector3(0.05, 0.62, 0.02), Color(1.0, 0.78, 0.3), 0.05).rotation = Vector3(0.1, 0.5, 0.12)  # butter
	Shapes.shadow(scoop, Vector2.ONE * 1.6, Vector3(0, 0.01, 0), 0.5, 0.4, true)
	return scoop


## What is under the cheese of each gratin, from the bottom.
const GRATINS := {"lasagna": [PASTA_DONE, RAGU], "hachis": [STEAK_DONE, MASH], "dauphinois": [POTATO_PEELED, Color(1.0, 0.96, 0.87)], "tartiflette": [POTATO_PEELED, Color(1.0, 0.95, 0.8)]}


## A whole gratin in its dish. `layers`: how much of it is there, 1 to 3,
## the last one being the cheese. `baked`: see bake_pizza, which colours it too.
static func gratin(parent: Node, pos: Vector3, kind: String, size: Vector2, layers := 3, baked := 1.0) -> Node3D:
	var dish := Shapes.pivot(parent, pos)
	GratinDish.build(dish, size)
	var room := size - Vector2.ONE * GratinDish.INSET * 2.0
	for i in mini(layers, 2):
		Shapes.rbox(dish, Vector3(room.x, 0.022, room.y), Vector3(0, 0.026 + i * 0.02, 0), GRATINS[kind][0 if kind == "tartiflette" and layers < 3 else i], 0.008)
		if i == 1 and kind == "tartiflette":  # ham, also seen through the cheese
			for k in 14:
				var one := Shapes.rbox(dish, Vector3(0.034, 0.018, 0.028), Vector3(room.x * 0.42 * sin(k * 2.4), 0.056, room.y * 0.4 * cos(k * 3.7)), BACON.lightened(0.12), 0.006)
				one.rotation = Vector3(0.2 * sin(k * 2.0), k * 1.3, 0.2)
				one.set_meta(OWN, BACON.lightened(0.12))
		if i == 0 or kind != "lasagna" or layers > 2:
			continue
		for k in 12:  # bits of meat in the sauce
			Shapes.sphere(dish, 0.014, 0.014, Vector3(room.x * 0.42 * sin(k * 2.4), 0.056, room.y * 0.42 * cos(k * 3.7)), Materials.shaded(RAGU, 0.14 * sin(k * 1.7)))
	if layers == WITH_WHITE:
		var line := PackedVector2Array()  # spread with a spoon, the meat still seen around it
		for k in 72:
			var way := Vector2.from_angle(TAU * k / 72.0)
			var square := way / pow(pow(absf(way.x), 5.0) + pow(absf(way.y), 5.0), 0.2)  # nearly the shape of the dish
			line.append(square * room * (0.43 + 0.018 * sin(k * TAU / 72.0 * 7.0) + 0.012 * sin(k * TAU / 72.0 * 11.0 + 1.0)))
		Shapes.part(dish, Shapes.slab("white_sauce_%.3f_%.3f" % [room.x, room.y], line, 0.02, 0.008), Vector3(0, 0.056, 0), WHITE_SAUCE, "smooth").rotation.x = -PI / 2.0
		for k in 3:  # where the spoon went
			var last := Vector3.ZERO
			for j in 13:
				var at := Vector3((j / 12.0 - 0.5) * room.x * 0.66, 0.0665, (k - 1) * room.y * 0.25 + sin(j * 0.9 + k) * room.y * 0.035)
				if j > 0:
					Shapes.rod(dish, last, at, 0.004, WHITE_SAUCE.darkened(0.1))
				last = at
	if layers == 3:
		for piece in GratinTop.lay(dish, kind, room, Vector3(0, 0.0655, 0), sqrt(room.x * room.y / 8.0) / 0.118):
			piece.add_to_group(GRATIN_MELTED)
			piece.set_meta(BROWNS, Color(0.99, 0.99, 0.99))
		var grated := Shapes.part(dish, GratinDish.shreds(room), Vector3(0, 0.06, 0), CHEESE)
		grated.add_to_group(GRATIN_TOP)
		grated.add_to_group(GRATIN_RAW)
	bake_pizza(dish, baked)
	return dish


## A square of gratin, its layers showing on the sides, standing on `pos`.
static func portion(parent: Node, pos: Vector3, kind: String, size := Vector2(0.105, 0.085)) -> Node3D:
	var square := Shapes.pivot(parent, pos)
	var layers: Array = GRATINS[kind]
	if kind == "lasagna":
		layers = layers + layers
	var thick := 0.034 / layers.size()
	for i in layers.size():
		var out := 0.0 if i % 2 == 0 else -0.004
		Shapes.rbox(square, Vector3(size.x + out, thick + 0.002, size.y + out), Vector3(0, thick * (i + 0.5), 0), layers[i], 0.003)
	Shapes.rbox(square, Vector3(size.x, 0.008, size.y), Vector3(0, 0.036, 0), CHEESE_DONE, 0.003).add_to_group(GRATIN_TOP)
	bake_pizza(square, 1.0)
	GratinTop.lay(square, kind, size, Vector3(0, 0.0405, 0), sqrt(size.x * size.y) / 0.118)
	Shapes.shadow(square, size, Vector3(0, 0.001, 0), 0.02, 0.4, true)
	return square


## A short tube lying along x, darker inside.
static func _penne(size := 1.0) -> ArrayMesh:
	var profile := PackedVector2Array()
	for p: Vector2 in [Vector2(0.0, 0.012), Vector2(0.0055, 0.012), Vector2(0.006, 0.022), Vector2(0.0085, 0.022), Vector2(0.009, 0.02), Vector2(0.009, -0.02),
			Vector2(0.0085, -0.022), Vector2(0.006, -0.022), Vector2(0.0055, -0.012), Vector2(0.0, -0.012)]:
		profile.append(p * size)
	var tube := Shapes.painted("penne%.2f" % size, Shapes.lathe(profile, 12), func(p: Vector3) -> Color:
		return Color(0.62, 0.55, 0.48) if Vector2(p.x, p.z).length() < 0.0058 * size else Color.WHITE)
	return _lying("penne%.2f" % size, tube)


static func _shred() -> ArrayMesh:
	return Shapes.rounded_box(Vector3(0.05, 0.005, 0.005), 0.002, 1)


## A mesh standing along y, laid along x.
static func _lying(key: String, mesh: Mesh) -> ArrayMesh:
	if not _sticks.has(key):
		var st := SurfaceTool.new()
		st.append_from(mesh, 0, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO))
		_sticks[key] = Shapes.shared(st)
	return _sticks[key]


## A slice of cucumber: pale, with a green edge and a paler ring of seeds.
static func _cucumber_round(size := 1.0) -> ArrayMesh:
	var profile := PackedVector2Array()
	for p: Vector2 in [Vector2(0, 0.0025), Vector2(0.009, 0.0025), Vector2(0.0105, 0.0025), Vector2(0.0175, 0.0025), Vector2(0.0185, 0.002), Vector2(0.02, 0.001),
			Vector2(0.02, -0.001), Vector2(0.0185, -0.002), Vector2(0.0175, -0.0025), Vector2(0, -0.0025)]:
		profile.append(p * size)
	return Shapes.painted("cucumber%.2f" % size, Shapes.lathe(profile, 20), func(p: Vector3) -> Color:
		var away := Vector2(p.x, p.z).length() / size
		return Color(1.12, 1.05, 1.2) if away < 0.0098 else (Color.WHITE if away < 0.018 else Color(0.38, 0.57, 0.43)))


## A slice of baguette lying flat: crumb inside its crust.
static func _bread_round() -> ArrayMesh:
	return Shapes.painted("bread_round", Shapes.lathe(PackedVector2Array([Vector2(0, 0.0085), Vector2(0.008, 0.0085), Vector2(0.016, 0.0085), Vector2(0.024, 0.0085), Vector2(0.0255, 0.008), Vector2(0.028, 0.005),
		Vector2(0.028, -0.005), Vector2(0.0255, -0.008), Vector2(0.024, -0.0085), Vector2(0, -0.0085)]), 22), func(p: Vector3) -> Color:
		var away := Vector2(p.x, p.z).length()
		var holes := 0.06 * maxf(0.0, sin(p.x * 700.0) * sin(p.z * 620.0))
		return Color(1, 1, 1).darkened(holes) if away < 0.0252 else Color(0.8, 0.6, 0.4))


## A whole cucumber lying along x.
static func cucumber(parent: Node, pos: Vector3, length := 0.18) -> Node3D:
	var rings := []
	for i in 9:
		var t := i / 8.0 * 2.0 - 1.0
		var r := 0.13 * pow(1.0 - pow(absf(t), 4.0), 0.5)
		rings.append([Vector3(t * 0.5, 0, 0.05 * (1.0 - t * t)), Vector3(0, 0, r), Vector3(0, r, 0)])
	var skin := Shapes.painted("cucumber_skin", Shapes.loft("cucumber_skin", rings, 3, 24), func(p: Vector3) -> Color:
		var stripe := 0.5 + 0.5 * sin(atan2(p.y, p.z) * 7.0)
		return Color.WHITE.lerp(Color(1.35, 1.22, 1.3), stripe * 0.6 + 0.4 * smoothstep(0.36, 0.5, absf(p.x))))
	var whole := Shapes.pivot(parent, pos)
	whole.scale = Vector3.ONE * length
	Shapes.part(whole, skin, Vector3.ZERO, CUCUMBER_SKIN)
	return whole


## A chicken leg lying along x: plump, then thin toward its bone.
static func drumstick(parent: Node, pos: Vector3, color: Color, length := 0.16) -> Node3D:
	const SHAPE := [[-0.5, 0.0], [-0.47, 0.11], [-0.38, 0.2], [-0.22, 0.25], [-0.05, 0.22], [0.1, 0.14], [0.2, 0.085], [0.26, 0.075], [0.28, 0.0]]
	var rings := SHAPE.map(func(r): return [Vector3(r[0], 0.02 * cos(r[0] * 5.0), 0), Vector3(0, 0, r[1]), Vector3(0, r[1] * 0.85, 0)])
	var skin := Shapes.painted("drumstick", Shapes.loft("drumstick", rings, 4, 24), func(p: Vector3) -> Color:
		var k := 0.84 + 0.16 * smoothstep(-0.15, 0.1, p.y) - 0.12 * smoothstep(0.1, 0.25, p.x)
		return Color(k, k * 0.96, k * 0.92))
	var whole := Shapes.pivot(parent, pos)
	whole.scale = Vector3.ONE * length
	_plain(Shapes.part(whole, skin, Vector3.ZERO, color), 0.0, "bread")
	Shapes.cylinder(whole, 0.042, 0.24, Vector3(0.34, 0, 0), Palette.CHINA).rotation.z = PI / 2.0
	for z: float in [-0.035, 0.035]:
		Shapes.sphere(whole, 0.055, 0.1, Vector3(0.46, 0, z), Palette.CHINA)
	paint(whole, color)
	Shapes.shadow(whole, Vector2(0.8, 0.45), Vector3(0, -0.2, 0), 0.15, 0.4, true)
	return whole


static func apple(parent: Node, pos: Vector3, radius := 0.04) -> Node3D:
	var profile := PackedVector2Array([Vector2(0, 0.62), Vector2(0.12, 0.68), Vector2(0.32, 0.86), Vector2(0.58, 0.88), Vector2(0.84, 0.66), Vector2(0.98, 0.3), Vector2(1.0, 0.0),
		Vector2(0.9, -0.4), Vector2(0.68, -0.74), Vector2(0.42, -0.9), Vector2(0.2, -0.86), Vector2(0, -0.78)])
	var skin := Shapes.painted("apple", Shapes.lathe(profile, 28), func(p: Vector3) -> Color:
		return Color.WHITE.lerp(Color(1.12, 1.9, 1.25), 0.75 * smoothstep(0.45, 0.85, p.y) + 0.35 * smoothstep(0.3, 1.0, p.x)))
	var whole := Shapes.pivot(parent, pos)
	whole.scale = Vector3.ONE * radius
	Shapes.part(whole, skin, Vector3.ZERO, APPLE)
	Shapes.cylinder(whole, 0.06, 0.5, Vector3(0.03, 0.9, 0), Palette.WOOD.darkened(0.45)).rotation.z = -0.2
	_leaf(whole, Vector3(0.3, 1.02, 0))
	Shapes.shadow(whole, Vector2.ONE * 1.5, Vector3(0, -0.88, 0), 0.5, 0.4, true)
	return whole


static func orange(parent: Node, pos: Vector3, radius := 0.04) -> Node3D:
	var profile := PackedVector2Array([Vector2(0, 0.86), Vector2(0.1, 0.88), Vector2(0.3, 0.88), Vector2(0.56, 0.77), Vector2(0.79, 0.57), Vector2(0.95, 0.28), Vector2(1.0, 0.0),
		Vector2(0.95, -0.3), Vector2(0.79, -0.58), Vector2(0.56, -0.78), Vector2(0.28, -0.88), Vector2(0, -0.9)])
	var skin := Shapes.painted("orange", Shapes.lathe(profile, 28), func(p: Vector3) -> Color:
		return Color.WHITE.lerp(Color(1.03, 1.22, 1.3), 0.6 * smoothstep(0.2, 0.9, p.y)))
	var whole := Shapes.pivot(parent, pos)
	whole.scale = Vector3.ONE * radius
	Shapes.part(whole, skin, Vector3.ZERO, ORANGE)
	Shapes.cylinder(whole, 0.13, 0.08, Vector3(0, 0.88, 0), LEAF.darkened(0.25))
	_leaf(whole, Vector3(0.3, 0.98, 0.04))
	Shapes.shadow(whole, Vector2.ONE * 1.5, Vector3(0, -0.88, 0), 0.5, 0.4, true)
	return whole


## As wide as an apple of that `radius`, and taller. It stands as low as one.
static func pear(parent: Node, pos: Vector3, radius := 0.04) -> Node3D:
	var profile := PackedVector2Array([Vector2(0, 1.42), Vector2(0.13, 1.46), Vector2(0.28, 1.4), Vector2(0.4, 1.22), Vector2(0.47, 0.96), Vector2(0.58, 0.66), Vector2(0.78, 0.34), Vector2(0.94, 0.02),
		Vector2(0.97, -0.3), Vector2(0.86, -0.6), Vector2(0.62, -0.82), Vector2(0.34, -0.9), Vector2(0.14, -0.86), Vector2(0, -0.8)])
	var skin := Shapes.painted("pear", Shapes.lathe(profile, 28), func(p: Vector3) -> Color:
		return Color.WHITE.lerp(Color(1.2, 0.86, 0.8), 0.6 * smoothstep(0.3, 1.0, p.x) * smoothstep(0.9, 0.1, p.y)))
	var whole := Shapes.pivot(parent, pos)
	whole.scale = Vector3.ONE * radius
	Shapes.part(whole, skin, Vector3.ZERO, PEAR)
	Shapes.cylinder(whole, 0.065, 0.5, Vector3(0.04, 1.62, 0), Palette.WOOD.darkened(0.45)).rotation.z = -0.25
	_leaf(whole, Vector3(0.32, 1.62, 0))
	Shapes.shadow(whole, Vector2.ONE * 1.5, Vector3(0, -0.88, 0), 0.5, 0.4, true)
	return whole


static func _leaf(fruit: Node, at: Vector3) -> void:
	var leaf := Shapes.sphere(fruit, 0.28, 0.12, at, LEAF)
	leaf.scale.z = 0.55
	leaf.rotation.z = 0.35


## A little pot of yogurt with a blue band and a foil lid, standing on `pos`.
static func yogurt(parent: Node, pos: Vector3) -> Node3D:
	var pot := Shapes.pivot(parent, pos)
	Shapes.part(pot, Shapes.lathe(PackedVector2Array([Vector2(0, 0.056), Vector2(0.031, 0.056), Vector2(0.033, 0.053), Vector2(0.031, 0.049), Vector2(0.026, 0.003), Vector2(0.024, 0.0), Vector2(0, 0.0)]), 24), Vector3.ZERO, Palette.CHINA)
	Shapes.part(pot, Shapes.lathe(PackedVector2Array([Vector2(0.0285, 0.04), Vector2(0.0305, 0.04), Vector2(0.0285, 0.016), Vector2(0.0265, 0.016)]), 24), Vector3.ZERO, Palette.BLUE)
	Shapes.cylinder(pot, 0.032, 0.003, Vector3(0, 0.0575, 0), Palette.PAPER)
	Shapes.sphere(pot, 0.012, 0.004, Vector3(0, 0.059, 0), Palette.RED)
	Shapes.shadow(pot, Vector2.ONE * 0.05, Vector3(0, 0.001, 0), 0.02, 0.4, true)
	return pot


## A small white bowl, for starters.
static func _bowl(parent: Node, pos: Vector3) -> Node3D:
	var bowl := Shapes.pivot(parent, pos)
	Shapes.part(bowl, Shapes.lathe(PackedVector2Array([Vector2(0, 0.012), Vector2(0.03, 0.013), Vector2(0.043, 0.028), Vector2(0.046, 0.034), Vector2(0.049, 0.034), Vector2(0.048, 0.027),
		Vector2(0.034, 0.005), Vector2(0.026, 0.0), Vector2(0, 0.0)]), 28), Vector3.ZERO, Palette.CHINA)
	Shapes.shadow(bowl, Vector2.ONE * 0.07, Vector3(0, 0.001, 0), 0.025, 0.4, true)
	return bowl


## Moves a piece toward the middle of the bowl (_bowl), and up, until both ends are inside it. `up`: how high the heap starts.
static func _keep_in_bowl(piece: Node3D, long: float, up: float) -> void:
	for tries in 40:
		var is_out := false
		for side: float in [-1.0, 1.0]:
			var end := piece.transform * Vector3(side * long, 0, 0)
			var high := end.y + up
			var room := 0.05 if high > 0.039 else remap(clampf(high, 0.016, 0.034), 0.016, 0.034, 0.026, 0.04)
			if Vector2(end.x, end.z).length() > room or high < 0.018:
				is_out = true
		if not is_out:
			return
		piece.position = Vector3(piece.position.x * 0.9, piece.position.y + 0.0006, piece.position.z * 0.9)
		piece.rotation = Vector3(piece.rotation.x * 0.95, piece.rotation.y, piece.rotation.z * 0.95)


## Copies of a small mesh piled up in layers, turned and shaded at random. `long`: from the middle to the ends of one that
## lies along x, in a bowl: they stay inside.
static func _heap(parent: Node, pos: Vector3, color: Color, n: int, spread: float, seed: int, mesh: Mesh, lean: float, long := 0.0) -> Node3D:
	var heap := Shapes.pivot(parent, pos)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in n:
		var t := i / float(n)  # the higher, the closer to the middle
		var away := spread * (1.0 - t * 0.75) * sqrt(rng.randf_range(0.15, 1.0))
		var a := i * 2.4 + rng.randf()
		var piece := Shapes.part(heap, mesh, Vector3(cos(a) * away, 0.008 + t * 0.028, sin(a) * away), color)
		piece.rotation = Vector3(rng.randf_range(-lean, lean), rng.randf_range(0, TAU), rng.randf_range(-lean, lean))
		if long > 0.0:
			_keep_in_bowl(piece, long, pos.y)
		_plain(piece, rng.randf_range(-0.1, 0.12))
	paint(heap, color)
	return heap


## Marks a piece as one that simply takes the colour of its food.
static func _plain(piece: MeshInstance3D, shade: float, surface := "") -> MeshInstance3D:
	piece.add_to_group(PLAIN)
	piece.set_meta("shade", shade)
	piece.set_meta("surface", surface)
	return piece


## One slice, its point at the origin and its crust toward +z.
## `layers`: 1 = dough, 2 = with sauce, 3 = with cheese, tomato and basil.
const HAM := Color(0.95, 0.6, 0.58)
const WITH_HAM := 4  # `layers` of a pizza that waits for its cheese…
const WITH_CHEESE := 5  # …or for its ham…
const WITH_WHITE := 4  # …and of lasagna, their white sauce on
const WHITE_SAUCE := Color(0.93, 0.83, 0.64)


static func pizza_slice(parent: Node, pos: Vector3, radius: float, layers := 3, baked := 1.0) -> Node3D:
	const ANGLE := TAU / SLICES
	var slice := Shapes.pivot(parent, pos)
	slice.scale = Vector3.ONE * radius  # everything below is for a pizza of radius 1
	Shapes.part(slice, Shapes.wedge(0.92, ANGLE, 0.06), Vector3.ZERO, DOUGH).add_to_group(PIZZA_DOUGH)
	Shapes.part(slice, _crust_mesh(ANGLE), Vector3.ZERO, DOUGH).add_to_group(PIZZA_DOUGH)
	if layers >= 2:
		Shapes.part(slice, Shapes.wedge(0.87, ANGLE, 0.012), Vector3(0, 0.06, 0), TOMATO)
	if layers in [3, WITH_HAM]:  # ham, under the cheese or showing through it
		for i in 4:
			var ham := Shapes.rbox(slice, Vector3(0.13, 0.035, 0.1), Vector3(sin([0.27, -0.3, 0.05, -0.02][i]), 0, 1).normalized() * [0.45, 0.7, 0.8, 0.3][i] + Vector3(0, 0.072 if layers == WITH_HAM else 0.092, 0), HAM, 0.02)
			ham.rotation.y = i * 1.3
	if layers in [3, WITH_CHEESE]:
		Shapes.part(slice, Shapes.wedge(0.82, ANGLE * 0.97, 0.018), Vector3(0, 0.068, 0.012), CHEESE).add_to_group(PIZZA_CHEESE)
		for spot: Vector2 in [Vector2(0.66, 0.2), Vector2(0.47, -0.17)]:
			var at := Vector3(sin(spot.y), 0, cos(spot.y)) * spot.x + Vector3(0, 0.088, 0)
			Shapes.sphere(slice, 0.095, 0.045, at, TOMATO)
			Shapes.sphere(slice, 0.07, 0.045, at + Vector3(0, 0.004, 0), Color(0.96, 0.46, 0.32))
		var leaf := Shapes.loft("basil", [[Vector3(0, 0, -1), Vector3.ZERO, Vector3.ZERO], [Vector3(0, 0.05, -0.6), Vector3(0.42, 0, 0), Vector3(0, 0.1, 0)],
			[Vector3(0, 0.1, 0), Vector3(0.58, 0, 0), Vector3(0, 0.13, 0)], [Vector3(0, 0.06, 0.6), Vector3(0.36, 0, 0), Vector3(0, 0.1, 0)], [Vector3(0, 0, 1), Vector3.ZERO, Vector3.ZERO]], 4, 16)
		var basil := Shapes.part(slice, leaf, Vector3(-0.13, 0.09, 0.7), LEAF)
		basil.scale = Vector3.ONE * 0.085
		basil.rotation.y = 0.8
	bake_pizza(slice, baked)
	return slice


## The puffy edge, in one piece, browner on top.
static func _crust_mesh(angle: float) -> ArrayMesh:
	const STEPS := 8
	var rings := []
	for i in STEPS + 1:
		var a := angle * (i / float(STEPS) - 0.5)
		var out := Vector3(sin(a), 0, cos(a))
		var puff := 1.0 + 0.07 * sin(i * PI / 2.0 + 0.6) * sin(i * PI / STEPS)  # even at both ends, so slices join
		rings.append([out * 0.93 + Vector3(0, 0.055, 0), out * 0.085 * puff, Vector3(0, 0.075 * puff, 0)])
	rings.push_front([rings[0][0], Vector3.ZERO, Vector3.ZERO])
	rings.append([rings.back()[0], Vector3.ZERO, Vector3.ZERO])
	return Shapes.painted("crust", Shapes.loft("crust", rings, 1, 20), func(p: Vector3) -> Color:
		var k := 1.0 - 0.2 * smoothstep(0.09, 0.135, p.y)
		return Color(k, k * 0.93, k * 0.84))


## A whole pizza: its slices, side by side.
static func pizza(parent: Node, pos: Vector3, radius: float, layers := 3, baked := 1.0) -> Node3D:
	var whole := Shapes.pivot(parent, pos)
	for i in SLICES:
		pizza_slice(whole, Vector3.ZERO, radius, layers, baked).rotation.y = i * TAU / SLICES
	return whole


## Colours a slice, or a gratin: 0 = raw, 1 = baked, 2 = burnt.
static func bake_pizza(slice: Node3D, baked: float) -> void:
	if baked > 1.0 and slice.has_meta(Burnt.IS):
		return
	Burnt.undo(slice)
	var is_burnt := baked > 1.0
	baked = minf(baked, 1.0)
	var dough := DOUGH.lerp(CRUST, baked)
	var cheese := CHEESE.lerp(CHEESE_DONE, baked)
	var is_done := baked >= 1.0 and slice.get_children().any(func(piece): return piece.is_in_group(DONE))
	for piece in slice.get_children():
		if slice.has_meta(DONE):
			piece.visible = is_done == piece.is_in_group(DONE)
		if piece.is_in_group(GRATIN_RAW):
			piece.visible = baked <= MELTS
		if piece.is_in_group(GRATIN_MELTED) and not is_done:
			piece.visible = baked > MELTS
		if piece.has_meta(OWN):
			piece.material_override = Materials.of(Materials.snapped_color(piece.get_meta(OWN)))
		elif piece.has_meta(BROWNS):
			piece.material_override = Materials.of(Materials.snapped_color(Color.WHITE.lerp(piece.get_meta(BROWNS), baked)), "clean")
		elif piece.is_in_group(PIZZA_DOUGH):
			piece.material_override = Materials.of(Materials.snapped_color(dough), "bread")
		elif piece.is_in_group(PIZZA_CHEESE):
			piece.material_override = Materials.of(Materials.snapped_color(cheese), "cheese")
		elif piece.is_in_group(GRATIN_TOP):
			piece.material_override = Materials.of(Materials.snapped_color(CHEESE.lerp(GOLDEN, baked)), "bread")
		elif piece.is_in_group(GRATIN_SPOT):
			piece.material_override = Materials.of(Materials.snapped_color(CHEESE_DONE.lerp(GRILLED, baked)), "bread")
	if is_burnt:
		Burnt.burn(slice)


static func basil(parent: Node, pos: Vector3, size: float, turn: float) -> void:
	var leaf := Shapes.part(parent, GratinTop.leaf(), pos, GratinTop.LEAF, "clean")
	leaf.scale = Vector3(size * 0.8, size, size)
	leaf.rotation = Vector3(0.12, turn, 0.12)


## One helping, cooked, as it lies on a plate. `food`: see menu.gd.
static func helping(parent: Node, pos: Vector3, food: String) -> Node3D:
	match food:
		"steak":
			return patty(parent, pos + Vector3(0, 0.018, 0), STEAK_DONE, 0.065)
		"fish":
			return fish(parent, pos + Vector3(0, 0.02, 0), FISH_DONE, 0.14)
		"pizza":
			return pizza_slice(parent, pos + Vector3(0, 0, -0.085), 0.18)
		"chicken":
			var leg := drumstick(parent, pos + Vector3(0, 0.0215, 0), CHICKEN_DONE, 0.135)
			leg.rotation = Vector3(0, -1.3, -0.2)  # its bone lies on the plate too, toward who eats, clear of their thumbs
			return leg
		"pasta":
			return load("res://src/art/spaghetti.gd").helping(parent, pos)
		"tomato_pasta":
			var plate := pasta_pile(parent, pos, PASTA_TOMATO, 26, 0.075)
			for i in 7:  # tomato, then basil
				var a := i * 2.4 + 0.5
				var at := Vector3(cos(a), 0, sin(a)) * 0.0215 * sqrt(i) + Vector3(0, 0.046 - i * 0.0034, 0)
				Shapes.rbox(plate, Vector3(0.0165, 0.011, 0.0135), at, Materials.shaded(TOMATO, 0.08 * sin(i * 1.7)), 0.0036).rotation = Vector3(0.3 * sin(i), i * 1.3, 0.3 * cos(i * 2.0))
			for i in 3:
				basil(plate, Vector3([0.004, -0.021, 0.024][i], [0.055, 0.047, 0.045][i], [0.004, 0.018, -0.017][i]), 0.0145, [0.5, 2.5, 4.4][i])
			return plate
		"carbonara":
			var plate := pasta_pile(parent, pos, PASTA_CREAM, 26, 0.075)
			for i in 12:  # bacon and parsley
				var a := i * 2.4
				var at := Vector3(cos(a), 0, sin(a)) * 0.016 * sqrt(i) + Vector3(0, 0.046 - i * 0.0014, 0)
				Shapes.rbox(plate, Vector3(0.016, 0.009, 0.009), at, Materials.shaded(BACON, 0.1 * sin(i * 1.7)), 0.003).rotation.y = i * 1.3
				Shapes.sphere(plate, 0.004, 0.003, at + Vector3(0.012, 0.004, 0.008), LEAF)
			return plate
		"burger":
			return load("res://src/art/burger.gd").whole(parent, pos, 0.056)
		"lasagna", "hachis", "dauphinois":
			return portion(parent, pos, food)
		"mash":
			return mash(parent, pos)
		"broccoli":
			return broccoli_pile(parent, pos, BROCCOLI_DONE)
		"peas":
			return pea_pile(parent, pos, PEAS_DONE)
		"grated_carrots":
			var bowl := _bowl(parent, pos)
			_heap(bowl, Vector3(0, 0.014, 0), CARROT_PEELED, 34, 0.036, 3, _shred(), 0.3, 0.025)
			return bowl
		"cucumbers":
			var bowl := _bowl(parent, pos)
			_heap(bowl, Vector3(0, 0.014, 0), CUCUMBER, 9, 0.03, 2, _cucumber_round(), 0.35)
			return bowl
		"yogurt":
			return yogurt(parent, pos)
		"fruit":
			return apple(parent, pos + Vector3(0, 0.034, 0), 0.038)
		"orange":
			return orange(parent, pos + Vector3(0, 0.035, 0), 0.039)
		"pear":
			return pear(parent, pos + Vector3(0, 0.033, 0), 0.036)
		"carrots":
			return carrot_pile(parent, pos, CARROT_DONE)
		"beans":
			return bean_pile(parent, pos, BEANS_DONE)
		"fries":
			return fries_pile(parent, pos, FRIES_GOLD)
	return load("res://src/art/dishes.gd").serving(parent, pos, food)


## A little of something that is bought, about 0.2 wide. `good`: see menu.gd.
static func sample(parent: Node, pos: Vector3, good: String) -> Node3D:
	var n := Shapes.pivot(parent, pos)
	match good:
		"raw_steak":
			patty(n, Vector3.ZERO, STEAK_RAW, 0.069).rotation.y = pos.x * 9.0 + pos.y * 5.0
		"flour", "sauce", "raw_pasta", "raw_spaghetti", "ragu", "prawns":
			load("res://src/art/packs.gd").stored(n, good)
		"cheese":
			Shapes.part(n, Shapes.wedge(0.19, 0.9, 0.07), Vector3(0, -0.03, -0.1), CHEESE_DONE)
			for at: Vector2 in [Vector2(0.02, 0.03), Vector2(-0.025, 0.055), Vector2(0.0, -0.02)]:
				Shapes.sphere(n, 0.014, 0.008, Vector3(at.x, 0.041, at.y), CHEESE_DONE.darkened(0.2))
		"raw_chicken":
			drumstick(n, Vector3.ZERO, CHICKEN_RAW, 0.175)
		"sheets":
			for i in 4:
				Shapes.rbox(n, Vector3(0.12, 0.009, 0.18), Vector3(0, -0.02 + i * 0.014, 0), Materials.shaded(PASTA_RAW, 0.06 * (i % 2)), 0.003).rotation.y = (i - 1.5) * 0.07
			Shapes.rbox(n, Vector3(0.126, 0.062, 0.05), Vector3(0, 0.0, 0), Palette.RED, 0.006)
		"raw_cucumbers":
			cucumber(n, Vector3.ZERO, 0.17)
		"raw_broccoli":
			head_of_broccoli(n, Vector3.ZERO)
		"raw_beans", "raw_peas":
			heap(n, Vector3.ZERO, HEAPS[good][0], HEAPS[good][1], HEAPS[good][2], Vector2(0.15, 0.13))
		"yogurt":
			yogurt(n, Vector3(0, -0.04, 0)).scale = Vector3.ONE * 1.6
		"apples":
			apple(n, Vector3.ZERO, 0.055)
		"oranges":
			orange(n, Vector3.ZERO, 0.056)
		"pears":
			pear(n, Vector3.ZERO, 0.052)
		"raw_potatoes":
			potato(n, 0.053, Vector3.ZERO, POTATO_SKIN)
		"raw_carrots":
			carrot(n, Vector3(0.03, 0, 0), CARROT_RAW, 0.158)
		_:
			load("res://src/art/dishes.gd").good_sample(n, good)
	return n


## Food in a cooker: raw -> done while cooking, then forgotten.
static func cook(food: Node3D, raw: Color, done: Color, state: String, progress: float) -> void:
	if state in ["burnt", "fire"] and food.has_meta(Burnt.IS):
		return
	paint(food, raw if state == "loaded" else raw.lerp(done, clampf(progress, 0.0, 1.0)) if state == "cooking" else done)
	if state in ["burnt", "fire"]:
		Burnt.burn(food)
