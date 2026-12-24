extends TextureRect
## A small drawn icon: one of the pictures in assets/icons, by its name.


func _init(kind: String, px := 30.0) -> void:
	show_picture(kind)
	custom_minimum_size = Vector2(px, px)
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_picture(kind: String) -> void:
	texture = load("res://assets/icons/%s.svg" % kind)
