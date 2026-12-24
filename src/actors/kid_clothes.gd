extends RefCounted
## What canteen kids wear: twelve outfits, on the body, the arms and the legs that kid_body.gd gives.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")

const LEG := 0.44

## The shirt and its cloth, the shoes, trousers or tights (bare legs without), and how wide it flares.
const WEAR := {
	"jumper": {"shirt": Color(0.42, 0.72, 0.9), "surface": "knit", "shoes": Color(0.9, 0.36, 0.29)},
	"overalls": {"shirt": Color(0.96, 0.78, 0.36), "surface": "knit", "shoes": Color(0.95, 0.94, 0.9), "trousers": Palette.DENIM},
	"hoodie": {"shirt": Color(0.66, 0.56, 0.87), "surface": "fleece", "shoes": Color(0.32, 0.74, 0.57), "trousers": Color(0.36, 0.41, 0.56)},
	"smock": {"shirt": Color(0.62, 0.77, 0.94), "surface": "gingham", "shoes": Color(0.35, 0.34, 0.46), "flare": 0.04},
	"football": {"shirt": Color(0.24, 0.46, 0.83), "surface": "knit", "shoes": Color(0.95, 0.94, 0.9)},
	"raincoat": {"shirt": Color(0.98, 0.79, 0.27), "surface": "smooth", "shoes": Color(0.3, 0.6, 0.45), "trousers": Palette.DENIM, "flare": 0.05},
	"dress": {"shirt": Color(0.94, 0.5, 0.42), "surface": "knit", "shoes": Color(0.95, 0.94, 0.9), "tights": Palette.COTTON, "flare": 0.075},
	"tracksuit": {"shirt": Color(0.25, 0.63, 0.55), "surface": "fleece", "shoes": Color(0.95, 0.94, 0.9), "trousers": Color(0.25, 0.63, 0.55)},
	"checked": {"shirt": Color(0.89, 0.36, 0.33), "surface": "gingham", "shoes": Color(0.55, 0.36, 0.24), "trousers": Color(0.27, 0.38, 0.55)},
	"winter": {"shirt": Color(0.86, 0.34, 0.33), "surface": "knit", "shoes": Color(0.55, 0.36, 0.24), "trousers": Color(0.55, 0.42, 0.32)},
	"pinafore": {"shirt": Color(0.97, 0.94, 0.88), "surface": "fabric", "shoes": Color(0.3, 0.3, 0.42), "tights": Color(0.86, 0.34, 0.33)},
	"vest": {"shirt": Color(0.93, 0.9, 0.84), "surface": "knit", "shoes": Color(0.9, 0.36, 0.29), "trousers": Color(0.36, 0.41, 0.56)},
}
const SHORT_SLEEVES := ["football", "dress"]
const WOOL := Color(0.93, 0.68, 0.3)  # the scarf

var _outfit := ""
var _wear := {}
var _shirt: Color
var _skin: Color
var _torso: Node3D


func _init(outfit: String, skin: Color) -> void:
	_outfit = outfit
	_wear = WEAR[outfit]
	_shirt = _wear.shirt
	_skin = skin


