extends "res://src/stations/particles.gd"
## Soft puffs of steam rising from something hot. `emitting` turns it on.

static var _puff: QuadMesh


func _init(area: Vector2, puffs := 9) -> void:
	amount = puffs
	lifetime = 2.2
	emitting = false
	emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	emission_box_extents = Vector3(area.x / 2.0, 0.01, area.y / 2.0)
	direction = Vector3.UP
	spread = 12.0
	gravity = Vector3.ZERO
	initial_velocity_min = 0.15
	initial_velocity_max = 0.28
	scale_amount_min = 0.6
	scale_amount_max = 1.2
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1))
	scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.25, Color(1, 1, 1, 0.38))
	color_ramp = fade
	mesh = _puff_mesh()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _puff_mesh() -> QuadMesh:
	if _puff == null:
		var soft := GradientTexture2D.new()
		soft.fill = GradientTexture2D.FILL_RADIAL
		soft.fill_from = Vector2(0.5, 0.5)
		soft.fill_to = Vector2(1.0, 0.5)
		soft.gradient = Gradient.new()
		soft.gradient.set_color(0, Color(1, 1, 1, 0.9))
		soft.gradient.set_color(1, Color(1, 1, 1, 0))
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true  # or puffs that are not out yet show, black
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = soft
		_puff = QuadMesh.new()
		_puff.size = Vector2(0.42, 0.42)
		_puff.material = m
	return _puff
