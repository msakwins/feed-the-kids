extends Node3D
## Reading a kid's glass: it comes up in front of the eyes and turns over,
## to show the number moulded underneath.

const Shapes = preload("res://src/art/shapes.gd")
const Tableware = preload("res://src/art/tableware.gd")

const PLACE := Vector3(0, -0.01, -0.3)
const BELOW := Vector3(0, -0.32, -0.34)
const UPSIDE := Vector3(-PI / 2.0 + 0.12, 0.0, 0.0)  # the bottom of the glass toward the eyes

var number := 0  # the last one read

var _label: Label3D
var _tween: Tween


func _ready() -> void:
	visible = false
	var glass := Tableware.glass(self, Vector3.ZERO)
	glass.get_child(0).visible = false  # no shadow in the air
	glass.scale = Vector3.ONE * 1.25
	Shapes.cylinder(glass, 0.031, 0.008, Vector3(0, -0.041, 0), Color(0.8, 0.93, 0.97, 0.5))
	Shapes.ring(glass, 0.026, 0.032, Vector3(0, -0.045, 0), Color(0.55, 0.75, 0.82, 0.8))
	_label = Label3D.new()
	_label.font_size = 160
	_label.outline_size = 24
	_label.pixel_size = 0.0002
	_label.modulate = Color(0.16, 0.38, 0.5)
	_label.outline_modulate = Color(0.92, 0.98, 1.0)
	_label.render_priority = 2
	_label.outline_render_priority = 1
	_label.position = Vector3(0, -0.049, 0)
	_label.rotation.x = PI / 2.0
	glass.add_child(_label)


func show_number(n: int) -> void:
	number = n
	_label.text = str(n)
	if _tween != null:
		_tween.kill()
	visible = true
	position = BELOW
	rotation = Vector3.ZERO
	_tween = create_tween()
	_tween.tween_property(self, "position", PLACE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "rotation", UPSIDE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(1.4)
	_tween.tween_property(self, "rotation", Vector3.ZERO, 0.3).set_trans(Tween.TRANS_QUAD)
	_tween.tween_property(self, "position", BELOW, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(hide)
