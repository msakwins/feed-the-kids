extends "res://src/stations/station.gd"
## The water cooler in the dining hall. Kids fill the carafe of their table and
## sometimes spill at their feet; cooks aim at the puddle to mop it up, and at the cooler to change the jug. `count` = glasses left.

const WET := 0.3  # how far from the middle of a puddle
const CREAM := Color(0.94, 0.88, 0.77)
const IVORY := Color(0.94, 0.9, 0.82)
const BLUE := Color(0.3, 0.53, 0.8)
const GLASS := Color(0.78, 0.92, 1.0, 0.34)
const WATER := Color(0.36, 0.66, 0.95, 0.62)
const BUBBLES := [Vector3(0.02, 0.1, 0.11), Vector3(-0.03, 0.16, 0.11), Vector3(0.05, 0.22, 0.1), Vector3(-0.06, 0.26, 0.09)]  # from the bottom of the water
const WATER_HIGH := 0.3

var puddles := 0
var aimed := ""  # what this game's cook looks at: "puddle", or the cooler

var _water: MeshInstance3D
var _bubbles: Array[MeshInstance3D] = []
var _puddle_views: Array[StaticBody3D] = []


func reset() -> void:
	super()
	count = Config.FOUNTAIN_MAX
	puddles = 0
	refresh()


## A kid fills a carafe. Returns how many glasses went in.
func pour() -> int:
	var glasses := mini(count, Config.CARAFE)
	if glasses == 0:
		return 0
	count -= glasses
	if puddles < Config.PUDDLES_MAX and randf() < Config.SPILL_CHANCE:
		puddles += 1
	refresh()
	return glasses


## Is there water on the floor here?
func is_wet(at: Vector3) -> bool:
	for i in puddles:
		var puddle := _puddle_views[i].global_position
		if Vector2(puddle.x - at.x, puddle.z - at.z).length() < WET:
			return true
	return false


func last_puddle() -> Vector3:
	return _puddle_views[puddles - 1].global_position


func mop() -> void:
	puddles -= 1
	_uses += 1
	refresh()


func snapshot() -> Array:
	return super() + [puddles]


func apply_snapshot(data: Array) -> void:
	super(data)
	puddles = data[4]


func look_in(_eye: Vector3, _way: Vector3, _hand) -> String:
	aimed = ""
	return aimed


func look_at_puddle() -> String:
	aimed = "puddle"
	return aimed


func outlined() -> Array:
	return _puddle_views.filter(func(view): return view.visible) if aimed == "puddle" else super()


func prompt(hand) -> String:
	if hand != null:
		return ""
	if aimed == "puddle":
		return "E : éponger la flaque"
	return "E : changer la bonbonne" if count < Config.FOUNTAIN_MAX else ""


func _use(_peer: int, hand) -> void:
	if hand != null:
		return
	if asked == "puddle":
		if puddles > 0:
			mop()
	elif count < Config.FOUNTAIN_MAX:
		count = Config.FOUNTAIN_MAX


## A cabinet with a hollow for the carafe, two taps over a grille, and a ribbed jug upside down on top.
func _build() -> void:
	var body := Shapes.pivot(self, Vector3(0, -size.y / 2.0, 0))
	body.rotation.y = PI  # below, the front is +z
	Shapes.rbox(body, Vector3(0.42, 1.08, 0.2), Vector3(0, 0.6, -0.11), CREAM, 0.035, "enamel")
	Shapes.rbox(body, Vector3(0.42, 0.7, 0.4), Vector3(0, 0.41, 0), CREAM, 0.045, "enamel")
	Shapes.rbox(body, Vector3(0.42, 0.18, 0.38), Vector3(0, 1.06, -0.01), CREAM, 0.05, "enamel")
	Shapes.rbox(body, Vector3(0.36, 0.05, 0.34), Vector3(0, 0.05, 0), Palette.DARK, 0.02)
	Shapes.rbox(body, Vector3(0.33, 0.28, 0.02), Vector3(0, 0.87, -0.005), BLUE, 0.02, "enamel")
	Shapes.rbox(body, Vector3(0.31, 0.46, 0.02), Vector3(0, 0.38, 0.2), CREAM.lightened(0.25), 0.03, "enamel")
	Shapes.rbox(body, Vector3(0.1, 0.02, 0.025), Vector3(0, 0.56, 0.217), BLUE, 0.01, "enamel")
	for side: float in [-1.0, 1.0]:
		Shapes.cylinder(body, 0.022, 0.05, Vector3(side * 0.085, 0.955, 0.11), IVORY.darkened(0.1), "smooth")
		Shapes.rbox(body, Vector3(0.05, 0.035, 0.045), Vector3(side * 0.085, 0.975, 0.18), BLUE if side < 0.0 else IVORY, 0.014, "enamel")
	Shapes.rbox(body, Vector3(0.24, 0.022, 0.18), Vector3(0, 0.768, 0.09), BLUE, 0.01, "enamel")
	for i in 6:
		Shapes.rbox(body, Vector3(0.012, 0.004, 0.13), Vector3(-0.08 + i * 0.032, 0.78, 0.09), BLUE.darkened(0.45), 0.002)
	Shapes.part(body, Shapes.lathe(PackedVector2Array([Vector2(0, 1.2), Vector2(0.1, 1.2), Vector2(0.115, 1.185), Vector2(0.125, 1.14), Vector2(0, 1.14)])), Vector3.ZERO, BLUE, "enamel")
	_build_jug(body)
	for i in Config.PUDDLES_MAX:
		_puddle_views.append(_puddle(0.2 + i * 0.03, Vector3((i - 1) * 0.36, -top + 0.012, front - 0.42 - (i % 2) * 0.16)))


