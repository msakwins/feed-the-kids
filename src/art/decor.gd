extends RefCounted
## What makes the school nicer, for the floor and for the walls: plants, furniture, pictures.
## The front looks at +z. Bought in the shop and placed in game/decor.gd.

const Fittings = preload("res://src/art/fittings.gd")
const Items = preload("res://src/game/items.gd")
const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Materials = preload("res://src/art/materials.gd")
const Lighting = preload("res://src/world/lighting.gd")
const Aquarium = preload("res://src/art/aquarium.gd")
const HamsterCage = preload("res://src/art/hamster_cage.gd")
const Rugs = preload("res://src/art/rugs.gd")
const Kitchenware = preload("res://src/art/kitchenware.gd")

const LEAF := Color(0.38, 0.62, 0.36)
const DEEP := Color(0.27, 0.5, 0.33)
const POT := Color(0.93, 0.86, 0.74)
const TERRA := Color(0.82, 0.5, 0.36)
const PAPER := Color(1.0, 0.97, 0.9)
const OAK := Color(0.85, 0.65, 0.42)
const RED := Color(0.88, 0.45, 0.38)
const YELLOW := Color(0.97, 0.76, 0.33)
const BLUE := Color(0.36, 0.58, 0.8)
const BRASS := Color(0.88, 0.67, 0.32)
const WARM := Color(1.0, 0.93, 0.74)
const ENAMEL := Color(0.96, 0.92, 0.83)
const RING := Color(0.98, 0.76, 0.2)
## The colours a piece comes in, the first one from the shop: of its pot, or of its wood.
const LOOKS := {"food_picture": ["raw_carrots", "raw_potatoes", "tomatoes", "onions", "garlic", "salad", "raw_beans", "raw_peas", "raw_broccoli", "raw_cucumbers", "raw_courgettes", "raw_aubergines", "peppers", "herbs",
		"apples", "pears", "oranges", "lemons"],  # a good each
	"ficus": [POT, BLUE, YELLOW, RED], "palm": [TERRA, POT, BLUE, YELLOW, RED], "cactus": [POT, BLUE, YELLOW, RED],
	"rug": [[BLUE, YELLOW], [RED, PAPER], [YELLOW, PAPER], [PAPER, BLUE], [PAPER, YELLOW], [RED, BLUE], [BLUE, PAPER], [Color(0.45, 0.68, 0.55), PAPER], [Color(0.95, 0.6, 0.3), PAPER],
		[Rugs.TOMATO, Rugs.LEAF], [Rugs.CARROT, Rugs.LEAF], [Rugs.PLUM, Rugs.LEAF], [Rugs.LEAF, Rugs.PEA], [Rugs.CAP, PAPER], [Rugs.RADISH, PAPER]],  # see rugs.gd
	"books": [OAK, Color(0.93, 0.89, 0.8), BLUE, Color(0.55, 0.36, 0.25)]}


## The middle of what is built, compared with where it starts: the back of what hangs on a wall stays on it.
const MIDDLE := {"coats": Vector3(0, 0, 0.13), "drawings": Vector3(0, 0.29, 0), "planter": Vector3(0, 0.05, 0), "bunting": Vector3(0, 0.22, 0),
	"pans": Vector3(0, -0.26, 0), "tools": Vector3(0, -0.23, 0), "wooden_tools": Vector3(0, -0.24, 0), "spices": Vector3(0, -0.18, 0), "herbs": Vector3(0, -0.2, 0)}


## What moves in it or goes out in a power cut, on top of what `build` makes, which is put together in one piece.
static func add_life(kind: String, parent: Node3D) -> void:
	for lit: MeshInstance3D in _neon(kind, parent, true):
		lit.material_override = Materials.glowing(Color(1, 0.96, 0.86), Color(1.0, 0.92, 0.76), 0.6)
		lit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Lighting.electric(lit)
	if kind == "aquarium":
		parent.add_child(Aquarium.new())
	elif kind == "hamsters":
		parent.add_child(HamsterCage.new())


