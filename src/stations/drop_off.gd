extends "res://src/stations/station.gd"
## Beside the back door: crates left on the floor, when the flat trolley was not there
## to take them. A cook loads them on it, or carries them one by one.

const Menu = preload("res://src/game/menu.gd")
const Crate = preload("res://src/art/crate.gd")

const SHOWN := 12
const ACROSS := 3

var crates := []  # each one [good, how many]
var _pile: Node3D


func _init() -> void:
	takes = ["dolly"]


func reset() -> void:
	crates = []
	super()


## The truck has come: on the trolley if it is there, or on the floor.
func arrive(crate: Array) -> void:
	var dolly: Node3D = game.stations.dolly
	if dolly.is_parked() and dolly.room() > 0:
		dolly.put_on(crate)
	else:
		leave(crate)


func leave(crate: Array) -> void:
	crates.append(crate)
	refresh()


func used_today() -> bool:
	return not crates.is_empty()


func prompt(hand) -> String:
	if hand == null and not crates.is_empty():
		return "E : prendre la caisse · %s" % Menu.GOODS[crates.back()[0]].name
	if Items.is_type(hand, "crate"):
		return "E : poser"
	var n := mini(crates.size(), game.stations.dolly.room()) if Items.is_type(hand, "dolly") else 0
	return "E : charger %d caisse%s" % [n, "s" if n > 1 else ""] if n > 0 else ""


func _use(peer: int, hand) -> void:
	if hand == null and not crates.is_empty():
		var one: Array = crates.pop_back()
		game.hands.give(peer, {"t": "crate", "good": one[0], "n": one[1]})
	elif Items.is_type(hand, "crate"):
		crates.append([hand.good, hand.n])
		game.hands.empty(peer)
	elif Items.is_type(hand, "dolly"):
		while not crates.is_empty() and game.stations.dolly.room() > 0:
			game.stations.dolly.put_on(crates.pop_back())


func snapshot() -> Array:
	return super() + [crates]


func apply_snapshot(data: Array) -> void:
	super(data)
	crates = data[4]


func _build() -> void:
	_pile = Shapes.pivot(self, Vector3(0, -top, 0))


func _look() -> Array:
	return crates.duplicate()


func _update_look() -> void:
	Crate.pile(_pile, crates.slice(0, SHOWN).map(func(crate): return crate[0]), func(i: int) -> Array:
		return [Vector3((1 - i % ACROSS) * 0.47, 0.024 + int(i / float(ACROSS)) * Crate.SIZE.y, 0), 0.05 * sin(i * 2.3)])
