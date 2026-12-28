extends "res://src/stations/station.gd"
## The hats on the chair of the secret room: there is one for every cook, and it goes back there too.

var wearers := []


func used_today() -> bool:
	return game.layout.has_toilets()  # the room is next to them


func prompt(_hand) -> String:
	return "E : reposer le chapeau" if game.network.my_id() in wearers else "E : mettre le chapeau"


func _use(peer: int, _hand) -> void:
	if peer in wearers:
		wearers.erase(peer)
	else:
		wearers.append(peer)


func reset() -> void:  # they stay on from one day to the next
	refresh()


func snapshot() -> Array:
	return super() + [wearers]


func apply_snapshot(data: Array) -> void:
	super(data)
	wearers = data[4]


## Whatever else they wear, even when they change clothes.
func _process(_delta: float) -> void:
	for peer: int in game.network.players:
		var cook: Node3D = game.network.players[peer]
		if cook.clothes.get("witch", false) != (peer in wearers):
			var clothes: Dictionary = cook.clothes.duplicate()
			clothes.witch = peer in wearers
			cook.wear(clothes)
			cook.show_held(game.hands.of(peer))
