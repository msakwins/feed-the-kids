extends CanvasLayer
## The "Manuel de cuisine" of the electrical room: a binder with a page for each dish that can be made and for each machine.
## Tabs on the right, dishes on the left, those still to be won as shadows. The service goes on behind it.

const Controls = preload("res://src/game/controls.gd")
const Icon = preload("res://src/ui/icon.gd")
const Kit = preload("res://src/ui/kit.gd")
const Menu = preload("res://src/game/menu.gd")
const Mixer = preload("res://src/stations/mixer.gd")
const OrderScreen = preload("res://src/ui/order_screen.gd")
const Pages = preload("res://src/game/handbook_pages.gd")
const StepCard = preload("res://src/ui/step_card.gd")
const Steps = preload("res://src/game/steps.gd")

const SIZE := Vector2(1234, 652)
const COVER := Rect2(0, 0, 1064, 638)
const LEFT_PAGE := Rect2(20, 14, 380, 604)
const RIGHT_PAGE := Rect2(418, 14, 628, 604)
const UNDER := 6.0  # how far the pages below stick out
const LIST := Rect2(12, 66, 340, 528)
const INSIDE := Rect2(42, 22, 562, 572)  # of the right page
const HEAD := 128.0
const TABS := Vector2(1026, 40)
const TAB := Vector2(198, 72)
const TAB_GAP := 12.0
const TAB_LEFT := 52.0  # what the cover hides
const LINE := Vector2(320, 48)
const DISH := Vector2(101, 112)
const DISHES := 3  # in a row
const RINGS := 5
const RING := Rect2(380, 54, 58, 504)
const CARD := Vector2(176, 194)
const LOW_CARD := Vector2(176, 134)  # with more than six steps
const PAIR := Vector2(272, 94)
const KEPT := Vector2(176, 104)
const COVER_BLUE := Color(0.25, 0.5, 0.77)
const CARD_COLOR := Color(0.97, 0.93, 0.84)
const EDGE_COLOR := Color(0.91, 0.86, 0.75)
const TAB_COLOR := Color(0.92, 0.86, 0.74)
const CHOSEN := Color(1.0, 0.875, 0.58)
const METAL := Color(0.87, 0.84, 0.79)
const HOLE := Color(0.8, 0.74, 0.61)
const BAR := Color(0.79, 0.72, 0.59)
const LOCKED := 0.55

var game: Node
var _part := "mains"
var _chosen := {}  # tab -> its open page
var _tabs := {}
var _lines := {}  # page -> its line, or its card
var _list: VBoxContainer
var _list_scroll: ScrollContainer
var _page: Control
var _built := false


func _ready() -> void:
	layer = 8
	visible = false


func _build() -> void:
	_built = true
	var binder := Control.new()
	binder.custom_minimum_size = SIZE
	Kit.overlay(self).add_child(binder)
	for part: String in Pages.PARTS:
		_tabs[part] = _tab(binder, part, TABS + Vector2(0, (TAB.y + TAB_GAP) * _tabs.size()))
	var cover := _panel(binder, COVER, COVER_BLUE, 26)
	cover.border_width_bottom = 10
	cover.border_color = COVER_BLUE.darkened(0.2)
	cover.shadow_color = Color(0.1, 0.08, 0.2, 0.3)
	cover.shadow_size = 14
	for page: Rect2 in [LEFT_PAGE, RIGHT_PAGE]:
		var under := Rect2(page.position + Vector2(-UNDER if page == LEFT_PAGE else 0.0, UNDER), page.size + Vector2(UNDER, 0))
		_round(_panel(binder, under, EDGE_COLOR, 12), page == LEFT_PAGE)
	for page: Rect2 in [LEFT_PAGE, RIGHT_PAGE]:
		_round(_panel(binder, page, Kit.CREAM, 14), page == LEFT_PAGE)
	_rings(binder)
	var left := _area(binder, LEFT_PAGE)
	var title := Kit.screen_title(left, "Manuel de cuisine", 29)
	title.position = Vector2(26, 16)
	_list_scroll = _scroll(left, LIST)
	_list = Kit.column(_list_scroll, 0)
	_list.alignment = BoxContainer.ALIGNMENT_BEGIN
	_page = _area(_area(binder, RIGHT_PAGE), INSIDE)
	var back := Kit.button(binder, "Fermer", Kit.PLAIN, close, 140.0)
	back.position = Vector2(COVER.end.x + 22, COVER.end.y - 76)
	back.focus_mode = Control.FOCUS_NONE


