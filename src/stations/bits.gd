extends "res://src/stations/particles.gd"
## Small solid bits thrown by a machine: oil bubbles, drops, peelings.
## `emitting` turns it on.

const Materials = preload("res://src/art/materials.gd")


## `speed`: how fast they go up; `fall`: how hard they come down.
func _init(bit: Mesh, color: Color, area: Vector2, n: int, life: float, speed: float, fall := 0.0, wide := 10.0) -> void:
	mesh = bit
	material_override = Materials.of(color, "grain")
	amount = n
	lifetime = life
	emitting = false
	emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	emission_box_extents = Vector3(area.x / 2.0, 0.004, area.y / 2.0)
	direction = Vector3.UP
	spread = wide
	gravity = Vector3.DOWN * fall
	initial_velocity_min = speed * 0.6
	initial_velocity_max = speed
	angle_max = 360.0
	scale_amount_min = 0.5
	scale_amount_max = 1.2
	var swell := Curve.new()
	swell.add_point(Vector2(0, 0.3))
	swell.add_point(Vector2(0.3, 1))
	swell.add_point(Vector2(0.85, 1))
	swell.add_point(Vector2(1, 0))
	scale_amount_curve = swell
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func ball(radius: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 10
	s.rings = 5
	return s


static func flake(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b
