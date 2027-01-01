extends Node3D
## The chalkboard in the kitchen with what is served today, one dish on each line.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Fittings = preload("res://src/art/fittings.gd")
const Items = preload("res://src/game/items.gd")
const Menu = preload("res://src/game/menu.gd")

const WIDE := 1.75
const HEAD := 0.36  # its title, and the room under the last line
const LINE := 0.17
const SLATE := Color(0.17, 0.35, 0.25)
const CHALK := Color(0.97, 0.97, 0.9)
const LOW := -0.27  # its lower edge, from its middle: over the tiles of the wall, however many dishes there are…
const HIGHEST := 1.2  # …and under the ceiling

var _board: Node3D


func _ready() -> void:
	show_day([])


## `foods`: those of the big dishes, main dishes first.
func show_day(foods: Array) -> void:
	if _board != null:
		_board.free()
	var line := minf(LINE, (HIGHEST - HEAD) / maxi(foods.size(), 3))
	var high := HEAD + maxi(foods.size(), 3) * line
	_board = Shapes.pivot(self, Vector3(0, LOW + high / 2.0, 0))
	Shapes.wall_shadow(_board, Vector2(WIDE, high), Vector3(0, -0.05, 0.03), 0.12, 0.4).rotation.y = PI
	Shapes.rbox(_board, Vector3(WIDE, high, 0.04), Vector3.ZERO, Palette.WOOD, 0.015, "wood")
	Shapes.rbox(_board, Vector3(WIDE - 0.08, high - 0.08, 0.02), Vector3(0, 0, -0.014), SLATE, 0.006)
	_write("MENU DU JOUR", Vector3(0, high / 2.0 - 0.17, -0.03), 0.13, HORIZONTAL_ALIGNMENT_CENTER)
	for i in foods.size():
		var y := high / 2.0 - HEAD - i * line
		Fittings.picture(_board, Items.icon_of_food(foods[i]), Vector3(0.68, y, -0.03), line * 0.82)
		_write(Menu.FOODS[foods[i]].menu, Vector3(0.55, y, -0.03), line * 0.62, HORIZONTAL_ALIGNMENT_LEFT)


func _write(text: String, at: Vector3, tall: float, side: HorizontalAlignment) -> void:
	var line := Label3D.new()
	line.text = text
	line.font_size = 96
	line.outline_size = 0
	line.pixel_size = tall / 96.0
	line.modulate = CHALK
	line.horizontal_alignment = side
	line.rotation.y = PI
	line.position = at
	_board.add_child(line)
	var wide := line.get_aabb().size.x
	if side == HORIZONTAL_ALIGNMENT_LEFT and wide > 1.35:
		line.pixel_size *= 1.35 / wide
