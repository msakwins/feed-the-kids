extends "res://src/robots/robot.gd"
## The toilet robot: it puts a new roll or a new bottle of soap before there is none left. It lives in the kids' toilets,
## and only goes in a cabin when nobody is there; it shuts the door behind it, unless a cook had left it open.


const LOW := {"soap": 2, "paper_1": 1, "paper_2": 1}  # how many kids can still use it
const SOONER := {"soap": 4, "paper_1": 2, "paper_2": 2}  # the same once it is improved: half…
const SOONEST := {"soap": 6, "paper_1": 3, "paper_2": 3}  # …then three quarters
const DOOR := 0.5  # seconds for the door of a cabin to open
const PUTS := 0.8
const NEAR_DOOR := 1.2  # a cook in the cabin, or in its door

var cabin := -1  # the one it is in, or goes in
var _step := ""
var _was_open := false


func reset() -> void:
	super()
	cabin = -1
	_step = ""


func _think(delta: float) -> void:
	if cabin >= 0:
		_in_cabin(delta)
		return
	for kind: String in LOW:
		var it: Node3D = game.stations[kind]
		if not game.service.happens("toilets") or it.count > [LOW, SOONER, SOONEST][level("refiller")][kind]:
			continue
		if kind == "soap":
			var place := before(it, 0.62)
			if not is_by(place):
				_left = PUTS
				go(place)
				return
			is_working = true
			look_at_place(it.global_position)
			_left -= delta
			if _left <= 0.0:
				_left = PUTS
				it.fill_up()
			return
		var i := 0 if kind == "paper_1" else 1
		if game.kids.is_cabin_taken(i) or _has_cook(i):
			continue
		var there: Vector3 = _toilets().before_cabin(i)
		if not is_by(there):
			go(there)
			return
		cabin = i
		_step = "opens"
		_left = DOOR
		_was_open = game.stations["cabin_%d" % (i + 1)].state == "open"
		return
	is_working = false
	go_home()


func _has_cook(i: int) -> bool:
	return game.network.players.values().any(func(cook): return Vector2(cook.position.x - _toilets().in_cabin(i).x, cook.position.z - _toilets().in_cabin(i).z).length() < NEAR_DOOR)


func _in_cabin(delta: float) -> void:
	var door: Node3D = game.stations["cabin_%d" % (cabin + 1)]
	is_working = true
	_left -= delta
	look_at_place(game.stations["paper_%d" % (cabin + 1)].global_position)
	match _step:
		"opens":
			door.state = "open"
			if _left <= 0.0:
				_path = [_toilets().in_cabin(cabin)]
				_step = "in"
				_left = PUTS
		"in":
			if _left <= 0.0:
				game.stations["paper_%d" % (cabin + 1)].fill_up()
				_path = [_toilets().before_cabin(cabin)]
				_step = "out"
		"out":
			if not _was_open:
				door.state = "idle"
			cabin = -1
			_step = ""


func _ways() -> Ways:
	return game.robots.washroom_ways()


func _toilets() -> Node3D:
	return game.canteen.hall.toilets


func _ready() -> void:
	_wheels(0.18, 0.08)
	Shapes.part(self, round_shape([[0, 0.06], [0.14, 0.06], [0.18, 0.09], [0.19, 0.15], [0.19, 0.38], [0.18, 0.42]]), Vector3.ZERO, Color(0.45, 0.62, 0.78), "smooth")
	Shapes.part(self, round_shape([[0.182, 0.4], [0.196, 0.41], [0.196, 0.432], [0.182, 0.442]]), Vector3.ZERO, Palette.YELLOW, "smooth")
	Shapes.part(self, round_shape([[0.182, 0.435], [0.185, 0.48], [0.17, 0.55], [0.12, 0.6], [0.05, 0.62], [0, 0.622]]), Vector3.ZERO, BODY, "smooth")
	_face(Vector3(0, 0.51, 0.16), Vector3(0.24, 0.11, 0.08), 0.048, 0.045)
	_antenna(Vector3(-0.06, 0.6, 0))
	_arm(Vector3(0.19, 0.34, 0.02), Vector3(0.3, 0.28, 0.12), Vector3(0.22, 0.3, 0.27))
	_arm(Vector3(-0.19, 0.34, 0.02), Vector3(-0.32, 0.27, 0.1), Vector3(-0.24, 0.185, 0.25))
	for i in 3:
		var roll := Shapes.pivot(self, [Vector3(-0.255, 0.262, 0.34), Vector3(-0.125, 0.262, 0.34), Vector3(-0.19, 0.367, 0.34)][i])
		Shapes.cylinder(roll, 0.062, 0.1, Vector3.ZERO, Palette.CHINA, "smooth")
		Shapes.cylinder(roll, 0.022, 0.104, Vector3.ZERO, Color(0.72, 0.58, 0.44), "smooth")
	Shapes.rbox(self, Vector3(0.28, 0.02, 0.16), Vector3(-0.19, 0.2, 0.34), Palette.YELLOW, 0.008, "smooth")
	Shapes.part(self, round_shape([[0, 0.0], [0.045, 0.0], [0.052, 0.012], [0.052, 0.11], [0.03, 0.135], [0.018, 0.14]]), Vector3(0.21, 0.24, 0.32), Color(0.9, 0.6, 0.62), "smooth")
	Shapes.cylinder(self, 0.013, 0.05, Vector3(0.21, 0.395, 0.32), Palette.CHINA, "smooth")
	Shapes.rbox(self, Vector3(0.03, 0.02, 0.075), Vector3(0.21, 0.425, 0.335), Palette.CHINA, 0.009, "smooth")
	_settle()
	_dress("refiller", func(to):
		band(to, 0.205, 0.421, 0.045)
	, func(to):
		band(to, 0.2, 0.17, 0.035))
