extends Control
## The word FRENCH, stamped across the title. It is as big as the title, and lies on it.

const Kit = preload("res://src/ui/kit.gd")
const Letters := preload("res://assets/pictures/title_french.png")
const Wiped := preload("res://assets/pictures/title_wiped.png")  # where the chalk goes away around it

const WAIT := 0.12  # seconds
const FALL := 0.26
const FROM := 2.6  # how big it starts
const LEAN := 0.22  # radians

signal landed

var _letters: TextureRect
var _wiped: TextureRect


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_wiped = Kit.logo_layer(self, Wiped)
	_letters = Kit.logo_layer(self, Letters)
	for layer: Control in [_wiped, _letters]:
		layer.set_anchors_preset(PRESET_FULL_RECT)
		layer.visible = false


## Already on the title.
func stay() -> void:
	_letters.visible = true
	_wiped.visible = true


## It comes down on the title, and the board takes the blow.
func fall(board: Control) -> void:
	board.pivot_offset = board.size / 2.0
	_letters.pivot_offset = size / 2.0
	_letters.scale = Vector2.ONE * FROM
	_letters.rotation = LEAN
	_letters.modulate.a = 0.0
	_letters.visible = true
	var down := create_tween()
	down.tween_interval(WAIT)
	down.tween_property(_letters, "scale", Vector2.ONE, FALL).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	down.parallel().tween_property(_letters, "rotation", 0.0, FALL).set_ease(Tween.EASE_IN)
	down.parallel().tween_property(_letters, "modulate:a", 1.0, FALL * 0.5)
	await down.finished
	_wiped.visible = true
	landed.emit()
	var shake := create_tween()
	shake.tween_property(board, "scale", Vector2.ONE * 0.95, 0.05)
	shake.parallel().tween_property(board, "rotation", -0.02, 0.05)
	shake.tween_property(board, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	shake.parallel().tween_property(board, "rotation", 0.0, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
