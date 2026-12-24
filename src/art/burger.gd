extends RefCounted
## Burgers, and what they are made of. Everything is sized by the radius of the bun.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Food = preload("res://src/art/food.gd")

const BUN := Color(0.87, 0.58, 0.25)
const INSIDE := Color(0.98, 0.86, 0.62)
const SEED := Color(1.0, 0.94, 0.8)
const CHEESE := Color(1.0, 0.76, 0.2)
const SALAD := Color(0.4, 0.64, 0.26)
const SALAD_HEART := Color(0.62, 0.78, 0.4)
const TOMATO := Color(0.89, 0.3, 0.21)
const FLAG := [Color(0.29, 0.56, 0.84), Color(1.0, 0.98, 0.93), Color(0.89, 0.33, 0.25)]
const HIGH := 1.02  # where the top bun sits
const FROM := 3.0  # it comes down from this much higher
const SEEDS := 8
const PARTS := ["buns", "steaks", "grated_cheese", "salad", "tomatoes"]  # from the plate up


static var with_cheese := true  # those served today (burger_tray.gd)


## Closed, with its flag.
static func whole(parent: Node, pos: Vector3, r: float) -> Node3D:
	var it := open(parent, pos, r, PARTS.filter(func(part): return with_cheese or part != "grated_cheese"))
	lid(it, r).position.y = HIGH * r
	return it


## `parts`: which of PARTS are there, in any order.
static func open(parent: Node, pos: Vector3, r: float, parts: Array) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	var still := Shapes.pivot(it)
	var high := 0.0
	if "buns" in parts:
		Shapes.part(still, Shapes.lathe(_scaled([[0, 0.32], [0.9, 0.32], [0.99, 0.27], [1.0, 0.16], [0.9, 0.03], [0.75, 0.0], [0, 0.0]], r), 40), Vector3.ZERO, BUN, "bread")
		Shapes.cylinder(still, r * 0.93, r * 0.03, Vector3(0, r * 0.32, 0), INSIDE, "bread")
		high += 0.33
	if "steaks" in parts:
		Shapes.part(still, Shapes.lathe(_scaled([[0, 0.26], [0.92, 0.26], [1.04, 0.2], [1.07, 0.12], [1.02, 0.04], [0.9, 0.0], [0, 0.0]], r), 40, 11, 0.02), Vector3(0, r * high, 0), Food.STEAK_DONE)
		high += 0.29
	if "grated_cheese" in parts:
		Shapes.rbox(still, Vector3(r * 1.72, r * 0.07, r * 1.72), Vector3(0, r * high, 0), CHEESE, r * 0.03, "smooth").rotation.y = 0.5
		high += 0.04
	if "salad" in parts:
		Shapes.part(still, Shapes.lathe(_scaled([[0, 0.1], [0.8, 0.12], [1.12, 0.05], [1.16, 0.02], [1.1, 0.0], [0.8, 0.05], [0, 0.03]], r), 72, 11, 0.07), Vector3(0, r * high, 0), SALAD, "smooth")
		high += 0.17
	if "tomatoes" in parts:
		for i in 3:
			var a := i * TAU / 3.0 + 0.4
			Shapes.cylinder(still, r * 0.5, r * 0.13, Vector3(cos(a) * r * 0.46, r * (high + 0.02 * i), sin(a) * r * 0.46), TOMATO, "smooth")
	Shapes.merge(still, "burger|%s|%.3f" % ["".join(PARTS.map(func(part): return "1" if part in parts else "0")), r])
	return it


