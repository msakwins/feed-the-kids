extends CanvasLayer
## Shopping: one card for each ingredient, with what is left and how much to add: today's first,
## then the others this kitchen can cook, then the shadows of those that are still locked.
## Everything chosen comes in one delivery. The service goes on behind it.

const Config = preload("res://src/game/config.gd")
const Controls = preload("res://src/game/controls.gd")
const Menu = preload("res://src/game/menu.gd")
const Kit = preload("res://src/ui/kit.gd")
const Icon = preload("res://src/ui/icon.gd")
const Pages = preload("res://src/game/handbook_pages.gd")

const COLUMNS := 5
const SHOWN := 436.0  # how much of the list is seen at once
const SHADOW := Color(0.36, 0.3, 0.33, 0.42)
const REPEAT_AFTER := 0.35  # seconds a + or - is held before it goes on by itself…
const REPEAT_EVERY := 0.1  # …this quickly
const CARD_WIDTH := 222.0

var game: Node
var _boxes := {}  # good -> how many trays' worth to order
var _cards := {}  # good -> {"stock", "truck", "coming", "less", "more", "count"}
var _grid: GridContainer
var _scroll: ScrollContainer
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
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = Vector2(CARD_WIDTH * COLUMNS + 14 * (COLUMNS - 1) + 32, SHOWN)
	card.add_child(_scroll)
	var edges := MarginContainer.new()  # room for the shadows of the cards
	for side: String in ["left", "right", "top", "bottom"]:
		edges.add_theme_constant_override("margin_" + side, 5)
	_scroll.add_child(edges)
	edges.add_child(_grid)
	var bar := _scroll.get_v_scroll_bar()
	for part: Array in [["scroll", Color(0.9, 0.86, 0.76)], ["grabber", Color(0.75, 0.68, 0.58)], ["grabber_highlight", Color(0.7, 0.63, 0.53)], ["grabber_pressed", Color(0.66, 0.59, 0.5)]]:
		var look := Kit.flat(part[1], 4)
		look.content_margin_left = 4
		look.content_margin_right = 4
		bar.add_theme_stylebox_override(part[0], look)
	var foot := Kit.row(card, 14)
	_plain(Kit.button(foot, "Fermer", Kit.PLAIN, close, 190, "return"))
	_send = _plain(Kit.button(foot, "Commander", Kit.MAIN, _order, 360))


func open() -> void:
	_boxes.clear()
	_fill(game.service.goods())
	_scroll.scroll_vertical = 0
	visible = true
	Controls.free_mouse()


func close() -> void:
	visible = false
	Controls.capture_mouse()


func _input(event: InputEvent) -> void:
	if not visible or game.pause_menu.visible:
		return
	if event.is_action_pressed("interact"):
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
	if not game.service.started:  # the day ended meanwhile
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
		card.count.text = "x%d" % Menu.units(good, n * Menu.lot(good, service.all_foods())) if n > 0 else "0"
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
	var known := _known()
	for good: String in goods:
		_cards[good] = _build_card(good, true)
	for good: String in Menu.GOODS:
		if good in known and not good in goods:
			_cards[good] = _build_card(good, false)
	for good: String in Menu.GOODS:
		if not good in known and not good in goods:
			_build_shadow(good)


## All that goes in the dishes this kitchen can make.
func _known() -> Array:
	var out := []
	for dish: String in Menu.FOODS:
		if Pages.is_known(dish, game):
			out.append_array(Menu.FOODS[dish].needs)
	return out


## Its shape only: what it is stays a surprise.
func _build_shadow(good: String) -> void:
	var panel := Kit.card(_grid, Color(1, 1, 1, 0.45), 20, Vector2(12, 12))
	panel.custom_minimum_size.x = CARD_WIDTH
	var row := Kit.row(panel, 16)
	var shape := Icon.new(good, 60)
	shape.material = ShaderMaterial.new()
	shape.material.shader = _shadow_shader()
	row.add_child(shape)
	row.add_child(Icon.new("lock", 30))


static func _shadow_shader() -> Shader:
	var it := Shader.new()
	it.code = "shader_type canvas_item; void fragment() { COLOR = vec4(%f, %f, %f, texture(TEXTURE, UV).a * %f); }" % [SHADOW.r, SHADOW.g, SHADOW.b, SHADOW.a]
	return it


## The picture and what is left, the name, then the - and + buttons with how much between them.
func _build_card(good: String, is_today: bool) -> Dictionary:
	var panel := Kit.card(_grid, Color.WHITE, 20, Vector2(12, 12))
	panel.custom_minimum_size.x = CARD_WIDTH
	var column := Kit.column(panel, 10)
	var top := Kit.row(column, 12)
	Kit.inset(top, Color(0.9, 0.94, 0.88), 16, Vector2(8, 8)).add_child(Icon.new(good, 46))
	var words := Kit.column(top, 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := Kit.label(words, Menu.short_name(good, game.service.all_foods()), 17, Kit.SOFT_INK, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var left := Kit.row(words, 8)
	left.alignment = BoxContainer.ALIGNMENT_BEGIN
	var stock := Kit.title(left, "", 28)
	var truck := Icon.new("truck", 30)
	left.add_child(truck)
	var coming := Kit.title(left, "", 17, Kit.GREEN.darkened(0.2))
	if is_today:
		var tag := Kit.inset(words, Color(1.0, 0.86, 0.5), 9, Vector2(8, 1))
		tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		Kit.title(tag, "Aujourd'hui", 14)
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL  # the buttons sit at the bottom, however long the name is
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