## The socks, or trousers, and a shoe with a white sole.
func dress_leg(hip: Node3D) -> void:
	var shoes: Color = _wear.shoes
	if _wear.has("trousers"):
		var cloth: Color = _wear.trousers
		Shapes.cylinder(hip, 0.036, LEG - 0.05, Vector3(0, -(LEG - 0.05) / 2.0, 0), cloth, "denim")
		Shapes.cylinder(hip, 0.041, 0.035, Vector3(0, -LEG + 0.065, 0), cloth.lightened(0.18), "denim")
	elif _wear.has("tights"):
		Shapes.cylinder(hip, 0.033, LEG, Vector3(0, -LEG / 2.0, 0), _wear.tights, "knit")
	else:
		var sock := 0.2 if _outfit == "football" else 0.09
		Shapes.cylinder(hip, 0.03, LEG, Vector3(0, -LEG / 2.0, 0), _skin)
		Shapes.cylinder(hip, 0.034, sock, Vector3(0, -LEG + 0.025 + sock / 2.0, 0), Palette.COTTON, "knit")
		Shapes.cylinder(hip, 0.036, 0.014, Vector3(0, -LEG + 0.008 + sock, 0), _shirt if _outfit == "football" else shoes)
	match _outfit:
		"tracksuit":
			_add_stripes(hip, LEG - 0.08, -0.2)
		"raincoat":  # rain boots
			Shapes.cylinder(hip, 0.05, 0.15, Vector3(0, -LEG + 0.09, 0), shoes)
			Shapes.cylinder(hip, 0.054, 0.018, Vector3(0, -LEG + 0.162, 0), shoes.lightened(0.25))
	var shoe := Shapes.sphere(hip, 0.055, 0.08, Vector3(0, -LEG + 0.003, 0.025), shoes, "fabric")
	shoe.scale.z = 1.35
	Shapes.rbox(hip, Vector3(0.1, 0.018, 0.145), Vector3(0, -LEG - 0.028, 0.025), Palette.COTTON, 0.009)
	Shapes.sphere(hip, 0.042, 0.05, Vector3(0, -LEG - 0.006, 0.072), Palette.COTTON, "fabric")
	for i in 2:
		Shapes.rbox(hip, Vector3(0.05, 0.007, 0.01), Vector3(0, -LEG + 0.035 - i * 0.012, 0.055 + i * 0.018), Palette.COTTON, 0.003)


## Sleeve, cuff and a round hand.
func dress_arm(shoulder: Node3D) -> void:
	if _outfit in SHORT_SLEEVES:
		Shapes.sphere(shoulder, 0.05, 0.09, Vector3(0, -0.01, 0), _shirt, _wear.surface)
		Shapes.cylinder(shoulder, 0.047, 0.08, Vector3(0, -0.055, 0), _shirt, _wear.surface)
		Shapes.cylinder(shoulder, 0.049, 0.016, Vector3(0, -0.092, 0), Palette.COTTON, "knit")
		Shapes.cylinder(shoulder, 0.031, 0.16, Vector3(0, -0.17, 0), _skin)
	else:
		Shapes.sphere(shoulder, 0.043, 0.08, Vector3(0, -0.005, 0), _shirt, _wear.surface)
		Shapes.cylinder(shoulder, 0.037, 0.22, Vector3(0, -0.11, 0), _shirt, _wear.surface)
		Shapes.cylinder(shoulder, 0.041, 0.03, Vector3(0, -0.222, 0), Palette.COTTON if _outfit in ["smock", "pinafore"] else _shirt.darkened(0.14), "knit")
	if _outfit == "tracksuit":
		_add_stripes(shoulder, 0.2, -0.11)
	Shapes.sphere(shoulder, 0.042, 0.084, Vector3(0, -0.268, 0), _skin)


## Down both sides, so that left and right are the same piece.
func _add_stripes(limb: Node3D, length: float, y: float) -> void:
	for x: float in [-0.037, 0.037]:
		Shapes.rbox(limb, Vector3(0.008, length, 0.016), Vector3(x, y, 0), Palette.COTTON, 0.003)


func dress_torso(torso: Node3D, scarf: bool) -> void:
	_torso = torso
	var flare: float = _wear.get("flare", 0.0)
	var shape := Shapes.lathe(PackedVector2Array([Vector2(0, 0.64), Vector2(0.11, 0.635), Vector2(0.155, 0.6), Vector2(0.17, 0.5),
		Vector2(0.17 + flare * 0.7, 0.38), Vector2(0.165 + flare, 0.3), Vector2(0.11 + flare, 0.27), Vector2(0, 0.268)]))
	_cloth(Shapes.part(_torso, shape, Vector3.ZERO, _shirt, _wear.surface))
	call("_dress_" + _outfit)
	if scarf:
		_add_scarf()


## Bodies are a little flatter front to back.
func _cloth(piece: MeshInstance3D) -> MeshInstance3D:
	piece.scale.z = 0.85
	return piece


## A band of cloth around the body: a stripe, a hem, a collar.
func band(y: float, radius: float, height: float, color: Color, surface: String) -> void:
	_cloth(Shapes.cylinder(_torso, radius, height, Vector3(0, y, 0), color, surface))


