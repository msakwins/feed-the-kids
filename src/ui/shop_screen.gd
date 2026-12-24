extends CanvasLayer
## Before a day, what the savings can buy: a bigger school, better machines, more
## plates and trays, robots, tables for its dining hall, and decor.
## The list is on the left, like on the day's own page. Every cook
## can shop: the money is the host's.

const Config = preload("res://src/game/config.gd")
const Controls = preload("res://src/game/controls.gd")
const Kit = preload("res://src/ui/kit.gd")
const Icon = preload("res://src/ui/icon.gd")

const CARD := Vector2(1140, 500)
const EDGE := 34
const TAB := Vector2(210, 48)
const THING := Vector2(258, 430)
const PICTURE := Vector2(226, 214)
const SMALL := Vector2(258, 208)  # the same for decor, in two lines
const SMALL_PICTURE := Vector2(226, 96)
const CHOSEN := Color(1.0, 0.89, 0.64)
const PICKED := Color(0.84, 0.91, 0.97)
const MACHINE := Vector2(400, 98)
const DETAILS := Vector2(400, 440)
const PIP := Vector2(34, 12)
const BOUGHT := Color(0.26, 0.54, 0.31)
const PAGES := {"school": ["École", "school"], "machines": ["Machines", "at_fryer"], "wares": ["Vaisselle", "plate"], "robots": ["Robots", "robot"], "tables": ["Tables", "table"],
	"plants": ["Plantes", "plant"], "floor": ["Meubles", "shelf"], "lamps": ["Lampes", "lamp"], "walls": ["Aux murs", "frame"]}
const PLANTS := ["ficus", "palm", "cactus", "hedge"]

var game: Node

var _page := "school"
var _machine := "grill"  # the one whose details are shown
var _tabs := {}
var _things: HFlowContainer
var _savings: Label
var _built := false
var _is_old := false  # what it shows changed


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
	var list := Kit.column(inside, 6)
	list.alignment = BoxContainer.ALIGNMENT_BEGIN
	for page: String in PAGES:
		_tabs[page] = _tab(list, page)
	_things = HFlowContainer.new()
	for gap: String in ["h_separation", "v_separation"]:
		_things.add_theme_constant_override(gap, 14)
	inside.add_child(_things)
	_things.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	if _is_old and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_show_page(_page)


func close() -> void:
	visible = false
	_is_old = false
	if game.day_intro.visible:
		game.day_intro.focus()
	elif game.in_game and not game.on_a_screen():
		Controls.capture_mouse()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _tab(parent: Node, page: String) -> PanelContainer:
	var tab := Kit.inset(parent, Color.TRANSPARENT, 14, Vector2(14, 4))
	tab.custom_minimum_size = TAB
	var row := Kit.row(tab, 14)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(Icon.new(PAGES[page][1], 36))
	Kit.title(row, PAGES[page][0], 21)
	tab.mouse_filter = Control.MOUSE_FILTER_STOP
	tab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tab.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			_show_page(page))
	return tab


func _show_page(page: String) -> void:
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
				_thing("school_%d" % (i + 1), school.name, "%d tables" % school.tables, state, school.price,
					i == game.layout.school + 1, func(): game.layout.buy_school())
		"machines":
			_machines()
		"wares":
			for ware: String in Config.WARES:
				_ware(ware)
		"robots":
			for kind: String in Config.ROBOTS:
				var robot: Dictionary = Config.ROBOTS[kind]
				_thing(kind, robot.name, "", "Acheté" if game.robots.has(kind) else "price", robot.price, true,
					func(): game.layout.buy_robot(kind))
		"tables":
			var price: int = game.layout.table_price()
			_thing("table", "Table", "%d / %d" % [game.layout.tables, game.layout.tables_max()], "price" if price > 0 else "", price, true, _carry.bind(game.layout.bring_table))
		"plants", "floor", "lamps", "walls":
			for kind: String in Config.DECOR:
				if _page_of(kind) == page:
					_decor(kind)


## Only those that are there: the others are a surprise.
func _machines() -> void:
	var there := Config.UPGRADES.keys().filter(func(kind): return kind in Config.machines_at(game.service.tier))
	if not _machine in there:
		_machine = there[0]
	var both := Kit.row(_things, 22)
	var list := Kit.column(both, 12)
	list.alignment = BoxContainer.ALIGNMENT_BEGIN
	for kind: String in there:
		_machine_card(list, kind)
	_details(both, _machine)


