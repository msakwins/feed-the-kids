extends Node3D
## Above a kid's head: how long they will still wait, the food they ask for,
## crossed out if they must not eat it, and a badge for their character. A kid back
## for more shows their empty plate first, and one who wants a bag shows it.

const Food = preload("res://src/art/food.gd")
const Shapes = preload("res://src/art/shapes.gd")
const LunchBag = preload("res://src/art/lunch_bag.gd")
const Settle = preload("res://src/art/settle.gd")
const BubbleShader = preload("res://src/actors/wait_bubble.gdshader")

const UNIT := 0.2  # metres: half the height of the bubble
const PLATE_ROOM := 1.15  # what the empty plate takes on it, compared with a food
const FOOD_ROOM := 0.96  # in units, for the widest food
const FOOD_MIDDLE := 0.14  # and how high its middle is
const BAG := 0.72  # its size there
const BAG_TOP := 0.56
const HURRY := 0.3  # below this it wobbles
const TILT := 0.95  # food is tipped toward the camera, to be seen from above

static var _boxes := {}  # food -> the room it takes, as it is tipped

var asking := true  # false hides the food (once served, or gone)
var hurt := false  # shows a plaster instead
var thinking := false  # they have not ordered yet

var _time := 0.0
var _smile := 1.0
var _room := 0.0  # how many foods it has room for
var _shader := ShaderMaterial.new()
var _foods: Array[Node3D] = []
var _badge: Sprite3D
var _plaster: Sprite3D
var _hop := 0.0


func _init() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(5.0, 2.0) * UNIT
	_shader.shader = BubbleShader
	var paper := MeshInstance3D.new()
	paper.mesh = quad
	paper.material_override = _shader
	paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(paper)
	_plaster = _sticker("plaster", Vector3(0.64, 0.16, 0.15), 1.05)
	_plaster.visible = false


## `never`: what they are allergic to ("" = nothing), after what they want.
func ask(foods: Array, never := "", character := "", has_plate := false, wants_bag := false) -> void:
	for old in _foods:
		old.queue_free()
	_foods.clear()
	var wants := foods + ([never] if never != "" else [])
	var before := PLATE_ROOM if has_plate or wants_bag else 0.0
	_room = wants.size() + before
	if has_plate:
		_foods.append(_sticker("seconds", Vector3(-0.5 * _room + 1.27, 0.14, 0.15), 0.78))
	elif wants_bag:
		var bag := Node3D.new()
		bag.position = Vector3(-0.5 * _room + 1.27, BAG_TOP, 0.15) * UNIT
		bag.basis = Basis.from_scale(Vector3(BAG, BAG, 0.14)) * Basis(Vector3.RIGHT, 0.2)
		add_child(bag)
		LunchBag.build(bag, foods)
		_foods.append(bag)
	for i in wants.size():
		var holder := Node3D.new()
		holder.position = Vector3(-0.5 * _room + before + (1.27 if wants.size() > 1 else 1.12) + i * 0.88, 0.1, 0.12) * UNIT
		holder.basis = Basis.from_scale(Vector3(1, 1, 0.2)) * Basis(Vector3.RIGHT, TILT)  # nearly flat, like a sticker
		add_child(holder)
		if wants[i] == "carrots":  # a whole one is easier to recognise than rounds
			Food.carrot(holder, Vector3(0.015, 0, 0), Food.CARROT_DONE, 0.12).rotation.y = -0.5
		else:
			var food := Shapes.pivot(holder)
			food.scale *= 1.15 if wants[i] != "pizza" else 1.0
			if not Settle.again(food, "bubble|" + wants[i]):
				Food.helping(food, Vector3.ZERO, wants[i])
				Settle.whole(food, "bubble|" + wants[i])
		_center(holder, wants[i])
		_foods.append(holder)
	if never != "":
		var over := _foods.back() as Node3D
		var cross := _sticker("no", over.position / UNIT + Vector3(0, 0.04, 0.3), 1.02)
		_foods.append(cross)
	if _badge != null:
		_badge.queue_free()
		_badge = null
	if character != "":
		_badge = _sticker("trait_" + character, Vector3(-0.5 * _room - 0.62, 0.72, 0.2), 0.72)
	_no_shadows(self)


## Tall or flat, the food sits in the middle of its place, and not wider or higher than the others.
func _center(holder: Node3D, food: String) -> void:
	if not _boxes.has(food):
		_boxes[food] = _box_of(holder, Transform3D(holder.basis))
	var box: AABB = _boxes[food]
	if box.size == Vector3.ZERO:
		return
	var fit := minf(1.0, FOOD_ROOM * UNIT / maxf(box.size.x, box.size.y))
	holder.basis = holder.basis.scaled(Vector3.ONE * fit)
	var middle := box.get_center() * fit
	holder.position += Vector3(-middle.x, FOOD_MIDDLE * UNIT - holder.position.y - middle.y, 0)


func _box_of(node: Node3D, at: Transform3D) -> AABB:
	var box := AABB()
	if node is MeshInstance3D and node.mesh != null:
		var corners: PackedVector3Array = at * node.mesh.get_faces()
		if not corners.is_empty():
			box.position = corners[0]
			for corner in corners:
				box = box.expand(corner)
	for child in node.get_children():
		if child is Node3D:
			var more := _box_of(child, at * child.transform)
			if more.size != Vector3.ZERO:
				box = more if box.size == Vector3.ZERO else box.merge(more)
	return box


## A flat picture on the bubble. `at` and `wide` in bubble units.
func _sticker(icon: String, at: Vector3, wide: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = load("res://assets/icons/%s.svg" % icon)
	sprite.pixel_size = wide * UNIT / sprite.texture.get_width()
	sprite.position = at * UNIT
	sprite.render_priority = 2
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	add_child(sprite)
	return sprite


## They changed their mind.
func hop() -> void:
	_hop = 1.0


## `left`: 1 = just arrived, 0 = leaves. `smile`: -1 to 1.
func show_wait(left: float, smile: float, delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not visible or camera == null:
		return
	_time += delta
	_smile = lerpf(_smile, smile, minf(1.0, 6.0 * delta))
	var hurry := 1.0 - smoothstep(HURRY * 0.5, HURRY, left)
	_hop = move_toward(_hop, 0.0, delta * 1.8)
	global_basis = camera.global_basis * Basis(Vector3.BACK, sin(_time * 13.0) * 0.12 * hurry) * Basis.from_scale(Vector3.ONE * (1.0 + 0.35 * sin(_hop * PI)))
	for food in _foods:
		food.visible = asking and not thinking
	if _badge != null:
		_badge.visible = asking and not thinking
	_plaster.visible = hurt
	_shader.set_shader_parameter("left", left)
	_shader.set_shader_parameter("smile", _smile)
	_shader.set_shader_parameter("thinks", thinking)
	_shader.set_shader_parameter("foods", 0.0 if thinking else _room if asking else 1.0 if hurt else 0.0)


func _no_shadows(node: Node) -> void:
	if node is GeometryInstance3D and node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		node.visible = false  # only there for its shadow, it would show
	elif node is GeometryInstance3D:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_no_shadows(child)
