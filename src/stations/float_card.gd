extends Node3D
## What floats over a machine and faces the cook: the time left before food burns (a ring), or what
## the dish being made needs, ticked once it is in.

const CardShader = preload("res://src/stations/float_card.gdshader")
const Fittings = preload("res://src/art/fittings.gd")
const Items = preload("res://src/game/items.gd")

const RING := 0.3  # how wide
const CELL := Vector2(0.2, 0.25)  # for one ingredient
const EDGE := 0.05  # around them all
const TICK := 0.075
const MISSING := Color(1, 1, 1, 0.5)

var zoom := 1.0
var _paper: MeshInstance3D
var _shader := ShaderMaterial.new()
var _inside: Node3D
var _shown := []


func _init() -> void:
	_shader.shader = CardShader
	_paper = MeshInstance3D.new()
	_paper.mesh = QuadMesh.new()
	_paper.material_override = _shader
	_paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_paper)
	_inside = Node3D.new()
	add_child(_inside)
	visible = false


## `left`: 1 = just cooked, 0 = burnt.
func show_time(left: float) -> void:
	visible = true
	if _shown.is_empty():
		_shown = ["fire"]
		_resize(Vector2.ONE * RING, RING / 2.0)
		_picture("fire", Vector3(0, 0.004, 0.01), RING * 0.46)
	_shader.set_shader_parameter("left", left)


## `things`: [ingredient, is it in?] one after the other. `n`: how many of each.
func show_needs(things: Array, n: int) -> void:
	visible = not things.is_empty()
	if things.is_empty() or _shown == [things, n]:
		return
	_shown = [things.duplicate(true), n]
	for old in _inside.get_children():
		old.queue_free()
	_resize(Vector2(CELL.x * things.size() + EDGE, CELL.y), 0.05)
	for i in things.size():
		var x := (i - (things.size() - 1) / 2.0) * CELL.x
		var is_in: bool = things[i][1]
		_picture(Items.icon_of(things[i][0]), Vector3(x, 0.035, 0.01), 0.14).modulate = Color.WHITE if is_in else MISSING
		if is_in:
			_picture("tick", Vector3(x + 0.062, 0.083, 0.014), TICK).render_priority = 3
		var number := Fittings.count_text(0.06)
		number.text = "x%d" % n
		number.rotation = Vector3.ZERO
		number.position = Vector3(x, -0.08, 0.01)
		number.render_priority = 2
		_inside.add_child(number)


func _resize(size: Vector2, corner: float) -> void:
	_paper.mesh.size = size
	_shader.set_shader_parameter("size", size)
	_shader.set_shader_parameter("corner", corner)


func _picture(icon: String, at: Vector3, wide: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = load("res://assets/icons/%s.svg" % icon)
	sprite.pixel_size = wide / sprite.texture.get_width()
	sprite.position = at
	sprite.render_priority = 2
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_inside.add_child(sprite)
	return sprite


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if visible and camera != null:
		global_basis = camera.global_basis.scaled(Vector3.ONE * zoom)
