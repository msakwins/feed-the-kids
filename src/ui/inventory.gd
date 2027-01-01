extends PanelContainer
## What was bought and stands nowhere, while the kitchen is being arranged. A small tab at the bottom of the screen says how many
## there are; one key opens it and frees the mouse. A click on a thing puts it in the hands of the cook, on the grid (layout.gd).
## Without a mouse: the keys to walk go from one to the next, E takes it.

const Config = preload("res://src/game/config.gd")
const Controls = preload("res://src/game/controls.gd")
const Kit = preload("res://src/ui/kit.gd")
const Icon = preload("res://src/ui/icon.gd")

const CARD := Vector2(158, 128)
const PICTURE := Vector2(132, 80)
const ACROSS := 6
const HIGH := 2  # rows seen at once
const GAP := 12
const CHOSEN := Color(1.0, 0.89, 0.64)
const BORDER := 4  # around the chosen one
## Each kind: its icon, its name, and what is of that kind. What is in none of them is only in the first one, which has them all.
const KINDS := [
	["shelf", "Tout", []],
	["at_fryer", "Cuisine", ["fryer", "cutter", "peeler", "oven", "dishwasher", "grill_2", "grill_3", "pot_2", "prep_board_2", "mixer_2", "cutter_2", "dishwasher_2", "counters", "pans", "tools", "wooden_tools", "spices", "herbs"]],
	["table", "Meubles", ["table", "rug", "coats", "books", "games", "aquarium", "hamsters"]],
	["plant", "Plantes", ["ficus", "palm", "cactus", "hedge", "planter"]],
	["lamp", "Lampes", ["lamp", "lamps_enamel", "lamps_woven", "lamps_glass"]],
	["frame", "Murs", ["drawings", "frame", "food_picture", "map", "poster", "bunting"]],
]

var game: Node
var is_open := false  # then the mouse is free, to click in it
var _kind := 0  # a number in KINDS
var _chosen := ""  # what E takes
var _all := [[]]  # [what, how many], as shown
var _tabs: Array[PanelContainer] = []
var _cards: GridContainer
var _scroll: ScrollContainer
var _closed: HBoxContainer
var _opened: VBoxContainer
var _count: Label
var _looks: StyleBoxFlat


func _init() -> void:
	_looks = Kit.flat(Kit.CREAM.lightened(0.5), 26)
	add_theme_stylebox_override("panel", _looks)
	_closed = Kit.row(self, 10)
	var cap := Kit.inset(_closed, Kit.PALE, 9, Vector2(10, 2))
	Kit.title(cap, Controls.name_of("inventory"), 17)
	Kit.title(_closed, "Inventaire", 22)
	_count = Kit.title(_closed, "", 22)
	_opened = Kit.column(self, 14)
	var top := Kit.row(_opened, 8)
	top.alignment = BoxContainer.ALIGNMENT_BEGIN
	for kind: Array in KINDS:
		var tab := Kit.inset(top, Color.TRANSPARENT, 16, Vector2(12, 5))
		var inside := Kit.row(tab, 6)
		inside.add_child(Icon.new(kind[0], 32))
		Kit.title(inside, kind[1], 17)
		_clickable(tab, _look_at_kind.bind(_tabs.size()))
		_tabs.append(tab)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.custom_minimum_size = Vector2(ACROSS * CARD.x + (ACROSS - 1) * GAP, HIGH * CARD.y + (HIGH - 1) * GAP)
	_opened.add_child(_scroll)
	_cards = GridContainer.new()
	_cards.columns = ACROSS
	_cards.add_theme_constant_override("h_separation", GAP)
	_cards.add_theme_constant_override("v_separation", GAP)
	_scroll.add_child(_cards)
	open(false)


func _process(_delta: float) -> void:
	if is_open and (not is_visible_in_tree() or Controls.has_mouse()):  # a click beside it, or the end of the work
		open(false)
	if is_visible_in_tree() and _all != game.layout.waiting():
		_show()


## Opened, the mouse stops turning the head and clicks in here instead.
func open(yes: bool) -> void:
	var was := is_open
	is_open = yes
	mouse_filter = Control.MOUSE_FILTER_STOP if yes else Control.MOUSE_FILTER_IGNORE
	_opened.visible = yes
	_closed.visible = not yes
	_looks.set_content_margin_all(18 if yes else 12)
	_looks.content_margin_left = 18
	_looks.content_margin_right = 18
	reset_size()
	if game == null:
		return
	if yes:
		Controls.free_mouse()
	elif was and not game.on_a_screen():
		Controls.capture_mouse()
	_show()


