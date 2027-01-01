extends Node3D
## The decor bought with the savings, wherever the cooks put it: on the floor or on the walls of the
## kitchen and of the dining hall. It is moved in the same mode as the furniture (layout.gd), which also
## saves it and sends it to friends. Put away, a piece waits in the inventory (ui/inventory.gd).

const Config = preload("res://src/game/config.gd")
const Look = preload("res://src/art/decor.gd")
const Rugs = preload("res://src/art/rugs.gd")
const Shapes = preload("res://src/art/shapes.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Lighting = preload("res://src/world/lighting.gd")

const HALL_FRONT := -3.0  # z between the dining hall and the kitchen
const HALL_MORE := Vector2(8.0, 3.2)  # x of the first lamps there, and how far apart they are
const FAR := 14.0  # how far a wall can be from the cook
const IN_FRONT := 1.8  # where a piece waits, while the cook looks at no wall
const HEIGHTS := Vector2(0.15, 2.92)  # between the floor and the ceiling
const FEEL := 0.25  # how far in front of a wall something is in the way
const TOUCH := 0.06  # a wall and what is flat on it
const TILES := 1.6  # how high those of the back wall go…
const TILES_THICK := 0.045  # …and how far they stick out
const CEILING := 2.99
const REFUSED := 0.14  # a piece is held this far from the wall where it can't be, or what hangs there would hide it
## What can't be covered on the walls: which one, then from where to where along it, and in height.
const TAKEN := [
	["hall_far", Rect2(-6.85, 0.0, 1.7, 2.4)],
	["left", Rect2(-1.0, 0.0, 1.7, 2.2)], ["left", Rect2(-2.85, 0.0, 1.27, 2.6)],
]
## The right wall of the hall: the doorway of the toilets, and the painting.
const RIGHT_SMALL := [["hall_side_right", Rect2(-10.1, 0.0, 1.5, 2.6)], ["hall_side_right", Rect2(-8.15, 0.0, 1.6, 2.4)]]
const RIGHT_BIG := [["hall_side_right", Rect2(-10.1, 0.0, 1.5, 2.6)], ["hall_side_right", Rect2(-5.9, 0.0, 1.6, 2.4)]]
## Where the hall's own plant stands; layout.gd keeps the rest free.
const PLANT := Rect2(-6.8, -11.8, 0.6, 0.6)
const STEP := 0.2  # between two places tried for what has to move
const LOOKS_EVERY := 0.5  # seconds
const TREE_BY_WALL := Vector2(0.8, -11.02)  # from the right wall of the hall to the middle of the Christmas tree, and its z
const LAMPS := ["neon", "neon_cream", "neon_round", "neon_tubes", "neon_wood"]  # the light of a room comes from those
const FIRST_LAMP := "neon"
const FRIDGE_BY_WALL := 1.3  # from its middle to the wall, at most, for a fridge to hide what hangs there
const KITCHEN_MENU_AT := [0.6, 0.0, -1.3, -3.2, -5.0]  # along the back wall, the best first

var game: Node
var all: Array = []  # {"kind", "place": [x, y, z, quarter turns], or [] when put away, "look": its colour, when it has another than the first}
var _nodes: Array = []  # the same, as shown
var _fixtures := {}  # one of Config.FIXTURES -> {"node", "mount": from its place to it, "body": for the crosshair, or null}
var _tree_among := []  # what stood in the hall when a place was chosen for the Christmas tree…
var _tree_spot := Vector2.INF  # …and that place, or nowhere: then nobody minds it
var _wait := 0.0
var _held := -1
var _from := []  # its place before
var _is_paid := true
var _wall := ""  # the one the held piece is on
var _mark: MeshInstance3D  # green or red, behind or under it


func _ready() -> void:
	_mark = MeshInstance3D.new()
	_mark.mesh = BoxMesh.new()
	_mark.visible = false
	add_child(_mark)


## The Christmas tree makes way when the furniture around it moved.
func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or not _fixtures.has("tree") or _entry("tree") >= 0 or not _fixtures.tree.node.is_visible_in_tree():
		return
	_wait = LOOKS_EVERY
	var among := _tree_among
	_tree_home()
	if among != _tree_among:
		_show_fixture("tree")


# --- Ceiling lamps ---

## Where those of the start are, for a school of this size: [the hall or not, column, row] -> place.
func lamp_homes() -> Dictionary:
	var out := {}
	for in_hall: bool in [false, true]:
		var columns := [-4.0, 0.0, 4.0]
		if in_hall:
			for i in 8:  # the part that only the big school has
				columns.append(HALL_MORE.x + i * HALL_MORE.y)
		var right: float = game.layout.hall_right() if in_hall else game.layout.kitchen_right()
		var rows := [-6.0, -10.0] if in_hall else [0.0, 3.5 if game.layout.kitchen_back() > 4.3 else 2.4]
		for i in columns.size():
			for k in rows.size():
				if columns[i] + about(FIRST_LAMP).size.x / 2.0 < right:
					out[[in_hall, i, k]] = [columns[i], CEILING, rows[k], 0]
	return out


func first_lamps() -> Array:
	return lamp_homes().values().map(func(place): return {"kind": FIRST_LAMP, "place": place})


## Host: the school grew. Those that were never moved follow it, and its new part has its own. `before`: lamp_homes() of the smaller one.
func light_up(before: Dictionary) -> void:
	var homes := lamp_homes()
	for key: Array in homes:
		if before.has(key):
			var i := all.find_custom(func(piece): return piece.kind in LAMPS and piece.place == before[key])
			if i >= 0 and i != _held and homes[key] != before[key]:
				_put(i, homes[key])
		else:
			_add(FIRST_LAMP, homes[key])
			if _meets_another(all.size() - 1 if _is_paid else _held - 1):
				_put(all.size() - 1 if _is_paid else _held - 1, [])


## Where they hang now, in one of the rooms: x and z.
func lamps(in_hall: bool) -> Array:
	return all.filter(func(piece): return piece.kind in LAMPS and not piece.place.is_empty() and (piece.place[2] < HALL_FRONT) == in_hall).map(func(piece): return _spot_of(piece.place))


func first_spots(in_hall: bool) -> Array:
	return lamp_homes().values().filter(func(place): return (place[2] < HALL_FRONT) == in_hall).map(_spot_of)


## The light follows them.
func lamps_changed() -> void:
	game.canteen.light_from_lamps()


static func about(kind: String) -> Dictionary:
	return Config.DECOR[kind] if Config.DECOR.has(kind) else Config.FIXTURES[kind]


# --- What hangs there from the start ---

## `node` is at its first place, in the full kitchen. `has_body`: the crosshair already sees it.
func add_fixture(kind: String, node: Node3D, has_body: bool) -> void:
	var at := _where(_home(kind))
	var body: StaticBody3D = null
	if not has_body:
		body = StaticBody3D.new()
		Blocks.shape(body, about(kind).size)
		(body.get_child(0) as Node3D).position = _middle(kind)
		add_child(body)
	_fixtures[kind] = {"node": node, "mount": at.affine_inverse() * node.global_transform, "body": body}
	_show_fixture(kind)


func first_place(kind: String) -> Transform3D:
	return _where(_home(kind))


## Its first place: that depends on the kitchen.
func _home(kind: String) -> Array:
	var walls := _wall_places()
	match kind:
		"tree":
			return _tree_home()
		"menu":
			return [0.0, 1.9, walls.hall_far, 0]
		"notices":
			return [2.45, 1.6, walls.hall_far, 0]
		"window_1", "window_2":
			return [walls.hall_side_left + 0.01, 1.75, -4.9 if kind == "window_1" else -9.4, 1]
		"window_3":  # in the big school only
			return [walls.hall_side_right - 0.01, 1.75, -7.3, 3]
		"clock_hall":
			return [-3.0, 2.08, walls.hall_far, 0]
		"kitchen_menu":
			return [_free_x(KITCHEN_MENU_AT, about(kind).size.x, 2), 1.95, walls.back - 0.05, 2]
		"clock_kitchen":
			return [2.7, 2.08, walls.back, 2]
		"shelf":
			return [walls.left, 1.69, -0.1, 1]
		"extinguisher":
			return [walls.right, 1.3, minf(3.2, walls.back - 0.75), 3]
	return [walls.right - 0.04, 1.8, 0.5, 3]  # the recipes


## In the corner of the hall, or the closest place to its left where nothing stands and kids can still go everywhere.
## `but`: a piece not to look at, like the held one.
func _tree_home(but := -1) -> Array:
	var first := Vector2(game.layout.hall_right() - TREE_BY_WALL.x, TREE_BY_WALL.y)
	var others := range(all.size()).filter(func(k): return k != but and k != _held and not all[k].place.is_empty() and _stands(all[k].kind) and all[k].kind != "tree").map(_area)
	var there: Array = [first, others, game.layout.hall_furniture()]
	if there != _tree_among:
		_tree_among = there
		_tree_spot = Vector2.INF
		for i in 24:
			var spot := first - Vector2(i * STEP, 0)
			var area := _area_at("tree", spot, 0)
			if game.layout.has_room(area) and not game.layout.is_kept_free(area, true) and not others.any(area.intersects) and game.layout.leaves_ways(others + [area]):
				_tree_spot = spot
				break
	var at := _tree_spot if _tree_spot.is_finite() else first
	return [at.x, Blocks.HALL_FLOOR, at.y, 0]


## The node of one of them, to show something else there.
func fixture(kind: String) -> Node3D:
	return _fixtures[kind].node


## The first of these places along the back wall of the kitchen, or else any other, where nothing hangs that was put there before and no fridge hides it.
## On a full wall, where it covers the least.
func _free_x(places: Array, wide: float, turn: int) -> float:
	var right: float = game.layout.kitchen_right()
	var left: float = _wall_places().left
	var others := range(int((right - left - wide) / 0.1)).map(func(i): return right - wide / 2.0 - 0.05 - i * 0.1)
	var hung := all.filter(func(piece): return is_for_walls(piece.kind) and not piece.place.is_empty() and piece.place[3] == turn and piece.place[2] > 0.0)
	var best: float = places[0]
	var least := INF
	for x: float in places + others:
		if x + wide / 2.0 >= right or x - wide / 2.0 <= left or _hides(x, wide):
			continue
		var covers := 0.0
		for piece: Dictionary in hung:
			covers += maxf(0.0, (wide + about(piece.kind).size.x) / 2.0 - absf(piece.place[0] - x))
		if covers < least:
			best = x
			least = covers
	return best


## Does the fridge stand before that part of the back wall?
func _hides(x: float, wide: float) -> bool:
	var fridge: Node3D = game.stations.get("fridge")
	if fridge == null or game.layout.kitchen_back() - fridge.position.z > FRIDGE_BY_WALL:
		return false
	return absf(fridge.position.x - x) < (wide + maxf(fridge.size.x, fridge.size.z)) / 2.0


func _entry(kind: String) -> int:
	return all.find_custom(func(piece): return piece.kind == kind)


## Where it is now.
func _fixture_place(kind: String) -> Array:
	var i := _entry(kind)
	return _home(kind) if i < 0 or all[i].place.is_empty() else all[i].place


func show_fixtures() -> void:
	for kind: String in _fixtures:
		_show_fixture(kind)


func _show_fixture(kind: String) -> void:
	var it: Dictionary = _fixtures[kind]
	var at := _where(_fixture_place(kind))
	it.node.global_transform = at * it.mount
	var is_held: bool = is_holding() and all[_held].kind == kind
	if it.body != null:
		it.body.transform = at
		it.body.collision_layer = 1 if (game.layout.editing or _stands(kind) and (_entry(kind) >= 0 or _tree_spot.is_finite())) and not is_held and it.node.is_visible_in_tree() else 0
	elif it.get("is_solid", true) == is_held:  # its own body
		it.is_solid = not is_held
		for shape: CollisionShape3D in it.node.find_children("*", "CollisionShape3D", true, false):
			shape.disabled = is_held
	if it.get("in_hall", null) != (at.origin.z < HALL_FRONT):
		it.in_hall = at.origin.z < HALL_FRONT
		light(kind)


## By the lamps of the room it is in. Again when it was drawn anew.
func light(kind: String) -> void:
	for piece: GeometryInstance3D in _fixtures[kind].node.find_children("*", "GeometryInstance3D", true, false) if _fixtures.has(kind) else []:
		piece.layers = Lighting.HALL if _fixtures[kind].in_hall else Lighting.KITCHEN


func _fixture_at(target: Node) -> String:
	for kind: String in _fixtures if target != null else {}:
		var it: Dictionary = _fixtures[kind]
		if target == it.body or target == it.node or it.node.is_ancestor_of(target):
			return kind
	return ""


## Not moved, and seen in this kitchen.
func _fixtures_at_home() -> Array:
	return _fixtures.keys().filter(func(kind): return _fixtures[kind].node.is_visible_in_tree() and (_entry(kind) < 0 or all[_entry(kind)].place.is_empty()))


## The floor in front of what cooks use on a wall: nothing tall hides it.
func in_front() -> Array:
	return ["extinguisher"].filter(func(kind): return _fixtures.has(kind)).map(func(kind: String) -> Rect2:
		var at := _where(_fixture_place(kind))
		var half: float = about(kind).size.x / 2.0
		var from := at * Vector3(-half, 0, 0)
		var to := at * Vector3(half, 0, 0.6)
		return Rect2(from.x, from.z, to.x - from.x, to.z - from.z).abs())


## All of them back to their first place, and what hangs there back to the inventory.
func send_home() -> void:
	for i in range(all.size() - 1, -1, -1):
		if i != _held and _fixtures.has(all[i].kind):
			_remove(i)
	show_fixtures()
	for i in all.size():
		if i != _held and not all[i].place.is_empty() and is_for_walls(all[i].kind) and _meets_fixture(i):
			_put(i, [])


func _remove(i: int) -> void:
	_nodes.pop_at(i).queue_free()
	all.remove_at(i)
	if _held > i:
		_held -= 1
	hide_covered()
	lamps_changed()
	show_fixtures()


# --- What was bought ---

## Shows these pieces instead of those there were. The held one stays in the hands, unless a friend took it.
func show_all(pieces: Array) -> void:
	pieces = pieces.filter(func(piece): return Config.DECOR.has(piece.kind) or _fixtures.has(piece.kind))
	var new_one: String = all[_held].kind if is_holding() and not _is_paid else ""
	if new_one != "":
		put_back()
	for i in pieces.size():
		if i < all.size() and all[i].kind != pieces[i].kind:
			_cut(i)
		if i == all.size():
			_add(pieces[i].kind, pieces[i].place, pieces[i].get("look", 0))
		elif i == _held:
			if _from.is_empty() and not pieces[i].place.is_empty():
				new_one = pieces[i].kind
				_let_go()
				_put(i, pieces[i].place)
			_from = pieces[i].place.duplicate()
		elif all[i].place != pieces[i].place:
			_put(i, pieces[i].place.duplicate())
		paint(i, pieces[i].get("look", 0))
	_cut(pieces.size())
	if new_one != "" and not (_fixtures.has(new_one) and _entry(new_one) >= 0):
		take(new_one)


## No more pieces than that.
func _cut(n: int) -> void:
	if _held >= n:
		_let_go()
	while all.size() > n:
		all.pop_back()
		_nodes.pop_back().queue_free()
	hide_covered()
	lamps_changed()
	show_fixtures()


## What is saved and sent: a held piece is still where it was, and one that is not paid is not there.
func saved() -> Array:
	var pieces := []
	for i in all.size():
		if i != _held:
			pieces.append(all[i])
		elif _is_paid:
			pieces.append(all[i].merged({"place": _from}, true))
	return pieces


## One that is not paid stays the last.
func _add(kind: String, place: Array, look := 0) -> void:
	var i := all.size()
	if is_holding() and not _is_paid:
		i = _held
		_held += 1
	var body := StaticBody3D.new()
	Blocks.shape(body, about(kind).size)
	(body.get_child(0) as Node3D).position = _middle(kind)
	var shown := _build(kind, body, look)
	if _hangs(kind):  # so close to the ceiling lights, its shadow would cover the walls
		for piece: GeometryInstance3D in shown.find_children("*", "GeometryInstance3D", true, false):
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not _fixtures.has(kind):
		Look.add_life(kind, shown)
	add_child(body)
	all.insert(i, {"kind": kind, "place": []})
	if look > 0:
		all[i].look = look
	_nodes.insert(i, body)
	_put(i, place)


func _build(kind: String, body: Node3D, look: int) -> Node3D:
	var shown := Shapes.pivot(body)
	if not _fixtures.has(kind):
		Look.build(kind, shown, clampi(look, 0, maxi(looks_of(kind).size() - 1, 0)))
		Shapes.merge(shown)
	return shown


# --- Its colours ---

## All it comes in; most only have one.
func looks_of(kind: String) -> Array:
	return Look.LOOKS.get(kind, [])


func look_of(i: int) -> int:
	return all[i].get("look", 0)


## Host, and at once for who chose it.
func paint(i: int, look: int) -> void:
	if i < 0 or i >= all.size() or look == look_of(i) or look < 0 or look >= looks_of(all[i].kind).size():
		return
	if look == 0:
		all[i].erase("look")
	else:
		all[i].look = look
	var old: Node3D = _nodes[i].get_child(1)
	_nodes[i].remove_child(old)
	old.queue_free()
	_build(all[i].kind, _nodes[i], look)


## The next colour of the piece the crosshair is on.
func next_look(i: int) -> void:
	var look := (look_of(i) + 1) % looks_of(all[i].kind).size()
	if not game.network.is_host():
		paint(i, look)  # at once, or a second press would ask for the same
	game.layout.ask(["decor_look", i, all[i].kind, look])


## The one that has colours under the crosshair, or -1.
func colored_at(target: Node) -> int:
	var i := at(target)
	return i if i >= 0 and looks_of(all[i].kind).size() > 1 else -1


## The middle of its body: what stands on the floor starts there, the rest is centered on the wall.
func _middle(kind: String) -> Vector3:
	var size: Vector3 = about(kind).size
	return Vector3(0, 0, size.z / 2.0) if is_for_walls(kind) else Vector3(0, -size.y / 2.0, 0) if _hangs(kind) else Vector3(0, size.y / 2.0, 0)


func _put(i: int, place: Array) -> void:
	all[i].place = place
	_nodes[i].visible = not place.is_empty()
	if not place.is_empty():
		_nodes[i].transform = _where(place)
	_make_solid(i)
	hide_covered()
	if all[i].kind in LAMPS:
		lamps_changed()
	if _fixtures.has(all[i].kind):
		_show_fixture(all[i].kind)


func _where(place: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, place[3] * PI / 2.0), Vector3(place[0], place[1], place[2]))


