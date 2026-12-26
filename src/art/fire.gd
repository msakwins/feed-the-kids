extends Node3D
## The fire of food forgotten in a machine: flames, smoke and their light.
## `strength`: 1 = in full flames, 0 = out. Foam covers it as long as it is sprayed.

const FireShader := preload("res://src/art/fire.gdshader")
const SmokeShader := preload("res://src/art/smoke.gdshader")
const Bits = preload("res://src/stations/bits.gd")

const SHEET := Vector2(1.7, 2.0)
const SMALLEST := 0.4  # just before it goes out, compared with full flames
const GROWS := 7.0
const FOAMS := 0.35  # seconds after each news of it
const FOAM := Color(0.97, 0.96, 0.92)

var strength := 0.0
var _flames: Node3D
var _lamp: OmniLight3D
var _foam: CPUParticles3D
var _size := 0.0
var _foams := 0.0  # seconds it still does


func _init() -> void:
	_flames = Node3D.new()
	add_child(_flames)
	_sheet(SmokeShader, 0)
	_sheet(FireShader, 1)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.55, 0.2)
	_lamp.omni_range = 2.4
	_lamp.position = Vector3(0, 0.5, -0.4)
	add_child(_lamp)
	_foam = Bits.new(Bits.ball(0.05), FOAM, Vector2(0.7, 0.4), 34, 0.7, 1.5, 3.2, 40.0)
	_foam.position.y = 0.05
	add_child(_foam)
	_show()


func _sheet(shader: Shader, order: int) -> void:
	var quad := QuadMesh.new()
	quad.size = SHEET
	quad.center_offset = Vector3(0, SHEET.y / 2.0 - 0.3, 0)
	var material := ShaderMaterial.new()
	material.shader = shader
	material.render_priority = order
	var sheet := MeshInstance3D.new()
	sheet.mesh = quad
	sheet.material_override = material
	sheet.extra_cull_margin = 2.0
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.set_meta("line", true)  # nothing is drawn around it (pointer.gd)
	_flames.add_child(sheet)


func spray() -> void:
	_foams = FOAMS


func _process(delta: float) -> void:
	_foams -= delta
	_foam.emitting = _foams > 0.0
	var goal := lerpf(SMALLEST, 1.0, strength) if strength > 0.0 else 0.0
	_size = lerpf(_size, goal, minf(1.0, GROWS * delta))
	_show()


func _show() -> void:
	_flames.visible = _size > 0.02
	_flames.scale = Vector3.ONE * maxf(_size, 0.02)
	_lamp.visible = _flames.visible
	_lamp.light_energy = _size
