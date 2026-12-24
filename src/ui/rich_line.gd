extends HBoxContainer
## A line of text where Config.COIN shows as the coin icon.

const Config = preload("res://src/game/config.gd")
const Kit = preload("res://src/ui/kit.gd")
const Icon = preload("res://src/ui/icon.gd")

var text := "":
	set(value):
		if value != text:
			text = value
			_rebuild()

var _px: int
var _color: Color


func _init(px: int, color := Kit.INK) -> void:
	_px = px
	_color = color
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 4)


func _rebuild() -> void:
	for piece in get_children():
		remove_child(piece)
		piece.queue_free()
	var parts := text.split(Config.COIN)
	for i in parts.size():
		if i > 0:
			add_child(Icon.new("coin", _px * 1.25))
		if parts[i].strip_edges() != "":
			Kit.label(self, parts[i].strip_edges(), _px, _color)