static func build(kind: String, parent: Node3D, look := 0) -> void:
	var tint: Color = LOOKS[kind][look] if LOOKS.has(kind) and LOOKS[kind][look] is Color else OAK
	var to := Shapes.pivot(parent, -MIDDLE.get(kind, Vector3.ZERO))
	match kind:
		"pans", "tools", "wooden_tools", "spices", "herbs":
			var things := Shapes.pivot(to)
			things.rotation.y = PI  # they look the other way
			things.scale = Vector3.ONE * 1.1
			Kitchenware.hang(things, kind)
		"ficus":
			_pot(to, 0.2, 0.3, tint)
			for i in 3:
				var stem := Shapes.cylinder(to, 0.018, 0.75, Vector3(sin(i * 2.1) * 0.04, 0.62, cos(i * 2.1) * 0.04), Color(0.55, 0.4, 0.3))
				stem.rotation = Vector3(cos(i * 2.1) * 0.13, 0, -sin(i * 2.1) * 0.13)
			for it: Array in [[0.24, 0, 1.02, 0], [0.19, 0.19, 0.9, 0.06], [0.19, -0.19, 0.93, 0.02], [0.18, 0.03, 0.9, 0.2], [0.17, -0.02, 0.92, -0.2], [0.18, 0.09, 1.21, 0.04], [0.15, -0.12, 1.19, 0.06]]:
				Shapes.sphere(to, it[0], it[0] * 1.9, Vector3(it[1], it[2], it[3]), LEAF.lerp(DEEP, 0.25 if it[2] > 1.0 else 0.75))
		"palm":
			_pot(to, 0.19, 0.26, tint)
			for i in 13:
				_blade(to, Vector3(0, 0.22, 0), i * 2.4, 0.12 + 0.065 * i, Vector2(0.15, 0.82 - 0.028 * i), DEEP if i % 2 else LEAF)
		"cactus":
			_pot(to, 0.17, 0.24, tint)
			for it: Array in [[0.1, 0.72, Vector3(0, 0.56, 0)], [0.06, 0.3, Vector3(0.2, 0.68, 0)], [0.055, 0.24, Vector3(-0.18, 0.56, 0)]]:
				_capsule(to, it[0], it[1], it[2], LEAF)
			for it: Array in [[0.15, 0.56, 0.1], [-0.13, 0.47, -0.1]]:
				var arm := _capsule(to, 0.05, 0.2, Vector3(it[0], it[1], 0), LEAF)
				arm.rotation.z = PI / 2.0
			for i in 5:
				_leaf(to, Vector3(cos(i * TAU / 5.0) * 0.03, 0.935, sin(i * TAU / 5.0) * 0.03), i * TAU / 5.0, 0.5, Vector2(0.035, 0.05), Color(0.95, 0.55, 0.5))
		"rug" when look > 0:
			to.scale = Vector3(0.92, 1, 0.92)
			Rugs.build(look - 1, to)
		"rug":
			for ring: Array in [[0.95, 0.004, PAPER.darkened(0.06)], [0.82, 0.005, BLUE], [0.6, 0.006, PAPER], [0.36, 0.007, YELLOW]]:  # flat: what falls on it must show
				Shapes.cylinder(to, ring[0], ring[1], Vector3(0, ring[1] / 2.0, 0), ring[2], "fabric")
			for i in 44:
				var a := i * TAU / 44.0
				Shapes.rbox(to, Vector3(0.05, 0.004, 0.02), Vector3(cos(a) * 0.975, 0.002, sin(a) * 0.975), PAPER, 0.001).rotation.y = -a
		"coats":
			Shapes.rbox(to, Vector3(1.3, 0.14, 0.03), Vector3(0, 1.1, 0), OAK, 0.012)
			Shapes.rbox(to, Vector3(1.3, 0.05, 0.3), Vector3(0, 0.3, 0.14), OAK, 0.014)
			for x: float in [-0.58, 0.58]:
				Shapes.rbox(to, Vector3(0.05, 1.18, 0.05), Vector3(x, 0.59, -0.01), OAK.darkened(0.1), 0.012)
				Shapes.rbox(to, Vector3(0.05, 0.28, 0.05), Vector3(x, 0.14, 0.25), OAK.darkened(0.1), 0.012)
			var colors := [RED, YELLOW, BLUE]
			for i in 3:
				var x := -0.38 + i * 0.38
				Shapes.sphere(to, 0.022, 0.044, Vector3(x, 1.09, 0.045), Palette.DARK, "smooth")
				var bag := Shapes.rbox(to, Vector3(0.25, 0.32, 0.13), Vector3(x, 0.84, 0.085), colors[i], 0.06, "fabric")
				bag.rotation.z = 0.04 * (i - 1)
				Shapes.rbox(to, Vector3(0.19, 0.13, 0.05), Vector3(x, 0.77, 0.155), colors[i].darkened(0.12), 0.024, "fabric")
				Shapes.rbox(to, Vector3(0.02, 0.11, 0.02), Vector3(x, 1.04, 0.07), colors[i].darkened(0.2), 0.008)
			for i in 2:
				for side: float in [-0.055, 0.055]:
					Shapes.rbox(to, Vector3(0.08, 0.08, 0.17), Vector3(-0.3 + i * 0.55 + side, 0.365, 0.15), [Color(0.95, 0.93, 0.88), Color(0.45, 0.68, 0.55)][i], 0.035)
		"books":
			for y: float in [0.03, 0.42, 0.81]:
				Shapes.rbox(to, Vector3(0.9, 0.035, 0.28), Vector3(0, y, 0), tint, 0.01)
			for x: float in [-0.45, 0.45]:
				Shapes.rbox(to, Vector3(0.035, 0.84, 0.3), Vector3(x, 0.42, 0), tint.darkened(0.06), 0.012)
			Shapes.rbox(to, Vector3(0.9, 0.82, 0.015), Vector3(0, 0.42, -0.14), tint.darkened(0.14), 0.005)
			var tints := [RED, PAPER, BLUE, YELLOW, Color(0.45, 0.68, 0.55), Color(0.86, 0.79, 0.68)]
			for shelf in 2:
				var x := -0.41
				var i := 0
				while x < (0.38 if shelf == 0 else 0.12):
					var wide := 0.035 + 0.02 * ((i * 7 + shelf) % 3)
					var tall := 0.24 + 0.03 * ((i * 5 + shelf * 2) % 3)
					Shapes.rbox(to, Vector3(wide - 0.004, tall, 0.2), Vector3(x + wide / 2.0, 0.05 + shelf * 0.39 + tall / 2.0, 0.0), tints[(i * 5 + shelf) % 6], 0.008)
					x += wide
					i += 1
			Shapes.sphere(to, 0.1, 0.2, Vector3(0.27, 0.57, 0.02), Color(0.46, 0.68, 0.86), "smooth")
			Shapes.cylinder(to, 0.05, 0.025, Vector3(0.27, 0.45, 0.02), Palette.DARK)
			_small_plant(to, Vector3(-0.22, 0.83, 0))
		"foosball":
			_foosball(to)
		"lockers":
			_lockers(to)
		"hedge":
			_hedge(to)
		"games":
			_games(to)
		"lamp":
			_lamp(to)
		"aquarium":
			_aquarium(to)
		"hamsters":
			HamsterCage.build(to)
		"neon", "neon_cream", "neon_round", "neon_tubes", "neon_wood":
			_neon(kind, to, false)
		"lamps_enamel", "lamps_woven", "lamps_glass":
			_hanging_lamps(to, kind)
		"drawings":
			var string := Shapes.cylinder(to, 0.006, 1.6, Vector3(0, 0.5, 0), OAK.darkened(0.2))
			string.rotation.z = PI / 2.0
			for i in 4:
				var x := -0.6 + i * 0.4
				var sheet := _picture(to, Vector2(0.32, 0.4), Vector3(x, 0.27, 0.01), "draw%d" % i)
				sheet.rotation.z = [0.05, -0.04, 0.03, -0.06][i]
				Shapes.rbox(to, Vector3(0.025, 0.07, 0.025), Vector3(x, 0.485, 0.012), OAK, 0.006)
		"frame":
			_framed(to, Vector2(0.8, 0.62), "house")
		"food_picture":
			_food_picture(to, LOOKS[kind][look], look)
		"map":
			_framed(to, Vector2(0.9, 0.9), "france")
		"poster":
			_framed(to, Vector2(0.62, 0.86), "carrot")
		"planter":
			Shapes.rbox(to, Vector3(1.0, 0.045, 0.22), Vector3(0, 0, 0.11), OAK, 0.012)
			for x: float in [-0.38, 0.38]:
				Shapes.rbox(to, Vector3(0.03, 0.15, 0.16), Vector3(x, -0.09, 0.09), OAK.darkened(0.12), 0.01)
			for i in 3:
				_small_plant(to, Vector3(-0.32 + i * 0.32, 0.02, 0.11), i)
		"bunting":
			var before := Vector3(-0.95, 0.4, 0)
			for i in range(1, 12):
				var t := i / 11.0
				var at := Vector3(-0.95 + 1.9 * t, 0.4 - 0.26 * sin(t * PI), 0)
				var string := Shapes.cylinder(to, 0.005, before.distance_to(at), (before + at) / 2.0, OAK.darkened(0.2))
				string.rotation.z = PI / 2.0 + atan2(at.y - before.y, at.x - before.x)
				var middle := (before + at) / 2.0
				var shape := Shapes.sphere(to, 0.065, 0.13, middle - Vector3(0, 0.085, 0), [YELLOW, BLUE, PAPER, RED][i % 4], "smooth")
				shape.scale.z = 0.9
				before = at


