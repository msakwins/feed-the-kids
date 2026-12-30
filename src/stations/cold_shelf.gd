extends "res://src/stations/station.gd"
## Where kids help themselves in the dining hall, once they have their meal: cold_0 holds today's starter
## (starter_shelves.gd), cold_1 the desserts (dessert_fridge.gd). Cooks fill them, from the trolley or by
## hand. Each one taken brings a coin. They stand where Config.BUFFET says, by the size of the school.

const Menu = preload("res://src/game/menu.gd")

var holds := 0  # helpings
var fills := ""  # what cooks read
var _index := 0
var _filled_with := ""
var _contents: Node3D


func setup(station_kind: String, the_game: Node, box: Vector3) -> void:
	super(station_kind, the_game, box)
	_index = int(kind.trim_prefix("cold_"))
	takes = ["cart"]
	from_crates = Config.CRATE


## They come with the first starter, and with the first dessert.
func used_today() -> bool:
	return game.service.level >= [Config.STARTERS_FROM, Config.DESSERTS_FROM][_index] or game.is_loaded and food() != ""


## "" on a day without a starter: the shelves stay empty.
func food() -> String:
	return Menu.cold(game.service.rules())[_index]


func prompt(hand) -> String:
	return fills if _room_for(hand) > 0 else ""


func _use(peer: int, hand) -> void:
	var added := _room_for(hand)
	if added <= 0:
		return
	count += added
	if hand.t == "cart":
		game.stations.cart.take(Menu.FOODS[food()].ready, added)
		return
	hand.n -= added
	if hand.n <= 0:
		game.hands.empty(peer)


## A kid takes one. Returns what it is, "" = nothing left.
func help_yourself() -> String:
	return food() if take_one() else ""


## How many of what a cook brings go here, in their hands or on the trolley.
func _room_for(hand) -> int:
	if food() == "":
		return 0
	var ready: String = Menu.FOODS[food()].ready
	var brought: int = game.stations.cart.carried.get(ready, 0) if Items.is_type(hand, "cart") else hand.n if Items.is_type(hand, ready) else 0
	return mini(brought, holds - count)


## Where each helping stands, the first ones on the highest shelf.
func _spots() -> Array:
	return []


func _helping_scale() -> float:
	return 1.0


func _look() -> Array:
	return [food(), count]


func _update_look() -> void:
	if _filled_with != food():
		_filled_with = food()
		units.clear()
		for piece in _contents.get_children():
			piece.queue_free()
		for at: Vector3 in _spots() if food() != "" else []:
			units.append(Settle.copy(_contents, at, "helping|" + food(), Food.helping.bind(Vector3.ZERO, food())))
			units[-1].scale *= _helping_scale()
	super()


## The light behind the shelves.
func _lit_back(wide: Vector2, at: Vector3) -> void:
	Shapes.rbox(self, Vector3(wide.x, wide.y, 0.012), at, Color.WHITE, 0.004).material_override = Materials.glowing(Color(0.95, 0.93, 0.86), Color(0.4, 0.38, 0.32), 0.5)


func cooks_or_serves() -> bool:
	return true