## The first drawings on the walls and the Christmas wreaths, while something hangs in their place.
func hide_covered() -> void:
	for piece: Node3D in get_tree().get_nodes_in_group("gives_way"):
		var it := piece.global_position
		var size: Vector2 = piece.get_meta("covers")
		piece.visible = not range(all.size()).any(func(i):
			if all[i].place.is_empty() or not is_for_walls(all[i].kind):
				return false
			var is_side: bool = int(all[i].place[3]) % 2 == 1
			var area := Rect2(Vector2(it.z if is_side else it.x, it.y) - size / 2.0, size)
			return absf(_depth(i) - (it.x if is_side else it.z)) < 0.1 and area.intersects(_wall_area(i)))


## Cooks walk on rugs and by pictures: those only have a body for the crosshair, while the kitchen is being arranged.
func _make_solid(i: int) -> void:
	var is_there: bool = i != _held and not all[i].place.is_empty()
	_nodes[i].collision_layer = 1 if is_there and not _fixtures.has(all[i].kind) and (_stands(all[i].kind) or game.layout.editing) else 0


func refresh() -> void:
	for i in all.size():
		_make_solid(i)
	show_fixtures()


func is_for_walls(kind: String) -> bool:
	return about(kind).has("wall")


## On the floor, and not flat like a rug.
func _stands(kind: String) -> bool:
	return not is_for_walls(kind) and not _hangs(kind) and about(kind).size.y > 0.1


