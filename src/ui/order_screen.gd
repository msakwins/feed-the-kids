extends CanvasLayer
## Shopping: one card for each of today's ingredients, with what is left and
## how much to add. Another page has those of the other recipes, to keep for later. Everything chosen comes in one delivery. The service goes on
## behind it.

const Config = preload("res://src/game/config.gd")
const Controls = preload("res://src/game/controls.gd")
const Menu = preload("res://src/game/menu.gd")
const Kit = preload("res://src/ui/kit.gd")
const Icon = preload("res://src/ui/icon.gd")

const CARD_WIDTH := 292.0
const REPEAT_AFTER := 0.35  # seconds a + or - is held before it goes on by itself…
const REPEAT_EVERY := 0.1  # …this quickly
const PAGE := 424.0  # the height of the cards, when they have to be scrolled
const NARROW := 262.0  # with more than six of them

var game: Node
var _boxes := {}  # good -> how many trays' worth to order
var _cards := {}  # good -> {"stock", "truck", "coming", "less", "more", "count"}
var _grid: GridContainer
var _scroll: ScrollContainer
var _tabs: Array[Button] = []  # today, the other recipes
var _pressed: Button  # the + or - that is held down
var _repeat_in := 0.0
var _send: Button


func _ready() -> void:
	layer = 8
	visible = false
	var parts := Kit.headed(Kit.overlay(self), Kit.CORAL, 0.0)
	var card := Kit.column(Kit.inset(parts[2], Color.TRANSPARENT, 0, Vector2(8, 4)), 16)
	var head := Kit.row(parts[1], 12)
	head.add_child(Icon.new("truck", 48))
	Kit.on_color(Kit.title(head, "Commander", 34))
	var tabs := Kit.row(card, 14)
	for page in 2:
		_tabs.append(_plain(Kit.button(tabs, ["Aujourd'hui", "Autres recettes"][page], Kit.PLAIN, _turn.bind(page), 260)))
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	_scroll.add_child(_grid)
	var foot := Kit.row(card, 14)
	_plain(Kit.button(foot, "Fermer", Kit.PLAIN, close, 190, "return"))
	_send = _plain(Kit.button(foot, "Commander", Kit.MAIN, _order, 360))


func open() -> void:
	_boxes.clear()
	_turn(0)
	visible = true
	Controls.free_mouse()


func _turn(page: int) -> void:
	var today: Array = game.service.goods()
	_fill(today if page == 0 else game.service.to_order().slice(today.size()))
	_scroll.custom_minimum_size.y = 0.0 if page == 0 else PAGE
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if page == 0 else ScrollContainer.SCROLL_MODE_AUTO
	_scroll.scroll_vertical = 0
	for i in 2:
		_tabs[i].modulate.a = 1.0 if i == page else 0.55


func close() -> void:
	visible = false
	Controls.capture_mouse()


func _input(event: InputEvent) -> void:
	if not visible or game.pause_menu.visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact"):
		close()
	elif event.is_action_pressed("start"):
		_order()
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	_repeat(delta)
	if not game.service.is_serving():  # the service ended meanwhile
		visible = false
		return
	var service: Node = game.service
	for good: String in _cards:
		var card: Dictionary = _cards[good]
		var n: int = _boxes.get(good, 0)
		var coming: int = service.on_the_way(good)
		card.stock.text = str(Menu.units(good, service.stock[good]))
		card.stock.add_theme_color_override("font_color", Kit.RED if service.stock[good] == 0 and good in service.goods() else Kit.INK)
		card.truck.visible = coming > 0
		card.coming.text = "x%d" % Menu.units(good, coming) if coming > 0 else ""
		card.count.text = "x%d" % Menu.units(good, n * Menu.lot(good)) if n > 0 else "0"
		card.count.add_theme_color_override("font_color", Kit.GREEN.darkened(0.25) if n > 0 else Kit.SOFT_INK)
		card.less.disabled = n == 0
		card.more.disabled = n >= service.room_in_truck(good)
	_send.disabled = _boxes.is_empty()


func _order() -> void:
	if _send.disabled:
		return
	game.service.request_order(_boxes.duplicate())
	close()


func _press(button: Button, good: String, n: int) -> void:
	_add(good, n)
	_pressed = button
	_pressed.set_meta("again", _add.bind(good, n))
	_repeat_in = REPEAT_AFTER


func _repeat(delta: float) -> void:
	if not is_instance_valid(_pressed) or _pressed.disabled or not _pressed.button_pressed:
		_pressed = null
		return
	_repeat_in -= delta
	if _repeat_in <= 0.0:
		_repeat_in = REPEAT_EVERY
		_pressed.get_meta("again").call()


func _add(good: String, n: int) -> void:
	_boxes[good] = clampi(_boxes.get(good, 0) + n, 0, game.service.room_in_truck(good))
	if _boxes[good] == 0:
		_boxes.erase(good)


# --- Building ---

func _fill(goods: Array) -> void:
	for old in _grid.get_children():
		_grid.remove_child(old)
		old.queue_free()
	_cards.clear()
	_grid.columns = 3 if goods.size() <= 6 else 4
	for good: String in goods:
		_cards[good] = _build_card(good)


## The picture and what is left, the name, then the - and + buttons with how much between them.
func _build_card(good: String) -> Dictionary:
	var panel := Kit.card(_grid, Color.WHITE, 20, Vector2(12, 12))
	panel.custom_minimum_size.x = CARD_WIDTH if _grid.columns == 3 else NARROW
	var column := Kit.column(panel, 10)
	var top := Kit.row(column, 12)
	Kit.inset(top, Color(0.9, 0.94, 0.88), 16, Vector2(8, 8)).add_child(Icon.new(good, 60))
	var words := Kit.column(top, 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := Kit.label(words, Menu.lot_name(good), 17, Kit.SOFT_INK, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var left := Kit.row(words, 8)
	left.alignment = BoxContainer.ALIGNMENT_BEGIN
	var stock := Kit.title(left, "", 28)
	var truck := Icon.new("truck", 30)
	left.add_child(truck)
	var coming := Kit.title(left, "", 17, Kit.GREEN.darkened(0.2))
	var row := Kit.row(column, 6)
	var less := _plain(Kit.button(row, "−", Kit.PLAIN, Callable(), 46))
	var count := Kit.title(row, "", 20)
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var more := _plain(Kit.button(row, "+", Kit.MAIN, Callable(), 46))
	less.button_down.connect(_press.bind(less, good, -1))
	more.button_down.connect(_press.bind(more, good, 1))
	for button: Button in [less, more]:
		button.custom_minimum_size.y = 46
	return {"stock": stock, "truck": truck, "coming": coming, "less": less, "more": more, "count": count}


## Mouse only: Enter always sends the order.
func _plain(button: Button) -> Button:
	button.focus_mode = Control.FOCUS_NONE
	return button
