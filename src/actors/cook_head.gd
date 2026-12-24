extends RefCounted
## A cook's head: a plain round face like the kids', their hairstyles, and a hat.
## It faces +z, around the middle of the skull.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const KidHair = preload("res://src/actors/kid_hair.gd")
const WitchHat = preload("res://src/art/witch_hat.gd")
const CookLook = preload("res://src/game/cook_look.gd")
const CookFace = preload("res://src/actors/cook_face.gd")
const CookHats = preload("res://src/actors/cook_hats.gd")

const CLOTH := Palette.COTTON
const SMILE := Color(0.55, 0.2, 0.22)
const HAT_TILT := KidHair.COOK_TILT


## Returns the hat, which moves a little on its own.
static func build(skull: Node3D, look: Dictionary) -> Node3D:
	var skin := CookLook.skin(look)
	var hair := CookLook.hair(look)
	var color := CookLook.color(look)
	var style: String = CookLook.HAIRS[look.hair]
	var hat_kind: String = "witch" if look.get("witch", false) else CookLook.HATS[look.hat]
	Shapes.sphere(skull, 0.33, 0.66, Vector3.ZERO, skin, "face")
	for x: float in [-1.0, 1.0]:
		Shapes.sphere(skull, 0.031, 0.06, Vector3(x * 0.11, 0, 0.305), Palette.INK)
		Shapes.sphere(skull, 0.5, 1.0, Vector3(x * 0.115, 0.083, 0.303), hair.darkened(0.3)).scale = Vector3(0.075, 0.02, 0.02)
		if style != "bob":  # which hides the ears
			Shapes.sphere(skull, 0.055, 0.11, Vector3(x * 0.325, -0.02, 0.01), skin).scale = Vector3(0.6, 1, 0.8)
	Shapes.sphere(skull, 0.03, 0.042, Vector3(0, -0.05, 0.326), skin.darkened(0.08))
	var smile := []
	for i in 7:
		var u := (i - 3) / 3.0
		var thick := 0.0075 * sqrt(1.0 - pow(u * 0.94, 2.0)) + 0.0015
		smile.append([Vector3(u * 0.04, u * u * 0.014, -u * u * 0.004), Vector3(0, thick, 0), Vector3(0, 0, thick)])
	Shapes.part(skull, Shapes.loft("smile", smile, 4, 10), Vector3(0, -0.124, 0.308), SMILE, "smooth")
	CookFace.build(skull, CookLook.FACES[look.get("face", 0)], hair)
	var is_bare: bool = hat_kind == "none" or hat_kind in CookHats.OPEN
	Shapes.part(skull, KidHair.mesh(style if is_bare else "under_hat_" + style), Vector3.ZERO, hair, "hair")
	if style == "bun":
		if is_bare:
			Shapes.ring(skull, 0.06, 0.12, Vector3(0, 0.35, -0.05), color, "fabric")
		else:
			Shapes.ring(skull, 0.05, 0.1, KidHair.BUN_BELOW_HAT + Vector3(0, 0.016, 0.05), color, "fabric").rotation.x = PI / 2.0 - 0.3
	elif style == "braids":
		for x: float in [-1.0, 1.0]:
			Shapes.sphere(skull, 0.05, 0.08, (KidHair.TAIL if is_bare else KidHair.TAIL_BELOW_HAT) * Vector3(x, 1, 1) + Vector3(x * 0.017, -0.005, 0), color, "fabric")
	var hat := Shapes.pivot(skull)
	var worn := Shapes.pivot(hat)
	worn.rotation.x = -HAT_TILT
	match hat_kind:
		"toque":
			toque(worn, color)
		"cap":
			_cap(worn, color)
		"scarf":
			_scarf(worn, color, style)
		"visor":
			_visor(worn, color)
		"witch":
			WitchHat.build(worn)
		"holly":
			toque(worn, CookHats.RED)
	if hat_kind in CookHats.KINDS:
		CookHats.build(worn, hat_kind, color)
	return hat


