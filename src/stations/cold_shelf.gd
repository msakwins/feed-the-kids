extends "res://src/stations/station.gd"
## Where kids help themselves: cold_0 holds the day's starters, on the serving counter (starter_fridge.gd), cold_1 the
## desserts, in the dining hall (dessert_fridge.gd). Cooks fill them, from the trolley or by hand. Each one taken brings
## a coin. When there are two foods, each has its own shelves.

const Menu = preload("res://src/game/menu.gd")

var holds := 0  # helpings
var fills := ""  # what cooks read
var _index := 0
var _places := []  # what is on each one (see _spots), "" = nothing: a food of menu.gd
var _laid := []  # the same, as it looks
var _pieces := []
var _contents: Node3D


func setup(station_kind: String, the_game: Node, box: Vector3) -> void:
	super(station_kind, the_game, box)
	_index = int(kind.trim_prefix("cold_"))
	takes = ["cart"]
	from_crates = Config.CRATE
	for list: Array in [_places, _laid, _pieces]:
		list.resize(holds)
	_places.fill("")
	_laid.fill("")


func reset() -> void:
	_places.fill("")
	super()


## They come with the first starter, and with the first dessert.
func used_today() -> bool:
	return game.service.level >= [Config.STARTERS_FROM, Config.DESSERTS_FROM][_index] or game.is_loaded and not foods().is_empty()


## What goes here today. Nothing on a day without a starter: the shelves stay empty.
func foods() -> Array:
	return Menu.starters(game.service.rules()) if _index == 0 else game.service.rules().desserts


func prompt(hand) -> String:
	return fills if not _fitting(hand).is_empty() else ""


func _use(peer: int, hand) -> void:
	var fitting := _fitting(hand)
	for ready: String in fitting:
		for place: int in fitting[ready]:
			_places[place] = Menu.served_as(ready)
		if hand.t == "cart":
			game.stations.cart.take(ready, fitting[ready].size())
			continue
		hand.n -= fitting[ready].size()
		if hand.n <= 0:
			game.hands.empty(peer)
	count = _filled(_places).size()


## Either food, while there is some of both. Returns what it is, "" = nothing left.
func help_yourself() -> String:
	var shelves := range(foods().size()).map(func(food): return _filled(_places_of(food).map(func(place): return _places[place]))).filter(func(some): return not some.is_empty())
	if shelves.is_empty():
		return ""
	var taken: String = shelves.pick_random().pick_random()
	_places[_places.rfind(taken)] = ""
	count -= 1
	refresh()
	return taken


## The menu changed: what is no longer on it goes.
func keep_todays() -> void:
	for i in holds:
		if not foods().any(func(food): return _places[i] != "" and Menu.fills(food).any(func(ready): return Menu.served_as(ready) == _places[i])):
			_places[i] = ""
	count = _filled(_places).size()
	refresh()


## What a cook brings, in their hands or on the trolley, that goes here: ready -> the places for it.
func _fitting(hand) -> Dictionary:
	var out := {}
	if hand == null:
		return out
	var brought: Dictionary = game.stations.cart.carried if hand.t == "cart" else {hand.t: hand.n} if hand.has("n") else {}
	var today := foods()
	for i in today.size():
		var free := _places_of(i).filter(func(place): return _places[place] == "")
		for ready: String in Menu.fills(today[i]):
			var some := free.slice(0, brought.get(ready, 0))
			if not some.is_empty():
				out[ready] = some
				free = free.slice(some.size())
	return out


## The first of the day's foods below, the other one above. One alone goes everywhere.
func _places_of(food: int) -> Array:
	var half := int(holds / 2.0)
	if foods().size() == 1:
		return range(half, holds) + range(half)
	return range(half, holds) if food == 0 else range(half)


func _filled(some: Array) -> Array:
	return some.filter(func(food): return food != "")


## Where each helping stands, those of the highest shelf first.
func _spots() -> Array:
	return []


func _helping_scale() -> float:
	return 1.0


func snapshot() -> Array:
	return super() + [_places]


func apply_snapshot(data: Array) -> void:
	super(data)
	_places = data[4]


func _look() -> Array:
	return _places.duplicate()


func _update_look() -> void:
	var spots := _spots()
	for i in holds:
		if _laid[i] == _places[i]:
			continue
		_laid[i] = _places[i]
		if _pieces[i] != null:
			_pieces[i].queue_free()
			_pieces[i] = null
		if _places[i] != "":
			_pieces[i] = Settle.copy(_contents, spots[i], "helping|" + _places[i], Food.helping.bind(Vector3.ZERO, _places[i]))
			_pieces[i].scale *= _helping_scale() * (1.45 if _places[i] == "galette" else 1.0)  # as big as a slice of tart
			if _places[i] == "tart":  # its point toward the kids
				_pieces[i].rotation.y = PI + 0.45


## The light behind the shelves.
func _lit_back(wide: Vector2, at: Vector3) -> void:
	Shapes.rbox(self, Vector3(wide.x, wide.y, 0.012), at, Color.WHITE, 0.004).material_override = Materials.glowing(Color(0.95, 0.93, 0.86), Color(0.4, 0.38, 0.32), 0.5)


func cooks_or_serves() -> bool:
	return true
