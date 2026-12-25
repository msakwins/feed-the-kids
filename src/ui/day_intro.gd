extends CanvasLayer
## Before a service: what to do today, in pictures. The list is on the left, and
## what is chosen in it shows its steps on the right. One card, one colour: the day's.
## It starts once every cook is ready (everyone.gd). Meanwhile, each can leave it for the shop or the kitchen.

signal back
signal kitchen_requested(level: int)
signal shop_requested

const Kit = preload("res://src/ui/kit.gd")
const Icon = preload("res://src/ui/icon.gd")
const Calendar = preload("res://src/game/calendar.gd")
const Menu = preload("res://src/game/menu.gd")
const Items = preload("res://src/game/items.gd")
const Steps = preload("res://src/game/steps.gd")
const Config = preload("res://src/game/config.gd")
const Controls = preload("res://src/game/controls.gd")

const CARD := Vector2(1040, 472)
const EDGE := 20  # around what is in the card
const TAB := Vector2(250, 50)  # lower when there are many
## The width of a step, of its picture, and the size of its words: when there are up to three on a row, or two by two.
const THREE := [228.0, 138.0, 20]
const TWO := [290.0, 142.0, 22]
const ALONE := 160.0  # the picture, on a single row
const POP := 0.09  # seconds between two steps

var game: Node

var _level := 0
var _tier := 0  # the machines of that day
var _new := []  # what this kitchen never made, and "machine" when one is coming
var _dishes := []  # what there is to cook
var _start: Button  # "start" alone, "ready" with friends
var is_open := false  # for the cooks, even while this one is arranging the kitchen

var _tabs := {}  # what -> its line in the list
var _selected := ""
var _tint: Color  # the day's colour, pale
var _page: VBoxContainer


func _ready() -> void:
	layer = 6
	visible = false
	multiplayer.peer_connected.connect(func(id: int):
		if is_open and game.network.is_host():
			_show.rpc_id(id, _level, _tier, _new, _dishes))


func _process(_delta: float) -> void:
	if not visible or _start == null:
		return
	_start.text = "Commencer !" if game.everyone.count.y < 2 else "Prêts" + game.everyone.words() if game.everyone.am_ready else "Prêt !"


func _unhandled_input(event: InputEvent) -> void:
	if not visible or game.shop_screen.visible:
		return
	var order := _tabs.keys()
	var at := order.find(_selected)
	if event.is_action_pressed("ui_up") or event.is_action_pressed("move_forward"):
		_select(order[maxi(0, at - 1)])
	elif event.is_action_pressed("ui_down") or event.is_action_pressed("move_back"):
		_select(order[mini(order.size() - 1, at + 1)])


## Host: here and in friends' games.
func open(level: int) -> void:
	var tier: int = game.service.next_tier()
	var dishes := Steps.dishes(level, tier, game.service.next_recipes())
	var fresh: Array = dishes.filter(func(dish): return not dish in game.progress.known) + Steps.topics(level)
	if game.service.has_new_machine():
		fresh.append("machine")
	_show(level, tier, fresh, dishes)
	if game.network.online:
		_show.rpc(level, tier, fresh, dishes)
	game.everyone.ask()
	game.layout.share()


func chosen_day() -> int:
	return _level


func focus() -> void:
	_start.grab_focus.call_deferred()


func close() -> void:
	visible = false
	is_open = false
	if game.network.online and game.network.is_host():
		_hide.rpc()


## This cook goes to the kitchen, and the day waits for them.
func step_out() -> void:
	game.everyone.say(false)
	visible = false


func step_in() -> void:
	_build(_level)


func _press_start() -> void:
	game.everyone.say(not game.everyone.am_ready)


func _open_shop() -> void:
	game.everyone.say(false)
	shop_requested.emit()


@rpc("authority", "reliable")
func _hide() -> void:
	visible = false
	is_open = false
	_stop_arranging()
	Controls.capture_mouse()


## Whatever this cook was doing between two days.
func _stop_arranging() -> void:
	game.shop_screen.close()
	if game.layout.editing:
		game.layout.end()


@rpc("authority", "reliable")
func _show(level: int, tier: int, fresh: Array, dishes: Array) -> void:
	_stop_arranging()
	_selected = ""
	is_open = true
	_tier = tier
	_new = fresh
	_dishes = dishes
	_build(level)


