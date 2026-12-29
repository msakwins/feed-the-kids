extends Node3D
## A clear box of food, the same everywhere food is kept: neat rows inside, a
## white lid, and a card with how many are left.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Food = preload("res://src/art/food.gd")
const Dishes = preload("res://src/art/dishes.gd")
const Fittings = preload("res://src/art/fittings.gd")
const Settle = preload("res://src/art/settle.gd")

const CLEAR := Color(0.88, 0.95, 0.98, 0.2)
const THIN := 0.008
const LID := 0.028
const CARD := Vector2(0.17, 0.085)
## How each food is put away: pieces across, deep and high, then their size.
const ROWS := {
	"raw_steak": [2, 2, 3, 1.05], "onions": [4, 3, 1, 1.0], "lemons": [4, 3, 1, 1.0], "peppers": [4, 3, 1, 0.95], "garlic": [3, 2, 1, 1.0], "bacon": [2, 2, 2, 0.8], "herbs": [1, 3, 2, 1.1], "apples": [4, 3, 1, 1.0], "eggs": [4, 3, 1, 1.5], "yogurt": [4, 3, 1, 0.95],
	"buns": [4, 2, 2, 0.95], "tomatoes": [4, 3, 1, 1.0], "salad": [2, 2, 1, 0.95],
	"raw_fries": [2, 2, 1, 0.95], "raw_beans": [2, 2, 1, 0.95], "raw_peas": [2, 2, 1, 0.95], "raw_broccoli": [2, 2, 1, 0.95], "prawns": [2, 2, 2, 0.95],
}
const USUAL := [2, 2, 2, 0.9]

var good := ""
var _size: Vector3
var _pieces: Array[Node3D] = []
var _card: Label3D


## How many a box can show.
static func room_for(what: String) -> int:
	var rows: Array = ROWS.get(what, USUAL)
	return rows[0] * rows[1] * rows[2]


func room() -> int:
	return room_for(good)


## Its bottom is at y = 0. Without a lid, it is seen from above.
func build(what: String, size: Vector3, has_lid := true) -> void:
	good = what
	_size = size
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(self, Vector3(size.x, size.y, THIN), Vector3(0, size.y / 2.0, side * (size.z - THIN) / 2.0), CLEAR, 0.003)
		Shapes.rbox(self, Vector3(THIN, size.y, size.z - THIN * 2.0), Vector3(side * (size.x - THIN) / 2.0, size.y / 2.0, 0), CLEAR, 0.003)
	Shapes.rbox(self, Vector3(size.x - THIN, THIN, size.z - THIN), Vector3(0, THIN / 2.0, 0), Palette.CHINA, 0.003)
	if has_lid:
		Shapes.rbox(self, Vector3(size.x + 0.016, LID, size.z + 0.016), Vector3(0, size.y + LID / 2.0, 0), Palette.CHINA, 0.012)
	else:
		Shapes.frame(self, Vector2(size.x + 0.012, size.z + 0.012), size.y - 0.008, 0.016, 0.018, Palette.CHINA)
	_fill()
	_card = Fittings.count_card(self, Vector3(size.x / 2.0 - CARD.x / 2.0 - 0.02, 0.06, -size.z / 2.0 - 0.006) if has_lid else Vector3(0, size.y + 0.035, size.z / 2.0 - 0.01), CARD)
	if not has_lid:
		_card.get_parent_node_3d().rotation.x = 0.6


## `left`: what is in this box. `total`: written on the card, -1 = no card.
func show_left(left: int, total := -1) -> void:
	for i in _pieces.size():
		_pieces[i].visible = i < left
	_card.get_parent_node_3d().visible = total >= 0
	_card.text = "x%d" % total


func _fill() -> void:
	var rows: Array = ROWS.get(good, USUAL)
	var room := Vector2(_size.x - 0.05, _size.z - 0.05)
	var layer: float = (_size.y - 0.02) / rows[2]
	if good == "eggs":
		Shapes.rbox(self, Vector3(room.x, 0.04, room.y), Vector3(0, 0.03, 0), Palette.CARDBOARD, 0.012)
	for i: int in rows[0] * rows[1] * rows[2]:
		var x: int = i % rows[0]
		var z: int = int(i / float(rows[0])) % rows[1]
		var y := int(i / float(rows[0] * rows[1]))
		var at := Vector3(((x + 0.5) / rows[0] - 0.5) * room.x, THIN + minf(layer, 0.1) * (y + 0.5), ((z + 0.5) / rows[1] - 0.5) * room.y)
		_pieces.append(kept(self, at, good))
		if good == "raw_steak":
			_pieces[i].rotation.y = at.x * 9.0 + at.y * 5.0
		_pieces[i].scale *= rows[3]


## The same as piece, for many of them.
static func kept(parent: Node, at: Vector3, what: String) -> Node3D:
	return Settle.copy(parent, at, "kept|" + what, piece.bind(Vector3.ZERO, what))


## One of this food, as it is stored.
static func piece(parent: Node, at: Vector3, what: String) -> Node3D:
	if what != "eggs":
		return Food.sample(parent, at, what)
	var egg := Shapes.pivot(parent, at)
	Dishes.egg(egg, Vector3.ZERO, 0.026)
	return egg
