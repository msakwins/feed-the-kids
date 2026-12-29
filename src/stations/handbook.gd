extends "res://src/stations/station.gd"
## The "Manuel de cuisine", a blue binder on a small shelf in the electrical room, by the desk. E opens it (src/ui/handbook.gd).

const Kit = preload("res://src/ui/kit.gd")

const BOOK := Vector3(0.3, 0.38, 0.05)
const LEANS := 0.2  # radians, against the wall
const SHELF := Vector3(0.46, 0.03, 0.17)
const LABEL := Vector2(0.2, 0.13)
const COVER := Color(0.28, 0.5, 0.74)
const TABS := [Palette.MUSTARD, Palette.CREAM, Palette.CREAM, Palette.CREAM, Palette.CREAM]

var _book: Node3D


func prompt(_hand) -> String:
	return "E : manuel de cuisine"


## Called in the game of the cook who presses E, instead of `use`.
func open_screen() -> void:
	game.handbook.open()


func outlined() -> Array:
	return [_book]


func _build() -> void:
	var wall := size.z / 2.0
	var shelf := Shapes.pivot(self, Vector3(0, -size.y / 2.0 + SHELF.y / 2.0, wall))
	Shapes.wall_shadow(shelf, Vector2(SHELF.x, SHELF.y), Vector3(0, -0.02, -0.004), 0.12, 0.35).rotation.y = PI
	Shapes.rbox(shelf, SHELF, Vector3(0, 0, -SHELF.z / 2.0), Palette.WOOD, 0.01, "wood")
	Shapes.rbox(shelf, Vector3(SHELF.x, 0.045, 0.018), Vector3(0, 0.012, -SHELF.z + 0.004), Palette.WOOD, 0.007, "wood")
	_book = Shapes.pivot(shelf, Vector3(0, SHELF.y / 2.0, -SHELF.z + 0.05))
	_book.rotation.x = LEANS
	var middle := BOOK.y / 2.0
	for z: float in [-1.0, 1.0]:
		Shapes.rbox(_book, Vector3(BOOK.x, BOOK.y, 0.008), Vector3(0, middle, z * BOOK.z / 2.0), COVER, 0.004, "enamel")
	Shapes.rbox(_book, Vector3(0.014, BOOK.y, BOOK.z + 0.008), Vector3(BOOK.x / 2.0 - 0.003, middle, 0), COVER.darkened(0.12), 0.006, "enamel")
	Shapes.rbox(_book, Vector3(BOOK.x - 0.03, BOOK.y - 0.024, BOOK.z - 0.012), Vector3(0.004, middle, 0), Palette.PAPER, 0.003)
	for i in TABS.size():
		Shapes.rbox(_book, Vector3(0.03, 0.05, 0.006), Vector3(-BOOK.x / 2.0 - 0.006, BOOK.y - 0.055 - i * 0.062, -0.012 + i * 0.006), TABS[i], 0.003, "enamel")
	var face := -BOOK.z / 2.0 - 0.005
	Shapes.rbox(_book, Vector3(LABEL.x, LABEL.y, 0.004), Vector3(0, middle + 0.075, face), Palette.PAPER, 0.002)
	var text := Label3D.new()
	text.text = "Manuel\nde cuisine"
	text.font = Kit.TITLE_FONT
	text.font_size = 64
	text.pixel_size = 0.00056
	text.outline_size = 0
	text.line_spacing = -14
	text.modulate = Kit.PEN
	text.position = Vector3(0, middle + 0.075, face - 0.003)
	text.rotation.y = PI
	_book.add_child(text)
	Fittings.picture(_book, "at_pot", Vector3(0, middle - 0.075, face - 0.001), 0.13)
