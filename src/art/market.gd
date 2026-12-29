extends "res://src/art/dishes.gd"
## What is added to food on the counters: onions, peppers, lemons, garlic, herbs and fillets of fish.

const ONION := Color(0.96, 0.9, 0.93)  # inside
const ONION_SKIN := Color(0.8, 0.5, 0.26)
const PEPPER := Color(0.88, 0.27, 0.2)
const LEMON := Color(1.0, 0.83, 0.23)
const GARLIC := Color(0.98, 0.95, 0.91)
const SPONGE_RAW := Color(1.0, 0.9, 0.66)
const SPONGE_DONE := Color(0.88, 0.62, 0.36)
const SPONGE_CRUST := Color(0.72, 0.42, 0.22)
const HERB := Color(0.4, 0.66, 0.32)
const FILLET := Color(0.97, 0.55, 0.42)



static func onion(parent: Node, pos: Vector3, radius: float) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	it.scale = Vector3.ONE * radius
	var line := PackedVector2Array([Vector2(0, 1.3), Vector2(0.06, 1.28), Vector2(0.1, 1.1), Vector2(0.2, 0.93), Vector2(0.5, 0.76), Vector2(0.8, 0.5), Vector2(0.97, 0.16), Vector2(1.0, -0.12), Vector2(0.92, -0.42), Vector2(0.7, -0.7), Vector2(0.4, -0.86), Vector2(0.14, -0.9), Vector2(0, -0.86)])
	Shapes.part(it, Shapes.painted("onion", Shapes.lathe(line, 40), func(p: Vector3) -> Color:
		var k := 1.0 - 0.1 * smoothstep(0.55, 1.0, sin(atan2(p.z, p.x) * 9.0)) + 0.12 * smoothstep(0.3, 1.0, p.y)
		return Color(k, k, k)), Vector3.ZERO, ONION_SKIN)
	return it


## Three lobes and a green stalk.
static func pepper(parent: Node, pos: Vector3, radius: float, color := PEPPER) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	it.scale = Vector3.ONE * radius
	var line := PackedVector2Array([Vector2(0, 0.7), Vector2(0.22, 0.78), Vector2(0.5, 0.96), Vector2(0.78, 0.92), Vector2(0.98, 0.62), Vector2(1.0, 0.2), Vector2(0.92, -0.3), Vector2(0.8, -0.72), Vector2(0.6, -0.98), Vector2(0.3, -1.02), Vector2(0, -0.9)])
	Shapes.part(it, Shapes.lathe(line, 48, 4, 0.12), Vector3.ZERO, color, "smooth")
	Shapes.cylinder(it, 0.15, 0.5, Vector3(0.02, 0.96, 0), LEAF.darkened(0.12)).rotation.z = -0.18
	return it


## Lying along x, a small tip at each end.
static func lemon(parent: Node, pos: Vector3, radius: float) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	it.scale = Vector3.ONE * radius
	var line := PackedVector2Array([Vector2(0, 1.4), Vector2(0.1, 1.38), Vector2(0.17, 1.26), Vector2(0.3, 1.14), Vector2(0.62, 0.92), Vector2(0.88, 0.56), Vector2(1.0, 0.1), Vector2(0.96, -0.36), Vector2(0.76, -0.78), Vector2(0.42, -1.06), Vector2(0.18, -1.17), Vector2(0.1, -1.28), Vector2(0, -1.3)])
	Shapes.part(it, Shapes.lathe(line, 40), Vector3.ZERO, LEMON, "smooth").rotation.z = PI / 2.0
	return it


## A round slice standing on its side, or lying.
static func lemon_slice(parent: Node, pos: Vector3, radius: float) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	it.scale = Vector3.ONE * radius
	Shapes.cylinder(it, 1.0, 0.2, Vector3.ZERO, LEMON)
	Shapes.cylinder(it, 0.86, 0.23, Vector3.ZERO, Color(1.0, 0.95, 0.78))
	Shapes.cylinder(it, 0.74, 0.25, Vector3.ZERO, Color(1.0, 0.88, 0.42))
	return it


