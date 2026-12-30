extends RefCounted
## One step of a recipe: what to take, an arrow, where to go with it, the name of that place, and what to do there.
## The same in the morning (day_intro.gd) and in the handbook.

const Kit = preload("res://src/ui/kit.gd")
const Icon = preload("res://src/ui/icon.gd")
const Steps = preload("res://src/game/steps.gd")

const TAG := Color(1.0, 0.85, 0.52)
const ROUND := 28.0  # of the number
const ARROW := 20.0


static func build(parent: Node, number: int, step: Array, size: Vector2, color: Color) -> PanelContainer:
	var card := Kit.inset(parent, color, 18, Vector2.ZERO)
	card.custom_minimum_size = size
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var on := Control.new()
	on.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(on)
	var goods: Array = step[2]
	var columns := goods.size() if goods.size() < 3 else 2  # more are two by two
	var place := minf(size.y * 0.46, size.x * 0.4)
	var room := size.x - 16.0 - place - ARROW
	var one := minf(size.y * (0.29 if columns == goods.size() else 0.23), room / columns - 2.0)
	var x := (size.x - one * columns - ARROW - place) / 2.0
	var middle := size.y * 0.32
	var rows := ceili(goods.size() / float(columns))
	for i in goods.size():
		var row := int(i / float(columns))
		var on_row := mini(columns, goods.size() - row * columns)
		_picture(on, goods[i], Rect2(x + one * (i % columns + (columns - on_row) / 2.0), middle + one * (row - rows / 2.0), one, one))
	x += one * columns
	var arrow := Polygon2D.new()
	arrow.polygon = PackedVector2Array([Vector2(x + 5, middle - 8), Vector2(x + 15, middle), Vector2(x + 5, middle + 8)])
	arrow.color = Kit.ORANGE
	arrow.antialiased = true
	on.add_child(arrow)
	_picture(on, Steps.picture_of(step), Rect2(x + ARROW, middle - place / 2.0, place, place))
	var dot := Kit.inset(on, Kit.ORANGE, int(ROUND / 2.0), Vector2.ZERO)
	dot.position = Vector2(7, 7)
	dot.size = Vector2.ONE * ROUND
	Kit.title(dot, str(number), 16, Color.WHITE)
	var words := Kit.column(on, 1)
	words.position = Vector2(0, size.y * 0.57)
	words.size = Vector2(size.x, size.y * 0.41)
	var tag := Kit.inset(words, TAG, 10, Vector2(11, 1))
	tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	Kit.title(tag, Steps.PLACES[step[0]], 16)
	Kit.label(words, step[1], 17)
	return card


static func _picture(on: Control, icon: String, where: Rect2) -> void:
	var picture := Icon.new(icon, where.size.x)
	picture.position = where.position
	picture.size = where.size
	on.add_child(picture)
