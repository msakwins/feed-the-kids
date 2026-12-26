extends "res://src/stations/cooker.gd"
## Cuts peeled potatoes into fries, grates peeled carrots and cheese, slices cucumbers and bread. At
## each stroke of the lever, one goes through the blades and drops in the tray.

const Dishes = preload("res://src/art/dishes.gd")

const STROKES := 10  # quick, as with a knife: slower, it sounds like tapping
const LEVER_UP := 0.45
const LEVER_DOWN := -0.25
const BLADES := 0.13  # their height above the worktop

var _lever: Node3D
var _low := 0.0
var _pusher: Node3D
var _whole := {}  # what goes in -> the one under the pusher


func _init() -> void:
	accent = Palette.MUSTARD
	recipes = {"peeled": "raw_fries", "peeled_carrots": "grated_carrots", "raw_cucumbers": "cucumbers", "baguettes": "bread", "cheese": "grated_cheese"}
	cook_time = 3.0
	load_text = "mettre dans la découpeuse"
	start_text = "couper"


func _output() -> Dictionary:
	return super().merged({"fresh": true} if what == "peeled" else {})


func _build() -> void:
	Fittings.worktop(self, Vector2(size.x, size.z), top)
	# The blades, in a frame on four legs.
	Shapes.frame(Shapes.pivot(self, Vector3(0, 0, 0.1)), Vector2(0.28, 0.28), top + BLADES, 0.04, 0.035, accent)
	for i in 4:
		var across := -0.075 + i * 0.05
		Shapes.rbox(self, Vector3(0.004, 0.025, 0.22), Vector3(across, top + BLADES + 0.02, 0.1), Palette.STEEL.lightened(0.4), 0.001)
		Shapes.rbox(self, Vector3(0.22, 0.025, 0.004), Vector3(0, top + BLADES + 0.02, 0.1 + across), Palette.STEEL.lightened(0.4), 0.001)
		Shapes.rbox(self, Vector3(0.03, BLADES, 0.03), Vector3(0.12 * (1 if i % 2 else -1), top + BLADES / 2.0, 0.1 + 0.12 * (1 if i < 2 else -1)), Palette.STEEL_DARK, 0.008)
	# Two posts at the back carry the lever.
	for x: float in [-0.1, 0.1]:
		Shapes.rbox(self, Vector3(0.035, 0.46, 0.035), Vector3(x, top + 0.24, 0.26), Palette.STEEL_DARK, 0.01)
		Shapes.rbox(self, Vector3(0.075, 0.016, 0.085), Vector3(x, top + 0.04, 0.26), Palette.STEEL, 0.006, "steel")  # its foot, bolted down
		for z: float in [0.232, 0.288]:
			Shapes.cylinder(self, 0.009, 0.012, Vector3(x + signf(x) * 0.026, top + 0.052, z), Palette.STEEL_DARK)
		Shapes.part(self, _spring(), Vector3(x, top + 0.27, 0.26), Palette.STEEL.lightened(0.3), "steel")
	_lever = Shapes.pivot(self, Vector3(0, top + 0.45, 0.26))
	Shapes.cylinder(_lever, 0.022, 0.26, Vector3.ZERO, Palette.STEEL).rotation.z = PI / 2.0
	Shapes.rbox(_lever, Vector3(0.04, 0.035, 0.46), Vector3(0, 0, -0.22), Palette.STEEL, 0.012)
	Shapes.rbox(_lever, Vector3(0.2, 0.05, 0.05), Vector3(0, 0, -0.45), accent, 0.022)
	for x: float in [-0.105, 0.105]:
		Shapes.sphere(_lever, 0.036, 0.072, Vector3(x, 0, -0.45), accent, "enamel")
		Shapes.cylinder(_lever, 0.034, 0.02, Vector3(x * 1.25, 0, 0), Palette.STEEL_DARK, "steel").rotation.z = PI / 2.0
	_pusher = Shapes.pivot(self, Vector3(0, 0, 0.1))
	Shapes.rbox(_pusher, Vector3(0.19, 0.04, 0.19), Vector3.ZERO, Palette.STEEL.lightened(0.1), 0.01)
	Shapes.cylinder(_pusher, 0.016, 0.14, Vector3(0, 0.08, 0), Palette.STEEL_DARK)
	for put: String in recipes:
		_whole[put] = Shapes.pivot(self, Vector3(0, top + BLADES + 0.035, 0.1))
	Food.potato(_whole.peeled, 0.075, Vector3(0, 0.06, 0), Food.POTATO_PEELED)
	Food.carrot(_whole.peeled_carrots, Vector3(0, 0.03, 0), Food.CARROT_PEELED, 0.17, false)
	Food.cucumber(_whole.raw_cucumbers, Vector3(0, 0.03, 0), 0.19)
	Dishes.baguette(_whole.baguettes, Vector3(0, 0.03, 0), 0.24)
	Food.sample(_whole.cheese, Vector3(0, 0.04, 0), "cheese").scale *= 0.85
	# The tray, sliding out from under the blades.
	var tray := Shapes.pivot(self, Vector3(0, top + 0.03, -0.07))
	Shapes.rbox(tray, Vector3(0.42, 0.01, 0.36), Vector3.ZERO, Palette.STEEL, 0.004)
	Shapes.frame(tray, Vector2(0.44, 0.38), 0.0, 0.014, 0.05, Palette.STEEL.lightened(0.15))
	for cut: Array in [["peeled", "fries", Food.FRIES_RAW, 60], ["peeled_carrots", "grated", Food.CARROT_PEELED, 260], ["raw_cucumbers", "cucumber", Food.CUCUMBER, 150], ["baguettes", "bread", Dishes.CRUMB, 42], ["cheese", "grated", Food.CHEESE_DONE.lerp(Food.CHEESE, 0.4), 260]]:
		var pile: Array[Node3D] = [Food.heap(tray, Vector3(0, 0.006, 0), cut[1], cut[2], cut[3], Vector2(0.4, 0.34), false, 60)]
		batches[cut[0]] = pile
	_control_band([-0.18, 0.18])
	_door(Vector2(0, -0.14), Vector2(size.x - 0.14, 0.34))
	_door_handle(Vector2(0, -0.14), Vector2(size.x - 0.14, 0.34), 0.18)
	_feet()
	_dress_body(top)


