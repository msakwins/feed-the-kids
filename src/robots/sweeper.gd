extends "res://src/robots/robot.gd"
## The cleaning robot: low and round. It goes to the closest food, spill or puddle, and cleans it.
## There can be one for each room: they leave each other's work alone, until the other one has too much of it.

var room := 0  # its own: 0 the dining hall, 1 the kitchen, 2 the toilets
var job := -1  # what it goes to, -1 = nothing
var _brushes: Array[Node3D] = []


func reset() -> void:
	super()
	job = -1
	_left = _cleans()


## Seconds for each mess.
func _cleans() -> float:
	return Config.ROBOT_CLEANS / [1.0, 2.0, 3.0][level("sweeper")]


func _think(delta: float) -> void:
	var next := _closest()
	job = next.get("id", -1)
	if next.is_empty():
		is_working = false
		go_home()
	elif not is_at(next.at):
		_left = _cleans()
		go(next.at)
	else:
		is_working = true
		_left -= delta
		if _left <= 0.0:
			_left = _cleans()
			if next.id == 0:
				game.stations.fountain.mop()
			else:
				game.messes.wipe(next.id)


## {"id", "at"}: something on the floor; id 0 = water by the fountain.
func _closest() -> Dictionary:
	var jobs := []
	for id: int in game.messes.all:
		jobs.append({"id": id, "at": game.messes.all[id]})
	for id: int in game.messes.spills:
		jobs.append({"id": id, "at": game.messes.spills[id][0]})
	if game.stations.fountain.puddles > 0:
		jobs.append({"id": 0, "at": game.stations.fountain.last_puddle()})
	var others: Array = game.robots.sweepers().filter(func(other): return other != self)
	jobs = jobs.filter(func(one): return not others.any(func(other): return other.job == one.id or other.job < 0 and other.room == _room_of(one.at)))
	jobs.sort_custom(func(a, b): return _far(a.at) < _far(b.at))
	for one: Dictionary in jobs:
		if is_at(one.at) or can_reach(one.at):
			return one
	return {}


func _room_of(at: Vector3) -> int:
	return 2 if game.canteen.hall.toilets.holds(at) else 1 if at.z > Messes.KITCHEN else 0


func _far(at: Vector3) -> float:
	return at.distance_to(position) + (0.0 if _room_of(at) == room else 100.0 if game.robots.sweepers().size() > 1 else 0.0)


func _process(delta: float) -> void:
	super(delta)
	for i in _brushes.size():
		_brushes[i].rotation.y += delta * charge * (9.0 if is_working else 2.0 if not _path.is_empty() else 0.0) * (1 if i else -1)


func _ready() -> void:
	Shapes.part(self, round_shape([[0, 0.03], [0.24, 0.03], [0.27, 0.05], [0.28, 0.08], [0.28, 0.1], [0.27, 0.115]]), Vector3.ZERO, Palette.DARK, "smooth")
	Shapes.part(self, round_shape([[0.27, 0.1], [0.275, 0.12], [0.27, 0.16], [0.24, 0.195], [0.18, 0.215], [0, 0.222]]), Vector3.ZERO, TEAL, "smooth")
	Shapes.part(self, round_shape([[0.14, 0.2], [0.14, 0.235], [0.12, 0.265], [0.07, 0.285], [0, 0.29]]), Vector3.ZERO, BODY, "smooth")
	_face(Vector3(0, 0.145, 0.262), Vector3(0.26, 0.09, 0.06), 0.05, 0.04)
	for x: float in [-0.23, 0.23]:
		var brush := Shapes.pivot(self, Vector3(x, 0, 0.17))
		Shapes.cylinder(brush, 0.045, 0.03, Vector3(0, 0.03, 0), Palette.YELLOW)
		for i in 14:
			var tuft := Shapes.pivot(brush, Vector3(0, 0.014, 0))
			tuft.rotation.y = i * TAU / 14.0
			Shapes.rbox(tuft, Vector3(0.02, 0.022, 0.07), Vector3(0, 0, 0.062), Palette.BREAD, 0.006)
		_brushes.append(brush)
	Shapes.shadow(self, Vector2(0.4, 0.4), Vector3(0, 0.003, 0), 0.12, 0.4)
	_dress("sweeper", func(to):
		band(to, 0.148, 0.232, 0.026)
	, func(to):
		band(to, 0.285, 0.135, 0.04))