func open() -> void:
	if not _built:
		_build()
	get_viewport().gui_release_focus()
	_show_tabs()
	_open_part(_part)
	visible = true
	Controls.free_mouse()


## Without those that have no page yet.
func _show_tabs() -> void:
	var at := TABS
	for part: String in _tabs:
		_tabs[part].visible = not Pages.pages(part, game).is_empty()
		_tabs[part].position = at
		if _tabs[part].visible:
			at.y += TAB.y + TAB_GAP
	if not _tabs[_part].visible:
		_part = _tabs.keys()[0]


func close() -> void:
	visible = false
	if game.in_game and not game.on_a_screen():
		Controls.capture_mouse()


func _input(event: InputEvent) -> void:
	if not visible or game.pause_menu.visible:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if visible and not game.service.started:  # the day ended meanwhile
		visible = false


func _open_part(part: String) -> void:
	_part = part
	for other: String in _tabs:
		_tabs[other].get_theme_stylebox("panel").bg_color = CHOSEN if other == part else TAB_COLOR
	_empty(_list)
	_lines.clear()
	var pages := Pages.pages(part, game)
	if part == "machines":
		for page: String in pages:
			_lines[page] = _line(page)
	else:
		var cards := _grid(_list, DISHES, 8)
		for page: String in pages:
			_lines[page] = _dish(cards, page)
		for page: String in Pages.locked(part, game):
			_shadow(cards, page)
	_list_scroll.scroll_vertical = 0
	Kit.Soft.appear(_list)
	_open_page(_chosen[part] if _chosen.get(part, "") in pages else pages[0])
	_show_line(_lines[_chosen[part]])


func _show_line(line: Control) -> void:
	await get_tree().process_frame
	if is_instance_valid(line) and line.is_inside_tree():
		_list_scroll.ensure_control_visible(line)


func _open_page(page: String) -> void:
	_chosen[_part] = page
	for other: String in _lines:
		_lines[other].get_theme_stylebox("panel").bg_color = CHOSEN if other == page else Color.TRANSPARENT
	_empty(_page)
	var is_machine: bool = Pages.MACHINES.has(page)
	_head(page, [] if is_machine else Pages.goods(page, game))
	var below := Rect2(0, HEAD + 22, INSIDE.size.x, INSIDE.size.y - HEAD - 22)
	if not is_machine:
		var steps := Pages.steps(page, game)
		var cards := _grid(_page, 3, 14 if steps.size() < 7 else 9)
		cards.position = below.position
		for i in steps.size():
			StepCard.build(cards, i + 1, steps[i], CARD if steps.size() < 7 else LOW_CARD, CARD_COLOR)
	else:
		var kept := Pages.kept(page, game)
		var things := _grid(_scroll(_page, Rect2(below.position, below.size + Vector2(14, 0))), 2 if kept.is_empty() else 3, 11)
		for it: Array in Pages.made(page, game):
			if page == "mixer":
				_mix(things, it)
			else:
				_pair(things, it)
		for good: String in kept:
			_kept(things, good)
	Kit.Soft.appear(_page)


## Its picture, its name, and what to buy for it.
func _head(page: String, goods: Array) -> void:
	var called := Pages.name_of(page)
	_panel(_page, Rect2(0, 0, HEAD, HEAD), CARD_COLOR, 28)
	_picture(_page, called[1], Rect2(12, 12, HEAD - 24, HEAD - 24))
	var words := Kit.column(_page, 8)
	words.position = Vector2(HEAD + 20, 0)
	words.size = Vector2(INSIDE.size.x - HEAD - 20, HEAD)
	var top := Kit.row(words, 12)
	top.alignment = BoxContainer.ALIGNMENT_BEGIN
	Kit.screen_title(top, called[0], 36 if called[0].length() < 14 else 31)
	if not Pages.is_known(page, game):
		top.add_child(Icon.new("lock", 30))
	if goods.is_empty():
		return
	var list := HFlowContainer.new()
	list.add_theme_constant_override("h_separation", 16)
	list.add_theme_constant_override("v_separation", 2)
	words.add_child(list)
	for good: String in goods:
		var one := Kit.row(list, 6)
		one.add_child(Icon.new(good, 32))
		Kit.label(one, Menu.GOODS[good].name, 17)


