extends Node3D
## Food dropped on the floor. Nobody sits by it, kids walk slowly through it
## and may fall with their meal (kids.gd), and cooks slip on it, until one of them sweeps it with the broom.
## In the kitchen, machines drip, and something spills now and then, anywhere, once cooks have cooked something: those spills grow until someone mops them. They slow cooks down, and
## the biggest make them fall.
## The host decides; friends get the list in the snapshots.

signal dropped(at: Vector3)  # in every game
signal spilled(at: Vector3)
signal swept(at: Vector3)

const Config = preload("res://src/game/config.gd")
const Items = preload("res://src/game/items.gd")
const Shapes = preload("res://src/art/shapes.gd")
const Food = preload("res://src/art/food.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Washroom = preload("res://src/art/washroom.gd")

const NEAR := 0.45
const FLOOR := 0.012  # above a rug
const KITCHEN := -3.0  # from here on, along z, the floor is tiled and a little higher
const RADIUS := [0.0, 0.3, 0.45, 0.65]  # of a spill of each size
const COLORS := {"oil": Color(0.85, 0.6, 0.16, 0.85), "water": Color(0.36, 0.62, 0.86, 0.8)}
const TRIES := 20  # to find a free place
const SAUCE := Color(0.8, 0.36, 0.26)
const IN_TOILETS := 0.36  # radius of a puddle there

var game: Node
var all := {}  # id -> where
var spills := {}  # id -> [where, how big (1 to Config.SPILL_BIG), "oil" or "water"]
var _grows_in := {}  # id -> seconds before it grows (host)
var _next_spill := 0.0  # seconds (host)
var _has_cooked := false  # has a machine been used today? (host)
var _nodes := {}
var _next := 1


func reset() -> void:
	all.clear()
	spills.clear()
	_grows_in.clear()
	_has_cooked = false
	_next_spill = _between(Config.SPILL_EVERY) * game.service.pace().every / game.service.often("spills")


## Host only. Returns its id, or 0 when the floor is dirty enough.
func add(at: Vector3) -> int:
	if all.size() >= Config.MESSES_MAX:
		return 0
	var is_tiled: bool = at.z > KITCHEN or game.canteen.hall.toilets.holds(at)
	all[_next] = Vector3(at.x, Blocks.KITCHEN_FLOOR + 0.009 if is_tiled else FLOOR, at.z)
	_next += 1
	return _next - 1


## Host only. Another one at the same place makes it bigger.
func spill(at: Vector3, kind: String) -> void:
	for id: int in spills:
		if Vector2(spills[id][0].x - at.x, spills[id][0].z - at.z).length() < RADIUS[Config.SPILL_BIG]:
			_grow(id)
			return
	if spills.size() < Config.SPILLS_MAX:
		spills[_next] = [Vector3(at.x, Blocks.KITCHEN_FLOOR + 0.01, at.z), 1, kind]
		_grows_in[_next] = _between(Config.SPILL_GROWS)
		_next += 1


## Host only. Somewhere free, no farther than `far`; nothing when the floor is crowded there.
func spill_near(at: Vector3, far: float, kind: String) -> void:
	for i in TRIES:
		var way := Vector2.from_angle(randf() * TAU) * far * sqrt(randf())
		if _spill_if_free(Vector2(at.x, at.z) + way, kind):
			return


func _spill_anywhere() -> void:
	var room: Rect2 = game.layout.room(false)
	for i in TRIES:
		if _spill_if_free(room.position + room.size * Vector2(randf(), randf()), COLORS.keys().pick_random()):
			return


func _spill_if_free(at: Vector2, kind: String) -> bool:
	var area := Rect2(at, Vector2.ZERO).grow(RADIUS[1])
	if not game.layout.room(false).encloses(area) or not game.layout.is_free(area, false, 0.0) or game.decor.floor_taken().any(func(taken): return area.intersects(taken)):
		return false
	spill(Vector3(at.x, 0, at.y), kind)
	return true


func _between(times: Vector2) -> float:
	return randf_range(times.x, times.y)


func _grow(id: int) -> void:
	_grows_in[id] = _between(Config.SPILL_GROWS)
	spills[id][1] = mini(Config.SPILL_BIG, spills[id][1] + 1)


## How big the spill at this place is, 0 = the floor is dry.
func spill_at(at: Vector3) -> int:
	for it: Array in spills.values():
		if Vector2(it[0].x - at.x, it[0].z - at.z).length() < RADIUS[it[1]]:
			return it[1]
	return 0


func is_near(at: Vector3) -> bool:
	for mess: Vector3 in all.values():
		if Vector2(mess.x - at.x, mess.z - at.z).length() < NEAR:
			return true
	return false


func prompt(hand, id: int) -> String:
	return "E : " + ("éponger" if spills.has(id) or _is_water(id) else "balayer") if Items.is_type(hand, "broom") else ""


## In the kids' toilets, it is water or paper.
func _is_water(id: int) -> bool:
	return _in_toilets(id) and id % 2 == 0


func _in_toilets(id: int) -> bool:
	return all.has(id) and game.canteen.hall.toilets.holds(all[id])


func request_sweep(id: int) -> void:
	_sweep.rpc_id(1, id)


@rpc("any_peer", "call_local", "reliable")
func _sweep(id: int) -> void:
	var peer := multiplayer.get_remote_sender_id()
	peer = peer if peer != 0 else multiplayer.get_unique_id()
	if Items.is_type(game.hands.of(peer), "broom"):
		game.hands.did(peer, "sweep")
		wipe(id)


## Host only. A big spill takes several times.
func wipe(id: int) -> void:
	all.erase(id)
	if spills.has(id):
		spills[id][1] -= 1
		_grows_in[id] = _between(Config.SPILL_GROWS)
		if spills[id][1] == 0:
			spills.erase(id)


# --- Showing them (every game) ---

func _process(delta: float) -> void:
	if game.is_loaded and game.network.is_host() and game.service.started:
		for id: int in spills:
			_grows_in[id] -= delta
			if _grows_in[id] <= 0.0:
				_grow(id)
		_has_cooked = _has_cooked or game.stations.values().any(func(station): return station.state in ["cooking", "ready", "burnt"])
		if _has_cooked and game.service.happens("spills") and not game.service.preparing and not game.service.closing:
			_next_spill -= delta
			if _next_spill <= 0.0:
				_next_spill = _between(Config.SPILL_EVERY) * game.service.pace().every / game.service.often("spills")
				_spill_anywhere()
	for id in _nodes.keys():
		if not all.has(id) and not spills.has(id):
			_clear(_nodes[id])
			_nodes.erase(id)
	for id: int in all:
		if not _nodes.has(id):
			_nodes[id] = _build(id)
			dropped.emit(all[id])
	for id: int in spills:
		if not _nodes.has(id):
			_nodes[id] = _build_spill(id)
			spilled.emit(spills[id][0])
		var wide: float = RADIUS[spills[id][1]]
		_nodes[id].scale = _nodes[id].scale.move_toward(Vector3(wide, 1, wide), delta * 0.8)


## What shows it, for the line around it.
func shown(id: int) -> Array:
	return [_nodes[id]] if _nodes.has(id) else []


func _clear(node: Node3D) -> void:
	swept.emit(node.position)
	node.collision_layer = 0
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3.ONE * 0.05, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(node.queue_free)


## A splash of sauce, a few fries, peas and crumbs. The crosshair finds it, nobody bumps into it.
func _build(id: int) -> StaticBody3D:
	var node := _body(id, all[id], 0.6)
	if _in_toilets(id):
		if _is_water(id):
			_puddle(node, COLORS.water).scale = Vector3(IN_TOILETS, 1, IN_TOILETS * 0.8)
		else:
			Washroom.litter(node)
		add_child(node)
		return node
	for blob: Array in [[0.0, 0.0, 0.15], [0.12, 0.05, 0.09], [-0.1, 0.09, 0.075], [0.02, -0.14, 0.06], [0.2, -0.06, 0.03]]:
		Shapes.cylinder(node, blob[2], 0.008, Vector3(blob[0], 0.002, blob[1]), SAUCE)
	for i in 6:
		var a := i * 2.4
		var fry := Shapes.rbox(node, Vector3(0.022, 0.02, 0.11), Vector3(cos(a), 0, sin(a)) * (0.06 + i * 0.024) + Vector3(0, 0.016, 0), Food.FRIES_DONE, 0.006)
		fry.rotation = Vector3(0, i * 1.7, 0)
	for i in 9:
		var a := i * 1.75 + 0.6
		Shapes.sphere(node, 0.017, 0.032, Vector3(cos(a), 0, sin(a)) * (0.13 + (i % 4) * 0.035) + Vector3(0, 0.014, 0), Food.PEAS_DONE)
	add_child(node)
	return node


func _body(id: int, at: Vector3, wide: float) -> StaticBody3D:
	var node := StaticBody3D.new()
	node.position = at
	node.rotation.y = id * 1.9
	node.collision_layer = 4
	node.collision_mask = 0
	node.set_meta("mess_id", id)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(wide, 0.12, wide)
	shape.shape = box
	node.add_child(shape)
	return node


## A puddle one metre in radius, scaled to its size, with a few drops around.
func _build_spill(id: int) -> StaticBody3D:
	var node := _body(id, spills[id][0], 1.7)
	_puddle(node, COLORS[spills[id][2]])
	node.scale = Vector3(0.05, 1, 0.05)
	add_child(node)
	return node


func _puddle(node: Node3D, color: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_pool(st, Vector2.ZERO, 0.82, 0.14)
	for drop: Vector3 in [Vector3(0.98, 0.3, 0.09), Vector3(-0.86, 0.66, 0.12), Vector3(-0.5, -0.98, 0.07)]:
		_pool(st, Vector2(drop.x, drop.y), drop.z, 0.01)
	st.generate_normals()
	var puddle := Shapes.part(node, st.commit(), Vector3.ZERO, color, "smooth")
	puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return puddle


## One flat shape with a wavy edge.
func _pool(st: SurfaceTool, at: Vector2, radius: float, waves: float) -> void:
	const AROUND := 64
	var edge := func(i: int) -> Vector3:
		var a := TAU * i / AROUND
		var r := radius + waves * (0.6 * sin(3.0 * a + 0.7) + 0.4 * sin(5.0 * a))
		return Vector3(at.x + r * cos(a), 0, at.y + r * sin(a))
	for i in AROUND:
		st.add_vertex(Vector3(at.x, 0, at.y))
		st.add_vertex(edge.call(i))
		st.add_vertex(edge.call(i + 1))
