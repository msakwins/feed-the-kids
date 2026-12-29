extends "res://src/stations/wheeled.gd"
## The trolley that brings starters and desserts to the cold display.

const Menu = preload("res://src/game/menu.gd")

const SHELVES := [0.31, -0.02, -0.34]  # the starters above, then the two desserts

var carried := {}  # what is on it -> how many, at most Config.DISH_MAX on each shelf
var _laid := []  # on each shelf, what is on each place
var _pieces := []
var _on_shelves: Node3D


func _init() -> void:
	bar = Vector3(0.2, 0.46, 0.53)
	from_crates = Config.CRATE
	for shelf in SHELVES:
		_laid.append([])
		_pieces.append([])


func reset() -> void:
	carried = {}
	super()


## Takes what fits from `n` things; returns how many that is.
func add(food: String, n: int) -> int:
	var added := mini(n, room_for(food))
	carried[food] = carried.get(food, 0) + added
	_uses += 1
	refresh()
	return added


## How many more it takes. 0 when it is not for today.
func room_for(food: String) -> int:
	for some: Array in _today():
		if food in some:
			return Config.DISH_MAX - _on_shelf(some).size()
	return 0


func take(food: String, n: int) -> void:
	carried[food] -= n
	_uses += 1
	refresh()


func words_to_take(hand, what: String) -> String:
	var ready := _looked_at(what)
	return "Prendre · " + Items.CARDS[ready][1] if ready != "" and (hand == null or hand.t == ready and hand.n < Config.BATCH) else ""


func hand_over(hand, what: String) -> Dictionary:
	var ready := _looked_at(what)
	var n := mini(carried[ready], Config.BATCH - (0 if hand == null else hand.n))
	take(ready, n)
	return {"t": ready, "n": n}


## That, or else the first thing there is.
func _looked_at(what: String) -> String:
	var there: Array = _today().reduce(func(all, some): return all + some, []).filter(func(ready): return carried.get(ready, 0) > 0)
	return what if what in there else "" if there.is_empty() else there[0]


## What the crosshair is closest to, "" = nothing on it.
func look_in(eye: Vector3, way: Vector3, _hand) -> String:
	var out := ""
	var near := INF
	for shelf in SHELVES.size():
		for i in _laid[shelf].size():
			var away := (to_global(_at(shelf, i) + Vector3(0, 0.04, 0)) - eye).cross(way.normalized()).length()
			if away < near:
				near = away
				out = _laid[shelf][i]
	return out


func prompt(hand) -> String:
	if hand == null:
		return "E : pousser le chariot"
	return "E : poser sur le chariot" if room_for(hand.t) > 0 else ""


func _use(peer: int, hand) -> void:
	if pusher() != null:
		return
	if hand == null:
		game.hands.give(peer, {"t": kind})
	elif room_for(hand.t) > 0:
		hand.n -= add(hand.t, hand.n)
		if hand.n <= 0:
			game.hands.empty(peer)


## What can go on each shelf today, ready to eat.
func _today() -> Array:
	return Menu.cold(game.service.rules()).map(Menu.fills)


## One by one, what there is of these.
func _on_shelf(some: Array) -> Array:
	var out := []
	for ready: String in some:
		for i in carried.get(ready, 0):
			out.append(ready)
	return out


func _at(shelf: int, i: int) -> Vector3:
	return Vector3(-0.21 + (i % 4) * 0.14, SHELVES[shelf] + 0.014, -0.26 + int(i / 4.0) * 0.17)


func snapshot() -> Array:
	return super() + [carried]


func apply_snapshot(data: Array) -> void:
	super(data)
	carried = data[6]


## Three shelves between four posts, a push bar on the cook's side, wheels.
func _build() -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var at := Vector3(x * (size.x / 2.0 - 0.03), 0, z * (size.z / 2.0 - 0.06))
			Shapes.cylinder(self, 0.016, size.y - 0.14, at + Vector3(0, 0.05, 0), Palette.STEEL)
			Shapes.cylinder(self, 0.05, 0.035, at + Vector3(0, -top + 0.05, 0), Palette.DARK).rotation.z = PI / 2.0
	for y: float in SHELVES:
		Shapes.rbox(self, Vector3(size.x, 0.025, size.z - 0.06), Vector3(0, y, 0), Palette.CREAM, 0.01, "enamel")
		Shapes.frame(self, Vector2(size.x, size.z - 0.06), y + 0.01, 0.016, 0.035, Palette.COUNTER_BLUE)
	# The bar comes toward the cook on two bent arms.
	for x: float in [-1.0, 1.0]:
		var foot := Vector3(x * (size.x / 2.0 - 0.03), top - 0.05, size.z / 2.0 - 0.06)
		var end := Vector3(foot.x, bar.y, bar.z)
		var bent := Shapes.cylinder(self, 0.015, foot.distance_to(end), (foot + end) / 2.0, Palette.STEEL)
		bent.rotation.x = atan2(end.z - foot.z, end.y - foot.y)
		Shapes.sphere(self, 0.026, 0.052, end, Palette.MUSTARD)
	Shapes.cylinder(self, 0.02, size.x - 0.06, Vector3(0, bar.y, bar.z), Palette.MUSTARD).rotation.z = PI / 2.0
	_on_shelves = Shapes.pivot(self)


func _look() -> Array:
	return [_today(), carried.duplicate()]


func _update_look() -> void:
	var today := _today()
	for shelf in SHELVES.size():
		var now := _on_shelf(today[shelf])
		for i in maxi(now.size(), _pieces[shelf].size()):
			var ready: String = now[i] if i < now.size() else ""
			if i < _pieces[shelf].size():
				if _laid[shelf][i] == ready:
					continue
				_pieces[shelf][i].queue_free()
			else:
				_pieces[shelf].append(null)
			if ready != "":
				var food := Menu.served_as(ready)
				_pieces[shelf][i] = Settle.copy(_on_shelves, _at(shelf, i), "helping|" + food, Food.helping.bind(Vector3.ZERO, food))
		_pieces[shelf].resize(now.size())
		_laid[shelf] = now
