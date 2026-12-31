extends "res://src/stations/station.gd"
## A place on the counter for the dish that cooks carry, or two of the same, to fill kids' plates from.
## Any of today's foods goes in any empty one, and more of the same after that.
## With empty hands they take the food out again, to put it elsewhere.

const Menu = preload("res://src/game/menu.gd")

const ROUND := 0.9  # so that two tarts have room

const APART := 5  # pictures between two foods that are made ready: together, they would be felt

var _index := 0
var _made := {}  # food of today -> [all of it, its two dishes, how far they are from the middle], hidden until it is brought
var _wait := 0
var _holds := ""  # the last food put in it
var _contents: Node3D


func setup(station_kind: String, the_game: Node, box: Vector3) -> void:
	super(station_kind, the_game, box)
	_index = int(kind.trim_prefix("dish_"))


func used_today() -> bool:
	return _index < Config.DISHES_MAX


## "" = empty.
func food() -> String:
	return _holds if count > 0 else ""


## Host: so many helpings of `what` are in it.
func put(what: String, n: int) -> void:
	_holds = what
	count = n
	refresh()


func reset() -> void:
	super()
	var today: Array = game.service.foods()
	if game.service.fast and _index < today.size():
		put(today[_index], Config.DISH_FAST)


## Today's food that a cook brings, ready to serve, or "".
func _brought(hand) -> String:
	if hand == null:
		return ""
	for each: String in game.service.foods():
		if Menu.FOODS[each].ready == hand.t:
			return each
	return ""


func prompt(hand) -> String:
	var brought := _brought(hand)
	if brought != "":
		return "E : poser le plat" if food() in ["", brought] and count < Config.DISH_MAX else ""
	if hand == null and count > 0:
		return "E : reprendre · " + Menu.FOODS[food()].menu
	return "E : servir " + Menu.FOODS[food()].name if _can_serve(hand) else ""


func _use(peer: int, hand) -> void:
	var brought := _brought(hand)
	if brought != "":
		if not food() in ["", brought]:
			return
		_holds = brought
		var added := mini(hand.n, Config.DISH_MAX - count)
		count += added
		hand.n -= added
		if hand.n <= 0:
			game.hands.empty(peer)
	elif hand == null and count > 0:
		var n := mini(count, Config.TRAY)
		game.hands.give(peer, {"t": Menu.FOODS[food()].ready, "n": n})
		count -= n
	elif _can_serve(hand):
		hand.on.append(food())
		count -= 1


## On any plate with room for it, even if no kid asked for it.
func _can_serve(hand) -> bool:
	return count > 0 and Items.is_meal(hand) and Items.has_room_for(hand, food())


func _build() -> void:
	_contents = Shapes.pivot(self, Vector3(0, -top + 0.001, 0))


func enlarge(times: float) -> void:
	_contents.scale = Vector3.ONE * times


## Each food of the day is made ready before anyone brings it.
func _process(_delta: float) -> void:
	_wait -= 1
	if _wait > 0 or not game.is_loaded:
		return
	_wait = APART * Config.DISHES_MAX + _index * APART
	var today: Array = game.service.foods()
	for old: String in _made.keys():
		if not old in today and old != food():
			_made[old][0].queue_free()
			_made.erase(old)
	for each: String in today:
		if not _made.has(each):
			_make(each)
			return


func snapshot() -> Array:
	return super() + [_holds]


func apply_snapshot(data: Array) -> void:
	super(data)
	_holds = data[4]


func _look() -> Array:
	return [_holds, count]


func _update_look() -> void:
	if food() != "" and not _made.has(food()):
		_make(food())
	for each: String in _made:
		_made[each][0].visible = each == food()
	if food() != "":
		for i in 2:
			var here := clampi(count - i * Config.TRAY, 0, Config.TRAY)
			_made[food()][1][i].visible = here > 0
			if here > 0:
				_made[food()][1][i].leave(here)
			_made[food()][1][i].position *= Vector3(0, 1, 0)
			if count > Config.TRAY:  # alone, it is in the middle
				_made[food()][1][i].position += _made[food()][2] * (-1.0 if i == 0 else 1.0)
	super()


## What cooks carry it in: one, and room for another one.
func _make(what: String) -> void:
	var all := Shapes.pivot(_contents)
	all.visible = false
	var both: Array[Node3D] = []
	var aside := Vector3.ZERO  # how far from the middle, when there are two
	for i in 2:
		var view := HandView.new()
		view.is_near = false
		view.is_served = true
		all.add_child(view)
		view.show_hand({"t": Menu.FOODS[what].ready, "n": Config.TRAY})
		var room: AABB = view.bounds()
		if room.size.z > 0.36:  # round ones, slantwise: they fit in a short place
			view.scale = Vector3.ONE * ROUND
			view.position.y = -room.position.y * ROUND
			aside = Vector3(0.157, 0, 0.128)
		else:
			view.position.y = -room.position.y
			aside = Vector3(0, 0, size.z / 4.0 - 0.002)
		for left in [Config.TRAY / 2, 1, Config.TRAY]:  # made now: the game must not wait once kids are served
			view.leave(left)
		var under := Shapes.shadow(view, Vector2(room.size.x, room.size.z) * 0.93, Vector3(0, room.position.y + 0.001, 0), 0.045, 0.55, aside.x > 0.0)
		under.name = "Shadow"
		both.append(view)
	_made[what] = [all, both, aside]


func cooks_or_serves() -> bool:
	return true