## A long wooden box full of leaves, to part the room in two.
static func _hedge(to: Node3D) -> void:
	Shapes.rbox(to, Vector3(1.4, 0.5, 0.34), Vector3(0, 0.27, 0), OAK, 0.03, "smooth")
	for y: float in [0.16, 0.38]:
		Shapes.rbox(to, Vector3(1.42, 0.012, 0.355), Vector3(0, y, 0), OAK.darkened(0.18), 0.004)
	Shapes.rbox(to, Vector3(1.32, 0.02, 0.28), Vector3(0, 0.515, 0), Color(0.4, 0.28, 0.22), 0.006)
	for i in 26:
		var a := i * 2.4
		_blade(to, Vector3(-0.6 + 1.2 * i / 25.0, 0.5, 0.06 * sin(a)), a, 0.12 + 0.15 * (i % 3), Vector2(0.1, 0.34 + 0.1 * (i % 4)), LEAF if i % 2 else LEAF.darkened(0.18))


## Board games on the left, a crate of balls on the right, a globe on top.
static func _games(to: Node3D) -> void:
	for y: float in [0.05, 0.62]:
		Shapes.rbox(to, Vector3(1.1, 0.04, 0.34), Vector3(0, y, 0), OAK, 0.015, "smooth")
	Shapes.rbox(to, Vector3(1.06, 0.55, 0.015), Vector3(0, 0.33, -0.15), OAK.darkened(0.12), 0.005)
	for x: float in [-0.53, 0.0, 0.53]:
		Shapes.rbox(to, Vector3(0.035, 0.56, 0.33), Vector3(x, 0.33, 0), OAK.darkened(0.05), 0.012, "smooth")
	var boxes := [PAPER, BLUE, OAK.lightened(0.2), RED, PAPER.darkened(0.12)]
	for i in boxes.size():
		Shapes.rbox(to, Vector3(0.38, 0.055, 0.25), Vector3(-0.27 + 0.01 * (i % 2), 0.1 + i * 0.058, 0), boxes[i], 0.012)
	Shapes.rbox(to, Vector3(0.42, 0.24, 0.27), Vector3(0.27, 0.19, 0), Color(0.86, 0.74, 0.52), 0.03, "smooth")
	for i in 6:
		Shapes.sphere(to, 0.06, 0.12, Vector3(0.15 + 0.12 * (i % 3), 0.33, -0.05 + 0.1 * int(i / 3.0)), [RED, YELLOW, BLUE][i % 3], "smooth")
	var globe := Vector3(-0.3, 0.83, 0)
	Shapes.sphere(to, 0.13, 0.26, globe, BLUE, "smooth")
	Shapes.cylinder(to, 0.07, 0.03, Vector3(globe.x, 0.655, 0), Palette.DARK, "smooth")
	for land: Vector3 in [Vector3(0.2, 0.3, 0.09), Vector3(1.0, 0.1, 0.08), Vector3(-0.4, -0.2, 0.07), Vector3(0.5, -0.5, 0.06)]:  # where it faces, how big
		Shapes.sphere(to, land.z, land.z * 1.6, globe + Vector3(sin(land.x) * cos(land.y), sin(land.y), cos(land.x) * cos(land.y)) * 0.075, LEAF, "smooth")


