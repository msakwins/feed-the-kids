extends "res://src/stations/station.gd"
## On the shelves of the kids' toilets: rolls of paper ("rolls") or bottles of soap ("soaps"). There are always enough.

const Washroom = preload("res://src/art/washroom.gd")

const TYPES := {"rolls": "toilet_paper", "soaps": "soap"}
const WORDS := {"rolls": "le papier", "soaps": "le savon"}


func used_today() -> bool:
	return game.layout.has_toilets()


func prompt(hand) -> String:
	if hand == null:
		return "E : prendre " + WORDS[kind]
	return "E : remettre " + WORDS[kind] if Items.is_type(hand, TYPES[kind]) else ""


func _use(peer: int, hand) -> void:
	if hand == null:
		game.hands.give(peer, {"t": TYPES[kind], "n": 1})
	elif Items.is_type(hand, TYPES[kind]):
		game.hands.empty(peer)


func _build() -> void:
	if kind == "soaps":
		for i in 3:
			Washroom.bottle(self, Vector3((i - 1) * 0.142, -top, 0.02 * (i % 2)))
		return
	for i in 6:  # three, then two and one over them
		var row := 0 if i < 3 else 1 if i < 5 else 2
		var place: float = [i - 1.0, i - 3.5, 0.0][row] * 0.128
		Washroom.roll(self, Vector3(place, -top + row * 0.116, 0.01 * sin(i * 2.0)), i * 1.3)