## From the ceiling: over everything else.
func _hangs(kind: String) -> bool:
	return about(kind).has("ceiling")


# --- The shop ---

## How many were bought.
func _bought() -> int:
	return saved().filter(func(piece): return not _fixtures.has(piece.kind)).size()


func how_many(kind: String) -> int:
	return all.filter(func(piece): return piece.kind == kind).size()


## One more, that waits in the inventory.
func store(kind: String) -> void:
	if _bought() < Config.DECOR_MAX:
		_add(kind, [])


func _put_away(kind: String) -> int:
	return range(all.size()).find_custom(func(i): return i != _held and all[i].kind == kind and all[i].place.is_empty())


func how_many_wait(kind: String) -> int:
	return range(all.size()).filter(func(i): return i != _held and all[i].kind == kind and all[i].place.is_empty()).size()


## -1 when there is no room for more.
func price(kind: String) -> int:
	return 0 if _fixtures.has(kind) else about(kind).price if _bought() < Config.DECOR_MAX else -1


## A piece from the shop, in the hands of this cook. It is paid once it has a place.
func take(kind: String) -> void:
	if is_holding() or price(kind) < 0 or game.layout.savings() < price(kind):
		return
	_is_paid = false
	_add(kind, [])
	_hold(all.size() - 1)