func _build(level: int) -> void:
	for c in get_children():
		c.queue_free()
	var was := _selected if level == _level else ""  # back from the shop or the kitchen: the same tab
	_level = level
	_tabs.clear()
	_selected = ""
	_tint = Kit.CREAM.lightened(0.5).lerp(Kit.DAYS[level % Kit.DAYS.size()], 0.3)
	visible = true
	game.level_screen.visible = false
	Controls.free_mouse()
	var column := Kit.screen(self, 24, false)
	Kit.screen_title(column, Calendar.day(level).day, 44)
	var card := Kit.inset(column, Kit.CREAM.lightened(0.5), 28, Vector2.ONE * EDGE)
	card.custom_minimum_size = CARD
	var inside := Kit.row(card, 0)
	var list := Kit.column(inside, 4)
	list.alignment = BoxContainer.ALIGNMENT_BEGIN
	var topics := Steps.topics(level)
	var shop := topics.filter(func(what): return what == "shop")  # nothing to cook without it
	var todo := _new.filter(func(what): return what == "machine") + shop + _dishes + topics.filter(func(what): return what != "shop")
	for what: String in todo:
		_tabs[what] = _tab(list, what, level > 0 and what in _new)
		_tabs[what].custom_minimum_size.y = minf(TAB.y, (CARD.y - EDGE * 2.0) / todo.size() - 4.0)
	_page = Kit.column(inside, 22)
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var buttons := Kit.row(column, 14)
	if game.network.is_host():
		Kit.button(buttons, "Retour", Kit.PLAIN, func(): back.emit(), 190.0, "return").focus_mode = Control.FOCUS_NONE
	Kit.button(buttons, "Boutique", Kit.PLAIN, _open_shop, 210.0, "coin").focus_mode = Control.FOCUS_NONE
	Kit.button(buttons, "Aménager la cuisine", Kit.PLAIN, func(): kitchen_requested.emit(level), 350.0, "arrange").focus_mode = Control.FOCUS_NONE
	game.friends_screen.add_button(self)
	_start = Kit.button(buttons, "", Kit.MAIN, _press_start, 340.0, "go")
	focus()
	var first_new := todo.filter(func(what): return what in _new)
	_select(was if was in todo else first_new[0] if not first_new.is_empty() else todo[0])


## [name, icon]
func _name_of(what: String) -> Array:
	if what == "machine":
		return [Config.MACHINES[_tier].name, "at_" + Config.MACHINES[_tier].shown[0]]
	if Steps.TOPICS.has(what):
		return Steps.TOPICS[what]
	if what == "fresh_fries":
		return ["Frites maison", "fries"]
	if what == "plain_burger":
		what = "burger"
	return [Menu.FOODS[what].menu, Items.icon_of_food(what)]


## A line of the list. A red dot when it was never made before.
func _tab(parent: Node, what: String, is_new: bool) -> PanelContainer:
	var tab := Kit.inset(parent, Color.TRANSPARENT, 14, Vector2(14, 2))
	tab.custom_minimum_size = TAB
	tab.size_flags_horizontal = Control.SIZE_FILL
	var row := Kit.row(tab, 14)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var name_of := _name_of(what)
	row.add_child(Icon.new(name_of[1], 34))
	Kit.label(row, name_of[0], 19)
	if is_new:
		var dot := Kit.inset(row, Kit.RED, 5, Vector2.ZERO)
		dot.custom_minimum_size = Vector2(10, 10)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tab.mouse_filter = Control.MOUSE_FILTER_STOP
	tab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tab.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			_select(what))
	return tab


func _select(what: String) -> void:
	if what == _selected:
		return
	_selected = what
	for other: String in _tabs:
		_tabs[other].get_theme_stylebox("panel").bg_color = _tint if other == what else Color.TRANSPARENT
	for c in _page.get_children():
		_page.remove_child(c)
		c.queue_free()
	var steps: Array = Steps.delivery(_tier) if what == "machine" else Steps.HOW[what]
	var rows: Array = Steps.ROWS.get(steps.size(), [steps.size()])
	_page.add_theme_constant_override("separation", 20)
	var sizes: Array = TWO if rows == [2, 2] else THREE
	if rows.size() == 1:
		sizes = [sizes[0], ALONE, TWO[2] if steps.size() < 3 else THREE[2]]
	var i := 0
	for n: int in rows:
		var row := Kit.row(_page, 14)
		for _k in n:
			_pop(_step(row, steps[i], sizes), i)
			i += 1


## A picture on a round of the day's colour, and what to do.
func _step(parent: Node, step: Array, sizes: Array) -> VBoxContainer:
	var column := Kit.column(parent, 10)
	var width: float = sizes[1]
	column.custom_minimum_size.x = sizes[0]
	column.size_flags_vertical = Control.SIZE_SHRINK_BEGIN  # pictures stay in line, however long the words
	var behind := Kit.inset(column, _tint, roundi(width / 2.0), Vector2.ZERO)
	behind.custom_minimum_size = Vector2.ONE * width
	var picture := Icon.new(step[2] if step[0] == "" else "plate", width * (0.6 if step[0] == "" else 1.04))
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if step[0] != "":
		picture.texture = load("res://assets/pictures/%s.png" % step[0])
		picture.custom_minimum_size = Vector2.ONE * width
	behind.add_child(picture)
	Kit.label(column, step[1], sizes[2]).add_theme_constant_override("line_spacing", -3)
	return column


## Steps come one after the other, in the order to do them.
func _pop(card: Control, i: int) -> void:
	card.pivot_offset = card.custom_minimum_size / 2.0
	card.scale = Vector2.ZERO
	var tween := card.create_tween()
	tween.tween_interval(i * POP)
	tween.tween_property(card, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
