extends "res://src/robots/robot.gd"
## The water robot: it goes round the tables, and fills the carafes that are empty or nearly so, from its own tank.


const FILLS := 1.2  # seconds for each one
const LOW := 1  # glasses left
const TANK := Color(0.8, 0.92, 0.98, 0.35)
const JUG := Color(0.88, 0.95, 1.0, 0.45)
const WATER := Color(0.5, 0.75, 0.9)


func reset() -> void:
	super()
	_left = _fills()


func _fills() -> float:
	return FILLS / (2.0 if is_better("water") else 1.0)


func _think(delta: float) -> void:
	var tables: Array = game.kids.thirsty_tables(LOW)
	tables.sort_custom(func(a, b): return game.kids.table_at(a).distance_to(position) < game.kids.table_at(b).distance_to(position))
	for i: int in tables:
		var at: Vector3 = game.kids.table_at(i)
		var place := beside(at)
		if not place.is_finite():
			continue
		if not is_by(place):
			_left = _fills()
			go(place)
			return
		is_working = true
		look_at_place(at)
		_left -= delta
		if _left <= 0.0:
			_left = _fills()
			game.kids.fill_carafe(i)
		return
	is_working = false
	go_home()


func _ready() -> void:
	_wheels(0.18)
	Shapes.part(self, round_shape([[0, 0.07], [0.14, 0.07], [0.18, 0.1], [0.19, 0.15], [0.19, 0.27], [0.18, 0.31], [0, 0.312]]), Vector3.ZERO, TEAL, "smooth")
	_face(Vector3(0, 0.205, 0.17), Vector3(0.24, 0.11, 0.07), 0.048, 0.045)
	Shapes.part(self, round_shape([[0.165, 0.305], [0.18, 0.315], [0.18, 0.34], [0.165, 0.35]]), Vector3.ZERO, Palette.YELLOW, "smooth")
	Shapes.part(self, round_shape([[0, 0.34], [0.145, 0.34], [0.148, 0.52], [0, 0.522]]), Vector3.ZERO, WATER, "smooth")
	Shapes.part(self, round_shape([[0.155, 0.335], [0.162, 0.36], [0.162, 0.58], [0.14, 0.64], [0.08, 0.67], [0, 0.675]]), Vector3.ZERO, TANK, "smooth")
	Shapes.cylinder(self, 0.07, 0.04, Vector3(0, 0.685, 0), Palette.YELLOW, "smooth")
	_arm(Vector3(0.19, 0.27, 0.0), Vector3(0.3, 0.33, 0.04), Vector3(0.36, 0.27, 0.13))
	_arm(Vector3(-0.19, 0.27, 0.0), Vector3(-0.3, 0.33, 0.04), Vector3(-0.36, 0.27, 0.13))
	for s: float in [-1.0, 1.0]:
		var jug := Shapes.pivot(self, Vector3(s * 0.36, 0.09, 0.13))
		Shapes.part(jug, round_shape([[0, 0.0], [0.05, 0.0], [0.058, 0.015], [0.058, 0.1], [0, 0.102]]), Vector3.ZERO, WATER, "smooth")
		Shapes.part(jug, round_shape([[0.06, 0.0], [0.064, 0.02], [0.062, 0.11], [0.042, 0.16], [0.046, 0.19]]), Vector3.ZERO, JUG, "smooth")
	_settle()