func _button(at: Vector3, color := Palette.COTTON) -> void:
	Shapes.sphere(_torso, 0.012, 0.012, at, color)


func _dress_jumper() -> void:
	for y: float in [0.4, 0.475, 0.55]:
		band(y, 0.173, 0.032, Palette.COTTON, "knit")
	band(0.63, 0.1, 0.035, _shirt.darkened(0.15), "knit")
	# Denim shorts with a hem, and a stitched pocket.
	band(0.3, 0.172, 0.075, Palette.DENIM, "denim")
	for x: float in [-0.065, 0.065]:
		Shapes.cylinder(_torso, 0.058, 0.09, Vector3(x, 0.26, 0), Palette.DENIM, "denim")
		Shapes.cylinder(_torso, 0.061, 0.018, Vector3(x, 0.218, 0), Palette.DENIM.lightened(0.2), "denim")


func _dress_overalls() -> void:
	var seam := Color(0.95, 0.72, 0.38)
	_cloth(Shapes.part(_torso, Shapes.lathe(PackedVector2Array([Vector2(0, 0.46), Vector2(0.176, 0.46), Vector2(0.178, 0.38),
		Vector2(0.168, 0.3), Vector2(0.112, 0.264), Vector2(0, 0.26)])), Vector3.ZERO, Palette.DENIM, "denim"))
	Shapes.rbox(_torso, Vector3(0.17, 0.13, 0.03), Vector3(0, 0.51, 0.137), Palette.DENIM, 0.012, "denim")
	Shapes.rbox(_torso, Vector3(0.09, 0.07, 0.012), Vector3(0, 0.505, 0.155), Palette.DENIM.lightened(0.12), 0.006, "denim")
	Shapes.rbox(_torso, Vector3(0.09, 0.005, 0.004), Vector3(0, 0.528, 0.162), seam, 0.002)  # stitches
	Shapes.rbox(_torso, Vector3(0.16, 0.005, 0.004), Vector3(0, 0.562, 0.152), seam, 0.002)
	for x: float in [-0.065, 0.065]:
		Shapes.rbox(_torso, Vector3(0.032, 0.12, 0.02), Vector3(x, 0.59, 0.122), Palette.DENIM, 0.008, "denim").rotation.x = -0.35
		_button(Vector3(x, 0.55, 0.156), seam)
		Shapes.rbox(_torso, Vector3(0.07, 0.06, 0.01), Vector3(x * 1.4, 0.38, 0.142), Palette.DENIM.lightened(0.12), 0.005, "denim").rotation.y = x * 5.0
	band(0.63, 0.1, 0.035, _shirt.darkened(0.12), "knit")


func _dress_hoodie() -> void:
	var darker := _shirt.darkened(0.14)
	band(0.29, 0.172, 0.045, darker, "knit")  # ribbed hem
	Shapes.rbox(_torso, Vector3(0.17, 0.085, 0.03), Vector3(0, 0.375, 0.138), darker, 0.014, "fleece")
	Shapes.rbox(_torso, Vector3(0.12, 0.006, 0.006), Vector3(0, 0.41, 0.153), _shirt.lightened(0.2), 0.003)
	Shapes.sphere(_torso, 0.13, 0.13, Vector3(0, 0.6, -0.115), darker, "fleece")
	Shapes.ring(_torso, 0.085, 0.14, Vector3(0, 0.62, 0), darker, "fleece").rotation.x = 0.12
	for x: float in [-0.035, 0.035]:
		Shapes.rbox(_torso, Vector3(0.01, 0.09, 0.01), Vector3(x, 0.545, 0.15), Palette.COTTON, 0.004)
		Shapes.sphere(_torso, 0.01, 0.02, Vector3(x, 0.497, 0.152), Palette.COTTON)
	# A star on the chest.
	for i in 5:
		var ray := Shapes.rbox(_torso, Vector3(0.018, 0.05, 0.006), Vector3(0, 0.475, 0.148), Palette.YELLOW, 0.003)
		ray.rotation.z = i * TAU / 5.0
		ray.position += Vector3(-sin(ray.rotation.z), cos(ray.rotation.z), 0) * 0.014


