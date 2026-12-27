extends "res://src/art/food_box.gd"
## The same for potatoes and carrots: they stay in an open wooden crate.

const Crate = preload("res://src/art/crate.gd")

const LAYERS := 2


func build(what: String, size: Vector3, _has_lid := true) -> void:
	good = what
	_size = size
	var wood := Shapes.pivot(self)
	Crate.wood(wood, size, 0.05)
	Shapes.merge(wood, "open_crate|%s" % size)
	_pieces.assign(Crate.vegetables(self, good, Vector2(size.x - 0.06, size.z - 0.06), 0.105, LAYERS, kept))
	_card = Fittings.count_card(self, Vector3(size.x / 2.0 - CARD.x / 2.0 - 0.02, 0.06, -size.z / 2.0 - 0.006), CARD)


func room() -> int:
	return _pieces.size()
