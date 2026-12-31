extends CanvasLayer
## Before a service: what to do today, in pictures. The list is on the left, and
## what is chosen in it shows its steps on the right. One card, one colour: the day's.
## It starts once every cook is ready (everyone.gd). Meanwhile, each can leave it for the shop or the kitchen.

signal back

const Kit = preload("res://src/ui/kit.gd")
const Icon = preload("res://src/ui/icon.gd")
const Calendar = preload("res://src/game/calendar.gd")
const Steps = preload("res://src/game/steps.gd")
const Config = preload("res://src/game/config.gd")
const Controls = preload("res://src/game/controls.gd")
const StepCard = preload("res://src/ui/step_card.gd")
const ReadyCooks = preload("res://src/ui/ready_cooks.gd")

const CARD := Vector2(1064, 488)  # room for the longest recipe: nothing moves from one tab to the next
const EDGE := 20  # around what is in the card
const TAB := Vector2(250, 50)  # lower when there are many
## The width of a step, of its picture, and the size of its words: when there are up to three on a row, or two by two.
const THREE := [228.0, 138.0, 20]
const TWO := [290.0, 142.0, 22]
const ALONE := 160.0  # the picture, on a single row
const RECIPE := [Vector2(240, 212), Vector2(176, 200)]  # a step of a dish: up to three on a row, or four
const POP := 0.09  # seconds between two steps

var game: Node

var _level := 0
var _machine := ""  # the new one of that day
var _new := []  # what this kitchen never made, and "machine" when one is coming
var _dishes := []  # what there is to cook
var _start: Button  # "start" alone, "ready" with friends

var _tabs := {}  # what -> its line in the list
var _selected := ""
var _tint: Color  # the day's colour, pale
var _page: VBoxContainer


func _ready() -> void:
	layer = 6
	visible = false
	multiplayer.peer_connected.connect(func(id: int):
		if visible and game.network.is_host():
			_show.rpc_id(id, _level, _machine, _new, _dishes))


func _process(_delta: float) -> void:
	if not visible or _start == null:
		return
	_start.text = "Commencer !" if game.everyone.count.y < 2 else "J'attends les autres" if game.everyone.am_ready else "Prêt !"


func _unhandled_input(event: InputEvent) -> void:
	if not visible or game.pause_menu.visible:
		return
	var order := _tabs.keys()
	var at := order.find(_selected)
	if event.is_action_pressed("ui_up") or event.is_action_pressed("move_forward"):
		_select(order[maxi(0, at - 1)])
	elif event.is_action_pressed("ui_down") or event.is_action_pressed("move_back"):
		_select(order[mini(order.size() - 1, at + 1)])


## Host: here and in friends' games.
func open(level: int) -> void:
	var owned: Array = game.service.next_owned()
	var dishes := Steps.dishes(level, owned, game.service.next_recipes(), game.service.alone)
	var fresh: Array = dishes.filter(func(dish): return not dish in game.progress.known) + Steps.topics(level)
	fresh.append_array(Steps.firsts(level, game.progress.known, not Calendar.strike_options(level, owned, game.service.next_recipes()).is_empty()))
	var machine := ""
	if game.service.brings_machine():
		fresh.append("machine")
		machine = owned[-1]
	_show(level, machine, fresh, dishes)
	if game.network.online:
		_show.rpc(level, machine, fresh, dishes)
	game.everyone.ask()
	game.layout.share()


func chosen_day() -> int:
	return _level


func focus() -> void:
	_start.grab_focus.call_deferred()


func close() -> void:
	visible = false
	if game.network.online and game.network.is_host():
		_hide.rpc()


func _press_start() -> void:
	game.everyone.say(not game.everyone.am_ready)


@rpc("authority", "reliable")
func _hide() -> void:
	visible = false
	if not game.on_a_screen():
		Controls.capture_mouse()


@rpc("authority", "reliable")
func _show(level: int, machine: String, fresh: Array, dishes: Array) -> void:
	_selected = ""
	_machine = machine
	_new = fresh
	_dishes = dishes
	if game.layout.editing:  # this cook goes on building, and finds the page afterwards
		_level = level
	else:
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
	var topics := Steps.topics(level) + Steps.WHEN_FIRST.filter(func(what): return what in _new)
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
	game.friends_screen.add_button(self)
	_start = Kit.button(buttons, "", Kit.MAIN, _press_start, 340.0, "go")
	var ready := ReadyCooks.new(50.0)
	ready.game = game
	ready.also = _start
	buttons.add_child(ready)
	buttons.move_child(ready, _start.get_index())
	focus()
	var first_new := todo.filter(func(what): return what in _new)
	_select(was if was in todo else first_new[0] if not first_new.is_empty() else todo[0])


## [name, icon]
func _name_of(what: String) -> Array:
	if what == "machine":
		return [Config.MACHINES[_machine], "at_" + _machine]
	if Steps.TOPICS.has(what):
		return Steps.TOPICS[what]
	return Steps.name_of(what)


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
	Kit.Soft.pressable(tab)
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
	var steps: Array = Steps.delivery(_machine) if what == "machine" else Steps.HOW[what]
	var rows: Array = Steps.ROWS.get(steps.size(), [steps.size()])
	_page.add_theme_constant_override("separation", 20)
	var sizes: Array = TWO if rows == [2, 2] else THREE
	if rows.size() == 1:
		sizes = [sizes[0], ALONE, TWO[2] if steps.size() < 3 else THREE[2]]
	var i := 0
	for n: int in rows:
		var row := Kit.row(_page, 14 if not Steps.is_of_dish(steps[0]) else 8)
		for _k in n:
			_pop(StepCard.build(row, i + 1, steps[i], RECIPE[0 if rows.max() < 4 else 1], _tint) if Steps.is_of_dish(steps[i]) else _step(row, steps[i], sizes), i)
			i += 1


## A picture on a round of the day's colour, and what to do.
func _step(parent: Node, step: Array, sizes: Array) -> VBoxContainer:
	var column := Kit.column(parent, 10)
	var width: float = sizes[1]
	column.custom_minimum_size.x = sizes[0]
	column.size_flags_vertical = Control.SIZE_SHRINK_BEGIN  # pictures stay in line, however long the words
	var behind := Kit.inset(column, _tint, roundi(width / 2.0), Vector2.ZERO)
	behind.custom_minimum_size = Vector2.ONE * width
	var picture := Icon.new(Steps.picture_of(step), width * 0.66)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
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