func _dress_smock() -> void:
	for x: float in [-0.055, 0.055]:  # a round white collar
		var collar := Shapes.sphere(_torso, 0.065, 0.025, Vector3(x, 0.625, 0.095), Palette.COTTON, "fabric")
		collar.rotation = Vector3(0.5, 0, -signf(x) * 0.4)
	for y: float in [0.34, 0.42, 0.5]:
		_button(Vector3(0, y, 0.152 + (0.5 - y) * 0.17))
	for x: float in [-0.095, 0.095]:
		Shapes.rbox(_torso, Vector3(0.075, 0.065, 0.012), Vector3(x, 0.375, 0.14), _shirt.lightened(0.25), 0.006, "fabric").rotation.y = x * 5.5
	band(0.285, 0.205, 0.02, Palette.COTTON, "fabric")


func _dress_football() -> void:
	band(0.63, 0.1, 0.03, Palette.COTTON, "knit")
	band(0.3, 0.174, 0.08, Palette.COTTON, "fabric")
	for x: float in [-0.065, 0.065]:
		Shapes.cylinder(_torso, 0.062, 0.1, Vector3(x, 0.25, 0), Palette.COTTON, "fabric")
	for bit: Array in [[0.016, 0.1, -0.045, 0.48], [0.016, 0.1, 0.01, 0.48], [0.016, 0.1, 0.045, 0.48], [0.05, 0.016, 0.0275, 0.522], [0.05, 0.016, 0.0275, 0.438]]:  # number 10
		Shapes.rbox(_torso, Vector3(bit[0], bit[1], 0.01), Vector3(bit[2], bit[3], 0.146), Palette.COTTON, 0.004)


func _dress_raincoat() -> void:
	var dark := _shirt.darkened(0.1)
	Shapes.sphere(_torso, 0.13, 0.13, Vector3(0, 0.6, -0.115), dark, "smooth")
	Shapes.ring(_torso, 0.085, 0.14, Vector3(0, 0.62, 0), dark, "smooth").rotation.x = 0.12
	Shapes.rbox(_torso, Vector3(0.035, 0.31, 0.012), Vector3(0, 0.44, 0.152), dark, 0.005, "smooth").rotation.x = -0.05
	for y: float in [0.34, 0.43, 0.52]:
		_button(Vector3(0, y, 0.165), Color(0.24, 0.42, 0.68))
	for x: float in [-0.1, 0.1]:
		Shapes.rbox(_torso, Vector3(0.075, 0.028, 0.014), Vector3(x, 0.385, 0.147), dark, 0.006, "smooth").rotation.y = x * 5.5


func _dress_dress() -> void:
	for y: float in [0.295, 0.33]:
		band(y, 0.228 - (y - 0.295) * 0.9, 0.012, Palette.COTTON, "knit")
	for x: float in [-0.055, 0.055]:
		Shapes.sphere(_torso, 0.065, 0.025, Vector3(x, 0.625, 0.095), Palette.COTTON, "fabric").rotation = Vector3(0.5, 0, -signf(x) * 0.4)
	for x: float in [-0.022, 0.022]:
		Shapes.sphere(_torso, 0.03, 0.056, Vector3(x, 0.52, 0.148), Palette.COTTON, "knit").scale.z = 0.35
	Shapes.sphere(_torso, 0.036, 0.05, Vector3(0, 0.495, 0.148), Palette.COTTON, "knit").scale.z = 0.3


func _dress_tracksuit() -> void:
	band(0.285, 0.172, 0.035, _shirt.darkened(0.15), "knit")
	band(0.63, 0.105, 0.05, _shirt.darkened(0.12), "knit")
	band(0.52, 0.171, 0.03, Palette.COTTON, "fleece")
	Shapes.rbox(_torso, Vector3(0.012, 0.32, 0.01), Vector3(0, 0.45, 0.147), Palette.COTTON, 0.004)
	Shapes.rbox(_torso, Vector3(0.018, 0.03, 0.012), Vector3(0, 0.58, 0.15), Palette.YELLOW, 0.005)


