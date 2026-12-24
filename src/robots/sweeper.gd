extends "res://src/robots/robot.gd"
## The cleaning robot: low and round. It goes to the closest food, spill or puddle, and cleans it.

var _left := 0.0  # seconds before it is clean
var _brushes: Array[Node3D] = []


func reset() -> void:
	super()
	_left = Config.ROBOT_CLEANS


func _think(delta: float) -> void:
	var job := _closest()
	if job.is_empty():
		is_working = false
		go_home()
	elif not is_at(job.at):
		_left = Config.ROBOT_CLEANS
		go(job.at)
	else:
		is_working = true
		_left -= delta
		if _left <= 0.0:
			_left = Config.ROBOT_CLEANS
			if job.id == 0:
				game.stations.fountain.mop()
			else:
				game.messes.wipe(job.id)


## {"id", "at"}: something on the floor; id 0 = water by the fountain.
func _closest() -> Dictionary:
	var jobs := []
	for id: int in game.messes.all:
		jobs.append({"id": id, "at": game.messes.all[id]})
	for id: int in game.messes.spills:
		jobs.append({"id": id, "at": game.messes.spills[id][0]})
	if game.stations.fountain.puddles > 0:
		jobs.append({"id": 0, "at": game.stations.fountain.last_puddle()})
	jobs.sort_custom(func(a, b): return a.at.distance_to(position) < b.at.distance_to(position))
	for job: Dictionary in jobs:
		if is_at(job.at) or can_reach(job.at):
			return job
	return {}


func _process(delta: float) -> void:
	super(delta)
	for i in _brushes.size():
		_brushes[i].rotation.y += delta * (9.0 if is_working else 2.0 if not _path.is_empty() else 0.0) * (1 if i else -1)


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
