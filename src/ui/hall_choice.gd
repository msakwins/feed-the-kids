extends CanvasLayer
## Before the very first day, the host chooses the tables of the dining hall, seen in the hall itself.
## The others come later (gifts.gd).

signal chosen
signal back

const Kit = preload("res://src/ui/kit.gd")
const Controls = preload("res://src/game/controls.gd")
const Gifts = preload("res://src/game/gifts.gd")

const EYE := Vector3(-3.1, 1.9, -4.9)
const LOOKS_AT := Vector3(1.3, 0.55, -8.2)
const FROM_BOTTOM := 34.0
const NAME_WIDTH := 290.0

var game: Node
var _style := 0
var _name: Label
var _camera: Camera3D
var _before: Camera3D  # whose view it was
var _choose: Button


func _ready() -> void:
	layer = 6
	visible = false
	_camera = Camera3D.new()
	_camera.fov = 55.0
	add_child(_camera)
	_camera.look_at_from_position(EYE, LOOKS_AT)
	var bottom := CenterContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_bottom = -FROM_BOTTOM
	add_child(bottom)
	var row := Kit.row(Kit.chunky(bottom, Kit.CREAM.lightened(0.5), 26, Vector2(18, 14)), 14)
	_arrow(row, -1, "left")
	_name = Kit.title(row, "", 26)
	_name.custom_minimum_size.x = NAME_WIDTH
	_arrow(row, 1, "right")
	_choose = Kit.button(row, "Choisir", Kit.MAIN, _press, 170.0)


func _arrow(row: Node, way: int, icon: String) -> void:
	var button := Kit.button(row, "", Kit.PLAIN, func(): _show(_style + way), 56.0, icon)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.focus_mode = Control.FOCUS_NONE


func open() -> void:
	visible = true
	Controls.free_mouse()
	_before = get_viewport().get_camera_3d()
	_camera.make_current()
	game.hud.visible = false
	_show(0)
	_choose.grab_focus.call_deferred()


func close() -> void:
	if not visible:
		return
	visible = false
	game.hud.visible = true
	_camera.clear_current(false)
	if is_instance_valid(_before) and _before != null:
		_before.make_current()


func _show(style: int) -> void:
	_style = posmod(style, Gifts.TABLES.size())
	_name.text = Gifts.TABLES[_style]
	game.layout.try_tables(_style)


func _press() -> void:
	game.layout.choose_tables(_style)
	close()
	chosen.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_left") or event.is_action_pressed("move_left"):
		_show(_style - 1)
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("move_right"):
		_show(_style + 1)
	elif event.is_action_pressed("ui_cancel"):
		close()
		back.emit()
	else:
		return
	get_viewport().set_input_as_handled()
