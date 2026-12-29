extends "res://src/stations/wheeled.gd"
## A big trolley in the hall where kids slide in their used trays. Cooks push it to
## the kitchen, empty the trays one by one over the bin, load the dishwasher, and bring it back.
## Kids use it wherever it stands in the hall. While it is full or away, they leave their trays on the tables.

const Playground = preload("res://src/world/playground.gd")
const Messes = preload("res://src/game/messes.gd")

var scraped := 0  # how many trays have no leftovers any more
var _food: Array[Node3D] = []  # the leftovers on each tray


func _init() -> void:
	bar = Vector3(0.36, 0.5, 0.33)
	takes = []


func reset() -> void:
	scraped = 0
	super()


## The second one comes from the shop.
func used_today() -> bool:
	return kind != "trolley_2" or game.layout.how_many(kind) > 1


func is_here() -> bool:
	return visible and pusher() == null and position.z < Messes.KITCHEN and not Playground.holds(position)


func has_room() -> bool:
	return is_here() and count < Config.TROLLEY_MAX


func add_tray() -> void:
	count += 1
	_uses += 1
	refresh()


## Those of a table, from who pushes it. False: no room.
func load_trays(trays: Dictionary) -> bool:
	if count + trays.n > Config.TROLLEY_MAX:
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
	return "Prendre les plateaux" if count > 0 and (hand == null or Items.is_type(hand, "dirty") and hand.n < Config.BATCH) else ""


func hand_over(hand, _what: String) -> Dictionary:
	return take(Config.BATCH - (0 if hand == null else hand.n))


func to_scrape() -> int:
	return count - scraped


func prompt(hand) -> String:
	if hand == null:
		return "E : pousser le chariot"
	return "E : poser sur le chariot" if Items.is_type(hand, "dirty") and count < Config.TROLLEY_MAX else ""


func _use(peer: int, hand) -> void:
	if pusher() != null:
		return
	if hand == null:
		game.hands.give(peer, {"t": kind})
	elif Items.is_type(hand, "dirty"):
		var n := mini(hand.n, Config.TROLLEY_MAX - count)
		var unscraped := mini(n, hand.w)
		count += n
		scraped += n - unscraped
		hand.n -= n
		hand.w -= unscraped
		if hand.n <= 0:
			game.hands.empty(peer)


func snapshot() -> Array:
	return super() + [scraped]


func apply_snapshot(data: Array) -> void:
	super(data)
	scraped = data[6]


func _look() -> Array:
	return [count, scraped]


func _update_look() -> void:
	super()
	for i in _food.size():
		_food[i].visible = i >= scraped


func _build() -> void:
	for x: float in [-0.38, 0.38]:
		for z: float in [-0.27, 0.27]:
			Shapes.rbox(self, Vector3(0.035, 1.2, 0.035), Vector3(x, 0.02, z), Palette.STEEL, 0.01)
			Shapes.sphere(self, 0.045, 0.09, Vector3(x, -top + 0.045, z), Palette.DARK)
	for y: float in [-0.52, 0.62]:
		Shapes.rbox(self, Vector3(0.8, 0.03, 0.58), Vector3(0, y, 0), Palette.STEEL, 0.008)
	Shapes.cylinder(self, 0.016, 0.76, Vector3(0, bar.y, bar.z), Palette.MUSTARD).rotation.z = PI / 2.0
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