## The top bun, then its flag as the last child.
static func lid(parent: Node, r: float) -> Node3D:
	var it := Shapes.pivot(parent)
	var top := Shapes.pivot(it)
	Shapes.part(top, Shapes.lathe(_scaled([[0, 0.72], [0.3, 0.69], [0.6, 0.57], [0.84, 0.36], [0.97, 0.14], [0.96, 0.03], [0.85, 0.0], [0, 0.0]], r), 40), Vector3.ZERO, BUN, "bread")
	for i in SEEDS:
		var a := i * 2.4
		var away := 0.18 + 0.075 * i
		var high := 0.735 * sqrt(maxf(0.0, 1.0 - pow(away / 1.02, 2.4)))
		var grain := Shapes.sphere(top, r * 0.06, r * 0.05, Vector3(cos(a) * away, high, sin(a) * away) * r, SEED)
		grain.scale.x = 1.6
		grain.rotation = Vector3(0.7 * away * sin(a), a * 1.7, -0.7 * away * cos(a))
	Shapes.merge(top, "lid|%.3f" % r)
	var flag := Shapes.pivot(it, Vector3(0, r * 0.68, 0))
	Shapes.cylinder(flag, r * 0.03, r * 0.95, Vector3(0, r * 0.45, 0), Palette.WOOD)
	for i in 3:
		Shapes.rbox(flag, Vector3(r * 0.6, r * 0.135, r * 0.03), Vector3(r * 0.32, r * (0.85 - i * 0.133), 0), FLAG[i], r * 0.008, "smooth")
	Shapes.merge(flag, "flag|%.3f" % r)
	return it


## The tops come down one after the other, then each flag pops up. `share`: 0 = all still up, 1 = closed.
static func lower(tops: Array[Node3D], r: float, share: float) -> void:
	for i in tops.size():
		var one := clampf((share - i * 0.055) / 0.56, 0.0, 1.0)
		tops[i].position.y = HIGH * r + FROM * r * (1.0 - one * one)
		var flag: Node3D = tops[i].get_child(-1)
		flag.visible = share > 0.9
		flag.scale = Vector3.ONE * clampf((share - 0.88) / 0.12, 0.01, 1.0)


## A closed bun, as it is bought.
static func bun(parent: Node, pos: Vector3, r: float) -> Node3D:
	var it := open(parent, pos, r, ["buns"])
	var top := lid(it, r)
	top.position.y = r * 0.31
	top.get_child(-1).free()
	return it


static func tomato(parent: Node, pos: Vector3, r: float) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	Shapes.part(it, Shapes.lathe(_scaled([[0, 0.72], [0.2, 0.8], [0.55, 0.78], [0.9, 0.45], [1.0, 0.0], [0.86, -0.5], [0.5, -0.8], [0, -0.86]], r), 40, 6, 0.03), Vector3.ZERO, TOMATO, "smooth")
	for i in 5:
		var leaf := Shapes.rbox(it, Vector3(r * 0.5, r * 0.06, r * 0.16), Vector3.ZERO, Food.LEAF, r * 0.03, "smooth")
		leaf.rotation = Vector3(0, i * TAU / 5.0, -0.12)
		leaf.position = Vector3(0, r * 0.82, 0) + leaf.basis.x * r * 0.24
	Shapes.merge(it, "tomato|%.3f" % r)
	return it


## A whole lettuce: frilly leaves around a pale heart.
static func lettuce(parent: Node, pos: Vector3, r: float) -> Node3D:
	var it := Shapes.pivot(parent, pos + Vector3(0, -r * 0.55, 0))
	for i in 4:
		var wide := 1.0 - i * 0.2
		var cup := _scaled([[0, 0.12], [0.45, 0.2], [0.82, 0.55], [1.02, 0.8], [1.08, 0.78], [0.98, 0.5], [0.62, 0.08], [0.3, 0.0], [0, 0.0]], r)
		var leaf := Shapes.part(it, Shapes.lathe(cup, 72, 9 - i, 0.09), Vector3(0, r * 0.05 * i, 0), SALAD.lerp(SALAD_HEART, i / 3.0), "smooth")
		leaf.scale = Vector3(wide, 1.0 + 0.16 * i, wide)
		leaf.rotation.y = i * 0.5
	Shapes.sphere(it, r * 0.34, r * 0.6, Vector3(0, r * 0.72, 0), SALAD_HEART, "smooth")
	Shapes.merge(it, "lettuce|%.3f" % r)
	return it


static func _scaled(points: Array, r: float) -> PackedVector2Array:
	return PackedVector2Array(points.map(func(p): return Vector2(p[0], p[1]) * r))
