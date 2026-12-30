extends Node3D
## What floats over a machine and faces the cook: the time left before food burns (a ring), or what
## the dish being made needs, ticked once it is in.

const CardShader = preload("res://src/stations/float_card.gdshader")
const Fittings = preload("res://src/art/fittings.gd")
const Items = preload("res://src/game/items.gd")

const RING := 0.3  # how wide
const CELL := Vector2(0.2, 0.25)  # for one ingredient
const BUBBLE := 0.22
const EDGE := 0.05  # around them all
const TICK := 0.075
const PAPER := Color(0.99, 0.965, 0.9)
const ARROW := 0.05  # between a dish and what it needs
const BAR := Vector2(0.17, 0.018)
const EMPTY := Color(0.89, 0.83, 0.74)
const DONE := Color(0.95, 0.55, 0.22)
const MISSING := Color(1, 1, 1, 0.7)

var zoom := 1.0
var points := false:  # a little tail under it: what the cook holds goes here
	set(on):
		points = on
		_tail.visible = on
var _tail := MeshInstance3D.new()
var _paper: MeshInstance3D
var _shader := ShaderMaterial.new()
var _inside: Node3D
var _shown := []
var _bar: MeshInstance3D


func _init() -> void:
	_shader.shader = CardShader
	_paper = MeshInstance3D.new()
	_paper.mesh = QuadMesh.new()
	_paper.material_override = _shader
	_paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paper.set_meta("line", true)  # no outline around it (pointer.gd)
	add_child(_paper)
	var corner := PrismMesh.new()
	corner.size = Vector3(0.075, 0.042, 0.0005)
	_tail.mesh = corner
	_tail.rotation.z = PI
	_tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var plain := StandardMaterial3D.new()
	plain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plain.albedo_color = PAPER
	_tail.material_override = plain
	_tail.visible = false
	_tail.set_meta("line", true)
	add_child(_tail)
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


## Only what goes there.
func show_icon(icon: String) -> void:
	visible = true
	if _shown == [icon]:
		return
	_shown = [icon]
	for old in _inside.get_children():
		old.queue_free()
	_resize(Vector2.ONE * BUBBLE, 0.05)
	_picture(icon, Vector3(0, 0, 0.01), BUBBLE * 0.7)


## What is being made, and how much of it is done, from 0 to 1.
func show_progress(icon: String, share: float) -> void:
	visible = true
	if _shown != ["progress", icon]:
		_shown = ["progress", icon]
		for old in _inside.get_children():
			old.queue_free()
		_resize(Vector2(BUBBLE * 1.15, BUBBLE), 0.05)
		_picture(icon, Vector3(0, 0.022, 0.01), BUBBLE * 0.6)
		_flat(Vector2(BAR.x, BAR.y), 0.008, EMPTY)
		_bar = _flat(Vector2(BAR.x, BAR.y), 0.01, DONE)
	_bar.scale.x = maxf(0.001, share)
	_bar.position.x = -BAR.x * (1.0 - share) / 2.0


## A strip along the bottom.
func _flat(size: Vector2, before: float, color: Color) -> MeshInstance3D:
	var strip := MeshInstance3D.new()
	strip.mesh = QuadMesh.new()
	strip.mesh.size = size
	strip.position = Vector3(0, -BUBBLE / 2.0 + 0.03, before)
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	strip.set_meta("line", true)
	var tint := StandardMaterial3D.new()
	tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tint.albedo_color = color
	strip.material_override = tint
	_inside.add_child(strip)
	return strip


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


## One line for each dish that is still possible: the dish, then what it needs, ticked once it is in. `rows`: [icon of the dish, things].
func show_dishes(rows: Array) -> void:
	visible = not rows.is_empty()
	if rows.is_empty() or _shown == rows:
		return
	_shown = rows.duplicate(true)
	for old in _inside.get_children():
		old.queue_free()
	var most: int = rows.map(func(row): return row[1].size()).max()
	var high := 0.2
	var wide := CELL.x * 1.1 + ARROW + most * 0.165 + EDGE
	_resize(Vector2(wide, high * rows.size() + 0.03), 0.05)
	for r in rows.size():
		var y := ((rows.size() - 1) / 2.0 - r) * high
		_picture(rows[r][0], Vector3(-wide / 2.0 + CELL.x * 0.6, y, 0.01), 0.17)
		for i in rows[r][1].size():
			var x: float = -wide / 2.0 + CELL.x * 1.1 + ARROW + (i + 0.5) * 0.165
			var is_in: bool = rows[r][1][i][1]
			_picture(Items.icon_of(rows[r][1][i][0]), Vector3(x, y, 0.01), 0.115).modulate = Color.WHITE if is_in else MISSING
			if is_in:
				_picture("tick", Vector3(x + 0.05, y + 0.045, 0.014), TICK * 0.85).render_priority = 3
		if r > 0:
			var line := MeshInstance3D.new()
			var flat := QuadMesh.new()
			flat.size = Vector2(wide - 0.08, 0.004)
			line.mesh = flat
			line.set_meta("line", true)
			var tint := StandardMaterial3D.new()
			tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			tint.albedo_color = Color(0.88, 0.8, 0.68)
			line.material_override = tint
			line.position = Vector3(0, y + high / 2.0, 0.006)
			_inside.add_child(line)


func _resize(size: Vector2, corner: float) -> void:
	_paper.mesh.size = size
	_tail.position = Vector3(0, -size.y / 2.0 - 0.018, 0)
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