## The same with one that waits in the inventory.
func take_out(kind: String) -> void:
	if not is_holding() and _put_away(kind) >= 0:
		_hold(_put_away(kind))


# --- Moving a piece ---

func is_holding() -> bool:
	return _held >= 0


func is_paid() -> bool:
	return _is_paid


func holds_for_walls() -> bool:
	return is_holding() and is_for_walls(all[_held].kind)


## Is the crosshair on a piece?
func finds(target: Node) -> bool:
	return at(target) >= 0 or _fixture_at(target) != ""


## The piece the crosshair is on; -1: none, or one that was never moved.
func at(target: Node) -> int:
	return -1 if target == null else _nodes.find(target) if _fixture_at(target) == "" else _entry(_fixture_at(target))


func pick_up(target: Node) -> void:
	if at(target) >= 0:
		_hold(at(target))
	else:
		take(_fixture_at(target))


func _hold(i: int) -> void:
	_held = i
	_from = all[i].place.duplicate()
	_make_solid(i)
	show_fixtures()


func turn() -> void:
	if not holds_for_walls() and not all[_held].place.is_empty():
		all[_held].place[3] = (all[_held].place[3] + 1) % 4


## To the inventory. One that is not paid yet stays in the shop, and what was on the walls from the start goes back there.
func put_away() -> void:
	var i := _held if _is_paid else -1
	_from = []
	put_back()
	if i >= 0:
		game.layout.ask(["decor", i, all[i].kind, []])


