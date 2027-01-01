extends CanvasLayer
## What the cook robot makes: one card for each of today's dishes. A click chooses it.

const Config = preload("res://src/game/config.gd")
const Controls = preload("res://src/game/controls.gd")
const Menu = preload("res://src/game/menu.gd")
const Items = preload("res://src/game/items.gd")
const Steps = preload("res://src/game/steps.gd")
const Pages = preload("res://src/game/handbook_pages.gd")
const Kit = preload("res://src/ui/kit.gd")
const Icon = preload("res://src/ui/icon.gd")

const CARD := Vector2(206, 232)
const TINTS := [Color(1.0, 0.9, 0.7), Color(0.84, 0.92, 0.98), Color(0.99, 0.85, 0.79), Color(0.87, 0.94, 0.84)]
const WITH_PICTURE := 3  # columns of cards, at most, with the robot beside them

var game: Node
var _title: Label
var _stage: Control
var _grid: GridContainer
var _shown := ""  # the dish with a line around it


func _ready() -> void:
	layer = 8
	visible = false
	var parts := Kit.headed(Kit.overlay(self), Kit.CORAL, 0.0)
	var head := Kit.row(parts[1], 12)
	_title = Kit.title(head, "", 34)
	Kit.on_color(_title)
	var column := Kit.column(Kit.inset(parts[2], Color.TRANSPARENT, 0, Vector2(12, 8)), 16)
	var row := Kit.row(column, 22)
	_stage = Kit.inset(row, Color(0.84, 0.92, 0.98), 26, Vector2(10, 14))
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var robot := Kit.photo(_stage, "saver", Vector2(306, 300))
	robot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	robot.clip_contents = true
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	row.add_child(_grid)
	var foot := Kit.row(column, 14)
	Kit.button(foot, "Fermer", Kit.PLAIN, close, 190, "return")


func open() -> void:
	_title.text = game.robots.name_of("saver")
	_fill()
	visible = true
	Controls.free_mouse()


func _fill() -> void:
	var dishes: Array = game.robots.saver().dishes()
	_shown = game.robots.saver().dish
	for old in _grid.get_children():
		_grid.remove_child(old)
		old.queue_free()
	_grid.columns = maxi(2, ceili(dishes.size() / 2.0))
	_stage.visible = _grid.columns <= WITH_PICTURE
	for i in dishes.size():
		_card(dishes[i], TINTS[i % TINTS.size()])


func close() -> void:
	visible = false
	if game.in_game and not game.on_a_screen():
		Controls.capture_mouse()


func _input(event: InputEvent) -> void:
	if not visible or game.pause_menu.visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact") and not event is InputEventMouseButton:
		close()
		get_viewport().set_input_as_handled()


## A friend may choose too.
func _process(_delta: float) -> void:
	if visible and not game.service.started:
		visible = false
	elif visible and _shown != game.robots.saver().dish:
		_fill()


## The dish on a round of colour, its name, and what it takes from the stock.
func _card(dish: String, tint: Color) -> void:
	var card := Kit.card(_grid, Color.WHITE, 22, Vector2(12, 14))
	card.custom_minimum_size = CARD
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			game.sounds.play("click")
			game.robots.choose(dish))
	if dish == _shown:
		var look: StyleBoxFlat = card.get_theme_stylebox("panel")
		look.bg_color = Color(1.0, 0.95, 0.82)
		look.border_color = Kit.INK
		look.set_border_width_all(4)
	var column := Kit.column(card, 8)
	var behind := Kit.inset(column, tint, 56, Vector2.ZERO)
	behind.custom_minimum_size = Vector2.ONE * 112
	behind.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var picture := Icon.new(Items.icon_of(Menu.FOODS[dish].ready), 80)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	behind.add_child(picture)
	var words := Kit.title(column, Menu.FOODS[dish].menu, 17)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size = Vector2(CARD.x - 24, 44)
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var goods := Kit.row(column, 4)
	for good: String in Pages.goods(dish, game):
		goods.add_child(Icon.new(good, 28))
