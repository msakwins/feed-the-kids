extends RefCounted
## The hats of cooks besides those of a kitchen (cook_head.gd). Each one sits on a head around the origin, facing +z.

const Shapes = preload("res://src/art/shapes.gd")
const CookClothes = preload("res://src/actors/cook_clothes.gd")

const KINDS := ["beret", "boater", "straw", "beanie", "santa", "elf", "deer", "holly"]
const OPEN := ["deer"]  # they do not cover the hair
const STRAW := Color(0.93, 0.78, 0.48)
const DARK_STRAW := Color(0.9, 0.73, 0.42)
const RED := Color(0.8, 0.23, 0.2)
const GREEN := Color(0.29, 0.6, 0.35)
const HOLLY := Color(0.31, 0.53, 0.32)
const ANTLER := Color(0.55, 0.36, 0.24)


static func build(hat: Node3D, kind: String, color: Color) -> void:
	match kind:
		"beret":
			_round(hat, [Vector2(0, 0.365), Vector2(0.16, 0.365), Vector2(0.32, 0.34), Vector2(0.42, 0.28), Vector2(0.435, 0.225), Vector2(0.41, 0.175),
				Vector2(0.385, 0.13), Vector2(0.34, 0.12)], color).rotation.z = -0.05
			Shapes.cylinder(hat, 0.012, 0.06, Vector3(0.05, 0.4, -0.02), color.darkened(0.1))
			Shapes.ring(hat, 0.34, 0.392, Vector3(0, 0.13, 0), color.darkened(0.12), "fabric")
		"boater":
			_round(hat, [Vector2(0, 0.36), Vector2(0.27, 0.36), Vector2(0.3, 0.345), Vector2(0.315, 0.17), Vector2(0.5, 0.155), Vector2(0.505, 0.14),
				Vector2(0.49, 0.13), Vector2(0.3, 0.14)], STRAW, "smooth")
			_round(hat, [Vector2(0.309, 0.255), Vector2(0.318, 0.25), Vector2(0.323, 0.18), Vector2(0.312, 0.172)], color)
		"straw":
			_round(hat, [Vector2(0, 0.45), Vector2(0.14, 0.44), Vector2(0.26, 0.37), Vector2(0.32, 0.24), Vector2(0.34, 0.16), Vector2(0.48, 0.11), Vector2(0.58, 0.1),
				Vector2(0.585, 0.085), Vector2(0.48, 0.09), Vector2(0.33, 0.13)], DARK_STRAW, "smooth")
			_round(hat, [Vector2(0.312, 0.255), Vector2(0.33, 0.25), Vector2(0.352, 0.175), Vector2(0.34, 0.165)], color)
		"beanie":
			_round(hat, [Vector2(0, 0.475), Vector2(0.12, 0.455), Vector2(0.24, 0.39), Vector2(0.32, 0.3), Vector2(0.36, 0.18), Vector2(0.36, 0.12)], color, "knit")
			_round(hat, [Vector2(0.34, 0.215), Vector2(0.37, 0.224), Vector2(0.392, 0.2), Vector2(0.395, 0.145), Vector2(0.38, 0.115), Vector2(0.34, 0.118)], color.darkened(0.12), "knit")
		"santa":
			_santa(hat)
		"elf":
			_round(hat, [Vector2(0, 0.85), Vector2(0.02, 0.83), Vector2(0.09, 0.66), Vector2(0.21, 0.42), Vector2(0.33, 0.22), Vector2(0.36, 0.12)], GREEN)
			Shapes.sphere(hat, 0.04, 0.08, Vector3(0, 0.86, 0), CookClothes.GOLD, "enamel")
			CookClothes._petals(hat, 9, Vector2(0.36, 0.13), Vector2(0.5, 0.27), CookClothes.FELT, CookClothes.GOLD)
			_edge(hat, 0.365, 0.13, Vector2(0.026, 0.03), CookClothes.FELT, "fabric")
		"deer":
			_antlers(hat)
		"holly":  # on the tall white one, which is there already
			_fur(hat, 0.385, 0.15, 0.09)
			for side: float in [-1.0, 1.0]:
				var leaf := Shapes.sphere(hat, 0.5, 1.0, Vector3(side * 0.06, 0.23, 0.385), HOLLY)
				leaf.scale = Vector3(0.12, 0.05, 0.02)
				leaf.rotation.z = side * 0.4
			for berry: Vector3 in [Vector3(-0.018, 0.2, 0.4), Vector3(0.02, 0.2, 0.4), Vector3(0, 0.235, 0.4)]:
				Shapes.sphere(hat, 0.022, 0.044, berry, RED, "smooth")


