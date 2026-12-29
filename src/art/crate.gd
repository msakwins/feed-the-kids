extends RefCounted
## Wooden crates, standing flat so that they stack: the ones food is delivered in, with a
## picture of what is inside, and plain ones that a station fills itself.

const Shapes = preload("res://src/art/shapes.gd")
const Settle = preload("res://src/art/settle.gd")
const Palette = preload("res://src/art/palette.gd")
const Fittings = preload("res://src/art/fittings.gd")
const FoodBox = preload("res://src/art/food_box.gd")
const Food = preload("res://src/art/food.gd")
const Items = preload("res://src/game/items.gd")

const SIZE := Vector3(0.44, 0.27, 0.36)  # of a delivery
const COLOR := Color(0.93, 0.84, 0.68)
const FULL := 0.15  # height of the food in it
const LOWER := {"raw_broccoli": 0.018}  # the tall ones: under the crate that stands on theirs
const VEGETABLES := ["raw_potatoes", "raw_carrots"]
const SLAT := 0.085  # about how high a slat is, with its gap
const THIN := 0.014


## `pos`: the middle of its underside. `share`: how much of the food is left in it.
static func build(parent: Node, pos: Vector3, good: String, turn := 0.0, share := 1.0) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	it.rotation.y = turn
	var body := Shapes.pivot(it)
	var look := "crate|%s|%.2f" % [good, share]
	if not Settle.again(body, look):
		_fill(body, good, share)
		Settle.whole(body, look)
	for side: float in [0.0, PI]:
		var label := Shapes.pivot(it)
		label.rotation.y = side
		Fittings.picture(label, Items.icon_of(good), Vector3(0, SIZE.y / 2.0, -SIZE.z / 2.0 - 0.014), 0.13)
	return it


## Shows these crates under `parent`, and only touches those that changed.
## `place`: number -> [the middle of its underside, how it is turned].
static func pile(parent: Node3D, goods: Array, place: Callable) -> void:
	var there := {}  # number -> its crate
	for old in parent.get_children():
		var number: int = old.get_meta("number")
		if number < goods.size() and old.get_meta("good") == goods[number]:
			there[number] = old
		else:
			parent.remove_child(old)
			old.queue_free()
	for i in goods.size():
		if there.has(i):
			continue
		var at: Array = place.call(i)
		var it := build(parent, at[0], goods[i], at[1])
		it.set_meta("good", goods[i])
		it.set_meta("number", i)


static func _fill(body: Node3D, good: String, share: float) -> void:
	wood(body, SIZE, FULL - 0.02)
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(body, Vector3(0.17, 0.155, 0.008), Vector3(0, SIZE.y / 2.0, side * (SIZE.z / 2.0 + 0.004)), Palette.PAPER, 0.003, "smooth")
	var room := Vector2(SIZE.x - 0.06, SIZE.z - 0.06)
	if good in VEGETABLES:
		var some := vegetables(body, good, room, FULL + 0.03, 1)
		for it in some.slice(ceili(some.size() * share)):
			it.free()
		return
	var rows: Array = FoodBox.ROWS.get(good, FoodBox.USUAL)
	for i: int in ceili(rows[0] * rows[1] * share):
		var at := Vector3(((i % int(rows[0]) + 0.5) / rows[0] - 0.5) * room.x, FULL + 0.035, ((int(i / float(rows[0])) + 0.5) / rows[1] - 0.5) * room.y)
		at.y -= LOWER.get(good, 0.0)
		FoodBox.piece(body, at, good).scale *= rows[3] * 0.9


## The crate alone: slats with gaps between them, a post in each corner, and a floor
## at `floor_y` for what lies in it.
static func wood(parent: Node, size: Vector3, floor_y := 0.012) -> void:
	var slats := maxi(1, roundi(size.y / SLAT))
	var high := size.y / slats
	for i in slats:
		var y := (i + 0.5) * high
		var color := COLOR.darkened(0.03 * (i % 2))
		for side: float in [-1.0, 1.0]:
			Shapes.rbox(parent, Vector3(size.x, high - 0.016, THIN), Vector3(0, y, side * (size.z - THIN) / 2.0), color, 0.005, "wood")
			Shapes.rbox(parent, Vector3(THIN, high - 0.016, size.z - THIN * 2.0), Vector3(side * (size.x - THIN) / 2.0, y, 0), color, 0.005, "wood")
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			Shapes.rbox(parent, Vector3(0.03, size.y, 0.03), Vector3(x * (size.x / 2.0 - 0.028), size.y / 2.0, z * (size.z / 2.0 - 0.028)), COLOR.darkened(0.12), 0.005, "wood")
	Shapes.rbox(parent, Vector3(size.x - THIN * 2.0, 0.012, size.z - THIN * 2.0), Vector3(0, floor_y, 0), COLOR.darkened(0.16), 0.003, "wood")


## Potatoes or carrots in tidy layers, from the bottom up. `y`: the middle of the first one. `put` makes one at a place.
static func vegetables(parent: Node, good: String, room: Vector2, y: float, layers: int, put := FoodBox.piece) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var potatoes := good == "raw_potatoes"
	var across := roundi(room.x / (0.105 if potatoes else 0.06))
	var deep := maxi(1, roundi(room.y / (0.12 if potatoes else 0.2)))
	for layer in layers:
		var n := Vector2i(across - layer, deep - (layer if potatoes else 0))
		var part := Vector2(n.x / float(across), n.y / float(deep))
		for i in n.x * n.y:
			var at := Vector3(((i % n.x + 0.5) / n.x - 0.5) * room.x * part.x, y + layer * (0.07 if potatoes else 0.04), ((int(i / float(n.x)) + 0.5) / n.y - 0.5) * room.y * part.y)
			var it: Node3D = put.call(parent, at, good)
			it.rotation = Vector3(0.3 * sin(i * 1.7), i * 2.1, 0.2) if potatoes else Vector3(0, -PI / 2.0 + 0.05 * sin(i * 3.1 + layer), 0)
			it.scale *= 0.8 if potatoes else minf(1.0, room.y / deep / 0.2)
			out.append(it)
	return out