func _pair(parent: Node, it: Array) -> void:
	var card := _cell(parent, PAIR)
	_picture(card, it[0], Rect2(56, 6, 60, 60))
	_picture(card, it[1], Rect2(156, 6, 60, 60))
	_arrow(card, 130.0)
	_words(card, it[2], 17, Rect2(4, 66, PAIR.x - 8, 24))


## All that goes in the mixer for one thing.
func _mix(parent: Node, it: Array) -> void:
	var card := _cell(parent, PAIR)
	var things: Array = Mixer.MIXES[it[0]][1]
	var from := (PAIR.x - 36.0 * things.size() - 82.0) / 2.0
	for i in things.size():
		_picture(card, things[i], Rect2(from + 36.0 * i, 19, 34, 34))
	_arrow(card, from + 36.0 * things.size() + 6.0)
	_picture(card, it[0], Rect2(from + 36.0 * things.size() + 26.0, 7, 56, 56))
	_words(card, it[1], 17, Rect2(4, 66, PAIR.x - 8, 24))


func _arrow(card: Control, x: float) -> void:
	var arrow := Polygon2D.new()
	arrow.polygon = PackedVector2Array([Vector2(x, 27), Vector2(x + 13, 36), Vector2(x, 45)])
	arrow.color = Kit.ORANGE
	arrow.antialiased = true
	card.add_child(arrow)


func _kept(parent: Node, good: String) -> void:
	var card := _cell(parent, KEPT)
	_picture(card, good, Rect2(KEPT.x / 2.0 - 32, 7, 64, 64))
	_words(card, Menu.GOODS[good].name, 16, Rect2(4, 73, KEPT.x - 8, 24))


func _dish(cards: Node, page: String) -> PanelContainer:
	var called := Pages.name_of(page)
	var card := Kit.inset(cards, Color.TRANSPARENT, 18, Vector2(6, 8))
	card.custom_minimum_size = DISH
	var column := Kit.column(card, 4)
	column.add_child(_centred(Icon.new(called[1], 58)))
	var words := Kit.label(column, called[0], 14)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_theme_constant_override("line_spacing", -4)
	_clickable(card, _open_page.bind(page))
	return card


## One still to be won: no name.
func _shadow(cards: Node, page: String) -> void:
	var card := Kit.inset(cards, CARD_COLOR, 18, Vector2(6, 8))
	card.custom_minimum_size = DISH
	var shape := Icon.new(Pages.name_of(page)[1], 66)
	shape.material = ShaderMaterial.new()
	shape.material.shader = OrderScreen.shadow_shader()
	Kit.column(card, 0).add_child(_centred(shape))


func _centred(it: Control) -> Control:
	it.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return it


func _line(page: String) -> PanelContainer:
	var called := Pages.name_of(page)
	var known: bool = Pages.is_known(page, game)
	var line := Kit.inset(_list, Color.TRANSPARENT, 16, Vector2(10, 4))
	line.custom_minimum_size = LINE
	var row := Kit.row(line, 13)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(Icon.new(called[1], 38))
	var words := Kit.label(row, called[0], 20)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if not known:
		row.get_child(0).modulate.a = LOCKED
		words.modulate.a = LOCKED + 0.1
		row.add_child(Icon.new("lock", 20))
	_clickable(line, _open_page.bind(page))
	return line


