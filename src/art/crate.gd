extends RefCounted
## Wooden crates, standing flat so that they stack: the ones food is delivered in, with a
## picture of what is inside, and plain ones that a station fills itself. Frozen food comes
## in cardboard boxes of the same size.

const Shapes = preload("res://src/art/shapes.gd")
const Settle = preload("res://src/art/settle.gd")
const Palette = preload("res://src/art/palette.gd")
const Fittings = preload("res://src/art/fittings.gd")
const FoodBox = preload("res://src/art/food_box.gd")
const Food = preload("res://src/art/food.gd")
const Packs = preload("res://src/art/packs.gd")
const Items = preload("res://src/game/items.gd")
const Menu = preload("res://src/game/menu.gd")

const SIZE := Vector3(0.44, 0.27, 0.36)  # of a delivery
const COLOR := Color(0.93, 0.84, 0.68)
const FILLED := SIZE.y - 0.008  # the top of the food: seen over the boards, under the crate that stands on it
const VEGETABLES := ["raw_potatoes", "raw_carrots"]
## Pieces across and deep in a full one. The others: 4 and 2, or this for bags and jars.
const BAGS := Vector2i(3, 2)
const ROWS := {
	"fillets": Vector2i(2, 4), "raw_chicken": Vector2i(2, 4), "raw_sausage": Vector2i(2, 4), "raw_merguez": Vector2i(2, 4),
	"raw_cucumbers": Vector2i(2, 4), "raw_courgettes": Vector2i(2, 4), "raw_aubergines": Vector2i(2, 4), "ham": Vector2i(2, 3), "chocolate": Vector2i(2, 3),
	"baguettes": Vector2i(2, 3), "pastry": Vector2i(2, 3), "herbs": Vector2i(2, 3), "bacon": Vector2i(2, 2),
}
const LOOSE := 1.4  # small ones stay together: this much room for one, at most
const TIGHT := 0.8  # how small what is too big gets: beyond that, it lies on its neighbours
const LEANING := {"raw_steak": 0.3}  # each on the next one
const BELOW := 0.028  # how much lower the picture is on cardboard: under the hole to hold it
const SLAT := 0.085  # about how high a slat is, with its gap
const THIN := 0.014


## `pos`: the middle of its underside. `n`: how many helpings are in it, each piece or bag shows.
static func build(parent: Node, pos: Vector3, good: String, turn := 0.0, n := 1000) -> Node3D:
	var it := Shapes.pivot(parent, pos)
	it.rotation.y = turn
	var body := Shapes.pivot(it)
	var pieces := shown(good, n)
	var look := "crate|%s|%d" % [good, pieces]
	if not Settle.again(body, look):
		_fill(body, good, pieces)
		Settle.whole(body, look)
	for side: float in [0.0, PI]:
		var label := Shapes.pivot(it)
		label.rotation.y = side
		Fittings.picture(label, Items.icon_of(good), Vector3(0, _picture_y(good), -SIZE.z / 2.0 - 0.014), 0.13)
	return it


## How many pieces show on top of `n` helpings: those under them are hidden.
static func shown(good: String, n: int) -> int:
	var rows := _rows(good)
	return clampi(Menu.units(good, n), 1, rows.x * rows.y)


static func _rows(good: String) -> Vector2i:
	return ROWS.get(good, BAGS if Menu.GOODS[good].has("per") else Vector2i(4, 2))


## Shows these crates, each [good, how many] or [] for a free place, under `parent`, and only touches those that changed.
## `place`: number -> [the middle of its underside, how it is turned].
static func pile(parent: Node3D, crates: Array, place: Callable) -> void:
	var there := {}  # number -> its crate
	for old in parent.get_children():
		var number: int = old.get_meta("number")
		if number < crates.size() and old.get_meta("crate") == crates[number]:
			there[number] = old
		else:
			parent.remove_child(old)
			old.queue_free()
	for i in crates.size():
		if there.has(i) or crates[i].is_empty():
			continue
		var at: Array = place.call(i)
		var it := build(parent, at[0], crates[i][0], at[1], crates[i][1])
		it.set_meta("crate", crates[i].duplicate())
		it.set_meta("number", i)


