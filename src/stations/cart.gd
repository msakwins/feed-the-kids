extends "res://src/stations/wheeled.gd"
## The trolley that brings starters and desserts to the cold display.

const Menu = preload("res://src/game/menu.gd")

const SHELVES := [0.31, -0.02]  # the starters above, the desserts below

var carried := {}  # what is on it -> how many, at most Config.DISH_MAX of each
var _filled_with := []
var _pieces: Array = [[], []]  # on each shelf
var _on_shelves: Node3D


func _init() -> void:
	bar = Vector3(0.2, 0.46, 0.53)
	from_crates = Config.CRATE


func reset() -> void:
	carried = {}
	super()


## Takes what fits from `n` things; returns how many that is.
func add(food: String, n: int) -> int:
	var added := mini(n, Config.DISH_MAX - carried.get(food, 0))
	carried[food] = carried.get(food, 0) + added
	_uses += 1
	refresh()
	return added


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


## What is on that shelf, or else on the other one.
func _looked_at(what: String) -> String:
	var there := _today().filter(func(ready): return ready != "" and carried.get(ready, 0) > 0)
	return what if what in there else "" if there.is_empty() else there[0]


## What is on the shelf the crosshair is on.
func look_in(eye: Vector3, way: Vector3, _hand) -> String:
	var high := SHELVES.map(func(y): return (to_global(Vector3(0, y + 0.08, 0)) - eye).cross(way.normalized()).length())
	return _today()[0 if high[0] < high[1] else 1]


func prompt(hand) -> String:
	if hand == null:
		return "E : pousser le chariot"
	return "E : poser sur le chariot" if hand.t in _today() and carried.get(hand.t, 0) < Config.DISH_MAX else ""


func _use(peer: int, hand) -> void:
	if pusher() != null:
		return
	if hand == null:
		game.hands.give(peer, {"t": kind})
	elif hand.t in _today():
		hand.n -= add(hand.t, hand.n)
		if hand.n <= 0:
			game.hands.empty(peer)


## Today's starter ("" = none) and dessert, ready to eat.
func _today() -> Array:
	return Menu.cold(game.service.rules()).map(func(food): return Menu.FOODS[food].ready if food != "" else "")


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
	for y: float in SHELVES + [-0.34]:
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
	var foods := Menu.cold(game.service.rules())
	if _filled_with != foods:
		_filled_with = foods
		for piece in _on_shelves.get_children():
			piece.queue_free()
		for shelf in 2:
			_pieces[shelf] = []
			for i in Config.DISH_MAX if foods[shelf] != "" else 0:
				var at := Vector3(-0.21 + (i % 4) * 0.14, SHELVES[shelf] + 0.014, -0.26 + int(i / 4.0) * 0.17)
				_pieces[shelf].append(Settle.copy(_on_shelves, at, "helping|" + foods[shelf], Food.helping.bind(Vector3.ZERO, foods[shelf])))
	for shelf in 2:
		for i in _pieces[shelf].size():
			_pieces[shelf][i].visible = i < carried.get(_today()[shelf], 0)
