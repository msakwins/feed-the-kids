extends "res://src/stations/wheeled.gd"
## The trolley that brings starters and desserts to the cold display. A shelf without any takes two crates instead.

const Menu = preload("res://src/game/menu.gd")
const Crate = preload("res://src/art/crate.gd")

const SHELVES := [0.31, -0.02, -0.34]  # the starters above, then the two desserts

const CRATE := "crate "  # and its number: what the crosshair is on
const ON_TOP := [4, 5, 2, 3, 0, 1]  # which place gets a crate first: the lowest shelf

var crates := [[], [], [], [], [], []]  # two on each shelf, [good, how many] or []
var _boxes: Node3D
var _upper: CollisionShape3D  # of the crates on the highest shelf: cooks aim at them too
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
	crates = [[], [], [], [], [], []]
	super()


# --- Crates ---

func all_crates() -> Array:
	return crates.filter(func(crate): return not crate.is_empty())


## A crate of today's cold food is opened, any other one stays shut.
func _opens(hand) -> bool:
	return super(hand) and room_for(hand.good) > 0


func _free_places() -> Array:
	var today := _today()
	return ON_TOP.filter(func(i): return crates[i].is_empty() and _on_shelf(today[int(i / 2.0)]).is_empty())


func room() -> int:
	return _free_places().size()


func put_on(crate: Array) -> void:
	crates[_free_places()[0]] = crate
	_uses += 1
	refresh()


func take_off(crate: Array) -> void:
	crates[crates.rfind(crate)] = []
	_uses += 1
	refresh()


func _has_crates(shelf: int) -> bool:
	return not (crates[shelf * 2].is_empty() and crates[shelf * 2 + 1].is_empty())


## From its middle.
static func _crate_at(i: int) -> Vector3:
	return Vector3(0, SHELVES[int(i / 2.0)] + 0.013, -0.187 if i % 2 == 0 else 0.187)


# --- Starters and desserts ---


## Takes what fits from `n` things; returns how many that is.
func add(food: String, n: int) -> int:
	var added := mini(n, room_for(food))
	carried[food] = carried.get(food, 0) + added
	_uses += 1
	refresh()
	return added


## How many more it takes. 0 when it is not for today.
func room_for(food: String) -> int:
	var today := _today()
	for shelf in today.size():
		if food in today[shelf]:
			return 0 if _has_crates(shelf) else Config.DISH_MAX - _on_shelf(today[shelf]).size()
	return 0


func take(food: String, n: int) -> void:
	carried[food] -= n
	_uses += 1
	refresh()


func words_to_take(hand, what: String) -> String:
	var box := _crate_looked_at(what)
	if box >= 0:
		return "Prendre · " + Menu.GOODS[crates[box][0]].name if hand == null else ""
	var ready := _looked_at(what if hand == null else hand.t)
	return "Prendre · " + Items.CARDS[ready][1] if ready != "" and (hand == null or hand.t == ready and hand.n < Config.TRAY) else ""


func hand_over(hand, what: String) -> Dictionary:
	var box := _crate_looked_at(what)
	if box >= 0:
		var crate: Array = crates[box]
		crates[box] = []
		_uses += 1
		refresh()
		return {"t": "crate", "good": crate[0], "n": crate[1]}
	var ready := _looked_at(what if hand == null else hand.t)  # more of the same, whatever is next to it
	var n := mini(carried[ready], Config.TRAY - (0 if hand == null else hand.n))
	take(ready, n)
	return {"t": ready, "n": n}


## Its number, or -1. When they look at nothing, food comes first.
func _crate_looked_at(what: String) -> int:
	if what.begins_with(CRATE):
		var i := what.trim_prefix(CRATE).to_int()
		return i if i >= 0 and i < crates.size() and not crates[i].is_empty() else -1
	return crates.find_custom(func(crate): return not crate.is_empty()) if _looked_at(what) == "" else -1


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
	for i in crates.size():
		var at := to_global(_crate_at(i) + Vector3(0, Crate.SIZE.y / 2.0, 0)) - eye
		if not crates[i].is_empty() and at.cross(way.normalized()).length() < near:
			near = at.cross(way.normalized()).length()
			out = CRATE + str(i)
	return out


func prompt(hand) -> String:
	if hand == null:
		return "E : pousser le chariot"
	return "E : poser sur le chariot" if room_for(hand.t) > 0 or hand.t == "crate" and room() > 0 else ""


func _use(peer: int, hand) -> void:
	if pusher() != null:
		return
	if hand == null:
		game.hands.give(peer, {"t": kind})
	elif hand.t == "crate":
		if room() > 0:
			put_on([hand.good, hand.n])
			game.hands.empty(peer)
	elif room_for(hand.t) > 0:
		hand.n -= add(hand.t, hand.n)
		if hand.n <= 0:
			game.hands.empty(peer)


## What can go on each shelf today, ready to eat: the starters together, then each dessert.
func _today() -> Array:
	var day: Dictionary = game.service.rules()
	var starters: Array = Menu.starters(day).reduce(func(all, food): return all + Menu.fills(food), [])
	return [starters] + range(2).map(func(i): return Menu.fills(day.desserts[i]) if i < day.desserts.size() else [])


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
	return super() + [carried, crates]


func apply_snapshot(data: Array) -> void:
	super(data)
	carried = data[6]
	crates = data[7]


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
	_boxes = Shapes.pivot(self)
	_upper = CollisionShape3D.new()
	_upper.shape = BoxShape3D.new()
	_upper.shape.size = Vector3(Crate.SIZE.x, Crate.SIZE.y, Crate.SIZE.z * 2.0)
	_upper.position = Vector3(0, SHELVES[0] + 0.013 + Crate.SIZE.y / 2.0, 0)
	_upper.disabled = true
	add_child(_upper)


func _look() -> Array:
	return [_today(), carried.duplicate(), crates.duplicate()]


func _update_look() -> void:
	_upper.disabled = not _has_crates(0)
	Crate.pile(_boxes, crates, func(i: int) -> Array:
		return [_crate_at(i), 0.0])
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
