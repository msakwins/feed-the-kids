extends "res://src/stations/station.gd"
## The cold display at the end of the counter: cold_0 holds today's starter,
## cold_1 above it today's dessert. Cooks fill it, from the trolley or by hand, wherever they aim; kids help themselves once
## they have their meal, and each one taken brings a coin.

const Menu = preload("res://src/game/menu.gd")

var _index := 0
var _filled_with := ""
var _contents: Node3D


func setup(station_kind: String, the_game: Node, box: Vector3) -> void:
	super(station_kind, the_game, box)
	_index = int(kind.trim_prefix("cold_"))
	takes = ["cart"]


## "" on a day without a starter: the shelf stays empty.
func food() -> String:
	return Menu.cold(game.service.rules())[_index]


func prompt(hand) -> String:
	return "E : remplir la vitrine" if _shelves().any(func(shelf): return shelf.room_for(hand) > 0) else ""


func _use(peer: int, hand) -> void:
	for shelf: Node3D in _shelves():
		shelf.fill(peer, hand)


func _shelves() -> Array:
	return [game.stations.cold_0, game.stations.cold_1]


## How many of what a cook brings go on this shelf.
func room_for(hand) -> int:
	return mini(_offered(hand), Config.DISH_MAX - count)


func fill(peer: int, hand) -> void:
	var added := room_for(hand)
	if added <= 0:
		return
	count += added
	refresh()
	if hand.t == "cart":
		game.stations.cart.take(Menu.FOODS[food()].ready, added)
		return
	hand.n -= added
	if hand.n <= 0:
		game.hands.empty(peer)


## How many a cook brings, in their hands or on the trolley.
func _offered(hand) -> int:
	if food() == "":
		return 0
	var ready: String = Menu.FOODS[food()].ready
	if Items.is_type(hand, "cart"):
		return game.stations.cart.carried.get(ready, 0)
	return hand.n if Items.is_type(hand, ready) else 0


## A shelf between two posts; the top one also carries the roof and its lamp.
func _build() -> void:
	Shapes.rbox(self, Vector3(size.x, 0.035, size.z), Vector3(0, -top + 0.018, 0), Palette.CREAM if _index == 0 else Palette.PAPER, 0.012, "enamel")
	Shapes.rbox(self, Vector3(size.x, 0.045, 0.02), Vector3(0, -top + 0.03, front), Palette.MUSTARD, 0.008, "enamel")
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(self, Vector3(0.025, size.y, size.z - 0.04), Vector3(side * (size.x / 2.0 - 0.012), 0, 0), Color(0.85, 0.95, 1.0, 0.25), 0.006)
		for z: float in [-1.0, 1.0]:
			Shapes.cylinder(self, 0.013, size.y, Vector3(side * (size.x / 2.0 - 0.012), 0, z * (size.z / 2.0 - 0.02)), Palette.CREAM)
	if _index == 1:
		Shapes.rbox(self, Vector3(size.x + 0.05, 0.05, size.z + 0.04), Vector3(0, top + 0.02, 0), Palette.COUNTER_BLUE, 0.02, "enamel")
		var lamp := Shapes.rbox(self, Vector3(size.x - 0.12, 0.012, 0.05), Vector3(0, top - 0.01, front + 0.08), Color.WHITE, 0.004)
		lamp.material_override = Materials.glowing(Color(0.95, 0.98, 1.0), Color(0.7, 0.85, 0.95))
	else:
		Shapes.shadow(self, Vector2(size.x, size.z), Vector3(0, -top + 0.002, 0), 0.06, 0.4)
	_contents = Shapes.pivot(self, Vector3(0, -top + 0.037, 0))


func _look() -> Array:
	return [food(), count]


func _update_look() -> void:
	if _filled_with != food():
		_filled_with = food()
		units.clear()
		for piece in _contents.get_children():
			piece.queue_free()
		for i in Config.DISH_MAX if food() != "" else 0:
			units.append(Food.helping(_contents, Vector3(-0.24 + (i % 4) * 0.16, 0, -0.165 + int(i / 4.0) * 0.11), food()))
			Settle.whole(units[-1])
	super()
