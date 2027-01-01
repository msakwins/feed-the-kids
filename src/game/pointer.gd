extends Node3D
## A thin dark line around what this game's cook can use with E, and around the places
## where what they hold goes.

const Shapes = preload("res://src/art/shapes.gd")
const LineShader = preload("res://src/art/line.gdshader")
const LineShapeShader = preload("res://src/art/line_shape.gdshader")
const LineNoneShader = preload("res://src/art/line_none.gdshader")

const COLOR := Color(0.29, 0.18, 0.28)
const IN_THE_DARK := Color(1.0, 0.95, 0.8)
const LOOK_AGAIN := 0.15  # seconds between two looks for where things go, and for new pieces
const SPOT := Vector2(0.46, 0.34)
## What E also does with full hands, but is not where the thing goes.
const NOT_THERE := ["E : remettre", "E : jeter", "E : échanger"]

var game: Node
var _shape: ShaderMaterial
var _none: ShaderMaterial
var _lines := {}  # what has a line -> the pieces that draw it
var _goals: Array = []
var _next_look := 0.0
var _spot: Node3D  # the free place on a counter


## Draws one once, see warm_up.gd.
static func show_line(parent: Node3D, at: Vector3) -> void:
	for look: Material in _looks():
		var piece := MeshInstance3D.new()
		piece.mesh = BoxMesh.new()
		piece.mesh.size = Vector3.ONE * 0.1
		piece.material_override = look
		parent.add_child(piece)
		piece.position = at


## [around a piece, for a shadow]
static func _looks() -> Array:
	var line := ShaderMaterial.new()
	line.shader = LineShader
	line.set_shader_parameter("color", COLOR)
	line.render_priority = -2  # under flames, smoke and bubbles
	var shape := ShaderMaterial.new()
	shape.shader = LineShapeShader
	shape.render_priority = -3
	shape.next_pass = line
	var none := ShaderMaterial.new()
	none.shader = LineNoneShader
	return [shape, none]


func _ready() -> void:
	var looks := _looks()
	_shape = looks[0]
	_none = looks[1]
	var line: ShaderMaterial = _shape.next_pass
	_spot = Shapes.pivot(self)
	Shapes.frame(_spot, SPOT, 0.0, 0.007, 0.004, COLOR)
	_spot.visible = false
	game.service.power_changed.connect(func(on: bool): line.set_shader_parameter("color", COLOR if on else IN_THE_DARK))


func _process(delta: float) -> void:
	var cook: Node3D = game.network.local_player
	var plays: bool = game.is_loaded and cook != null and game.in_game and game.service.started and not game.layout.editing and not game.on_a_screen()
	_next_look -= delta
	var again := _next_look <= 0.0
	if again:
		_next_look = LOOK_AGAIN
		_goals = _where_it_goes(game.hands.of(cook.peer_id)) if plays else []
	var things := _goals.duplicate()
	_spot.visible = false
	if plays:
		for thing: Node3D in _aimed(cook):
			if not thing in things:
				things.append(thing)
	for thing in _lines.keys():
		if not is_instance_valid(thing) or not thing in things:
			_rub_out(thing)
	for thing in things:
		if is_instance_valid(thing) and (again or not _lines.has(thing)):
			_draw_around(thing)


## Where what this cook holds goes.
func goals() -> Array:
	return _goals


## What the crosshair is on, when E does something there.
func _aimed(cook: Node3D) -> Array:
	if not cook.prompt().begins_with("E : "):
		return []
	var l: Dictionary = cook.look()
	if l.has("station"):
		return l.station.outlined()
	if l.has("drop"):
		return [game.hands.drop_nodes[l.drop]] if game.hands.drop_nodes.has(l.drop) else []
	if l.has("mess"):
		return game.messes.shown(l.mess)
	if l.has("kid"):
		return [l.kid]
	if l.has("cook"):
		return [l.cook]
	if l.has("counter"):
		var at = game.hands.free_spot(l.counter)
		if at != null:
			_spot.position = at + Vector3(0, 0.004, 0)
			_spot.rotation.y = game.hands.spots[at]
			_spot.visible = true
	return []


## The stations that take what is held, and the burgers it goes on.
func _where_it_goes(hand) -> Array:
	if hand == null:
		return []
	var trays: Array = game.hands.drops.keys().filter(func(id): return game.hands.drop_nodes.has(id) and (not game.hands.joined(id, hand).is_empty() or game.hands.adds_to(id, hand) > 0 or game.hands.served_from(id, hand) != ""))
	return trays.map(func(id): return game.hands.drop_nodes[id]) + game.stations.values().filter(func(station):
		var text: String = station.prompt_for(hand) if station.visible else ""
		return text.begins_with("E : ") and text != station.prompt(null) and not NOT_THERE.any(func(start): return text.begins_with(start)))


## A twin of each piece, for the pieces that have none yet.
func _draw_around(thing: Node3D) -> void:
	if not _lines.has(thing):
		_lines[thing] = []
	for piece: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		if piece.mesh == null or piece.has_meta("line") or piece.get_node_or_null("Line") != null or not piece.is_visible_in_tree() \
				or piece.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var twin := MeshInstance3D.new()
		twin.name = "Line"
		twin.mesh = piece.mesh
		twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		twin.set_meta("line", true)
		for i in piece.mesh.get_surface_count():
			twin.set_surface_override_material(i, _none if piece.get_active_material(i) == Shapes.soft_shadow() else _shape)
		piece.add_child(twin)
		_lines[thing].append(twin)


func _rub_out(thing) -> void:
	for twin in _lines[thing]:
		if is_instance_valid(twin):
			twin.free()
	_lines.erase(thing)