static func _lamp(to: Node3D) -> void:
	Shapes.part(to, Shapes.lathe(PackedVector2Array([Vector2(0, 0.035), Vector2(0.15, 0.035), Vector2(0.17, 0.02), Vector2(0.17, 0.012), Vector2(0.155, 0), Vector2(0, 0)]), 64), Vector3.ZERO, OAK, "smooth")
	Shapes.cylinder(to, 0.016, 1.38, Vector3(0, 0.72, 0), OAK.darkened(0.05), "smooth")
	var shade := Shapes.part(to, Shapes.lathe(PackedVector2Array([Vector2(0.12, 1.62), Vector2(0.24, 1.28), Vector2(0.25, 1.28), Vector2(0.13, 1.625)]), 48), Vector3.ZERO, Color.WHITE)
	shade.material_override = Materials.glowing(Color(1.0, 0.92, 0.74), Color(1.0, 0.78, 0.45), 0.35)
	var bulb := Shapes.sphere(to, 0.06, 0.12, Vector3(0, 1.42, 0), Color.WHITE)
	bulb.material_override = Materials.glowing(Color(1, 0.96, 0.84), Color(1, 0.9, 0.65), 1.2)


## On its cabinet: sand, pebbles and weeds. The fish are in aquarium.gd.
static func _aquarium(to: Node3D) -> void:
	Shapes.rbox(to, Vector3(1.0, 0.62, 0.42), Vector3(0, 0.31, 0), OAK, 0.03, "smooth")
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(to, Vector3(0.44, 0.48, 0.02), Vector3(side * 0.245, 0.31, 0.215), OAK.lightened(0.1), 0.012, "smooth")
		Shapes.sphere(to, 0.018, 0.036, Vector3(side * 0.06, 0.36, 0.235), Palette.DARK)
	Shapes.rbox(to, Vector3(0.9, 0.05, 0.34), Vector3(0, 0.66, 0), Color(0.9, 0.8, 0.58), 0.02)
	for i in 26:
		Shapes.sphere(to, 0.022, 0.03, Vector3(0.42 * sin(i * 2.4), 0.685, 0.14 * cos(i * 3.7)), Color(0.75, 0.62, 0.45) if i % 2 else Color(0.95, 0.88, 0.7))
	var weeds := [-0.38, -0.35, -0.31, 0.32, 0.36, 0.4, 0.05, 0.08, -0.02]
	for i in weeds.size():
		var h := 0.18 + 0.05 * (i % 3)
		Shapes.sphere(to, 0.5, 1.0, Vector3(weeds[i], 0.68 + h / 2.0, -0.09 + 0.02 * (i % 3)), LEAF.lightened(0.1 * (i % 2))).scale = Vector3(0.035, h, 0.02)
	Shapes.rbox(to, Vector3(0.94, 0.42, 0.38), Vector3(0, 0.85, 0), Color(0.6, 0.84, 0.95, 0.3), 0.01)
	Shapes.rbox(to, Vector3(0.98, 0.05, 0.42), Vector3(0, 1.08, 0), Palette.DARK, 0.02, "smooth")
	Shapes.rbox(to, Vector3(0.98, 0.03, 0.42), Vector3(0, 0.635, 0), Palette.DARK, 0.012, "smooth")