## What is held goes back where it was.
func put_back() -> void:
	if not is_holding():
		return
	if _is_paid:
		_put(_held, _from)
	else:
		var i := _held
		_let_go()
		_remove(i)
		return
	_let_go()


func put_down() -> void:
	if not fits():
		return
	var it: Dictionary = all[_held].duplicate()
	var change := ["decor", _held, it.kind, it.place]
	if not _is_paid:  # it is there once the host agrees
		change = ["new_decor", it.kind, it.place]
		put_back()
	else:
		_let_go()
	game.layout.ask(change)


## Host: a cook puts a piece there, or away. False when it can't be.
func move(i: int, kind: String, place: Array) -> bool:
	if i < 0 or i >= all.size() or i == _held or all[i].kind != kind:
		return false
	var before: Array = all[i].place
	if place.is_empty() and _fixtures.has(kind):  # back to its first place, if nothing hangs there now
		all[i].place = _home(kind)
		var is_free := not _meets_another(i)
		all[i].place = before
		if is_free:
			_remove(i)
		return is_free
	_put(i, place)
	if place.is_empty() or _has_room(i):
		return true
	_put(i, before)
	return false


## Host: the same with one that is bought.
func buy(kind: String, place: Array) -> bool:
	if _fixtures.has(kind) and is_holding() and not _is_paid and all[_held].kind == kind:  # the host was moving it too
		put_back()
	if _fixtures.has(kind) and _entry(kind) >= 0:
		return false
	if not (Config.DECOR.has(kind) or _fixtures.has(kind)) or not _fixtures.has(kind) and _bought() >= Config.DECOR_MAX or game.progress.savings < about(kind).price:
		return false
	_add(kind, place)
	var i := _held - 1 if is_holding() and not _is_paid else all.size() - 1
	if _has_room(i):
		return game.progress.spend(about(kind).price)
	_remove(i)
	return false


## Nothing else was put there meanwhile.
func _has_room(i: int) -> bool:
	return not _meets_another(i) and (not _stands(all[i].kind) or game.layout.has_room(_area(i)))


