extends RefCounted
## The hats of cooks besides those of a kitchen (cook_head.gd). Each one sits on a head around the origin, facing +z.

const Shapes = preload("res://src/art/shapes.gd")
const CookClothes = preload("res://src/actors/cook_clothes.gd")

const KINDS := ["beret", "boater", "straw", "beanie", "santa", "elf", "deer", "holly", "rain", "flat_cap", "headband", "fire_helmet", "space_helmet", "tricorn", "nightcap", "antennae", "chapka"]
const CLOSED := ["space_helmet"]  # no hair can go through
const OPEN := ["deer", "headband", "antennae"]  # they do not cover the hair
const STRAW := Color(0.93, 0.78, 0.48)
const DARK_STRAW := Color(0.9, 0.73, 0.42)
const RED := Color(0.8, 0.23, 0.2)
const GREEN := Color(0.29, 0.6, 0.35)
const HOLLY := Color(0.31, 0.53, 0.32)
const ANTLER := Color(0.55, 0.36, 0.24)


static func build(hat: Node3D, kind: String, color: Color) -> void:
	_build_more(hat, kind)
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


static func _build_more(hat: Node3D, kind: String) -> void:
	match kind:
		"rain":  # its brim is longer behind
			var oilskin := Color(0.96, 0.75, 0.2)
			_round(hat, [Vector2(0, 0.45), Vector2(0.12, 0.44), Vector2(0.24, 0.39), Vector2(0.33, 0.28), Vector2(0.365, 0.16), Vector2(0.37, 0.12)], oilskin, "smooth")
			for k in 6:
				var turn := TAU * (k + 0.5) / 6.0
				var line := [Vector2(0.03, 0.452), Vector2(0.12, 0.443), Vector2(0.24, 0.393), Vector2(0.33, 0.283), Vector2(0.368, 0.16)]
				for i in 4:
					Shapes.rod(hat, Vector3(sin(turn) * line[i].x, line[i].y, cos(turn) * line[i].x), Vector3(sin(turn) * line[i + 1].x, line[i + 1].y, cos(turn) * line[i + 1].x), 0.005, oilskin.darkened(0.12), "smooth")
			_brim(hat, "rain_brim", 0.36, 0.14, func(back: float) -> Vector2: return Vector2(lerpf(0.13, 0.25, back), lerpf(-0.035, -0.13, back)), oilskin.darkened(0.03), "smooth")
			_edge(hat, 0.368, 0.155, Vector2(0.012, 0.022), oilskin.darkened(0.12), "smooth")
		"flat_cap":
			var tweed := Color(0.56, 0.43, 0.34)
			var top := Shapes.sphere(hat, 0.5, 1.0, Vector3(0, 0.215, 0.05), tweed, "gingham")
			top.scale = Vector3(0.87, 0.36, 0.93)
			top.rotation.x = 0.16
			_edge(hat, 0.368, 0.135, Vector2(0.016, 0.035), tweed.darkened(0.1), "fabric")
			var peak := Shapes.sphere(hat, 0.5, 1.0, Vector3(0, 0.135, 0.375), tweed.darkened(0.12), "fabric")
			peak.scale = Vector3(0.5, 0.05, 0.3)
			peak.rotation.x = 0.2
			Shapes.sphere(hat, 0.026, 0.03, Vector3(0, 0.398, 0.02), tweed.darkened(0.12), "fabric")
		"headband":
			var band := Shapes.pivot(hat)
			band.rotation.x = -0.1
			_round(band, [Vector2(0.33, 0.215), Vector2(0.366, 0.222), Vector2(0.384, 0.2), Vector2(0.39, 0.16), Vector2(0.388, 0.12), Vector2(0.372, 0.1), Vector2(0.335, 0.105)], Color(0.15, 0.29, 0.54), "knit")
			for y: float in [0.142, 0.178]:
				_edge(band, 0.386, y, Vector2(0.007, 0.008), CookClothes.CREAM, "knit")
		"fire_helmet":
			_round(hat, [Vector2(0, 0.47), Vector2(0.1, 0.462), Vector2(0.22, 0.42), Vector2(0.33, 0.32), Vector2(0.385, 0.19), Vector2(0.392, 0.13)], RED, "enamel")
			_brim(hat, "fire_brim", 0.385, 0.145, func(back: float) -> Vector2: return Vector2(lerpf(0.1, 0.19, back), lerpf(-0.02, -0.1, back)), RED.darkened(0.08), "enamel")
			_edge(hat, 0.392, 0.17, Vector2(0.01, 0.022), CookClothes.YELLOW, "smooth")
			var crest := []
			for i in 17:
				var a := lerpf(-0.55, 1.15, i / 16.0)
				var out := Vector3(0, cos(a), -sin(a))
				crest.append([Vector3(0, 0.1, 0) + out * 0.382, Vector3(0.024, 0, 0), out * 0.045 * sqrt(maxf(0.05, 1.0 - pow(absf(i - 8.0) / 8.0, 4.0)))])
			Shapes.part(hat, Shapes.loft("fire_crest", crest, 3, 16), Vector3.ZERO, CookClothes.YELLOW, "enamel")
			var badge := Shapes.pivot(hat, Vector3(0, 0.275, 0.372))
			badge.rotation.x = -0.5
			Shapes.part(badge, Shapes.slab("fire_badge", PackedVector2Array([Vector2(-0.06, 0.055), Vector2(0, 0.072), Vector2(0.06, 0.055), Vector2(0.064, -0.01), Vector2(0.038, -0.054), Vector2(0, -0.075), Vector2(-0.038, -0.054), Vector2(-0.064, -0.01)]), 0.03, 0.01), Vector3.ZERO, CookClothes.YELLOW, "enamel")
			var flame := Shapes.sphere(badge, 0.5, 1.0, Vector3(0, -0.01, 0.014), RED, "enamel")
			flame.scale = Vector3(0.055, 0.075, 0.02)
			Shapes.part(badge, Shapes.lathe(PackedVector2Array([Vector2(0, 0.06), Vector2(0.008, 0.04), Vector2(0.022, 0.0), Vector2(0, -0.01)]), 20), Vector3(0, 0, 0.014), RED, "enamel").scale.z = 0.4
		"space_helmet":  # open in front
			var shell := Shapes.pivot(hat, Vector3(0, 0.01, 0))
			shell.rotation.x = PI / 2.0 + 0.1
			var line := []
			for i in 25:
				var a := lerpf(PI, 0.86, i / 24.0)
				line.append(Vector2(sin(a) * 0.445, cos(a) * 0.445))
			for i in 25:
				var a := lerpf(0.86, PI, i / 24.0)
				line.append(Vector2(sin(a) * 0.415, cos(a) * 0.415))
			line.reverse()
			_round(shell, line, CookClothes.SUIT.lightened(0.25), "smooth")
			_edge(shell, 0.328, 0.283, Vector2(0.026, 0.03), Color(0.36, 0.56, 0.81), "smooth")
			for side: float in [-1.0, 1.0]:
				var ear := Shapes.cylinder(hat, 0.1, 0.05, Vector3(side * 0.445, 0.0, -0.02), Color(0.93, 0.54, 0.31), "smooth")
				ear.rotation.z = PI / 2.0
				Shapes.cylinder(hat, 0.06, 0.02, Vector3(side * 0.475, 0.0, -0.02), CookClothes.SUIT, "smooth").rotation.z = PI / 2.0
			Shapes.rod(hat, Vector3(0.455, 0.05, -0.02), Vector3(0.47, 0.5, -0.06), 0.009, Color(0.36, 0.56, 0.81), "smooth")
			Shapes.sphere(hat, 0.032, 0.064, Vector3(0.471, 0.52, -0.061), Color(0.93, 0.54, 0.31), "smooth")
		"tricorn":
			var felt := Color(0.3, 0.22, 0.28)
			_round(hat, [Vector2(0, 0.42), Vector2(0.16, 0.415), Vector2(0.27, 0.37), Vector2(0.335, 0.26), Vector2(0.36, 0.13)], felt)
			_tricorn(hat, felt.lightened(0.05))
			var skull := Shapes.pivot(hat, Vector3(0, 0.27, 0.452))
			skull.rotation.x = -0.1
			Shapes.sphere(skull, 0.5, 1.0, Vector3(0, 0.014, 0), CookClothes.CREAM, "smooth").scale = Vector3(0.085, 0.075, 0.03)
			Shapes.rbox(skull, Vector3(0.046, 0.034, 0.022), Vector3(0, -0.028, 0), CookClothes.CREAM, 0.009, "smooth")
			for side: float in [-1.0, 1.0]:
				Shapes.sphere(skull, 0.5, 1.0, Vector3(side * 0.018, 0.012, 0.011), CookClothes.DARK).scale = Vector3(0.02, 0.022, 0.012)
				Shapes.rod(skull, Vector3(side * 0.07, -0.062, -0.004), Vector3(-side * 0.07, 0.0 - 0.018, -0.006), 0.009, CookClothes.CREAM, "smooth")
		"nightcap":
			var blue := Color(0.56, 0.7, 0.87)
			Shapes.part(hat, Shapes.loft("nightcap", [[Vector3(0, 0.12, 0), Vector3(0.362, 0, 0), Vector3(0, 0, 0.362)], [Vector3(0, 0.27, -0.005), Vector3(0.325, 0, 0), Vector3(0, 0, 0.325)],
				[Vector3(-0.03, 0.42, -0.03), Vector3(0.22, 0.05, 0), Vector3(0, 0, 0.23)], [Vector3(-0.15, 0.53, -0.07), Vector3(0.09, 0.11, 0), Vector3(0, 0, 0.145)],
				[Vector3(-0.31, 0.5, -0.1), Vector3(0.01, 0.085, 0), Vector3(0, 0, 0.085)], [Vector3(-0.42, 0.34, -0.11), Vector3(-0.055, 0.02, 0), Vector3(0, 0, 0.055)], [Vector3(-0.455, 0.14, -0.11), Vector3(-0.03, 0, 0), Vector3(0, 0, 0.03)]], 6, 32), Vector3.ZERO, blue, "fabric")
			_edge(hat, 0.37, 0.14, Vector2(0.026, 0.045), CookClothes.CREAM, "fabric")
			Shapes.sphere(hat, 0.066, 0.132, Vector3(-0.458, 0.1, -0.11), CookClothes.CREAM, "fleece")
		"antennae":
			var last := Vector3.ZERO
			for i in 21:
				var a := lerpf(-1.45, 1.45, i / 20.0)
				var at := Vector3(sin(a) * 0.4, cos(a) * 0.425, 0.02)
				if i > 0:
					Shapes.rod(hat, last, at, 0.017, CookClothes.DARK, "smooth")
				last = at
			for side: float in [-1.0, 1.0]:
				var from := Vector3(side * 0.13, 0.41, 0.02)
				for i in 10:
					var t := (i + 1) / 10.0
					var to := Vector3(side * (0.13 + 0.12 * t * t), 0.41 + 0.25 * sin(t * 1.75), 0.02 + 0.07 * t)
					Shapes.rod(hat, from, to, 0.011, CookClothes.DARK, "smooth")
					from = to
				Shapes.sphere(hat, 0.05, 0.1, from, CookClothes.YELLOW, "fleece")
		"chapka":
			var cloth := Color(0.86, 0.36, 0.32)
			_round(hat, [Vector2(0, 0.45), Vector2(0.14, 0.44), Vector2(0.27, 0.38), Vector2(0.34, 0.28), Vector2(0.365, 0.16), Vector2(0.36, 0.11)], cloth, "gingham")
			var fleece := Color(0.95, 0.88, 0.76)
			_edge(hat, 0.368, 0.17, Vector2(0.035, 0.075), fleece, "fleece")
			for side: float in [-1.0, 1.0]:  # over the ears
				var flap := Shapes.sphere(hat, 0.5, 1.0, Vector3(side * 0.365, -0.02, -0.02), fleece, "fleece")
				flap.scale = Vector3(0.085, 0.36, 0.25)
				flap.rotation.z = side * 0.08
			var front := Shapes.sphere(hat, 0.5, 1.0, Vector3(0, 0.235, 0.375), fleece, "fleece")
			front.scale = Vector3(0.4, 0.18, 0.09)
			front.rotation.x = -0.25