## The tall one, puffed out in pleats.
static func toque(hat: Node3D, color: Color) -> void:
	_folded(hat, [Vector3(0, 0.71, 0), Vector3(0.12, 0.705, 0.3), Vector3(0.26, 0.68, 0.8), Vector3(0.37, 0.62, 1), Vector3(0.425, 0.54, 1), Vector3(0.42, 0.46, 1),
		Vector3(0.375, 0.38, 0.9), Vector3(0.352, 0.33, 0.3), Vector3(0.35, 0.31, 0)], 13, 0.075, CLOTH)
	_round(hat, [Vector2(0.33, 0.33), Vector2(0.352, 0.325), Vector2(0.366, 0.29), Vector2(0.374, 0.2), Vector2(0.38, 0.125), Vector2(0.368, 0.112), Vector2(0.34, 0.12)], CLOTH)
	_hem(hat, color)


## The low one of canteen cooks.
static func _cap(hat: Node3D, color: Color) -> void:
	_round(hat, [Vector2(0, 0.372), Vector2(0.1, 0.372), Vector2(0.22, 0.366), Vector2(0.3, 0.352), Vector2(0.336, 0.325), Vector2(0.352, 0.28), Vector2(0.368, 0.2),
		Vector2(0.378, 0.125), Vector2(0.366, 0.112), Vector2(0.34, 0.12)], CLOTH)
	_hem(hat, color)


static func _hem(hat: Node3D, color: Color) -> void:
	_round(hat, [Vector2(0.36, 0.19), Vector2(0.382, 0.185), Vector2(0.39, 0.155), Vector2(0.389, 0.12), Vector2(0.375, 0.104), Vector2(0.34, 0.102), Vector2(0.3, 0.102)], color)


## Tied behind the head; beside a bun, and over curls.
static func _scarf(hat: Node3D, color: Color, hair: String) -> void:
	_folded(hat, [Vector3(0, 0.425, 0), Vector3(0.1, 0.42, 0), Vector3(0.2, 0.39, 0.3), Vector3(0.29, 0.325, 0.6), Vector3(0.35, 0.23, 0.9), Vector3(0.378, 0.13, 1),
		Vector3(0.366, 0.1, 1), Vector3(0.34, 0.102, 0), Vector3(0.3, 0.102, 0)], 9, 0.022, color)
	_round(hat, [Vector2(0.36, 0.175), Vector2(0.386, 0.17), Vector2(0.394, 0.14), Vector2(0.39, 0.108), Vector2(0.36, 0.1)], color.darkened(0.08))
	var knot := Shapes.pivot(hat)
	knot.rotation.y = 0.85 if hair == "bun" else 0.0
	var out := 0.075 if hair == "curls" else 0.03 if hair == "bob" else 0.0
	Shapes.sphere(knot, 0.5, 1.0, Vector3(0, 0.13, -0.4), color.darkened(0.08), "fabric").scale = Vector3(0.1, 0.085, 0.07)
	for x: float in [-1.0, 1.0]:
		var end := Shapes.sphere(knot, 0.5, 1.0, Vector3(x * 0.07, 0.03, -0.42 - out), color, "fabric")
		end.scale = Vector3(0.095, 0.21, 0.035)
		end.rotation = Vector3(0.15 + out * 4.0, 0, x * 0.5)


## A cap with a peak.
static func _visor(hat: Node3D, color: Color) -> void:
	_folded(hat, [Vector3(0, 0.43, 0), Vector3(0.1, 0.424, 0.5), Vector3(0.21, 0.395, 1), Vector3(0.3, 0.33, 1), Vector3(0.352, 0.24, 1), Vector3(0.376, 0.13, 0.6),
		Vector3(0.366, 0.104, 0), Vector3(0.34, 0.102, 0), Vector3(0.3, 0.102, 0)], 6, 0.022, color)
	Shapes.sphere(hat, 0.03, 0.035, Vector3(0, 0.43, 0), color.darkened(0.15))
	var peak := Shapes.sphere(hat, 0.5, 1.0, Vector3(0, 0.135, 0.37), color.darkened(0.14), "fabric")
	peak.scale = Vector3(0.5, 0.045, 0.36)
	peak.rotation.x = 0.28


static func _round(parent: Node3D, line: Array, color: Color) -> void:
	Shapes.part(parent, Shapes.lathe(PackedVector2Array(line), 64), Vector3.ZERO, color, "fabric")


static func _folded(parent: Node3D, line: Array, folds: int, deep: float, color: Color) -> void:
	Shapes.part(parent, Shapes.folded(line, folds, deep), Vector3.ZERO, color, "fabric")