## Flat lamps, right under the ceiling, which is at y = 0. `lit`: what glows, or the rest.
static func _neon(kind: String, to: Node3D, lit: bool) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	match [kind, lit]:
		["neon", false]:
			Shapes.rbox(to, Vector3(1.32, 0.05, 0.52), Vector3(0, -0.005, 0), Palette.STEEL)
		["neon", true]:
			out.append(Shapes.rbox(to, Vector3(1.2, 0.04, 0.4), Vector3(0, -0.025, 0), Color.WHITE))
		["neon_cream", false]:
			Shapes.rbox(to, Vector3(1.36, 0.09, 0.44), Vector3(0, -0.02, 0), ENAMEL, 0.04, "enamel")
		["neon_cream", true]:
			out.append(Shapes.rbox(to, Vector3(1.2, 0.04, 0.28), Vector3(0, -0.053, 0), Color.WHITE))
		["neon_round", false]:
			Shapes.cylinder(to, 0.4, 0.08, Vector3(0, -0.02, 0), RING, "enamel")
		["neon_round", true]:
			out.append(Shapes.sphere(to, 0.35, 0.16, Vector3(0, -0.055, 0), Color.WHITE))
		["neon_tubes", false]:
			Shapes.rbox(to, Vector3(1.4, 0.06, 0.3), Vector3(0, -0.01, 0), ENAMEL, 0.028, "enamel")
			for x: float in [-0.64, 0.64]:
				for z: float in [-0.075, 0.075]:
					Shapes.rbox(to, Vector3(0.07, 0.085, 0.085), Vector3(x, -0.065, z), RING, 0.02, "enamel")
		["neon_wood", false]:
			for k: float in [-0.4, 0.4]:
				Shapes.rbox(to, Vector3(0.07, 0.11, 0.87), Vector3(k, -0.045, 0), OAK, 0.02, "smooth")
				Shapes.rbox(to, Vector3(0.87, 0.11, 0.07), Vector3(0, -0.045, k), OAK, 0.02, "smooth")
		["neon_wood", true]:
			out.append(Shapes.rbox(to, Vector3(0.76, 0.05, 0.76), Vector3(0, -0.045, 0), Color.WHITE, 0.01))
		["neon_tubes", true]:
			for z: float in [-0.075, 0.075]:
				out.append(Shapes.rbox(to, Vector3(1.24, 0.06, 0.06), Vector3(0, -0.075, z), Color.WHITE, 0.029))
	return out


