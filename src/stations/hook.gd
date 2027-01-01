extends "res://src/stations/station.gd"
## A place on the wall for something there is only one of: the broom, the
## medikit, the wrench or the fire extinguisher. The station has the name of what it holds.

const Extinguisher = preload("res://src/art/extinguisher.gd")
const Wrench = preload("res://src/art/wrench.gd")

const BROOM_SPOTS := [1, 2, 0, 3]  # from the left, in the order they are bought: one alone hangs in the middle
const APART := 0.25
const LOWER := 0.25  # one out of two, or their brushes would touch

var _thing: Node3D
var there := []  # which brooms hang here
var _brooms := []  # [its hook, the broom] for each
var _aimed := -1
var _brooms_seen := 1


func reset() -> void:
	super()
	there = range(_owned())
	_brooms_seen = _owned()
	count = 1 if kind != "broom" else there.size()
	refresh()


func _owned() -> int:
	return game.layout.how_many("brooms") if kind == "broom" and game.layout != null else 1


## Host: one more was bought.
func equip() -> void:
	super()
	if kind == "broom":
		for i in range(_brooms_seen, _owned()):
			if not i in there:
				there = there + [i]
		_brooms_seen = _owned()
		count = there.size()
		refresh()


func prompt(hand) -> String:
	if hand == null and count > 0:
		return "E : prendre " + Items.NAMES[kind]
	return "E : ranger " + Items.NAMES[kind] if Items.is_type(hand, kind) else ""


func _use(peer: int, hand) -> void:
	if kind == "broom":
		if hand == null and not there.is_empty():
			var one: int = int(asked) if asked.is_valid_int() and int(asked) in there else there[0]
			there = there.filter(func(i): return i != one)
			game.hands.give(peer, {"t": kind, "n": 1, "look": one})
		elif Items.is_type(hand, kind):
			there = there.filter(func(i): return i != hand.get("look", 0)) + [hand.get("look", 0)]
			game.hands.empty(peer)
		count = there.size()
	elif hand == null and count > 0:
		count = 0
		game.hands.give(peer, {"t": kind, "n": 1})
	elif Items.is_type(hand, kind):
		count = 1
		game.hands.empty(peer)


func _build() -> void:
	var wall := size.z / 2.0 - 0.01
	if kind == "broom":
		for i in HandView.BROOMS.size():
			var spot: int = BROOM_SPOTS[i]
			var hook := Shapes.pivot(self, Vector3((1.5 - spot) * APART, LOWER * (spot % 2 - 1) + 0.25, 0))
			Shapes.rbox(hook, Vector3(0.2, 0.06, 0.03), Vector3(0, 0.5, wall - 0.01), Palette.WOOD, 0.012, "wood")
			for side: float in [-1.0, 1.0]:
				Shapes.rbox(hook, Vector3(0.018, 0.022, 0.09), Vector3(side * 0.032, 0.5, wall - 0.05), Palette.STEEL_DARK, 0.007)
			var broom := Shapes.pivot(hook, Vector3(0, -0.02, wall - 0.075))
			HandView.broom(broom, i)
			_brooms.append([hook, broom])
	elif kind == "extinguisher":
		Shapes.wall_shadow(self, Vector2(0.2, 0.6), Vector3(0, -0.02, wall + 0.004), 0.08, 0.35).rotation.y = PI
		Shapes.rbox(self, Vector3(0.1, 0.46, 0.02), Vector3(0, 0, wall - 0.004), Palette.DARK, 0.01)
		for y: float in [-0.2, 0.1]:
			Shapes.rbox(self, Vector3(0.05, 0.03, 0.05), Vector3(0, y, wall - 0.03), Palette.DARK, 0.008)
		_thing = Shapes.pivot(self, Vector3(0, -0.31, wall - 0.12))
		Extinguisher.build(_thing)
	elif kind == "wrench":
		Shapes.wall_shadow(self, Vector2(0.2, 0.46), Vector3(0, -0.02, wall + 0.004), 0.08, 0.35).rotation.y = PI
		Shapes.rbox(self, Vector3(0.22, 0.56, 0.02), Vector3(0, -0.015, wall - 0.004), Palette.WOOD, 0.02, "wood")
		Shapes.cylinder(self, 0.012, 0.08, Vector3(0.004, 0.137, wall - 0.05), Palette.STEEL_DARK).rotation.x = PI / 2.0
		_thing = Shapes.pivot(self, Vector3(0, 0, wall - 0.05))
		Wrench.build(_thing)
	else:
		Shapes.wall_shadow(self, Vector2(0.44, 0.34), Vector3(0, -0.02, wall + 0.004), 0.08, 0.35).rotation.y = PI
		Shapes.rbox(self, Vector3(0.44, 0.36, 0.02), Vector3(0, 0, wall - 0.004), Palette.GREEN, 0.03, "enamel")
		Shapes.rbox(self, Vector3(0.36, 0.02, 0.17), Vector3(0, -0.13, wall - 0.09), Palette.STEEL, 0.006, "steel")
		_thing = Shapes.pivot(self, Vector3(0, -0.02, wall - 0.095))
		HandView.medikit(_thing)
		_thing.rotation.y = PI  # its cross toward the room


## The thing itself, without what it hangs on.
func outlined() -> Array:
	if kind == "broom":
		return [_brooms[_aimed][1]] if _aimed in there else [self]
	return [_thing if count > 0 else self]


## The broom the crosshair is on.
func look_in(eye: Vector3, way: Vector3, hand) -> String:
	_aimed = -1
	var near := INF
	for i: int in there if kind == "broom" and hand == null else []:
		var away: float = (_brooms[i][1].global_position - eye).cross(Vector3(way.x, 0, way.z).normalized()).y
		if absf(away) < near:
			near = absf(away)
			_aimed = i
	return "" if _aimed < 0 else str(_aimed)


func snapshot() -> Array:
	return super() + ([there] if kind == "broom" else [])


func apply_snapshot(data: Array) -> void:
	super(data)
	if kind == "broom":
		there = data[4]


func _look() -> Array:
	return [there.duplicate(), _owned()] if kind == "broom" else super()


func _update_look() -> void:
	if kind == "broom":
		for i in _brooms.size():
			_brooms[i][0].visible = i < _owned()
			_brooms[i][1].visible = i in there
		return
	_thing.visible = count > 0
