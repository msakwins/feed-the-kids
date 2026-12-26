extends Control
## The bent arrow of the Enter key.

const FROM := 40.0  # it is drawn on a square of this size

var _color: Color


func _init(px: float, color := Color.WHITE) -> void:
	_color = color
	custom_minimum_size = Vector2(px, px)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var by := size.y / FROM
	var bent := PackedVector2Array([Vector2(33, 8), Vector2(33, 18)])
	for i in 7:
		bent.append(Vector2(27, 18) + Vector2.from_angle(i * PI / 12.0) * 6.0)
	bent.append(Vector2(8, 24))
	for line: PackedVector2Array in [bent, PackedVector2Array([Vector2(16, 15), Vector2(7, 24), Vector2(16, 33)])]:
		var scaled := PackedVector2Array()
		for point in line:
			scaled.append(point * by)
		draw_polyline(scaled, _color, 5.5 * by, true)
		for point in scaled:
			draw_circle(point, 2.75 * by, _color, true, -1.0, true)
