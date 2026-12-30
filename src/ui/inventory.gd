extends PanelContainer
## What was bought and stands nowhere, while the kitchen is being arranged: a strip at the bottom of the screen.
## The wheel goes from one thing to the next, Tab from one kind to the next (hud.gd shows the keys, layout.gd reads them).

const Config = preload("res://src/game/config.gd")
const Kit = preload("res://src/ui/kit.gd")
const Icon = preload("res://src/ui/icon.gd")

const CARD := Vector2(148, 118)
const PICTURE := Vector2(124, 74)
const TAB := Vector2(62, 44)
const SHOWN := 6
const CHOSEN := Color(1.0, 0.89, 0.64)
## The icon of each kind, and what is of that kind; nothing for the first one, which has them all.
const KINDS := [
	["shelf", []],
	["at_fryer", ["fryer", "cutter", "peeler", "oven", "dishwasher", "counters", "pans", "tools", "wooden_tools", "spices", "herbs"]],
	["plant", ["ficus", "palm", "cactus", "hedge", "planter"]],
	["table", ["table", "rug", "coats", "books", "games", "aquarium", "hamsters"]],
	["lamp", ["lamp", "lamps_enamel", "lamps_woven", "lamps_glass"]],
	["frame", ["drawings", "frame", "map", "poster", "bunting"]],
]

var game: Node
var _kind := 0  # a number in KINDS
var _chosen := ""  # what the next key takes
var _last := 0  # where that was
var _all := [[]]  # [what, how many], as shown
var _tabs: Array[PanelContainer] = []
var _cards: HBoxContainer


func _init() -> void:
	var look := Kit.flat(Kit.CREAM.lightened(0.5), 26)
	look.set_content_margin_all(18)
	add_theme_stylebox_override("panel", look)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := Kit.column(self, 10)
	var top := Kit.row(column, 6)
	top.alignment = BoxContainer.ALIGNMENT_BEGIN
	Kit.title(top, "Inventaire  ", 24)
	for kind: Array in KINDS:
		var tab := Kit.inset(top, Color.TRANSPARENT, 14, Vector2(12, 4))
		tab.custom_minimum_size = TAB
		Kit.row(tab).add_child(Icon.new(kind[0], 34))
		_tabs.append(tab)
	_cards = Kit.row(column, 12)


func _process(_delta: float) -> void:
	if is_visible_in_tree() and _all != game.layout.waiting():
		_show()


## What it holds of the kind that is looked at.
func _things() -> Array:
	return _all.filter(func(thing): return _kind == 0 or thing[0] in KINDS[_kind][1])


func _show() -> void:
	_all = game.layout.waiting()
	var things := _things()
	var i := _index(things)
	_chosen = things[i][0] if i >= 0 else ""
	for k in _tabs.size():
		_tabs[k].get_theme_stylebox("panel").bg_color = CHOSEN if k == _kind else Color.TRANSPARENT
	for card in _cards.get_children():
		_cards.remove_child(card)
		card.queue_free()
	var from := clampi(i - SHOWN / 2, 0, maxi(things.size() - SHOWN, 0))
	for k in range(from, from + SHOWN):
		_card(things[k] if k < things.size() else [])


## Where the chosen thing is. When the last one was taken, the one that comes in its place.
func _index(things: Array) -> int:
	var i := things.find_custom(func(thing): return thing[0] == _chosen)
	return i if i >= 0 else mini(_last, things.size() - 1)



func _card(thing: Array) -> void:
	var card := Kit.inset(_cards, Color(Kit.PALE, 0.45) if thing.is_empty() else CHOSEN if thing[0] == _chosen else Kit.PALE, 18, Vector2(10, 9))
	card.custom_minimum_size = CARD
	if thing.is_empty():
		return
	var column := Kit.column(card, 3)
	if thing[0] in game.layout.NEW_ONES:
		var icon := Icon.new("at_" + thing[0], PICTURE.y)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		column.add_child(icon)
	else:
		Kit.photo(column, "table" if thing[0] == "table" else "ware_counters" if thing[0] == "counters" else "decor_" + thing[0], PICTURE)
	Kit.title(column, name_of(thing[0]), 14)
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
	return Config.UPGRADES[what].name if Config.UPGRADES.has(what) else "Table" if what == "table" else Config.WARES[what].name if Config.WARES.has(what) else Config.DECOR[what].name


## The next thing, or the one before.
func step(by: int) -> void:
	var things := _things()
	if things.is_empty():
		return
	_last = posmod(_index(things) + by, things.size())
	_chosen = things[_last][0]
	_show()


func next_kind() -> void:
	_kind = (_kind + 1) % KINDS.size()
	_last = 0
	_show()


## In the hands of this cook.
func take() -> void:
	if _chosen != "":
		_last = maxi(_index(_things()), 0)
		game.layout.take_out(_chosen)
