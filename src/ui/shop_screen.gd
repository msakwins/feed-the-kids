extends CanvasLayer
## Before a day, what the savings can buy: a bigger school, better machines, more
## plates and trays, robots, tables for its dining hall, and decor.
## The list is on the left, like on the day's own page. Every cook
## can shop: the money is the host's.

const Config = preload("res://src/game/config.gd")
const Controls = preload("res://src/game/controls.gd")
const Kit = preload("res://src/ui/kit.gd")
const Icon = preload("res://src/ui/icon.gd")

const CARD := Vector2(1196, 500)
const EDGE := 34
const TAB := Vector2(236, 56)
const THING := Vector2(258, 430)
const PICTURE := Vector2(226, 200)
const SMALL := Vector2(188, 133)  # the same for all the rest, three lines of four
const SMALL_PICTURE := Vector2(166, 56)
const SMALL_BUTTON := Vector2(104, 36)
const CHOSEN := Color(1.0, 0.89, 0.64)
const PICKED := Color(0.84, 0.91, 0.97)
const MACHINE := Vector2(400, 98)
const DETAILS := Vector2(384, 430)
const LOADING := Vector2(104, 12)
const PIP := Vector2(34, 12)
const BOUGHT := Color(0.26, 0.54, 0.31)
const PAGES := {"school": ["École", "school"], "machines": ["Améliorations", "at_fryer"], "gear": ["Cuisine", "plate"], "robots": ["Robots", "robot"], "decor": ["Déco", "shelf"]}

## Those that take stars: never sold.
const STARS := {"fryer": "Friteuse", "cutter": "Découpeuse", "peeler": "Éplucheuse", "oven": "Four", "dishwasher": "Lave-vaisselle"}

var game: Node

var _page := "school"
var _machine := ""  # the one whose details are shown
var _tabs := {}
var _things: HFlowContainer
var _scroll: ScrollContainer
var _list: ScrollContainer  # the machines and robots that can be improved…
var _list_at := 0  # …and how far it is scrolled
var _savings: Label
var _built := false
var _is_old := false  # what it shows changed
var _is_loading := false  # a bigger school is being built


func _ready() -> void:
	layer = 7
	visible = false


func _build() -> void:
	_built = true
	var column := Kit.screen(self, 20, false)
	Kit.screen_title(column, "Boutique", 44)
	var card := Kit.inset(column, Kit.CREAM.lightened(0.5), 28, Vector2.ONE * EDGE)
	card.custom_minimum_size = CARD
	var inside := Kit.row(card, 40)
	var list := Kit.column(inside, 8)
	list.alignment = BoxContainer.ALIGNMENT_BEGIN
	for page: String in PAGES:
		_tabs[page] = _tab(list, page)
	_things = HFlowContainer.new()
	for gap: String in ["h_separation", "v_separation"]:
		_things.add_theme_constant_override(gap, 14)
	_things.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inside.add_child(_scroll)
	_scroll.add_child(_things)
	Kit.button(Kit.row(column), "Retour", Kit.PLAIN, close, 190.0, "return").focus_mode = Control.FOCUS_NONE
	var corner := Kit.row(self, 6)
	corner.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.offset_right = -36
	corner.offset_top = 26
	corner.add_child(Icon.new("coin", 44))
	_savings = Kit.title(corner, "", 30)


func open() -> void:
	if not _built:
		_build()
	get_viewport().gui_release_focus()  # or Enter would press a button of the page behind
	visible = true
	_show_page(_page)


## Something was bought, here or by a friend. Not in the middle of a click: it would be lost.
func refresh() -> void:
	_is_old = visible


func _process(_delta: float) -> void:
	if _is_old and not _is_loading and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_show_page(_page)


func close() -> void:
	visible = false
	_is_old = false
	if game.in_game and not game.on_a_screen():
		Controls.capture_mouse()


func _tab(parent: Node, page: String) -> PanelContainer:
	var tab := Kit.inset(parent, Color.TRANSPARENT, 14, Vector2(14, 4))
	tab.custom_minimum_size = TAB
	var row := Kit.row(tab, 14)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(Icon.new(PAGES[page][1], 36))
	Kit.title(row, PAGES[page][0], 21)
	tab.mouse_filter = Control.MOUSE_FILTER_STOP
	tab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	Kit.Soft.pressable(tab)
	tab.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			_show_page(page))
	return tab