## A brim around the head. `shape`: how far it goes out, and how much lower, from the front (0) to the back (1).
static func _brim(hat: Node3D, key: String, r: float, y: float, shape: Callable, color: Color, surface: String) -> void:
	var rings := []
	for i in 65:
		var a := TAU * i / 64.0
		var it: Vector2 = shape.call(smoothstep(0.0, 1.0, (1.0 - cos(a)) / 2.0))
		var out := Vector3(sin(a), 0, cos(a))
		var half := (out * it.x + Vector3(0, it.y, 0)) / 2.0
		rings.append([out * r + Vector3(0, y, 0) + half, half, Vector3(0, 0.013, 0)])
	Shapes.part(hat, Shapes.loft(key, rings, 2, 20), Vector3.ZERO, color, surface)


## Its three sides are folded up, and edged with gold. A flat side is in front.
static func _tricorn(hat: Node3D, color: Color) -> void:
	var rings := []
	var edge := []
	for i in 97:
		var a := TAU * i / 96.0
		var corner := pow(absf(cos(1.5 * (a - PI))), 2.6)  # 1 at the corners: behind, and on both sides in front
		var out := Vector3(sin(a), 0, cos(a))
		var half := (out * lerpf(0.05, 0.25, corner) + Vector3(0, lerpf(0.24, 0.1, corner), 0)) / 2.0
		var from := out * 0.36 + Vector3(0, 0.13, 0)
		rings.append([from + half, half, half.cross(Vector3(cos(a), 0, -sin(a))).normalized() * 0.014])
		edge.append(from + half * 2.0)
	Shapes.part(hat, Shapes.loft("tricorn", rings, 2, 20), Vector3.ZERO, color, "fabric")
	for i in 96:
		Shapes.rod(hat, edge[i], edge[i + 1], 0.013, CookClothes.GOLD, "fabric")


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
