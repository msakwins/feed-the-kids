extends MeshInstance3D
## A flat surface of water or oil (liquid.gdshader). `boil` goes smoothly from
## calm to boiling.

const SHADER := preload("res://src/art/liquid.gdshader")

var boiling := false
var _boil := 0.0
var _material: ShaderMaterial


func _init(size: Vector2, color: Color, light: Color, is_round := false) -> void:
	var plane := PlaneMesh.new()
	plane.size = size
	plane.subdivide_width = 14
	plane.subdivide_depth = 14
	mesh = plane
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter("is_round", is_round)
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tint(color, light)


func tint(color: Color, light: Color) -> void:
	_material.set_shader_parameter("color", color)
	_material.set_shader_parameter("light", light)


func _process(delta: float) -> void:
	var goal := 1.0 if boiling else 0.0
	if _boil != goal:
		_boil = move_toward(_boil, goal, delta * 1.6)
		_material.set_shader_parameter("boil", _boil)