func _tab(parent: Node, part: String, at: Vector2) -> PanelContainer:
	var tab := Kit.inset(parent, TAB_COLOR, 20, Vector2(12, 4))
	tab.get_theme_stylebox("panel").content_margin_left = TAB_LEFT
	tab.custom_minimum_size = TAB
	tab.position = at
	var row := Kit.row(tab, 10)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(Icon.new(Pages.PARTS[part][1], 38))
	Kit.label(row, Pages.PARTS[part][0], 19)
	_clickable(tab, func():
		if part != _part:
			_open_part(part))
	return tab


func _rings(parent: Node) -> void:
	for i in RINGS:
		var y := RING.position.y + (RING.size.y - 20.0) * i / (RINGS - 1.0)
		for x: float in [RING.position.x, RING.end.x - 16.0]:
			_panel(parent, Rect2(x, y + 2, 16, 16), HOLE, 8)
		var bar := _panel(parent, Rect2(RING.position.x + 7, y + 4, RING.size.x - 14, 12), METAL, 6)
		bar.border_width_bottom = 4
		bar.border_color = METAL.darkened(0.12)


# --- Pieces ---

func _clickable(it: Control, action: Callable) -> void:
	it.mouse_filter = Control.MOUSE_FILTER_PASS
	it.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	Kit.Soft.pressable(it)
	it.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			action.call())


## Returns its look, to change it.
func _panel(parent: Node, where: Rect2, color: Color, radius: int) -> StyleBoxFlat:
	var look := Kit.flat(color, radius)
	var it := Panel.new()
	it.add_theme_stylebox_override("panel", look)
	it.mouse_filter = Control.MOUSE_FILTER_IGNORE
	it.position = where.position
	it.size = where.size
	parent.add_child(it)
	return look


## Pages are less round next to the rings.
func _round(look: StyleBoxFlat, is_left: bool) -> void:
	for corner: int in [CORNER_TOP_RIGHT, CORNER_BOTTOM_RIGHT] if is_left else [CORNER_TOP_LEFT, CORNER_BOTTOM_LEFT]:
		look.set_corner_radius(corner, 6)


func _area(parent: Node, where: Rect2) -> Control:
	var it := Control.new()
	it.mouse_filter = Control.MOUSE_FILTER_IGNORE
	it.position = where.position
	it.size = where.size
	parent.add_child(it)
	return it


func _cell(parent: Node, size: Vector2) -> Control:
	var it := Control.new()
	it.mouse_filter = Control.MOUSE_FILTER_IGNORE
	it.custom_minimum_size = size
	parent.add_child(it)
	_panel(it, Rect2(Vector2.ZERO, size), CARD_COLOR, 20)
	return it


func _grid(parent: Node, columns: int, gap: int) -> GridContainer:
	var it := GridContainer.new()
	it.columns = columns
	it.mouse_filter = Control.MOUSE_FILTER_IGNORE
	it.add_theme_constant_override("h_separation", gap)
	it.add_theme_constant_override("v_separation", gap)
	parent.add_child(it)
	return it


func _scroll(parent: Node, where: Rect2) -> ScrollContainer:
	var it := ScrollContainer.new()
	it.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	it.position = where.position
	it.size = where.size
	var bar := it.get_v_scroll_bar()
	for part: Array in [["scroll", EDGE_COLOR], ["grabber", BAR], ["grabber_highlight", BAR.darkened(0.06)], ["grabber_pressed", BAR.darkened(0.1)]]:
		var look := Kit.flat(part[1], 4)
		look.content_margin_left = 4
		look.content_margin_right = 4
		bar.add_theme_stylebox_override(part[0], look)
	parent.add_child(it)
	return it


func _picture(parent: Node, icon: String, where: Rect2) -> void:
	var it := Kit.drawing(parent, icon, where.size)
	it.position = where.position
	it.size = where.size


func _words(parent: Node, text: String, px: int, where: Rect2) -> void:
	var it := Kit.label(parent, text, px)
	it.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	it.add_theme_constant_override("line_spacing", -3)
	it.vertical_alignment = VERTICAL_ALIGNMENT_CENTER if where.size.y < 60 else VERTICAL_ALIGNMENT_TOP
	it.position = where.position
	it.size = where.size


func _empty(it: Node) -> void:
	for old in it.get_children():
		it.remove_child(old)
		old.queue_free()
