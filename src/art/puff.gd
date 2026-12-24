extends CPUParticles3D
## The short white cloud of the fire extinguisher. It clears itself away.

const Steam = preload("res://src/stations/steam.gd")

const LASTS := 1.5
const HIDDEN := 0.06  # the engine can draw the first new particles as a black dot


func _init(way: Vector3) -> void:
	amount = 26
	lifetime = LASTS
	one_shot = true
	explosiveness = 0.75
	direction = way
	spread = 17.0
	gravity = Vector3(0, 0.35, 0)
	initial_velocity_min = 1.6
	initial_velocity_max = 3.4
	damping_min = 2.2
	damping_max = 3.2
	scale_amount_min = 1.0
	scale_amount_max = 2.1
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.2))
	grow.add_point(Vector2(0.3, 0.75))
	grow.add_point(Vector2(1, 1))
	scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.75))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.5, Color(0.97, 0.98, 1.0, 0.45))
	color_ramp = fade
	mesh = Steam._puff_mesh()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers = 0


func _ready() -> void:
	restart()
	get_tree().create_timer(HIDDEN).timeout.connect(func(): layers = 1)
	get_tree().create_timer(LASTS + 0.3).timeout.connect(queue_free)