## Three lamps under an oak rail on the ceiling, which is at y = 0.
static func _hanging_lamps(to: Node3D, kind: String) -> void:
	Shapes.rbox(to, Vector3(1.5, 0.045, 0.09), Vector3(0, -0.02, 0), OAK, 0.02, "smooth")
	for i in 3:
		var lamp := Shapes.pivot(to, Vector3((i - 1) * 0.55, -0.78 if i == 1 else -0.64, 0))
		Shapes.rod(lamp, Vector3(0, 0.2, 0), Vector3(0, -0.04 - lamp.position.y, 0), 0.006, Palette.DARK)
		match kind:
			"lamps_enamel":
				_enamel_lamp(lamp, YELLOW if i == 1 else Color(0.93, 0.88, 0.78))
			"lamps_woven":
				_woven_lamp(lamp)
			"lamps_glass":
				Shapes.sphere(lamp, 0.15, 0.3, Vector3.ZERO, Color.WHITE).material_override = Materials.glowing(Color(1, 0.97, 0.9), Color(1.0, 0.93, 0.78), 0.5)
				_turned(lamp, [Vector2(0, 0.215), Vector2(0.025, 0.215), Vector2(0.03, 0.175), Vector2(0.07, 0.155), Vector2(0.083, 0.13), Vector2(0.08, 0.12), Vector2(0, 0.13)], BRASS)


static func _enamel_lamp(lamp: Node3D, color: Color) -> void:
	_turned(lamp, [Vector2(0, 0.235), Vector2(0.026, 0.235), Vector2(0.03, 0.17), Vector2(0.044, 0.155), Vector2(0.044, 0.135), Vector2(0, 0.13)], BRASS)
	var dome := []
	var inside := []
	for k in 17:
		var a := k * PI / 32.0
		dome.append(Vector2(sin(a) * 0.19, -0.02 + cos(a) * 0.165))
		inside.append(Vector2(cos(a) * 0.183, -0.02 + sin(a) * 0.155))
	_turned(lamp, dome + [Vector2(0.196, -0.024), Vector2(0.198, -0.034), Vector2(0.19, -0.038), Vector2(0.184, -0.03)], color)
	_turned(lamp, inside, WARM).material_override = Materials.glowing(WARM, WARM, 0.55)
	Shapes.sphere(lamp, 0.052, 0.104, Vector3(0, -0.015, 0), WARM).material_override = Materials.glowing(WARM, Color(1, 0.95, 0.8), 1.2)


## A globe of canes around a bulb.
static func _woven_lamp(lamp: Node3D) -> void:
	Shapes.sphere(lamp, 0.075, 0.15, Vector3.ZERO, WARM).material_override = Materials.glowing(WARM, Color(1, 0.92, 0.7), 1.2)
	for k in 20:
		var last := Vector3(0, 0.19, 0)
		for step in range(1, 13):
			var b := step * PI / 12.0
			var a := k * TAU / 20.0 + b * 0.5
			var at := Vector3(sin(b) * cos(a) * 0.2, cos(b) * 0.19, sin(b) * sin(a) * 0.2)
			Shapes.rod(lamp, last, at, 0.0055, OAK.lightened(0.12))
			last = at
	for ring: Vector2 in [Vector2(0.19, 0.0), Vector2(0.14, 0.13), Vector2(0.14, -0.13)]:
		Shapes.ring(lamp, ring.x + 0.004, ring.x + 0.02, Vector3(0, ring.y, 0), OAK.darkened(0.08), "smooth")
	Shapes.cylinder(lamp, 0.032, 0.04, Vector3(0, 0.2, 0), OAK.darkened(0.15), "smooth")


