extends "res://src/robots/robot.gd"
## The washing robot: it washes the plates left in the sink, one by one, as long as there is room to dry them. A cook who
## brings a pot or carafes goes first.


const Tableware = preload("res://src/art/tableware.gd")

const PAUSES := [2.0, 0.4, 0.0]  # seconds between two plates: at first about half as fast as a cook, then improved once and twice
const LETS_BY := 1.6  # how close a cook with something for the sink is
const FOR_SINK := ["boiled_pasta", "boiled_spaghetti", "used_carafe"]


func _think(delta: float) -> void:
	var sink: Node3D = game.stations.sink
	var busy: bool = sink.state == "scrubbing"
	if not busy and (sink.state != "idle" or sink.plates == 0 or not game.stations.drainer.has_room() or _is_wanted(sink)):
		is_working = false
		_left = _pause()
		go_home()
		return
	var place := before(sink)
	if not place.is_finite():
		return
	if not is_by(place):
		go(place)
		return
	is_working = true
	look_at_place(sink.position)
	if busy:
		_left = _pause()
		return
	_left -= delta
	if _left <= 0.0:
		_left = _pause()
		sink.wash_one()


func _pause() -> float:
	return PAUSES[level("washer")]


## Does a cook come with something to pour or wash there?
func _is_wanted(sink: Node3D) -> bool:
	return game.network.players.keys().any(func(peer):
		var hand = game.hands.of(peer)
		return hand != null and hand.t in FOR_SINK and game.network.players[peer].position.distance_to(sink.position) < LETS_BY)


func _ready() -> void:
	_wheels(0.2)
	Shapes.part(self, round_shape([[0, 0.07], [0.16, 0.07], [0.21, 0.11], [0.235, 0.2], [0.23, 0.32], [0.2, 0.4]]), Vector3.ZERO, TEAL, "smooth")
	Shapes.part(self, round_shape([[0.2, 0.385], [0.212, 0.395], [0.212, 0.42], [0.2, 0.43]]), Vector3.ZERO, Palette.YELLOW, "smooth")
	Shapes.part(self, round_shape([[0.198, 0.42], [0.2, 0.47], [0.185, 0.55], [0.13, 0.61], [0.06, 0.63], [0, 0.632]]), Vector3.ZERO, BODY, "smooth")
	_face(Vector3(0, 0.5, 0.175), Vector3(0.25, 0.115, 0.08), 0.05, 0.045)
	_arm(Vector3(-0.225, 0.33, 0.02), Vector3(-0.3, 0.24, 0.16), Vector3(-0.17, 0.27, 0.3))
	_arm(Vector3(0.225, 0.33, 0.02), Vector3(0.31, 0.25, 0.17), Vector3(0.12, 0.29, 0.33))
	var plate := Tableware.plate(self, Vector3(-0.06, 0.28, 0.33), 0.12)
	plate.rotation.x = 0.95
	for shade in plate.get_children().slice(-2):  # its shadows would become solid with the rest
		shade.free()
	var sponge := Shapes.rbox(self, Vector3(0.1, 0.045, 0.065), Vector3(0.08, 0.31, 0.36), Palette.YELLOW, 0.014, "smooth")
	sponge.rotation.x = 0.95
	for b: Array in [[-0.12, 0.36, 0.36, 0.022], [-0.02, 0.39, 0.33, 0.03], [0.03, 0.35, 0.39, 0.018], [-0.08, 0.42, 0.31, 0.016]]:
		Shapes.sphere(self, b[3], b[3] * 2.0, Vector3(b[0], b[1], b[2]), Palette.CHINA, "smooth")
	_settle()
	_dress("washer", func(to):
		band(to, 0.222, 0.407, 0.045)
	, func(to):
		band(to, 0.244, 0.2, 0.035))
