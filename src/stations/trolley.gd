extends "res://src/stations/wheeled.gd"
## A big trolley in the hall where kids slide in their used trays. Cooks push it to
## the kitchen, empty the trays one by one over the bin, load the dishwasher, and bring it back.
## Kids use it wherever it stands in the hall. While it is full or away, they leave their trays on the tables.
## Without trays, it takes crates instead, one on the other.

const Playground = preload("res://src/world/playground.gd")
const Messes = preload("res://src/game/messes.gd")
const Menu = preload("res://src/game/menu.gd")
const Crate = preload("res://src/art/crate.gd")

const CRATES := 3

var scraped := 0  # how many trays have no leftovers any more
var crates := []  # each one [good, how many]
var towed := false  # by the little train (robots/hauler.gd)
var _food: Array[Node3D] = []  # the leftovers on each tray
var _boxes: Node3D


func _init() -> void:
	bar = Vector3(0.25, 0.28, 0.35)  # hands are as far apart as shoulders
	ahead = 0.69  # its bar as close to the cook as those of the others
	takes = []


func reset() -> void:
	scraped = 0
	crates = []
	towed = false
	super()


# --- Crates ---

func all_crates() -> Array:
	return crates


## None while a kid brings a tray.
func room() -> int:
	return 0 if count > 0 or not used_today() or game.kids.get_children().any(func(kid): return kid.state == "to_" + kind) else CRATES - crates.size()


func put_on(crate: Array) -> void:
	crates.append(crate)
	_uses += 1
	refresh()


func take_off(crate: Array) -> void:
	crates.remove_at(crates.rfind(crate))
	_uses += 1
	refresh()


# --- Trays ---


## The second one comes from the shop.
func used_today() -> bool:
	return kind != "trolley_2" or game.layout.how_many(kind) > 1


func is_here() -> bool:
	return visible and not towed and crates.is_empty() and pusher() == null and position.z < Messes.KITCHEN and not Playground.holds(position)


func has_room() -> bool:
	return is_here() and count < Config.TROLLEY_MAX


## Nobody can take it then.
func _is_ridden() -> bool:
	return towed


func add_tray() -> void:
	count += 1
	_uses += 1
	refresh()


## Those of a table, from who pushes it. False: no room.
func load_trays(trays: Dictionary) -> bool:
	if count + trays.n > Config.TROLLEY_MAX or not crates.is_empty():
		return false
	count += trays.n
	scraped += trays.n - trays.w
	_uses += 1
	refresh()
	return true


## One more tray without its leftovers.
func scrape() -> void:
	scraped += 1
	_uses += 1
	refresh()


## Some of the trays go, those with leftovers first.
func take(most: int) -> Dictionary:
	var n := mini(count, most)
	var unscraped := mini(n, to_scrape())
	count -= n
	scraped -= n - unscraped
	_uses += 1
	refresh()
	return {"t": "dirty", "n": n, "w": unscraped}


func words_to_take(hand, _what: String) -> String:
	if not crates.is_empty():
		return "Prendre · " + Menu.GOODS[crates[-1][0]].name if hand == null else ""
	return "Prendre les plateaux" if count > 0 and (hand == null or Items.is_type(hand, "dirty") and hand.n < Config.TRAY) else ""


func hand_over(hand, _what: String) -> Dictionary:
	if not crates.is_empty():
		var crate: Array = crates[-1]
		take_off(crate)
		return {"t": "crate", "good": crate[0], "n": crate[1]}
	return take(Config.TRAY - (0 if hand == null else hand.n))


func to_scrape() -> int:
	return count - scraped


func prompt(hand) -> String:
	if hand == null:
		return "E : pousser le chariot"
	return "E : poser sur le chariot" if _takes_trays(hand) or hand.t == "crate" and room() > 0 else ""


func _takes_trays(hand) -> bool:
	return Items.is_type(hand, "dirty") and count < Config.TROLLEY_MAX and crates.is_empty()


func _use(peer: int, hand) -> void:
	if pusher() != null:
		return
	if hand == null:
		game.hands.give(peer, {"t": kind})
	elif hand.t == "crate" and room() > 0:
		put_on([hand.good, hand.n])
		game.hands.empty(peer)
	elif _takes_trays(hand):
		var n := mini(hand.n, Config.TROLLEY_MAX - count)
		var unscraped := mini(n, hand.w)
		count += n
		scraped += n - unscraped
		hand.n -= n
		hand.w -= unscraped
		if hand.n <= 0:
			game.hands.empty(peer)


func snapshot() -> Array:
	return super() + [scraped, crates, towed]


func apply_snapshot(data: Array) -> void:
	super(data)
	scraped = data[6]
	crates = data[7]
	towed = data[8]


func _look() -> Array:
	return [count, scraped, crates.duplicate()]


func _update_look() -> void:
	super()
	for i in _food.size():
		_food[i].visible = i >= scraped
	Crate.pile(_boxes, crates, func(i: int) -> Array:
		return [Vector3(0, -0.503 + i * Crate.SIZE.y, 0), [0.04, -0.05, 0.03][i]])


func _build() -> void:
	for x: float in [-0.38, 0.38]:
		for z: float in [-0.27, 0.27]:
			Shapes.rbox(self, Vector3(0.035, 1.2, 0.035), Vector3(x, 0.02, z), Palette.STEEL, 0.01)
			Shapes.sphere(self, 0.045, 0.09, Vector3(x, -top + 0.045, z), Palette.DARK)
	for y: float in [-0.52, 0.62]:
		Shapes.rbox(self, Vector3(0.8, 0.03, 0.58), Vector3(0, y, 0), Palette.STEEL, 0.008)
	Shapes.cylinder(self, 0.016, 0.76, Vector3(0, bar.y, bar.z), Palette.MUSTARD).rotation.z = PI / 2.0
	for x: float in [-0.38, 0.38]:
		Shapes.rbox(self, Vector3(0.03, 0.03, bar.z - 0.25), Vector3(x, bar.y, (bar.z + 0.27) / 2.0), Palette.STEEL, 0.008)
	_boxes = Shapes.pivot(self)
	for i in Config.TROLLEY_MAX:
		var y := -0.42 + i * 0.17
		for x: float in [-0.36, 0.36]:  # the rails a tray slides on
			Shapes.rbox(self, Vector3(0.03, 0.015, 0.54), Vector3(x, y - 0.02, 0), Palette.STEEL_DARK, 0.004)
		var slot := Shapes.pivot(self, Vector3(0, y, 0))
		Tableware.tray(slot, Vector3(0.66, 0.02, 0.42), Vector3.ZERO)
		_food.append(Shapes.pivot(Tableware.plate(slot, Vector3(-0.08, 0.004, 0), 0.12, true)))
		Tableware.leftovers(_food[i], i)
		Tableware.glass(slot, Vector3(0.2, 0.039, -0.08))
		units.append(slot)


## The whole trolley gives a little when a tray goes in or out.
func _on_used() -> void:
	var tween := create_tween()
	for angle: float in [0.03, -0.02, 0.0]:
		tween.tween_property(self, "rotation:z", angle, 0.08)