func _machine_card(parent: Node, kind: String) -> void:
	var machine: Dictionary = Config.UPGRADES[kind]
	var next: Dictionary = game.layout.next_of(Config.UPGRADES, game.layout.upgrades, kind)
	var card := Kit.inset(parent, PICKED if kind == _machine else Kit.PALE, 18, Vector2(16, 8))
	card.custom_minimum_size = MACHINE
	var row := Kit.row(card, 14)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(Icon.new("at_" + kind, 60))
	var words := Kit.column(row, 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Kit.title(words, machine.name, 21).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var text := Kit.label(words, next.get("text", machine.levels[-1].text), 15, Kit.SOFT_INK, true)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var pips := Kit.row(row, 5)
	for i in machine.levels.size() + 1:
		var pip := Panel.new()
		pip.custom_minimum_size = PIP
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.add_theme_stylebox_override("panel", Kit.flat(Kit.MAIN if i <= game.layout.upgrades.get(kind, 0) else Kit.TRACK, 6))
		pips.add_child(pip)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			_machine = kind
			_show_page.call_deferred(_page))


## What the next improvement changes, and its price.
func _details(parent: Node, kind: String) -> void:
	var next: Dictionary = game.layout.next_of(Config.UPGRADES, game.layout.upgrades, kind)
	var card := Kit.inset(parent, Kit.PALE, 22, Vector2(20, 18))
	card.custom_minimum_size = DETAILS
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var column := Kit.column(card, 14)
	var icon := Icon.new("at_" + kind, 170)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(icon)
	Kit.title(column, Config.UPGRADES[kind].name, 28)
	if next.is_empty():
		Kit.title(column, Config.UPGRADES[kind].levels[-1].now, 22)
		return
	Kit.label(column, next.text, 18, Kit.SOFT_INK)
	var change := Kit.row(column, 14)
	Kit.title(change, next.was, 22, Kit.SOFT_INK.lightened(0.25))
	Kit.title(change, "›", 26)
	Kit.title(change, next.now, 22)
	_buy_button(Kit.row(column), next.price, func(): game.layout.buy_upgrade(kind))


## More of what cooks serve with. Some of it takes stars first.
func _ware(ware: String) -> void:
	var next: Dictionary = game.layout.next_of(Config.WARES, game.layout.wares, ware)
	var owned: int = game.layout.how_many(ware)
	var stars: int = next.get("stars", 0)
	var state := "Complet" if next.is_empty() else "price" if game.layout.stars() >= stars else "stars"
	_thing("ware_" + ware, Config.WARES[ware].name, "%d › %d" % [owned, owned + Config.WARES[ware].more] if not next.is_empty() else str(owned), state,
		stars if state == "stars" else next.get("price", 0), true, func(): game.layout.buy_ware(ware), true)


func _page_of(kind: String) -> String:
	return "plants" if kind in PLANTS else "walls" if game.decor.is_for_walls(kind) else "lamps" if kind.begins_with("lamp") else "floor"


## One that was put away is free.
func _decor(kind: String) -> void:
	var price: int = game.decor.price(kind)
	var owned: int = game.decor.how_many(kind)
	_thing("decor_" + kind, Config.DECOR[kind].name + (" ×%d" % owned if owned > 0 else ""), "", "price", price, price >= 0,
		_carry.bind(game.decor.take.bind(kind)), true)


## One thing to buy. `state`: "price", "stars" when `price` is how many it takes, or what is written instead.
func _thing(picture: String, title: String, detail: String, state: String, price: int, is_open: bool, buy: Callable, is_small := false) -> void:
	var card := Kit.inset(_things, Kit.PALE, 22, Vector2(16, 10 if is_small else 20))
	card.custom_minimum_size = SMALL if is_small else THING
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var column := Kit.column(card, 4 if is_small else 12)
	var image := TextureRect.new()
	image.texture = load("res://assets/pictures/%s.png" % picture)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	image.custom_minimum_size = SMALL_PICTURE if is_small else PICTURE
	column.add_child(image)
	Kit.title(column, title, 19 if is_small else 22)
	if detail != "":
		Kit.label(column, detail, 18, Kit.SOFT_INK)
	var foot := Kit.row(column)
	foot.custom_minimum_size.y = 60
	if state == "stars":
		foot.add_child(Icon.new("lock", 28))
		foot.add_child(Icon.new("star", 28))
		Kit.title(foot, str(price), 21)
		return
	if state != "price":
		Kit.title(foot, state, 21, BOUGHT)
		return
	var button := _buy_button(foot, price, buy)
	button.disabled = button.disabled or not is_open


func _buy_button(parent: Node, price: int, buy: Callable) -> Button:
	var button := Kit.button(parent, "Poser" if price == 0 else str(price) if price > 0 else "Complet", Kit.MAIN, buy, 150.0, "coin" if price > 0 else "")
	button.focus_mode = Control.FOCUS_NONE
	button.disabled = game.layout.savings() < price
	return button


## It is paid once it has its place.
func _carry(take: Callable) -> void:
	visible = false
	game.arrange_with(take)