static func _turned(to: Node3D, line: Array, color: Color) -> MeshInstance3D:
	return Shapes.part(to, Shapes.lathe(PackedVector2Array(line), 64), Vector3.ZERO, color, "enamel")


static func _foosball(to: Node3D) -> void:
	Shapes.rbox(to, Vector3(1.3, 0.24, 0.74), Vector3(0, 0.72, 0), OAK, 0.03, "smooth")
	Shapes.rbox(to, Vector3(1.16, 0.01, 0.6), Vector3(0, 0.838, 0), Color(0.42, 0.66, 0.45), 0.004)
	for r: Array in [[1.3, 0.07, 0.0, 0.335], [1.3, 0.07, 0.0, -0.335]]:
		Shapes.rbox(to, Vector3(r[0], 0.09, r[1]), Vector3(r[2], 0.87, r[3]), OAK, 0.02, "smooth")
	for x: float in [-0.615, 0.615]:
		Shapes.rbox(to, Vector3(0.07, 0.09, 0.7), Vector3(x, 0.87, 0), OAK, 0.02, "smooth")
	Shapes.rbox(to, Vector3(0.012, 0.004, 0.6), Vector3(0, 0.845, 0), PAPER, 0.001)
	for x: float in [-0.54, 0.54]:
		for z: float in [-0.27, 0.27]:
			Shapes.rbox(to, Vector3(0.09, 0.62, 0.09), Vector3(x, 0.31, z), OAK.darkened(0.12), 0.02, "smooth")
	for i in 6:
		var x := -0.45 + i * 0.18
		var c: Color = BLUE if i % 2 == 0 else RED
		var out := 1.0 if i % 2 == 0 else -1.0
		Shapes.rod(to, Vector3(x, 0.93, -0.46), Vector3(x, 0.93, 0.46), 0.01, Palette.STEEL)
		Shapes.rod(to, Vector3(x, 0.93, out * 0.44), Vector3(x, 0.93, out * 0.56), 0.022, Palette.DARK)
		for z: float in ([-0.2, 0.0, 0.2] if i % 3 else [-0.1, 0.1]):
			Shapes.rbox(to, Vector3(0.032, 0.085, 0.045), Vector3(x, 0.905, z), c, 0.012, "smooth")
			Shapes.sphere(to, 0.019, 0.038, Vector3(x, 0.965, z), Color(0.93, 0.78, 0.62), "smooth")
	Shapes.sphere(to, 0.02, 0.04, Vector3(0.09, 0.863, 0.07), PAPER, "smooth")


static func _lockers(to: Node3D) -> void:
	Shapes.rbox(to, Vector3(1.3, 1.26, 0.38), Vector3(0, 0.69, 0), OAK, 0.03, "smooth")
	for x: float in [-0.55, 0.55]:
		Shapes.rbox(to, Vector3(0.08, 0.08, 0.3), Vector3(x, 0.04, 0), OAK.darkened(0.15), 0.02, "smooth")
	for i in 8:
		var at := Vector3(-0.465 + (i % 4) * 0.31, 0.385 + int(i / 4.0) * 0.6, 0.19)
		var c: Color = [BLUE, YELLOW, PAPER.darkened(0.06), RED, YELLOW, RED, BLUE, PAPER.darkened(0.06)][i]
		Shapes.rbox(to, Vector3(0.285, 0.57, 0.03), at, c, 0.012, "smooth")
		Shapes.sphere(to, 0.017, 0.034, at + Vector3(0.1, 0, 0.022), OAK.darkened(0.2), "smooth")
		for k in 3:
			Shapes.rbox(to, Vector3(0.13, 0.012, 0.006), at + Vector3(0, 0.17 + k * 0.03, 0.014), c.darkened(0.25), 0.002)


