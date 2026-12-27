extends "res://src/stations/station.gd"
## Beside the sink: the plates washed by hand dry here, standing in a wooden rack, with their glasses in front.
## Cooks take them all at once to the plates' stand.

const APART := 0.066  # from one plate to the next
const RAILS := 0.09  # the two sides of the rack, from its middle
const BACK := 0.1  # the rack is behind the glasses

var _glasses: Array[Node3D] = []


func _init() -> void:
	takes = Items.TRAY_CARTS


func has_room() -> bool:
	return count < Config.SINK_MAX


## One more, just washed.
func add_plate() -> void:
	count += 1
	refresh()


## Next to the sink: what goes in it can be aimed here too.
func prompt(hand) -> String:
	if game.stations.sink.takes_plates(hand):
		return game.stations.sink.prompt(hand)
	return "E : prendre les assiettes" if hand == null and count > 0 else ""


func _use(peer: int, hand) -> void:
	if game.stations.sink.takes_plates(hand):
		game.stations.sink.use(peer)
	elif hand == null and count > 0:
		game.hands.give(peer, {"t": "clean", "n": count})
		count = 0


func _update_look() -> void:
	super()
	for i in _glasses.size():
		_glasses[i].visible = i < count


func _build() -> void:
	var floor_y := -top + 0.02
	var long := APART * Config.SINK_MAX + 0.03
	for z: float in [-RAILS, RAILS]:
		Shapes.rbox(self, Vector3(long, 0.022, 0.022), Vector3(0, floor_y + 0.011, BACK + z), Palette.WOOD, 0.008)
		for i in Config.SINK_MAX + 1:
			Shapes.cylinder(self, 0.008, 0.1, Vector3((i - Config.SINK_MAX / 2.0) * APART, floor_y + 0.05, BACK + z), Palette.WOOD)
	for i in Config.SINK_MAX:
		var plate := Tableware.plate(self, Vector3((i - (Config.SINK_MAX - 1) / 2.0) * APART, floor_y + 0.125, BACK), 0.12)
		plate.rotation.z = -1.35
		units.append(plate)
		_glasses.append(Tableware.glass(self, Vector3((i % 4 - 1.5) * 0.11, floor_y + 0.045, -0.13 - int(i / 4.0) * 0.1), true))
