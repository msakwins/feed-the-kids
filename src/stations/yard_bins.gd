extends "res://src/stations/station.gd"
## The two bins in the yard. Rubbish bags go there.

const Rubbish = preload("res://src/art/rubbish.gd")

const SIZE := Vector3(1.6, 1.05, 0.8)

var _lid: Node3D


func prompt(hand) -> String:
	return "E : jeter le sac" if Items.is_type(hand, "rubbish") else ""


func _use(peer: int, hand) -> void:
	if Items.is_type(hand, "rubbish"):
		game.hands.empty(peer)
		_uses += 1


func _build() -> void:
	var it := Shapes.pivot(self, Vector3(0, -top, 0))
	it.rotation.y = PI  # stations face -z
	_lid = Rubbish.wheelie(it, Vector3(-0.42, 0, 0), Rubbish.TIE)
	Rubbish.wheelie(it, Vector3(0.42, 0, 0), Rubbish.BIN.lightened(0.12))


func _on_used() -> void:
	_swing_open(_lid, "x", -1.5)


func _door_hands(now: Job) -> Array:
	return now.right(_lid.to_global(Vector3(0, 0.03, 0.55)), global_basis.x)


func _spot(_now: Job) -> Vector3:
	return to_global(Vector3(0.42, top, front + 0.2))


func lands(now: Job, _item: HandView) -> Vector3:
	return _spot(now)


func door_time() -> float:
	return DOOR_TIME
