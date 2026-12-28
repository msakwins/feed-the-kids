extends HBoxContainer
## A short code, one letter in each box. The box where the next one goes has a blue edge.

const Kit = preload("res://src/ui/kit.gd")

const BOX := Vector2(62, 76)
const HALF := 3  # a wider gap in the middle

var _boxes: Array[PanelContainer] = []
var _letters: Array[Label] = []


func _init(length: int) -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 10)
	for i in length:
		if i == HALF:
			var gap := Control.new()
			gap.custom_minimum_size.x = 8
			add_child(gap)
		var box := Kit.inset(self, Color.WHITE, 14, Vector2(0, 6))
		box.custom_minimum_size = BOX
		_boxes.append(box)
		_letters.append(Kit.title(box, "", 42))


func show_code(code: String, is_typed := false) -> void:
	for i in _boxes.size():
		_letters[i].text = code.substr(i, 1)
		var look: StyleBoxFlat = _boxes[i].get_theme_stylebox("panel")
		look.bg_color = Color.WHITE if i < code.length() else Kit.PALE
		look.border_color = Kit.MAIN
		look.set_border_width_all(4 if is_typed and i == code.length() else 0)