static func garlic(parent: Node, pos: Vector3, radius: float) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	it.scale = Vector3.ONE * radius
	var line := PackedVector2Array([Vector2(0, 1.5), Vector2(0.12, 1.48), Vector2(0.15, 1.1), Vector2(0.26, 0.82), Vector2(0.6, 0.58), Vector2(0.9, 0.22), Vector2(1.0, -0.12), Vector2(0.92, -0.46), Vector2(0.64, -0.72), Vector2(0.3, -0.8), Vector2(0, -0.74)])
	Shapes.part(it, Shapes.painted("garlic", Shapes.lathe(line, 56, 8, 0.1), func(p: Vector3) -> Color:
		return Color.WHITE.lerp(Color(0.9, 0.78, 0.86), 0.7 * smoothstep(0.0, 0.7, p.y) * smoothstep(0.2, 0.9, sin(atan2(p.z, p.x) * 8.0)))), Vector3.ZERO, GARLIC)
	return it


## A bunch lying along x, tied at the stalks.
static func herbs(parent: Node, pos: Vector3, length: float) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	it.scale = Vector3.ONE * length
	for i in 9:
		var a := (i - 4) * 0.13
		var high := 0.035 * (i % 3)
		var way := Vector3(cos(a), 0, sin(a))
		Shapes.rod(it, Vector3(-0.46, 0.02 + high * 0.6, 0.02 * (i - 4)), Vector3(-0.2, 0.03 + high * 0.6, 0) + way * 0.42, 0.011, HERB.darkened(0.15))
		for k in 4:
			var leaf := Shapes.sphere(it, 0.5, 1.0, Vector3(-0.2, 0.04 + high, 0) + way * (0.2 + k * 0.115) + Vector3(-way.z, 0, way.x) * 0.045 * (1 if k % 2 else -1), HERB.lightened(0.06 * ((i + k) % 3)), "smooth")
			leaf.scale = Vector3(0.155, 0.045, 0.1)
			leaf.rotation = Vector3(0.12 * (k % 2), -a + (0.5 if k % 2 else -0.5), 0.12)
	Shapes.rbox(it, Vector3(0.05, 0.12, 0.17), Vector3(-0.24, 0.05, 0), Palette.RED, 0.02)
	return it


## Skinned: thick at one end, thin at the other.
static func fillet(parent: Node, pos: Vector3, length: float) -> Node3D:
	const SHAPE := [[-0.5, 0.0, 0.0], [-0.48, 0.1, 0.05], [-0.36, 0.2, 0.1], [-0.14, 0.23, 0.115], [0.12, 0.19, 0.095], [0.34, 0.125, 0.065], [0.47, 0.06, 0.035], [0.5, 0.0, 0.0]]
	var rings := SHAPE.map(func(r): return [Vector3(r[0], 0, 0.05 * r[0] * r[0] * 4.0), Vector3(0, 0, r[1]), Vector3(0, r[2], 0)])
	var it := Shapes.pivot(parent, pos)
	it.scale = Vector3.ONE * length
	Shapes.part(it, Shapes.painted("fillet", Shapes.loft("fillet", rings, 4, 28), func(p: Vector3) -> Color:
		var line := smoothstep(0.72, 1.0, sin((p.x + absf(p.z) * 1.3) * 42.0)) * smoothstep(0.0, 0.04, p.y)
		return Color.WHITE.lerp(Color(1.05, 1.3, 1.42), 0.85 * line)), Vector3.ZERO, FILLET, "smooth")
	return it


## A baked sheet of sponge, or what it is before (`baked` 0).
static func sponge(parent: Node, pos: Vector3, size: Vector2, baked: float) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	Shapes.rbox(it, Vector3(size.x, 0.022, size.y), Vector3(0, 0.016, 0), SPONGE_RAW, 0.008).set_meta(BROWNS, SPONGE_CRUST)
	Shapes.rbox(it, Vector3(size.x - 0.014, 0.022, size.y - 0.014), Vector3(0, 0.018, 0), SPONGE_RAW, 0.008).set_meta(BROWNS, SPONGE_DONE)
	for i in 26:  # small holes
		var at := Vector3((fposmod(i * 0.618, 1.0) - 0.5) * (size.x - 0.05), 0.0288, ((i + 0.5) / 26.0 - 0.5) * (size.y - 0.04))
		var hole := Shapes.cylinder(it, 0.0022 + 0.0011 * (i % 3), 0.001, at, SPONGE_RAW)
		hole.set_meta(BROWNS, SPONGE_DONE.lerp(SPONGE_CRUST, 0.55))
	bake_sponge(it, baked)
	return it