func _dress_checked() -> void:
	Shapes.rbox(_torso, Vector3(0.12, 0.31, 0.03), Vector3(0, 0.45, 0.133), Palette.COTTON, 0.012, "fabric")
	for x: float in [-0.068, 0.068]:
		Shapes.rbox(_torso, Vector3(0.024, 0.33, 0.036), Vector3(x, 0.445, 0.137), _shirt.darkened(0.1), 0.01, "gingham")
		Shapes.rbox(_torso, Vector3(0.075, 0.03, 0.05), Vector3(x * 0.8, 0.625, 0.09), _shirt.darkened(0.12), 0.01, "gingham").rotation = Vector3(0.4, 0, -signf(x) * 0.5)


func _dress_winter() -> void:
	band(0.29, 0.172, 0.04, _shirt.darkened(0.15), "knit")
	band(0.63, 0.115, 0.06, _shirt.darkened(0.12), "knit")
	for y: float in [0.42, 0.53]:
		band(y, 0.173, 0.012, Palette.COTTON, "knit")
	for i in 14:
		var a := i * TAU / 14.0
		var bit := Shapes.rbox(_torso, Vector3(0.03, 0.03, 0.01), Vector3(sin(a) * 0.172, 0.475, cos(a) * 0.147), Palette.COTTON, 0.003, "knit")
		bit.rotation = Vector3(0, a, PI / 4.0)


func _dress_pinafore() -> void:
	var navy := Color(0.27, 0.36, 0.6)
	_cloth(Shapes.part(_torso, Shapes.lathe(PackedVector2Array([Vector2(0, 0.45), Vector2(0.176, 0.45), Vector2(0.182, 0.4), Vector2(0.215, 0.3), Vector2(0.225, 0.262), Vector2(0.16, 0.25), Vector2(0, 0.25)])), Vector3.ZERO, navy, "fabric"))
	Shapes.rbox(_torso, Vector3(0.16, 0.12, 0.03), Vector3(0, 0.5, 0.137), navy, 0.014, "fabric")
	for x: float in [-0.065, 0.065]:
		Shapes.rbox(_torso, Vector3(0.034, 0.12, 0.02), Vector3(x, 0.59, 0.122), navy, 0.008, "fabric").rotation.x = -0.35
		_button(Vector3(x * 0.95, 0.545, 0.156), Palette.YELLOW)
		Shapes.sphere(_torso, 0.055, 0.025, Vector3(x * 0.85, 0.635, 0.08), Palette.COTTON, "fabric").rotation = Vector3(0.5, 0, -signf(x) * 0.4)
	Shapes.rbox(_torso, Vector3(0.09, 0.06, 0.012), Vector3(0, 0.37, 0.172), navy.lightened(0.12), 0.006, "fabric").rotation.x = -0.25


func _dress_vest() -> void:
	var orange := Color(0.95, 0.56, 0.3)
	for i in 5:
		var one := Shapes.ring(_torso, 0.115, 0.2 - 0.003 * i, Vector3(0, 0.325 + i * 0.062, 0), orange, "fabric")
		one.scale = Vector3(1, 0.95, 0.87)
	band(0.625, 0.112, 0.06, orange.darkened(0.1), "smooth")
	Shapes.rbox(_torso, Vector3(0.016, 0.3, 0.012), Vector3(0, 0.45, 0.172), Palette.COTTON, 0.005)


func _add_scarf() -> void:
	Shapes.ring(_torso, 0.09, 0.165, Vector3(0, 0.625, 0.01), WOOL, "knit")
	Shapes.rbox(_torso, Vector3(0.07, 0.17, 0.03), Vector3(0.07, 0.52, 0.16), WOOL, 0.012, "knit").rotation = Vector3(-0.08, 0, 0.12)
	for i in 2:
		Shapes.rbox(_torso, Vector3(0.071, 0.014, 0.032), Vector3(0.074 + i * 0.004, 0.485 - i * 0.03, 0.163), Palette.COTTON, 0.005, "knit").rotation = Vector3(-0.08, 0, 0.12)