func _show_page(page: String) -> void:
	if page != _page:
		_scroll.scroll_vertical = 0
		Kit.Soft.appear(_things)
	_page = page
	_is_old = false
	_savings.text = str(game.layout.savings())
	for other: String in _tabs:
		_tabs[other].get_theme_stylebox("panel").bg_color = CHOSEN if other == page else Color.TRANSPARENT
	for thing in _things.get_children():
		_things.remove_child(thing)
		thing.queue_free()
	match page:
		"school":
			for i in Config.SCHOOLS.size():
				var school: Dictionary = Config.SCHOOLS[i]
				var state := "Achetée" if i <= game.layout.school and i > 0 else "" if i <= game.layout.school else "price"
				_thing("school_%d" % (i + 1), school.name, "%s\n%d tables%s" % [school.kitchen, school.tables, " max" if i > 0 else ""], state, school.price,
					i == game.layout.school + 1, _buy_school)
		"machines":
			_machines()
		"gear":
			for ware: String in Config.WARES.keys().filter(func(one): return not game.layout.lacks_first(one)):
				_ware(ware)
		"robots":
			for kind: String in Config.ROBOTS.keys():
				var robot: Dictionary = Config.ROBOTS[kind]
				var there: int = game.robots.sweepers().size() if kind == "sweeper" else 0
				_thing(kind, game.robots.name_of(kind), "%d / %d" % [there, Config.SWEEPERS.size()] if there > 0 else "", "price" if game.robots.next_of(kind) != "" else "" if there > 0 else "Acheté", robot.price, true,
					func(): game.layout.buy_robot(kind), true)
		"decor":  # what stands on the floor first
			var price: int = game.layout.table_price()
			_thing("table", "Tables", "%d / %d" % [game.layout.tables, game.layout.tables_max()], "price" if price > 0 else "", price, true, _carry.bind(game.layout.bring_table), true)
			for on_walls: bool in [false, true]:
				for kind: String in Config.DECOR:
					if _goes_up(kind) == on_walls:
						_decor(kind)


## Those that are there and can be improved. The others take stars, never coins (unlock_screen.gd).
func _machines() -> void:
	var there := Config.UPGRADES.keys().filter(func(kind): return kind in Config.FIRST_MACHINES + game.service.owned) + Config.ROBOT_UPGRADES.keys().filter(game.robots.has)
	if not _machine in there:
		_machine = there[0]
	var both := Kit.row(_things, 22)
	_list = ScrollContainer.new()
	_list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.custom_minimum_size = Vector2(MACHINE.x + 16, DETAILS.y)
	both.add_child(_list)
	var list := Kit.column(_list, 12)
	list.alignment = BoxContainer.ALIGNMENT_BEGIN
	for kind: String in there:
		_machine_card(list, kind)
	for kind: String in STARS.keys().filter(func(one): return not one in game.service.owned and game.layout.upgrades.get(one, 0) == 0):
		_star_card(list, kind)
	_details(both, _machine)
	_list.get_v_scroll_bar().value_changed.connect(func(value: float): _list_at = int(value))
	_scroll_back.call_deferred(_list, _list_at)


