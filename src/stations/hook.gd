extends "res://src/stations/station.gd"
## A place on the wall for something there is only one of: the broom, the
## medikit, the wrench or the fire extinguisher. The station has the name of what it holds.

const Extinguisher = preload("res://src/art/extinguisher.gd")
const Wrench = preload("res://src/art/wrench.gd")

var _thing: Node3D


func reset() -> void:
	super()
	count = 1
	refresh()


func prompt(hand) -> String:
	if hand == null and count > 0:
		return "E : prendre " + Items.NAMES[kind]
	return "E : ranger " + Items.NAMES[kind] if Items.is_type(hand, kind) else ""


func _use(peer: int, hand) -> void:
	if hand == null and count > 0:
		count = 0
		game.hands.give(peer, {"t": kind, "n": 1})
	elif Items.is_type(hand, kind):
		count = 1
		game.hands.empty(peer)


func _build() -> void:
	var wall := size.z / 2.0 - 0.01
	if kind == "broom":
		Shapes.rbox(self, Vector3(0.24, 0.06, 0.03), Vector3(0, 0.5, wall - 0.01), Palette.WOOD, 0.012, "wood")
		for side: float in [-1.0, 1.0]:
			Shapes.rbox(self, Vector3(0.018, 0.022, 0.09), Vector3(side * 0.032, 0.5, wall - 0.05), Palette.STEEL_DARK, 0.007)
		_thing = Shapes.pivot(self, Vector3(0, -0.02, wall - 0.075))
		HandView.broom(_thing)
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
	return [_thing if count > 0 else self]


func _update_look() -> void:
	_thing.visible = count > 0


func _spot(_now: Job) -> Vector3:
	return _thing.to_global(Vector3(0, 0.3 if kind == "extinguisher" else 0.0, 0))


func lands(now: Job, _item: HandView) -> Vector3:
	return _spot(now)
