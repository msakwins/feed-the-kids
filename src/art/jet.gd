extends "res://src/art/puff.gd"
## What comes out of the fire extinguisher as long as it is pressed: one long white cloud.

const SLOWS := 3.4
const PAST := 0.25  # metres farther than what it blows on
const BLOWS := 0.4  # seconds after the last news of it

var _left := BLOWS


func _init() -> void:
	super(Vector3.FORWARD)
	one_shot = false
	amount = 130
	lifetime = 0.8
	explosiveness = 0.0
	spread = 5.0
	gravity = Vector3(0, 0.2, 0)
	damping_min = SLOWS
	damping_max = SLOWS
	var grow := Curve.new()  # thin and thick out of the horn, then wide
	grow.add_point(Vector2(0, 0.12))
	grow.add_point(Vector2(0.25, 0.42))
	grow.add_point(Vector2(1, 1))
	scale_amount_curve = grow
	color_ramp = color_ramp.duplicate()
	color_ramp.set_color(0, Color(1, 1, 1, 1))


func _ready() -> void:
	emitting = true
	get_tree().create_timer(HIDDEN).timeout.connect(func(): layers = 1)


## Just strong enough to get there.
func blow_to(to: Vector3) -> void:
	direction = global_position.direction_to(to)
	var speed := (global_position.distance_to(to) + PAST) / lifetime + SLOWS * lifetime / 2.0
	initial_velocity_min = speed * 0.88
	initial_velocity_max = speed * 1.05


## It goes on.
func press() -> void:
	_left = BLOWS


func is_pressed() -> bool:
	return _left > 0.0


func is_over() -> bool:
	return _left < -lifetime


func _process(delta: float) -> void:
	_left -= delta
	emitting = _left > 0.0