## It falls to one side, with a pompom at the end.
static func _santa(hat: Node3D) -> void:
	Shapes.part(hat, Shapes.loft("santa_hat", [[Vector3(0, 0.15, 0), Vector3(0.355, 0, 0), Vector3(0, 0, 0.355)], [Vector3(0, 0.32, 0), Vector3(0.31, 0, 0), Vector3(0, 0, 0.31)],
		[Vector3(0.05, 0.47, -0.02), Vector3(0.2, -0.06, 0), Vector3(0, 0, 0.21)], [Vector3(0.19, 0.55, -0.04), Vector3(0.07, -0.11, 0), Vector3(0, 0, 0.13)],
		[Vector3(0.33, 0.5, -0.05), Vector3(-0.01, -0.07, 0), Vector3(0, 0, 0.07)], [Vector3(0.41, 0.36, -0.05), Vector3(-0.034, -0.008, 0), Vector3(0, 0, 0.035)]], 6, 32), Vector3.ZERO, RED, "fabric")
	_fur(hat, 0.375, 0.15, 0.105)
	Shapes.sphere(hat, 0.075, 0.15, Vector3(0.42, 0.32, -0.05), CookClothes.FUR, "fleece")


## On a red band that goes over the head, from ear to ear.
static func _antlers(hat: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		var foot := Vector3(side * 0.15, 0.4, 0.02)
		var fork := foot + Vector3(side * 0.1, 0.2, 0)
		var tips := [foot + Vector3(side * 0.08, 0.36, 0), foot + Vector3(side * 0.22, 0.29, 0), foot + Vector3(side * 0.17, 0.13, 0)]
		Shapes.rod(hat, foot, fork, 0.022, ANTLER)
		Shapes.rod(hat, fork, tips[0], 0.02, ANTLER)
		Shapes.rod(hat, fork, tips[1], 0.018, ANTLER)
		Shapes.rod(hat, foot + Vector3(side * 0.055, 0.11, 0), tips[2], 0.016, ANTLER)
		for end: Vector3 in tips + [fork]:
			Shapes.sphere(hat, 0.023, 0.046, end, ANTLER)
	var last := Vector3.ZERO
	for i in 21:
		var a := lerpf(-1.45, 1.45, i / 20.0)
		var at := Vector3(sin(a) * 0.4, cos(a) * 0.425, 0.02)
		if i > 0:
			Shapes.rod(hat, last, at, 0.017, RED)
		last = at


static func _round(hat: Node3D, line: Array, color: Color, surface := "fabric") -> MeshInstance3D:
	return Shapes.part(hat, Shapes.lathe(PackedVector2Array(line), 64), Vector3.ZERO, color, surface)


## A thick roll of fur around the head.
static func _fur(hat: Node3D, r: float, y: float, thick: float) -> void:
	var line := PackedVector2Array()
	for i in 15:
		var a := PI * 0.5 - TAU * i / 14.0
		line.append(Vector2(r + cos(a) * thick * 0.48, y + sin(a) * thick * 0.56))
	Shapes.part(hat, Shapes.lathe(line, 120, 19, 0.014), Vector3.ZERO, CookClothes.FUR, "fleece")


static func _edge(hat: Node3D, r: float, y: float, thick: Vector2, color: Color, surface: String) -> void:
	var line := []
	for i in 13:
		var a := PI * 0.5 - TAU * i / 12.0
		line.append(Vector2(r + cos(a) * thick.x, y + sin(a) * thick.y))
	_round(hat, line, color, surface)