## Opened on one thing, the one that E takes.
func open_on(what: String) -> void:
	visible = true
	_kind = 0
	_chosen = what
	open(true)
	var i := _things().find_custom(func(thing): return thing[0] == what)
	await get_tree().process_frame
	if i >= 0 and i < _cards.get_child_count():
		_scroll.ensure_control_visible(_cards.get_child(i))


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_pressed():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if is_open or not game.layout.is_carrying():
			_mine(open.bind(not is_open))
	elif not is_open or event is InputEventMouse:
		pass
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("inventory"):
		_mine(open.bind(false))
	elif event.is_action_pressed("interact") or event.is_action_pressed("start"):
		_mine(_take_this.bind(_chosen))
	else:
		for way: Array in [["move_left", -1], ["move_right", 1], ["move_forward", -ACROSS], ["move_back", ACROSS]]:
			if event.is_action_pressed(way[0]):
				_mine(_step.bind(way[1]))
				return


## Nobody else hears of this key.
func _mine(does: Callable) -> void:
	get_viewport().set_input_as_handled()
	does.call()


## What a click on it does.
func _clickable(it: Control, does: Callable) -> void:
	it.mouse_filter = Control.MOUSE_FILTER_PASS
	it.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	it.gui_input.connect(func(event: InputEvent):
		if is_open and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			it.accept_event()
			does.call())


func _look_at_kind(kind: int) -> void:
	_kind = kind
	_scroll.scroll_vertical = 0
	_show()


## In the hands of this cook, on the grid.
func _take_this(what: String) -> void:
	if what == "":
		return
	open(false)
	game.layout.take_out(what)


## What it holds of a kind.
func _things(kind := _kind) -> Array:
	return _all.filter(func(thing): return kind == 0 or thing[0] in KINDS[kind][2])


func _show() -> void:
	_all = game.layout.waiting()
	_count.text = str(_all.reduce(func(sum, thing): return sum + thing[1], 0))
	if not is_open:
		return
	if _things().is_empty():
		_kind = 0
	var things := _things()
	if not things.any(func(thing): return thing[0] == _chosen):
		_chosen = things[0][0] if not things.is_empty() else ""
	for k in _tabs.size():  # only the kinds there is something of
		_tabs[k].visible = k == 0 or not _things(k).is_empty()
		_tabs[k].get_theme_stylebox("panel").bg_color = CHOSEN if k == _kind else Kit.PALE
	for card in _cards.get_children():
		_cards.remove_child(card)
		card.queue_free()
	for k in maxi(things.size(), ACROSS * HIGH):
		_card(things[k] if k < things.size() else [])


func _step(by: int) -> void:
	var things := _things()
	var i := things.find_custom(func(thing): return thing[0] == _chosen) + by
	if i >= 0 and i < things.size():
		_choose(things[i][0])
		_scroll.ensure_control_visible(_cards.get_child(i))


func _choose(what: String) -> void:
	_chosen = what
	for card in _cards.get_children():
		_light(card)


func _light(card: Control) -> void:
	var look: StyleBoxFlat = card.get_theme_stylebox("panel")
	var what: String = card.get_meta("what", "")
	var is_it := what != "" and what == _chosen
	look.bg_color = CHOSEN if is_it else Color(Kit.PALE, 0.45) if what == "" else Kit.PALE
	look.border_color = Kit.INK
	look.set_border_width_all(BORDER if is_it else 0)


func _card(thing: Array) -> void:
	var card := Kit.inset(_cards, Kit.PALE, 18, Vector2(10, 9))
	card.custom_minimum_size = CARD
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	if thing.is_empty():
		_light(card)
		return
	card.set_meta("what", thing[0])
	_light(card)
	_clickable(card, _take_this.bind(thing[0]))
	card.mouse_entered.connect(_choose.bind(thing[0]))
	var column := Kit.column(card, 4)
	if thing[0] in game.layout.NEW_ONES:
		var icon := Icon.new("at_" + Config.model(thing[0]), PICTURE.y)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		column.add_child(icon)
	else:
		Kit.photo(column, "table" if thing[0] == "table" else "ware_counters" if thing[0] == "counters" else "decor_" + thing[0], PICTURE)
	Kit.title(column, name_of(thing[0]), 15)
	if thing[1] > 1:
		var tag := PanelContainer.new()
		tag.add_theme_stylebox_override("panel", Kit.flat(Kit.INK, 13))
		tag.size_flags_horizontal = Control.SIZE_SHRINK_END
		tag.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(tag)
		Kit.title(tag, " x%d " % thing[1], 17, Kit.CREAM).custom_minimum_size = Vector2(36, 26)


static func name_of(what: String) -> String:
	if Config.MACHINES.has(what) or what == "dishwasher":
		return Config.machine_name(what)
	if Config.WARES.has(what):
		return Config.WARES[what].name
	what = Config.model(what)
	return Config.UPGRADES[what].name if Config.UPGRADES.has(what) else "Table" if what == "table" else Config.DECOR[what].name