func _meets_another(i: int) -> bool:
	if is_for_walls(all[i].kind) and _meets_fixture(i) or _stands(all[i].kind) and _fixtures_at_home().any(func(kind): return _stands(kind) and _area_at(kind, _spot_of(_tree_home(i)), 0).intersects(_area(i))):
		return true
	for k in all.size():
		if k == i or k == _held or all[k].place.is_empty() or is_for_walls(all[k].kind) != is_for_walls(all[i].kind):
			continue
		if is_for_walls(all[i].kind):
			if all[k].place[3] == all[i].place[3] and absf(_depth(k) - _depth(i)) < TOUCH and _wall_area(i).intersects(_wall_area(k)):
				return true
		elif not _is_seen(k):
			continue
		elif _stands(all[k].kind) == _stands(all[i].kind) and _hangs(all[k].kind) == _hangs(all[i].kind) and _area(i).intersects(_area(k)):  # a rug goes under everything but another rug
			return true
	return false


## One that was never moved.
func _meets_fixture(i: int) -> bool:
	return _fixtures_at_home().any(func(kind):
		var home := _home(kind)
		return kind != all[i].kind and home[3] == all[i].place[3] and absf(_depth_of(home) - _depth(i)) < TOUCH * 2.0 and _wall_area(i).intersects(_wall_area_of(kind, home)))


func _let_go() -> void:
	_held = -1
	_is_paid = true
	_mark.visible = false
	refresh()


func prompt(target: Node) -> String:
	if not is_holding():
		return "E : déplacer : " + about(all[at(target)].kind if at(target) >= 0 else _fixture_at(target)).name
	var it: Dictionary = about(all[_held].kind)
	if not fits():
		return it.name
	return "E : poser : %s" % it.name + ("" if _is_paid or it.price == 0 else " · %d %s" % [it.price, Config.COIN])


## Keeps the held piece where the cook looks from `eye`.
func follow(eye: Transform3D) -> void:
	if holds_for_walls():
		_follow_wall(eye)
	else:
		_follow_floor(eye)
	var is_free := fits()
	if holds_for_walls() and not is_free:
		_nodes[_held].position += _nodes[_held].basis.z * REFUSED
		_mark.position = _nodes[_held].position
	_mark.material_override = game.layout.mark_look(is_free)
	_mark.visible = true


func _follow_floor(eye: Transform3D) -> void:
	var turns: int = 0 if all[_held].place.is_empty() else all[_held].place[3]
	var spot: Vector2 = _ceiling_spot(eye) if _hangs(all[_held].kind) else game.layout.floor_spot(eye, game.layout.HALL_REACH)
	var half := _area_at(all[_held].kind, Vector2.ZERO, turns).size / 2.0
	var room: Rect2 = game.layout.waiting_room(spot.y < HALL_FRONT)
	spot = spot.clamp(room.position + half, room.end - half)
	spot += game.layout.lined_up(Rect2(spot - half, half * 2.0), room, _like(_held, spot.y < HALL_FRONT))
	_put(_held, [spot.x, CEILING if _hangs(all[_held].kind) else Blocks.HALL_FLOOR if spot.y < HALL_FRONT else Blocks.KITCHEN_FLOOR, spot.y, turns])
	(_mark.mesh as BoxMesh).size = Vector3(half.x * 2.0 + 0.08, 0.02, half.y * 2.0 + 0.08)
	_mark.position = Vector3(spot.x, 0.035, spot.y)
	_mark.rotation.y = 0.0


## What this piece can be in line with: lamps with lamps, rugs with rugs, and what stands with all that stands.
func _like(held: int, in_hall: bool) -> Array:
	var kind: String = all[held].kind
	var out := range(all.size()).filter(func(i): return i != held and not all[i].place.is_empty() and not is_for_walls(all[i].kind) and _stands(all[i].kind) == _stands(kind) and _hangs(all[i].kind) == _hangs(kind) and (all[i].place[2] < HALL_FRONT) == in_hall).map(_area)
	return out + game.layout.stands_in(in_hall) if _stands(kind) else out


## A lamp hangs where the cook looks: up at it, or down at the floor it lights.
func _ceiling_spot(eye: Transform3D) -> Vector2:
	var look := -eye.basis.z
	if look.y <= 0.0:
		return game.layout.floor_spot(eye, game.layout.HALL_REACH)
	var up: float = CEILING - about(all[_held].kind).size.y / 2.0 - eye.origin.y
	var flat := Vector2(look.x, look.z)
	return Vector2(eye.origin.x, eye.origin.z) + flat.normalized() * minf(flat.length() * up / look.y, game.layout.HALL_REACH)


