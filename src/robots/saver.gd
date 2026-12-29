extends "res://src/robots/robot.gd"
## The cook robot: it takes food out of a machine before it burns, and puts it on a free counter. When there is none, or for
## a pot, it only turns the fire off.


const Cooker = preload("res://src/stations/cooker.gd")

const FROM := 0.35  # share of the time before food burns: until then, cooks have it to themselves
const TAKES := 0.5

var rack: Node3D  # what it carries lies there: a drop like any other (hands.gd)
var _pile := 0  # its id
var _tools: Node3D  # the clock and the spatula, away while it carries something


func reset() -> void:
	super()
	_pile = 0
	_left = TAKES


func _process(delta: float) -> void:
	super(delta)
	if not game.is_loaded:
		return
	if game.network.is_host() and _carries():
		game.hands.drops[_pile].p = rack.global_position
	_tools.visible = not game.hands.drops.values().any(func(drop): return drop.has("robot"))


func _carries() -> bool:
	return game.hands.drops.has(_pile)


func _think(delta: float) -> void:
	if _carries():
		_bring(delta)
		return
	var it := _in_danger()
	if it == null:
		is_working = false
		_left = TAKES
		go_home()
		return
	var place := before(it)
	if not place.is_finite():
		return
	if not is_by(place):
		go(place)
		return
	look_at_place(it.position)
	if it.has_to_stay() or _free_spot() == null:
		it.turn_off()
		return
	_pile = game.hands.put_down(it.rescue(), rack.global_position)
	game.hands.drops[_pile].robot = true


## To a counter.
func _bring(delta: float) -> void:
	var spot = _free_spot()
	if spot == null:
		is_working = false
		go_home()
		return
	if not is_at(spot):
		_left = TAKES
		go(spot)
		return
	is_working = true
	look_at_place(spot)
	_left -= delta
	if _left > 0.0:
		return
	_left = TAKES
	var hand: Dictionary = game.hands.drops[_pile].h
	game.hands.drops.erase(_pile)
	game.hands.put_down(hand, spot)


func _free_spot():
	var free: Array = game.hands.free_spots()
	free.sort_custom(func(a, b): return a.distance_to(position) < b.distance_to(position))
	for spot: Vector3 in free:
		if is_at(spot) or can_reach(spot):
			return spot
	return null


## The machine whose food burns first.
func _in_danger() -> Node3D:
	var all: Array = game.stations.values().filter(func(it): return it is Cooker and it.visible and it.burns_in() < INF and it.gone() > FROM)
	all.sort_custom(func(a, b): return a.burns_in() < b.burns_in())
	return null if all.is_empty() else all[0]


func _ready() -> void:
	_wheels(0.17, 0.08)
	Shapes.part(self, round_shape([[0, 0.07], [0.12, 0.07], [0.16, 0.1], [0.165, 0.18], [0.12, 0.26], [0.075, 0.32], [0.07, 0.46], [0.075, 0.5]]), Vector3.ZERO, Color(0.8, 0.45, 0.36), "smooth")
	Shapes.part(self, round_shape([[0.16, 0.13], [0.172, 0.14], [0.172, 0.165], [0.16, 0.175]]), Vector3.ZERO, Palette.YELLOW, "smooth")
	Shapes.part(self, round_shape([[0, 0.49], [0.13, 0.49], [0.17, 0.52], [0.18, 0.59], [0.165, 0.66], [0.11, 0.71], [0.05, 0.725], [0, 0.727]]), Vector3.ZERO, BODY, "smooth")
	_face(Vector3(0, 0.6, 0.155), Vector3(0.23, 0.115, 0.08), 0.046, 0.05)
	Shapes.part(self, round_shape([[0.1, 0.72], [0.105, 0.76], [0.13, 0.79], [0.14, 0.83], [0.11, 0.865], [0.05, 0.875], [0, 0.876]]), Vector3.ZERO, Palette.CHINA, "smooth")
	_arm(Vector3(0.08, 0.42, 0.02), Vector3(0.22, 0.33, 0.08), Vector3(0.26, 0.37, 0.24))
	_arm(Vector3(-0.08, 0.42, 0.02), Vector3(-0.25, 0.34, 0.1), Vector3(-0.19, 0.33, 0.25))
	_settle()
	_tools = Shapes.pivot(self)
	Shapes.rod(_tools, Vector3(0.255, 0.33, 0.22), Vector3(0.34, 0.5, 0.38), 0.011, Palette.WOOD, "wood")
	var blade := Shapes.rbox(_tools, Vector3(0.11, 0.012, 0.13), Vector3(0.36, 0.52, 0.42), Palette.STEEL, 0.005, "smooth")
	blade.rotation.x = -0.25
	Shapes.part(_tools, round_shape([[0, 0.0], [0.05, 0.0], [0.062, 0.012], [0.06, 0.03], [0.04, 0.036], [0, 0.036]]), Vector3(0.36, 0.527, 0.42), Color(0.52, 0.33, 0.24), "smooth")
	Shapes.cylinder(_tools, 0.075, 0.03, Vector3(-0.16, 0.36, 0.33), Palette.YELLOW, "smooth").rotation.x = PI / 2.0 - 0.2
	Shapes.cylinder(_tools, 0.06, 0.034, Vector3(-0.16, 0.36, 0.332), Palette.CHINA, "smooth").rotation.x = PI / 2.0 - 0.2
	Shapes.rod(_tools, Vector3(-0.16, 0.36, 0.353), Vector3(-0.16, 0.4, 0.345), 0.005, Palette.DARK)
	Shapes.rod(_tools, Vector3(-0.16, 0.36, 0.353), Vector3(-0.135, 0.35, 0.355), 0.005, Palette.DARK)
	Shapes.merge(_tools, "robot_cook_tools")
	rack = Shapes.pivot(self, Vector3(0.03, 0.4, 0.42))