## Where the list was, once it is as long as before.
func _scroll_back(list: ScrollContainer, to: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(list):
		list.scroll_vertical = to


func _name_of(kind: String, and_next := false) -> String:
	return game.robots.name_of(kind, and_next) if Config.ROBOTS.has(kind) else Config.UPGRADES[kind].name


func _upgrades_of(kind: String) -> Dictionary:
	return Config.ROBOT_UPGRADES if Config.ROBOT_UPGRADES.has(kind) else Config.UPGRADES


func _picture(parent: Node, kind: String, size: int) -> void:
	if Config.ROBOTS.has(kind):
		Kit.photo(parent, kind, Vector2.ONE * size)
		return
	var icon := Icon.new("at_" + kind, size)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	parent.add_child(icon)


## One to win with stars: never sold.
func _star_card(parent: Node, kind: String) -> void:
	var card := Kit.inset(parent, Kit.PALE, 18, Vector2(16, 6))
	card.custom_minimum_size = Vector2(MACHINE.x, 60)
	var row := Kit.row(card, 14)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var icon := Icon.new("at_" + kind, 44)
	icon.modulate = Color(1, 1, 1, 0.38)
	row.add_child(icon)
	var words := Kit.title(row, STARS[kind], 19, Kit.SOFT_INK)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(Icon.new("lock", 24))
	row.add_child(Icon.new("star", 28))


func _machine_card(parent: Node, kind: String) -> void:
	var card := Kit.inset(parent, PICKED if kind == _machine else Kit.PALE, 18, Vector2(16, 8))
	card.custom_minimum_size = MACHINE
	var row := Kit.row(card, 14)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	_picture(row, kind, 60)
	var words := Kit.column(row, 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_levels(row, words, kind)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			_machine = kind
			_show_page.call_deferred(_page))


## What was already improved.
func _levels(row: Node, words: Node, kind: String) -> void:
	var machine: Dictionary = _upgrades_of(kind)[kind]
	var next: Dictionary = game.layout.next_of(_upgrades_of(kind), game.layout.upgrades, kind)
	Kit.title(words, _name_of(kind), 20 if Config.ROBOTS.has(kind) else 21).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var text := Kit.label(words, next.get("text", machine.levels[-1].text), 15, Kit.SOFT_INK, true)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var pips := Kit.row(row, 5)
	for i in machine.levels.size() + 1:
		var pip := Panel.new()
		pip.custom_minimum_size = PIP
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.add_theme_stylebox_override("panel", Kit.flat(Kit.MAIN if i < game.layout.upgrades.get(kind, 0) + 1 else Kit.TRACK, 6))
		pips.add_child(pip)


## What it does today, what the next improvement makes of it, and its price.
func _details(parent: Node, kind: String) -> void:
	var card := Kit.inset(parent, Kit.PALE, 22, Vector2(20, 16))
	card.custom_minimum_size = DETAILS
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var column := Kit.column(card, 10)
	_picture(column, kind, 104)
	Kit.title(column, _name_of(kind, true), 25 if Config.ROBOTS.has(kind) else 28)
	var next: Dictionary = game.layout.next_of(_upgrades_of(kind), game.layout.upgrades, kind)
	var now := _does(kind, game.layout.upgrades.get(kind, 0))
	var after := now if next.is_empty() else _does(kind, game.layout.upgrades.get(kind, 0) + 1)
	for i in now.size():
		_line(column, now[i], after[i][2])
	if next.is_empty():
		return
	if not Config.ROBOTS.has(kind) and not game.layout.is_for_sale(kind):
		var lock := Kit.row(column, 10)
		lock.add_child(Icon.new("lock", 30))
		Kit.title(lock, "Jour %d" % Config.SHOP_DAYS[kind], 24, Kit.SOFT_INK)
		return
	_buy_button(Kit.row(column), next.price, func(): game.layout.buy_upgrade(kind))


## [picture, words, how much] for each thing it can do better, improved that many times. How long food can wait depends on the difficulty.
func _does(kind: String, times: int) -> Array:
	if Config.ROBOT_UPGRADES.has(kind):
		return Config.ROBOT_UPGRADES[kind].does.map(func(it): return [it[0], it[1], it[2 + times]])
	var levels: Array = Config.UPGRADES[kind].levels
	var it: Dictionary = levels[times - 1] if times > 0 else {}
	var out := []
	if levels[0].has("holds"):
		out.append(["at_dish", "Plats", str(int(it.get("holds", Config.BATCH) / float(Config.BATCH)))])
	out.append(["clock", "Cuisson", "%d s" % roundi(it.get("time", game.stations[kind].usual_time()))])
	out.append(["fire", "Brûle après", "%d s" % roundi(it.get("burn", game.stations[kind].burn_time) * game.service.pace().burn)])
	return out


func _line(parent: Node, now: Array, after: String) -> void:
	var box := Kit.inset(parent, Kit.CREAM.lightened(0.5), 14, Vector2(12, 5))
	box.size_flags_horizontal = Control.SIZE_FILL
	box.custom_minimum_size.x = DETAILS.x - 40
	var row := Kit.row(box, 12)
	row.add_child(Icon.new(now[0], 38))
	var words := Kit.label(row, now[1], 18, Kit.SOFT_INK)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if after != now[2]:
		Kit.title(row, now[2], 21, Kit.SOFT_INK.lightened(0.25))
		Kit.title(row, "›", 24)
	Kit.title(row, after, 21)


## More of what cooks serve with. Some of it takes stars first.
func _ware(ware: String) -> void:
	var next: Dictionary = game.layout.next_of(Config.WARES, game.layout.wares, ware)
	var owned: int = game.layout.how_many(ware)
	var stars: int = next.get("stars", 0)
	var state := "Complet" if next.is_empty() else "price" if game.layout.stars() >= stars else "stars"
	_thing("ware_" + ware, Config.WARES[ware].name, "%d › %d" % [owned, owned + Config.WARES[ware].more] if not next.is_empty() else str(owned), state,
		stars if state == "stars" else next.get("price", 0), true,
		_carry.bind(game.layout.bring_counter) if ware == "counters" else func(): game.layout.buy_ware(ware), true)


func _goes_up(kind: String) -> bool:
	return game.decor.is_for_walls(kind) or Config.DECOR[kind].has("ceiling")


func _decor(kind: String) -> void:
	var price: int = game.decor.price(kind)
	var owned: int = game.decor.how_many(kind)
	_thing("decor_" + kind, Config.DECOR[kind].name, "×%d" % owned if owned > 0 else "", "price", price, price >= 0,
		_carry.bind(game.decor.take.bind(kind)), true)


## One thing to buy. `state`: "price", "stars" when `price` is how many it takes, or what is written instead.
func _thing(picture: String, title: String, detail: String, state: String, price: int, is_open: bool, buy: Callable, is_small := false) -> void:
	var sold_as := picture.trim_prefix("ware_")
	var waits: bool = state in ["price", "stars"] and not game.layout.is_for_sale(sold_as)
	var card := Kit.inset(_things, Kit.PALE, 22, Vector2(10, 6) if is_small else Vector2(16, 20))
	card.custom_minimum_size = SMALL if is_small else THING
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var column := Kit.column(card, 3 if is_small else 12)
	if Config.MORE.has(picture.trim_prefix("ware_")):
		var icon := Icon.new("at_" + Config.model(picture.trim_prefix("ware_")), SMALL_PICTURE.y)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		column.add_child(icon)
	else:
		Kit.photo(column, picture, SMALL_PICTURE if is_small else PICTURE)
	if waits:
		column.get_child(0).modulate = Color(1, 1, 1, 0.38)
		Kit.title(column, title, 15 if is_small else 22, Kit.SOFT_INK)
		var lock := Kit.row(column, 8)
		lock.custom_minimum_size.y = SMALL_BUTTON.y if is_small else 60.0
		lock.add_child(Icon.new("lock", 22 if is_small else 30))
		Kit.title(lock, "Jour %d" % Config.SHOP_DAYS[sold_as], 17 if is_small else 22, Kit.SOFT_INK)
		return
	Kit.title(column, title, 15 if is_small else 22)
	if detail != "" and not is_small:
		Kit.label(column, detail, 18, Kit.SOFT_INK)
	var foot := Kit.row(column, 7 if is_small else 8)  # or a card would be wider than the others
	foot.custom_minimum_size.y = SMALL_BUTTON.y if is_small else 60.0
	if is_small and detail != "":
		Kit.title(foot, detail, 15, Kit.SOFT_INK)
	if state == "stars":
		foot.add_child(Icon.new("lock", 18 if is_small else 24))
		foot.add_child(Icon.new("star", 18 if is_small else 24))
		Kit.title(foot, "%d / %d" % [game.layout.stars(), price], 15 if is_small else 18)
		return
	if state != "price":
		Kit.title(foot, state, 17 if is_small else 21, BOUGHT)
		return
	var button := _buy_button(foot, price, buy)
	if picture.begins_with("school_"):
		button.pressed.disconnect(buy)
		button.pressed.connect(buy.bind(button))
	button.disabled = button.disabled or not is_open
	if is_small:
		button.custom_minimum_size = SMALL_BUTTON
		button.add_theme_font_size_override("font_size", 18)
		button.add_theme_constant_override("icon_max_width", 20)


func _buy_button(parent: Node, price: int, buy: Callable) -> Button:
	var button := Kit.button(parent, str(price) if price > 0 else "Complet", Kit.MAIN, buy, 150.0, "coin" if price > 0 else "")
	button.focus_mode = Control.FOCUS_NONE
	button.disabled = game.layout.savings() < price
	return button


## Building it takes longer than one image: a bar fills in the button meanwhile. `button`: the one that was clicked.
func _buy_school(button: Button) -> void:
	if _is_loading:
		return
	if game.layout.has_friends():  # a page covers all screens then
		game.layout.buy_school()
		return
	_is_loading = true
	button.text = ""
	button.icon = null
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var track := Panel.new()
	track.add_theme_stylebox_override("panel", Kit.flat(Color(1, 1, 1, 0.35), int(LOADING.y / 2.0)))
	button.add_child(track)
	track.size = LOADING
	track.position = (button.size - LOADING) / 2.0 - Vector2(0, 2.5)  # its face is above its edge
	var fill := Panel.new()
	fill.add_theme_stylebox_override("panel", Kit.flat(Color.WHITE, int(LOADING.y / 2.0)))
	fill.size = Vector2(LOADING.y, LOADING.y)
	track.add_child(fill)
	await _fill_to(fill, 0.7, 0.35)
	game.layout.buy_school()
	await get_tree().process_frame  # the long one
	await get_tree().process_frame
	if is_instance_valid(fill):  # or another page was opened
		await _fill_to(fill, 1.0, 0.25)
	_is_loading = false


func _fill_to(fill: Panel, share: float, seconds: float) -> void:
	fill.create_tween().tween_property(fill, "size:x", LOADING.x * share, seconds).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(seconds).timeout


## It is paid once it has its place.
func _carry(take: Callable) -> void:
	visible = false
	game.arrange_with(take)
