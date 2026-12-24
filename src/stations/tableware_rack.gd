extends "res://src/stations/station.gd"
## Clean plates, one for each kid to serve, or clean glasses (kids take theirs).
## When none is left, cooks can buy a few made of paper: they are thrown away once used.

var _paper := 0  # how many of those are in use (host)
var _owned := 0  # what the canteen had when it was last counted


func reset() -> void:
	super()
	_paper = 0
	_owned = game.layout.how_many(kind)
	count = _owned
	refresh()


func equip() -> void:
	if not game.service.started:
		reset()
		return
	count += game.layout.how_many(kind) - _owned  # bought before the canteen opens
	_owned = game.layout.how_many(kind)
	refresh()


func put_back(n: int) -> void:
	var thrown := mini(n, _paper)
	_paper -= thrown
	count = mini(game.layout.how_many(kind), count + n - thrown)
	refresh()


func prompt(hand) -> String:
	if Items.is_type(hand, "clean"):
		return "E : ranger la vaisselle propre"
	if hand == null and count == 0:
		return "E : ajouter %d %s en carton · %d %s" % [Config.PAPER, "assiettes" if kind == "plates" else "verres", Config.PAPER_PRICE, Config.COIN]
	if kind != "plates":
		return ""
	if _is_unused(hand):
		return "E : remettre l'assiette"
	return "E : prendre une assiette" if hand == null and count > 0 else ""


func _use(peer: int, hand) -> void:
	if Items.is_type(hand, "clean"):
		# Plates and glasses both go back, whichever rack the cook stands at.
		game.stations.plates.put_back(hand.n)
		game.stations.glasses.put_back(hand.n)
		game.hands.empty(peer)
	elif hand == null and count == 0:
		_buy_paper()
	elif kind != "plates":
		return
	elif _is_unused(hand):
		put_back(1)
		game.hands.empty(peer)
	elif hand == null and take_one():
		game.hands.give(peer, Items.new_plate())


func _buy_paper() -> void:
	game.service.pay_paper()
	_paper += Config.PAPER
	count = Config.PAPER


func _is_unused(hand) -> bool:
	return Items.is_type(hand, "plate") and hand.on.is_empty()


## Once everything is bought.
func _most() -> int:
	return Config.WARES[kind].count + Config.WARES[kind].more * Config.WARES[kind].levels.size()


func _build() -> void:
	if kind == "plates":
		_build_plates()
	else:
		_build_glasses()


## Plates pile up in a wooden tray with round corners.
func _build_plates() -> void:
	const SIDE := 0.34
	Shapes.shadow(self, Vector2.ONE * SIDE, Vector3(0, -top + 0.002, 0), 0.05, 0.4)
	var stand := Shapes.shell(Vector2.ONE * SIDE, 0.06, PackedVector2Array([Vector2(9, 0.02), Vector2(0.03, 0.02), Vector2(0.024, 0.03), Vector2(0.02, 0.075), Vector2(0.012, 0.082),
		Vector2(0.004, 0.078), Vector2(0.0, 0.066), Vector2(0.006, 0.012), Vector2(0.016, 0.0), Vector2(9, 0.0)]))
	Shapes.part(self, stand, Vector3(0, -top, 0), Palette.WOOD, "smooth")
	units.append_array(Tableware.plate_stack(self, Vector3(0, -top + 0.028, 0), 0.13, _most()))


## A basket with a place for each glass, upside down, 5 by 4.
func _build_glasses() -> void:
	const CELL := Vector2(0.085, 0.083)
	var color := Palette.COUNTER_BLUE
	Shapes.shadow(self, Vector2(size.x, size.z), Vector3(0, -top + 0.002, 0), 0.05, 0.4)
	Shapes.rbox(self, Vector3(size.x, 0.02, size.z), Vector3(0, -top + 0.012, 0), color, 0.008, "enamel")
	Shapes.frame(self, Vector2(size.x + 0.01, size.z + 0.01), -top + 0.004, 0.018, 0.075, color)
	for i in 4:
		Shapes.rbox(self, Vector3(0.006, 0.03, size.z - 0.02), Vector3((i - 1.5) * CELL.x, 0.005, 0), color.lightened(0.25), 0.002)
	for i in 3:
		Shapes.rbox(self, Vector3(size.x - 0.02, 0.03, 0.006), Vector3(0, 0.005, (i - 1) * CELL.y), color.lightened(0.25), 0.002)
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(self, Vector3(0.03, 0.025, 0.13), Vector3(side * (size.x / 2.0 + 0.018), 0.04, 0), Palette.MUSTARD, 0.011)
	for i: int in _most():
		var place := i * 2 if i < 10 else i * 2 - 19  # one out of two, then those between
		units.append(Tableware.glass(self, Vector3((place % 5 - 2) * CELL.x, 0.04, (int(place / 5.0) - 1.5) * CELL.y), true))
