extends CPUParticles3D
## Snow that falls slowly over a place outside.

const FLAKE := 0.022
const PER_METRE := 0.95  # flakes for each square metre
const FROM := 4.6  # how high they start
const FALLS := 9.0  # seconds


## `over`: x and z.
func _init(over: Rect2) -> void:
	amount = roundi(over.get_area() * PER_METRE)
	lifetime = FALLS
	preprocess = FALLS
	emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	emission_box_extents = Vector3(over.size.x / 2.0, 0.2, over.size.y / 2.0)
	position = Vector3(over.get_center().x, FROM, over.get_center().y)
	direction = Vector3.DOWN
	spread = 12.0
	gravity = Vector3.ZERO
	initial_velocity_min = 0.42
	initial_velocity_max = 0.6
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var flake := SphereMesh.new()
	flake.radius = FLAKE
	flake.height = FLAKE * 2.0
	flake.radial_segments = 6
	flake.rings = 3
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = Color(0.97, 0.98, 1.0)
	flake.material = white
	mesh = flake
