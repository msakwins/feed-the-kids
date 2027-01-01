extends "res://src/robots/robot.gd"
## The fire robot: it goes to a machine that burns and puts the fire out.


const Jet = preload("res://src/art/jet.gd")
const Cooker = preload("res://src/stations/cooker.gd")

const FAST := 1.5
const SPRAYS := 4.0  # each second; a cook does five (Config.FIRE_SPRAYS)
const FAR := 1.15  # from what burns
const NOZZLE := Vector3(0.37, 0.326, 0.39)
const TARGET := Vector3(0.05, 0.95, FAR + 0.1)

var _jet: Jet


func _think(delta: float) -> void:
	var it := _burning()
	if it == null:
		is_working = false
		go_home()
		return
	var place := before(it, FAR)
	if not place.is_finite():
		return
	if not is_by(place):
		go(place)
		return
	look_at_place(it.global_position)
	is_working = is_turned()
	if not is_working:
		_rest = 0.0
		return
	it.put_out(SPRAYS * delta * (2.0 if is_better("firefighter") else 1.0))


func _burning() -> Node3D:
	var all: Array = game.stations.values().filter(func(it): return it is Cooker and it.state == "fire")
	all.sort_custom(func(a, b): return a.position.distance_to(position) < b.position.distance_to(position))
	return null if all.is_empty() else all[0]


## The foam, in every game.
func _process(delta: float) -> void:
	super(delta)
	if is_working and visible and charge > 0.0:
		if _jet == null:
			_jet = Jet.new()
			add_child(_jet)
			_jet.top_level = true
		_jet.press()
		game.sounds.blow(self)
	if _jet == null:
		return
	if _jet.is_over():
		_jet.queue_free()
		_jet = null
		return
	_jet.global_position = to_global(NOZZLE)
	_jet.blow_to(to_global(TARGET))


func _ready() -> void:
	speed = FAST
	_wheels(0.21, 0.1)
	Shapes.part(self, round_shape([[0, 0.08], [0.15, 0.08], [0.2, 0.11], [0.21, 0.2], [0.2, 0.33], [0.16, 0.4]]), Vector3.ZERO, Color(0.8, 0.3, 0.26), "smooth")
	Shapes.part(self, round_shape([[0.195, 0.19], [0.215, 0.2], [0.215, 0.23], [0.2, 0.24]]), Vector3.ZERO, Palette.YELLOW, "smooth")
	Shapes.part(self, round_shape([[0.16, 0.385], [0.18, 0.41], [0.18, 0.5], [0.15, 0.57], [0, 0.6]]), Vector3.ZERO, BODY, "smooth")
	_face(Vector3(0, 0.475, 0.155), Vector3(0.24, 0.11, 0.08), 0.048, 0.045)
	Shapes.part(self, round_shape([[0.235, 0.555], [0.24, 0.565], [0.18, 0.59], [0.165, 0.64], [0.11, 0.69], [0.04, 0.705], [0, 0.705]]), Vector3.ZERO, Color(0.8, 0.3, 0.26), "smooth")
	Shapes.rbox(self, Vector3(0.035, 0.05, 0.3), Vector3(0, 0.69, 0), Palette.YELLOW, 0.016, "smooth")
	Shapes.cylinder(self, 0.045, 0.02, Vector3(0, 0.63, 0.165), Palette.YELLOW, "smooth").rotation.x = PI / 2.0 - 0.35
	_arm(Vector3(0.2, 0.32, 0.02), Vector3(0.3, 0.25, 0.14), Vector3(0.2, 0.3, 0.3))
	_arm(Vector3(-0.2, 0.32, 0.02), Vector3(-0.29, 0.22, 0.12), Vector3(-0.02, 0.27, 0.29))
	Shapes.rod(self, Vector3(-0.04, 0.27, 0.28), Vector3(0.26, 0.31, 0.36), 0.026, Palette.DARK)
	Shapes.rod(self, Vector3(0.25, 0.308, 0.357), Vector3(0.36, 0.323, 0.386), 0.038, Palette.YELLOW)
	var last := Vector3(-0.04, 0.27, 0.28)  # the hose, round its side
	for i in range(1, 13):
		var a := i / 12.0
		var next := Vector3(-0.04 - 0.24 * sin(a * PI * 0.62), 0.27 - 0.13 * sin(a * PI), 0.28 - 0.42 * a)
		Shapes.rod(self, last, next, 0.018, Palette.DARK)
		last = next
	_settle()
