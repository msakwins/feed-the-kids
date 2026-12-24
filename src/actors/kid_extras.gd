extends RefCounted
## The little things some kids wear or have on their head: glasses, a cap, earmuffs, flower clips, a gap
## between two front teeth. (The scarf goes with the clothes, see kid_clothes.gd.)

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const KidHair = preload("res://src/actors/kid_hair.gd")

const FRAME := Color(0.3, 0.45, 0.75)
const RED := Color(0.89, 0.36, 0.33)
const PINK := Color(0.93, 0.44, 0.6)

## Not everybody has something.
const ALL := ["", "glasses", "", "scarf", "clips", "", "cap", "", "muffs", "", "teeth"]
## What only goes with some hair, or not with some clothes.
const HAIR := {
	"clips": ["bob", "long", "braids", "two_buns", "bun", "ponytail"],
	"muffs": ["bob", "long", "short", "bowl", "crop"],
}
const NO_SCARF := ["hoodie", "raincoat"]


## What this kid has, "" when it does not go with the rest.
static func pick(kid_id: int, style: String, outfit: String, character: String) -> String:
	var extra: String = ALL[kid_id % ALL.size()]
	if extra in HAIR and not style in HAIR[extra]:
		return ""
	if extra == "scarf" and (outfit in NO_SCARF or character != ""):
		return ""
	return extra


static func add(skull: Node3D, extra: String, mouth: float) -> void:
	match extra:
		"glasses":
			_add_glasses(skull)
		"cap":
			_add_cap(skull)
		"muffs":
			_add_muffs(skull)
		"clips":
			_add_clips(skull)
		"teeth":
			for x: float in [-0.012, 0.012]:
				Shapes.rbox(skull, Vector3(0.02, 0.024, 0.01), Vector3(x, mouth - 0.016, 0.31), Palette.COTTON, 0.005)


static func _add_glasses(skull: Node3D) -> void:
	for x: float in [-1.0, 1.0]:
		var lens := Shapes.ring(skull, 0.058, 0.074, Vector3(x * 0.112, 0.002, 0.327), FRAME)
		lens.rotation.x = PI / 2.0
		Shapes.rod(skull, Vector3(x * 0.182, 0.01, 0.318), Vector3(x * 0.3, 0.005, 0.19), 0.0075, FRAME)
		Shapes.rod(skull, Vector3(x * 0.3, 0.005, 0.19), Vector3(x * 0.342, 0.0, 0.03), 0.0075, FRAME)
	Shapes.rod(skull, Vector3(-0.042, 0.01, 0.336), Vector3(0.042, 0.01, 0.336), 0.0075, FRAME)


static func _add_cap(skull: Node3D) -> void:
	var hat := Shapes.pivot(skull)
	hat.rotation.x = -KidHair.HAT_TILT
	var dome := PackedVector2Array()
	for i in 13:
		var a := PI / 2.0 * i / 12.0
		dome.append(Vector2(0.372 * sin(a), 0.13 + 0.29 * cos(a)))
	Shapes.part(hat, Shapes.lathe(dome), Vector3.ZERO, RED, "fabric")
	Shapes.ring(hat, 0.345, 0.378, Vector3(0, 0.13, 0), RED.darkened(0.12), "fabric")
	Shapes.sphere(hat, 0.03, 0.03, Vector3(0, 0.42, 0), RED.darkened(0.12), "fabric")
	var peak := Shapes.sphere(hat, 0.25, 0.05, Vector3(0, 0.125, 0.33), RED.darkened(0.12), "fabric")
	peak.scale = Vector3(1.0, 1.0, 0.85)
	peak.rotation.x = 0.12


static func _add_muffs(skull: Node3D) -> void:
	var last := Vector3.ZERO
	for i in 33:
		var a := PI * (i / 32.0)
		var at := Vector3(cos(a) * 0.4, sin(a) * 0.4, 0.0)
		if i > 0:
			Shapes.rod(skull, last, at, 0.016, PINK)
		last = at
	for side: float in [-1.0, 1.0]:
		Shapes.sphere(skull, 0.085, 0.17, Vector3(side * 0.385, -0.01, 0.0), Color(0.95, 0.62, 0.68), "fleece").scale.x = 0.7


static func _add_clips(skull: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		for i in 5:
			var a := i * TAU / 5.0
			Shapes.sphere(skull, 0.02, 0.036, Vector3(side * 0.24 + cos(a) * 0.024, 0.2 + sin(a) * 0.024, 0.262), [Palette.YELLOW, PINK][int(side > 0)])
		Shapes.sphere(skull, 0.013, 0.026, Vector3(side * 0.24, 0.2, 0.278), Palette.COTTON)