static func _pot(to: Node3D, r: float, h: float, color: Color) -> void:
	Shapes.part(to, Shapes.lathe(PackedVector2Array([Vector2(0, h - 0.03), Vector2(r - 0.025, h - 0.03), Vector2(r - 0.02, h), Vector2(r, h), Vector2(r + 0.004, h - 0.045), Vector2(r - 0.012, h - 0.055), Vector2(r * 0.74, 0.012), Vector2(r * 0.7, 0), Vector2(0, 0)])), Vector3.ZERO, color, "enamel")
	Shapes.cylinder(to, r - 0.026, 0.02, Vector3(0, h - 0.03, 0), Color(0.4, 0.29, 0.24))


static func _leaf(to: Node3D, at: Vector3, yaw: float, droop: float, size: Vector2, color: Color) -> void:
	var turn := Shapes.pivot(to, at)
	turn.rotation = Vector3(0, -yaw + PI / 2.0, 0)
	var leaf := Shapes.sphere(turn, 0.5, 1.0, Vector3.ZERO, color)
	leaf.scale = Vector3(size.x, 0.014, size.y)
	leaf.rotation.x = -droop


static func _capsule(to: Node3D, r: float, h: float, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = r
	mesh.height = h
	return Shapes.part(to, mesh, at, color)


static func _small_plant(to: Node3D, at: Vector3, i := 0) -> void:
	var root := Shapes.pivot(to, at)
	root.scale = Vector3.ONE * 0.42
	_pot(root, 0.17, 0.22, [POT, TERRA, BLUE][i])
	for k in 11:
		_blade(root, Vector3(0, 0.19, 0), k * 2.4, 0.1 + 0.085 * k, Vector2(0.13, 0.42 - 0.014 * k), DEEP if (k + i) % 2 else LEAF)


## A long leaf that grows from `at`; `tilt`: how far it leans.
static func _blade(to: Node3D, at: Vector3, yaw: float, tilt: float, size: Vector2, color: Color) -> void:
	var turn := Shapes.pivot(to, at)
	turn.rotation = Vector3(tilt, yaw, 0)
	var leaf := Shapes.sphere(turn, 0.5, 1.0, Vector3(0, size.y / 2.0, 0), color)
	leaf.scale = Vector3(size.x, size.y, 0.03)


## One of the four drawings by kids, alone, a little crooked, with tape on top.
static func taped(to: Node3D, number: int) -> void:
	var sheet := _picture(to, Vector2(0.36, 0.45), Vector3(0, 0, 0.006), "draw%d" % (number % 4))
	sheet.rotation.z = 0.04 if number % 2 == 0 else -0.03
	Shapes.rbox(sheet, Vector3(0.1, 0.03, 0.004), Vector3(0, 0.222, 0.002), PAPER, 0.001).rotation.z = 0.06


## What is kept on the shelf under it.
static func _food_picture(to: Node3D, good: String, n: int) -> void:
	Shapes.rbox(to, Vector3(0.4, 0.4, 0.03), Vector3.ZERO, OAK, 0.014)
	Shapes.rbox(to, Vector3(0.33, 0.33, 0.006), Vector3(0, 0, 0.0145), PAPER, 0.004, "smooth")
	Shapes.rbox(to, Vector3(0.28, 0.28, 0.004), Vector3(0, 0, 0.0175), [Color(0.99, 0.87, 0.6), Color(0.72, 0.85, 0.93), Color(0.97, 0.79, 0.71)][n % 3], 0.02, "smooth")
	var print_side := Shapes.pivot(to, Vector3(0, 0, 0.0205))
	print_side.rotation.y = PI
	Fittings.picture(print_side, Items.icon_of(good), Vector3.ZERO, 0.22)


static func _framed(to: Node3D, size: Vector2, picture: String) -> void:
	Shapes.rbox(to, Vector3(size.x, size.y, 0.03), Vector3(0, 0, 0), OAK, 0.012)
	_picture(to, size - Vector2.ONE * 0.09, Vector3(0, 0, 0.017), picture)


static func _picture(to: Node3D, size: Vector2, at: Vector3, picture: String) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var it := MeshInstance3D.new()
	it.mesh = quad
	it.position = at
	var look := StandardMaterial3D.new()
	look.albedo_texture = load("res://assets/pictures/decor_%s.png" % picture)
	look.roughness = 1.0
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	it.material_override = look
	to.add_child(it)
	return it