func _build_jug(body: Node3D) -> void:
	var line := [Vector2(0, 1.62), Vector2(0.1, 1.618), Vector2(0.137, 1.6), Vector2(0.15, 1.565)]
	for i in 4:
		var y := 1.54 - i * 0.072
		line.append_array([Vector2(0.15, y), Vector2(0.139, y - 0.014), Vector2(0.139, y - 0.028), Vector2(0.15, y - 0.042)])
	line.append_array([Vector2(0.146, 1.255), Vector2(0.12, 1.22), Vector2(0.07, 1.2), Vector2(0.05, 1.18), Vector2(0, 1.18)])
	Shapes.part(body, Shapes.lathe(PackedVector2Array(line)), Vector3.ZERO, GLASS, "smooth")
	_water = Shapes.part(body, Shapes.lathe(PackedVector2Array([Vector2(0, 0.3), Vector2(0.13, 0.3), Vector2(0.133, 0.27), Vector2(0.133, 0.07), Vector2(0.1, 0.025), Vector2(0, 0.0)])),
		Vector3(0, 1.2, 0), WATER, "smooth")
	for at: Vector3 in BUBBLES:
		_bubbles.append(Shapes.sphere(body, 0.012, 0.024, at + _water.position, Color(0.95, 0.99, 1.0, 0.85), "smooth"))


## Where kids stand to fill their carafe. The crosshair finds it, nobody bumps into it.
func _puddle(radius: float, at: Vector3) -> StaticBody3D:
	var puddle := StaticBody3D.new()
	puddle.position = at
	puddle.collision_mask = 0
	puddle.set_meta("puddle_of", self)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(radius * 2.0, 0.08, radius * 2.0)
	shape.shape = box
	puddle.add_child(shape)
	Shapes.cylinder(puddle, radius, 0.004, Vector3.ZERO, Color(0.55, 0.75, 1.0, 0.55)).scale.z = 0.8
	add_child(puddle)
	return puddle


func _look() -> Array:
	return [count, puddles]


func _update_look() -> void:
	var level := count / float(Config.FOUNTAIN_MAX)
	_water.visible = count > 0
	_water.scale.y = maxf(level, 0.02)
	for i in _bubbles.size():
		_bubbles[i].visible = BUBBLES[i].y < WATER_HIGH * level - 0.02
	for i in _puddle_views.size():
		_puddle_views[i].visible = i < puddles
		_puddle_views[i].collision_layer = 4 if i < puddles else 0


func job(_before, _after, _was: String) -> String:
	return "wipe" if asked == "puddle" else "jug"


## Both arms around the jug, or a cloth on the floor.
func work(now: Job) -> Array:
	if now.what == "jug":
		return now.both(to_global(Vector3(0, 1.4 - size.y / 2.0 + 0.12 * sin(PI * minf(1.0, now.t / 0.8)), 0)), 0.17) if now.t < 0.8 else []
	var round := Vector3(sin(now.t * 10.0) * 0.16, 0, cos(now.t * 10.0) * 0.08)
	return now.right(to_global(Vector3(0, -top + 0.05, front - 0.42)) + round, -global_basis.z, false) if now.t < 0.8 else []