func _follow_wall(eye: Transform3D) -> void:
	var size: Vector3 = about(all[_held].kind).size
	var look := -eye.basis.z
	var hit := _feel(eye.origin, eye.origin + look * FAR)
	_wall = _wall_at(hit)
	if _wall == "":
		var ahead := eye.origin + look * IN_FRONT
		_put(_held, [ahead.x, clampf(ahead.y, HEIGHTS.x + size.y / 2.0, HEIGHTS.y - size.y / 2.0), ahead.z, roundi(atan2(-look.x, -look.z) / (PI / 2.0))])
	else:
		var normal: Vector3 = hit.normal
		var spot: Vector3 = hit.position.snappedf(game.layout.GRID) * (Vector3.ONE - normal.abs()) + _wall_places()[_wall] * normal.abs()
		spot.y = clampf(spot.y, HEIGHTS.x + size.y / 2.0, HEIGHTS.y - size.y / 2.0)
		if _wall == "back" and spot.y - size.y / 2.0 < TILES:
			spot += normal * TILES_THICK
		_put(_held, [spot.x, spot.y, spot.z, posmod(roundi(atan2(normal.x, normal.z) / (PI / 2.0)), 4)])
	(_mark.mesh as BoxMesh).size = Vector3(size.x + 0.08, size.y + 0.08, 0.012)
	_mark.transform = _nodes[_held].transform


# --- What is free ---

## The held piece, where it is now.
func fits() -> bool:
	return not all[_held].place.is_empty() and (_fits_wall() if holds_for_walls() else _fits_floor())


func _fits_floor() -> bool:
	var kind: String = all[_held].kind
	if _meets_another(_held):
		return false
	if not _stands(kind):
		return true
	return _is_free(kind, _area(_held)) and (_area(_held).get_center().y > HALL_FRONT or game.layout.kids_can_walk([_held, all[_held].place.duplicate()]))


## No furniture there and nothing to keep free; other decor is not looked at.
func _is_free(kind: String, area: Rect2) -> bool:
	if area.intersects(PLANT) or area.intersects(Config.buffet(game.layout.school, game.layout.hall_right()).robots):
		return false
	return game.layout.is_free(area, area.get_center().y < HALL_FRONT, about(kind).size.y)


func _fits_wall() -> bool:
	if _wall == "" or about(all[_held].kind).has("sides") and _wall_name() != "hall_side":
		return false
	var area := _wall_area(_held)
	for it: Array in TAKEN + (RIGHT_BIG if Config.is_big(game.layout.school) else RIGHT_SMALL):
		if it[0] == _wall and area.intersects(it[1]):
			return false
	if _meets_another(_held):
		return false
	# The wall must be behind all of it, with nothing against it there.
	var it := _where(all[_held].place)
	var half: Vector3 = about(all[_held].kind).size / 2.0
	for x: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		for y: float in [-1.0, 0.0, 1.0]:
			var there := it * Vector3(x * half.x, y * half.y, FEEL)
			var hit := _feel(there, there - it.basis.z * (FEEL + TOUCH * 2.0))
			if hit.is_empty() or there.distance_to(hit.position) < FEEL - TOUCH:
				return false
	return true


## Both sides of the hall are alike.
func _wall_name() -> String:
	return "hall_side" if _wall.begins_with("hall_side") else _wall


