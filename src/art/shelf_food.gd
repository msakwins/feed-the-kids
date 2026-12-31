extends "res://src/art/food_box.gd"
## Food straight on a shelf of the fridge, without a box: as big as its place allows, so that each thing is known at once.

const ACROSS := {"milk": [4, 2, 1], "cream": [4, 2, 1], "mayo": [4, 2, 1], "butter": [2, 2, 2], "cheese": [2, 2, 2], "ham": [2, 2, 2], "prawns": [1, 2, 2]}  # instead of ROWS
const FACES := ["milk", "cream"]  # what has a front: it is turned toward the cook
const BARE := ["raw_steak", "fillets", "raw_chicken", "raw_sausage", "raw_merguez", "raw_beef"]  # on a tray
const LARGEST := 1.9  # times its size in a crate
const FILLS := 0.92
const HIGH := 0.27  # up to the next shelf
const TRAY := 0.03
const NUMBER := Vector3(0, -0.012, -0.29)  # on the edge of the shelf…
const LOWEST := 0.055  # …or over it, at the bottom

var is_lowest := false


func _rows() -> Array:
	return ACROSS.get(good, ROWS.get(good, USUAL))


func room() -> int:
	var rows := _rows()
	return rows[0] * rows[1] * rows[2]


func build(what: String, size: Vector3, _has_lid := true) -> void:
	good = what
	_size = size
	if good in BARE:
		Shapes.rbox(self, Vector3(size.x - 0.04, TRAY, size.z - 0.04), Vector3(0, TRAY / 2.0, 0), Color(0.97, 0.96, 0.93), 0.012)
	if good in ["eggs", "raw_steak"]:
		_fill()
	else:
		_lay()
	_card = Fittings.count_card(self, NUMBER + Vector3(0, LOWEST - NUMBER.y if is_lowest else 0.0, 0), CARD)


func _lay() -> void:
	var rows := _rows()
	var from := TRAY if good in BARE else 0.0
	var cell := Vector3((_size.x - 0.02) / rows[0], (HIGH - from) / rows[2], (_size.z - 0.04) / rows[1])
	var it := AABB()
	for i in room():
		var one := kept(self, Vector3.ZERO, good)
		if i == 0:
			it = _box_of(one, Transform3D.IDENTITY)
		var bigger := minf(minf(cell.x * FILLS / it.size.x, cell.z * FILLS / it.size.z), minf(cell.y * 0.95 / it.size.y, LARGEST))
		one.scale *= bigger
		var middle := it.get_center() * bigger
		var x: int = i % rows[0]
		var z: int = int(i / float(rows[0])) % rows[1]
		var y := int(i / float(rows[0] * rows[1]))
		if good in FACES:
			one.rotation.y = PI
			middle = Vector3(-middle.x, middle.y, -middle.z)
		one.position = Vector3((x + 0.5 - rows[0] / 2.0) * cell.x - middle.x, from + (y * it.size.y - it.position.y) * bigger, (z + 0.5 - rows[1] / 2.0) * cell.z - middle.z)
		_pieces.append(one)


## How much room a piece takes, from its own origin.
static func _box_of(node: Node3D, way: Transform3D) -> AABB:
	var out := AABB()
	if node is VisualInstance3D:
		out = way * (node as VisualInstance3D).get_aabb()
	for child in node.get_children():
		if child is Node3D:
			var its := _box_of(child, way * child.transform)
			if its.size != Vector3.ZERO:
				out = its if out.size == Vector3.ZERO else out.merge(its)
	return out