## Like bake_pizza in food.gd: 0 = raw, 1 = baked, 2 = burnt.
static func bake_sponge(it: Node3D, baked: float) -> void:
	if baked > 1.0 and it.has_meta(Burnt.IS):
		return
	Burnt.undo(it)
	for piece in it.get_children():
		piece.material_override = Materials.of(Materials.snapped_color(SPONGE_RAW.lerp(piece.get_meta(BROWNS), minf(baked, 1.0))), "smooth")
	if baked > 1.0:
		Burnt.burn(it)


## A little of something, for what is being put together: see hand_view.gd.
static func some(parent: Node, thing: String) -> void:
	match thing:
		"eggs":
			for i in 3:
				egg(parent, Vector3(0.036 * (i - 1), 0.026, 0.024 * (1 if i % 2 else -1)), 0.022)
		"fillets":
			for i in 2:
				fillet(parent, Vector3(0, 0.014, (i - 0.5) * 0.06), 0.115)
		"fried_fish":
			for i in 2:
				fish(parent, Vector3(0, 0.014, (i - 0.5) * 0.06), FISH_DONE, 0.1)
		"raw_chicken":
			for i in 2:
				drumstick(parent, Vector3(0.008, 0.022, (i - 0.5) * 0.066), CHICKEN_RAW, 0.105)
		"steaks":
			for i in 2:
				patty(parent, Vector3((i - 0.5) * 0.045, 0.01 + 0.012 * i, (i - 0.5) * 0.03), STEAK_DONE, 0.042)
		"sponge":
			sponge(parent, Vector3(0, -0.006, 0), Vector2(0.125, 0.12), 1.0)
		"lemons":
			lemon(parent, Vector3(-0.026, 0.025, -0.01), 0.025)
			lemon_slice(parent, Vector3(0.032, 0.02, 0.02), 0.024).rotation = Vector3(1.2, 0.4, 0)
		"herbs":
			herbs(parent, Vector3(0, 0.0, 0), 0.13)
		"cut_onions", "cut_tomatoes", "cut_cucumbers", "grilled_bacon":
			var look: Array = {"cut_onions": ["onion", ONION, 30], "cut_tomatoes": ["tomato", load(CLASSICS).CUT_TOMATO, 16], "cut_cucumbers": ["cucumber", CUCUMBER, 24], "grilled_bacon": ["ham", load(CLASSICS).BACON_DONE, 40]}[thing]
			heap(parent, Vector3(0, 0.002, 0), look[0], look[1], look[2], Vector2(0.12, 0.1), true)
		_:
			var it := Shapes.pivot(parent, Vector3(0, 0.03, 0))
			sample(it, Vector3.ZERO, thing)
			it.scale = Vector3.ONE * 0.72
			it.position.y = -Shapes.bounds(it).position.y * 0.72


## Butter and herbs on a chicken leg, which lies along x and is 1 long.
static func sprinkle_herbs(leg: Node3D) -> void:
	for i in 9:
		var x := -0.36 + 0.055 * i
		var turn := 0.75 * sin(i * 2.6)
		var out := 0.235 - 0.42 * pow(x + 0.18, 2.0) * (1.0 + 2.5 * float(x > -0.18))
		var one := Shapes.sphere(leg, 0.5, 1.0, Vector3(x, out * 0.86 * cos(turn) + 0.012, out * sin(turn)), HERB if i % 4 else Color(1.0, 0.88, 0.5), "smooth")
		one.scale = Vector3(0.075, 0.03, 0.045)
		one.rotation = Vector3(turn, i * 1.4, 0)