static func _fill(body: Node3D, good: String, pieces: int) -> void:
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(body, Vector3(0.17, 0.155, 0.008), Vector3(0, _picture_y(good), side * (SIZE.z / 2.0 + 0.004)), Palette.PAPER, 0.003, "smooth")
	var room := Vector2(SIZE.x - 0.06, SIZE.z - 0.06)
	var rows := _rows(good)
	var cell := Vector2(room.x / rows.x, room.y / rows.y)
	var food := Shapes.pivot(body)
	if good in VEGETABLES:
		var some := vegetables(food, good, room, 0.0, 1)
		_raise(body, food, good)
		for i in some.size():
			if i < pieces:
				some[i].position = _place(i, pieces, rows, cell) + Vector3(0, some[i].position.y, 0)
			else:
				some[i].free()
		return
	for i in pieces:
		var it := _piece(food, Vector3.ZERO, good)
		var box := Shapes.bounds(it).size
		var big := clampf(minf(cell.x / box.x, cell.y / box.z), TIGHT, 0.95)
		it.scale = Vector3.ONE * big
		it.position = _place(i, pieces, rows, cell.min(Vector2(box.x, box.z) * big * LOOSE))
		it.rotation.z = LEANING.get(good, 0.0)
	_raise(body, food, good)


## Of one of so many `pieces`, in the middle, with as many in each row, or one more in the first ones.
static func _place(i: int, pieces: int, rows: Vector2i, cell: Vector2) -> Vector3:
	var deep := ceili(pieces / float(rows.x))
	var row := 0
	var beside := ceili(pieces / float(deep))
	while i >= beside:
		i -= beside
		pieces -= beside
		row += 1
		beside = ceili(pieces / float(deep - row))
	return Vector3((i - (beside - 1) / 2.0) * cell.x, 0, (row - (deep - 1) / 2.0) * cell.y)


static func _piece(parent: Node, at: Vector3, good: String) -> Node3D:
	var it := Shapes.pivot(parent, at)
	if good in ["raw_sausage", "raw_merguez"]:  # one by one, not together as on the shelves
		FoodBox.Dishes.sausage(it, Vector3.ZERO, FoodBox.Dishes.SAUSAGE_RAW if good == "raw_sausage" else FoodBox.Dishes.MERGUEZ_RAW, 0.17)
	elif good == "baguettes":
		FoodBox.Dishes.baguette(it, Vector3.ZERO, 0.2)
	else:
		FoodBox.piece(it, Vector3.ZERO, good)
	return it


static func _picture_y(good: String) -> float:
	return SIZE.y / 2.0 - (BELOW if good in Packs.FROZEN else 0.0)


## The food up to the rim, whatever its height, on the floor of its crate.
static func _raise(body: Node3D, food: Node3D, good: String) -> void:
	var box := Shapes.bounds(food)
	food.position.y = FILLED - box.end.y
	var floor_y := FILLED - box.size.y - 0.006
	if good in Packs.FROZEN:
		_cardboard(body, floor_y)
	else:
		wood(body, SIZE, floor_y)


static func _cardboard(parent: Node, floor_y: float) -> void:
	var color := Palette.CARDBOARD
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(parent, Vector3(SIZE.x, SIZE.y - 0.002, 0.012), Vector3(0, SIZE.y / 2.0, side * (SIZE.z / 2.0 - 0.006)), color, 0.004)
		Shapes.rbox(parent, Vector3(0.012, SIZE.y - 0.002, SIZE.z - 0.02), Vector3(side * (SIZE.x / 2.0 - 0.006), SIZE.y / 2.0, 0), color.darkened(0.06), 0.004)
		Shapes.rbox(parent, Vector3(0.1, 0.026, 0.006), Vector3(0, SIZE.y - 0.04, side * (SIZE.z / 2.0 - 0.001)), color.darkened(0.4), 0.012)
	Shapes.rbox(parent, Vector3(SIZE.x - 0.02, 0.01, SIZE.z - 0.02), Vector3(0, floor_y, 0), color.darkened(0.12), 0.003)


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
			it.scale *= 0.9 if potatoes else minf(1.0, room.y / deep / 0.2)
			out.append(it)
	return out