## The coils around a post.
func _spring() -> ArrayMesh:
	var coils := PackedVector2Array()
	for i in 25:
		coils.append(Vector2(0.034 if i % 2 == 0 else 0.026, 0.1 - i * 0.008))
	return Shapes.lathe(coils, 24)


## How many times the blade came down on this batch.
func strokes_done() -> int:
	return int(progress() * STROKES + 0.6)


func _process(delta: float) -> void:
	super(delta)
	# A stroke: down fast through the potato, back up more slowly.
	var stroke := fmod(progress() * STROKES, 1.0) if state == "cooking" else 1.0
	var down := smoothstep(0.1, 0.4, stroke) * (1.0 - smoothstep(0.55, 0.9, stroke))
	# Between two strokes it stays low enough for a small cook's hand.
	_low = move_toward(_low, 1.0 if state == "cooking" else 0.0, delta * 5.0)
	_lever.rotation.x = lerpf(lerpf(LEVER_UP, LEVER_DOWN, 0.5 * _low), LEVER_DOWN, down)
	_pusher.position.y = top + lerpf(0.34, BLADES + 0.055, down)
	for put: String in _whole:
		_whole[put].visible = put == what and (state == "loaded" or state == "cooking" and stroke < 0.42)
		_whole[put].scale = Vector3(1.0 + 0.15 * down, maxf(0.05, 1.0 - down), 1.0 + 0.15 * down)
	if units.is_empty():
		return
	if state == "cooking":  # each stroke adds its fries
		units[0].show_part((floorf(progress() * STROKES) + smoothstep(0.25, 0.5, stroke)) / STROKES)
	elif state in ["ready", "loaded"]:
		units[0].show_part(1.0 if state == "ready" else 0.0)


## One hand works the lever until it is all cut, the other holds the tray.
func _start_hands(now: Job) -> Array:
	if state != "cooking" and now.t > 0.3:
		return []
	return [[to_global(Vector3(0.2, top + 0.07, front + 0.1)), -global_basis.z, true], [_lever.to_global(Vector3(-0.04, 0, -0.46)), global_basis.x, false]]


func _spot(_now: Job) -> Vector3:
	return to_global(Vector3(0, top + 0.12, front + 0.12))


func is_poured(thing: String) -> bool:
	return thing != "cheese"


func lands(now: Job, item: HandView) -> Vector3:
	return _above(now, item, Vector3(0, top + BLADES + 0.12, 0.02)) if now.had != null and is_poured(item.what()) else to_global(Vector3(0, top + 0.06 + item.low() * item.scale.y, front + 0.16))