func _feel(from: Vector3, to: Vector3) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(from, to, 1)
	for cook in game.network.players.values():
		ray.exclude += [cook.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(ray)


## Where each wall is: x or z, on the side where things hang.
func _wall_places() -> Dictionary:
	return {"hall_far": -11.99, "hall_side_left": -6.99, "hall_side_right": game.layout.hall_right() - 0.01, "hall_front": -3.165,
		"back": game.layout.kitchen_back() + (0.04 if game.layout.kitchen_back() > 5.0 else -0.01), "left": -6.99, "right": game.layout.kitchen_right() - 0.01, "front": -2.845}


func _wall_at(hit: Dictionary) -> String:
	if hit.is_empty() or absf(hit.normal.y) > 0.1:
		return ""
	var in_hall: bool = hit.position.z < HALL_FRONT
	var side := ""
	if absf(hit.normal.z) > 0.9:
		side = ("hall_far" if hit.normal.z > 0.0 else "hall_front") if in_hall else "front" if hit.normal.z > 0.0 else "back"
	else:
		side = ("hall_side_" if in_hall else "") + ("left" if hit.normal.x > 0.0 else "right")
	var place: float = _wall_places()[side]
	return side if absf((hit.position * hit.normal.abs()).dot(Vector3.ONE) - place) < TOUCH else ""


## How far along its axis the wall of a piece is.
func _depth(i: int) -> float:
	return _depth_of(all[i].place)


func _depth_of(place: Array) -> float:
	return place[2 if place[3] % 2 == 0 else 0]


## What a piece covers, along the wall and in height.
func _wall_area(i: int) -> Rect2:
	return _wall_area_of(all[i].kind, all[i].place)


func _wall_area_of(kind: String, place: Array) -> Rect2:
	var size: Vector3 = about(kind).size
	var along: float = place[0 if place[3] % 2 == 0 else 2]
	return Rect2(along - size.x / 2.0, place[1] - size.y / 2.0, size.x, size.y)


func _area(i: int) -> Rect2:
	return _area_at(all[i].kind, Vector2(all[i].place[0], all[i].place[2]), all[i].place[3])


func _area_at(kind: String, spot: Vector2, turns: int) -> Rect2:
	var size := Vector2(about(kind).size.x, about(kind).size.z)
	if turns % 2 == 1:
		size = Vector2(size.y, size.x)
	return Rect2(spot - size / 2.0, size)


## How much higher something lies there, on a thick rug.
func rug_under(at: Vector3) -> Vector3:
	for i in all.size():
		if all[i].kind == "rug" and all[i].get("look", 0) > 8 and not all[i].place.is_empty() and _area(i).has_point(Vector2(at.x, at.z)):
			return Vector3(0, Rugs.THICK, 0)
	return Vector3.ZERO


## The floor under the pieces that stand on it.
func floor_taken() -> Array:
	var out := range(all.size()).filter(func(i): return not all[i].place.is_empty() and _stands(all[i].kind) and _is_seen(i)).map(_area)
	for kind: String in _fixtures_at_home().filter(_stands):
		var area := _area_at(kind, _spot_of(_home(kind)), 0)
		if _tree_spot.is_finite():
			out.append(area)
	return out


func _spot_of(place: Array) -> Vector2:
	return Vector2(place[0], place[2])


## The Christmas tree is only there at Christmas.
func _is_seen(i: int) -> bool:
	return not _fixtures.has(all[i].kind) or _fixtures[all[i].kind].node.is_visible_in_tree()


# --- When the school changes ---


## The right wall of the hall, or of the kitchen, moved, with what hangs on it.
func move_wall(from: float, to: float, in_hall := true) -> void:
	for i in all.size():
		var place: Array = all[i].place
		if not place.is_empty() and is_for_walls(all[i].kind) and place[3] == 3 and (place[2] < HALL_FRONT) == in_hall and absf(place[0] - from) < TOUCH:
			_put(i, [place[0] + to - from, place[1], place[2], 3])


## The room was larger when this was saved: what hangs on its right wall comes with it, what is behind or through it goes back to the inventory.
func fit(right: float, in_hall: bool) -> void:
	for i in all.size():
		var place: Array = all[i].place
		if place.is_empty() or (place[2] < HALL_FRONT) != in_hall:
			continue
		if (_area(i).end.x if _stands(all[i].kind) else place[0]) < right + TOUCH:
			continue
		if is_for_walls(all[i].kind) and place[3] == 3:
			_put(i, [right, place[1], place[2], 3])
		else:
			_stand_near(i)


## The walls of the hall had a thick band when this was saved: what hung on it comes against the wall.
func lie_flat() -> void:
	for i in all.size():
		var place: Array = all[i].place
		if place.is_empty() or place[2] > HALL_FRONT or not is_for_walls(all[i].kind):
			continue
		for wall: String in ["hall_far", "hall_side_left", "hall_side_right"]:
			var there: float = _wall_places()[wall]
			if (wall == "hall_far") == (int(place[3]) % 2 == 0) and absf(_depth(i) - there) < TOUCH and _depth(i) != there:
				var flat := place.duplicate()
				flat[2 if wall == "hall_far" else 0] = there
				_put(i, flat)


## The back wall of the kitchen moved, with what hangs on it.
func move_back(from: float, to: float) -> void:
	for i in all.size():
		var place: Array = all[i].place
		if _is_in_kitchen(place) and is_for_walls(all[i].kind) and place[3] == 2 and absf(place[2] - from) < TOUCH * 2.0:
			_put(i, [place[0], place[1], _wall_places().back, 2])


## The kitchen was deeper when this was saved: what hangs behind its back wall goes back to the inventory, what stands there comes forward.
func fit_back(back: float) -> void:
	for i in all.size():
		var place: Array = all[i].place
		if _is_in_kitchen(place) and (_area(i).end.y if _stands(all[i].kind) else place[2]) > back + TOUCH * 1.5:
			if _stands(all[i].kind):
				_stand_near(i)
			else:
				_put(i, [])


func _is_in_kitchen(place: Array) -> bool:
	return not place.is_empty() and place[2] > HALL_FRONT


## Pieces that stand where furniture now is go to the closest free place.
func make_room(areas: Array) -> void:
	for i in all.size():
		if not all[i].place.is_empty() and _stands(all[i].kind) and areas.any(func(area): return area.intersects(_area(i))):
			_stand_near(i)


## Away from where it is, turned the same way, in the same room. Without any place for it, it goes back to the inventory.
func _stand_near(i: int) -> void:
	var from: Array = all[i].place
	_put(i, [])
	if not _stands(all[i].kind):
		return
	var room: Rect2 = game.layout.room(from[2] < HALL_FRONT)
	var spots := []
	for x in range(ceili(room.position.x / STEP), floori(room.end.x / STEP) + 1):
		for z in range(ceili(room.position.y / STEP), floori(room.end.y / STEP) + 1):
			spots.append(Vector2(x, z) * STEP)
	var was := Vector2(from[0], from[2])
	spots.sort_custom(func(a: Vector2, b: Vector2): return a.distance_squared_to(was) < b.distance_squared_to(was))
	for spot: Vector2 in spots:
		var area := _area_at(all[i].kind, spot, from[3])
		if not room.encloses(area) or floor_taken().any(area.intersects) or not _is_free(all[i].kind, area):
			continue
		_put(i, [spot.x, from[1], spot.y, from[3]])
		game.layout.forget_walk()
		if from[2] > HALL_FRONT or game.layout.kids_can_walk([i, spot]):
			return
		_put(i, [])
