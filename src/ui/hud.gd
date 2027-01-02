extends CanvasLayer
## The in-game display: chunky cream cards with drawn icons.
## Top left: a tile for each of today's ingredients, with what is left and what is
## on its way, then the clean plates and glasses.
## Top middle: time left (dial.gd). How many kids come is a surprise.
## Top right: money. Bottom: what the cook holds, and messages; the keys in the corner.

const Kit = preload("res://src/ui/kit.gd")
const ReadyCooks = preload("res://src/ui/ready_cooks.gd")
const Swatches = preload("res://src/ui/swatches.gd")
const Icon = preload("res://src/ui/icon.gd")
const RichLine = preload("res://src/ui/rich_line.gd")
const Dial = preload("res://src/ui/dial.gd")
const Controls = preload("res://src/game/controls.gd")
const Settings = preload("res://src/game/settings.gd")
const EnterArrow = preload("res://src/ui/enter_arrow.gd")
const HeldCard = preload("res://src/ui/held_card.gd")
const Inventory = preload("res://src/ui/inventory.gd")

const Config = preload("res://src/game/config.gd")
const Items = preload("res://src/game/items.gd")
const Menu = preload("res://src/game/menu.gd")

const ENTER := "Entrée"  # the key drawn with its arrow
const HURRY_TIME := 30  # seconds left when the clock turns red
const FEW := 4  # left when a tile turns orange, or a single bag
const PROMPT_BELOW := 290  # from the middle of the screen: clear of what the cook looks at
const PER_ROW := 7  # ingredients, up to the clock
const TILE := Vector2(54, 72)
const OVER_INVENTORY := 86  # where the messages are then, from the bottom
const BLUE_CARD := Color(0.87, 0.93, 0.96)  # what gets washed

var game: Node
var message: RichLine
var inventory: Inventory
var _message_left := 0.0

var _play: Control  # everything that only makes sense during a service
var _aim: Control  # the dot in the middle and the action under it
var _clock: Control  # hidden while time is stopped
var _kids_card: Control  # beside the time, once the doors are open…
var _kids_left: Label  # …how many kids still have to eat
var _time: Label
var _dial: Dial
var _missed: Label
var _money: Label
var _purse: Control
var _savings: Label
var _list: GridContainer
var _stock := {}  # good -> its tile: {"look", "count", "truck", "eta"}
var _plates: Label  # clean ones
var _glasses: Label
var _trays: Label
var _keys: Control  # the panel in the corner
var _key_lines: GridContainer
var _keys_for := ""  # what the keys in the corner are for now: "play", "kitchen" or "choice"
var _key: Control
var _key_name: Label
var _mount: Control
var _mount_name: Label
var _mount_does: Label
var _prompt: RichLine
var _prompt_place: Control
var _bottom: Control
var _held: HeldCard  # what the cook holds
var _seen: Control  # the dish they look at…
var _seen_icon: Icon
var _seen_left: Label  # …and how much is left in it
var _next: Control  # opens the canteen, or ends the day
var _next_text: Label
var _center: Label
var _lobby: Label
var _ready_top: Control  # who is ready, while the kitchen is being arranged…
var _ready_next: ReadyCooks  # …and on the button, the rest of the time
var _building: Control  # says that the kitchen is being arranged
var _swatches: Swatches
var _colors: Control  # to choose from, while the kitchen is being arranged
var _cards := {}  # text -> the card that disappears when it is empty


func _ready() -> void:
	layer = 6  # above the level screen, so the host still sees the address for friends
	_play = Control.new()
	_play.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_play)
	_build_stock()
	_build_clock()
	_build_money()
	_build_savings()
	_build_aim()
	_build_keys()
	_build_bottom()
	_build_inventory()
	_center = _pill(_anchored(self, Control.PRESET_CENTER_TOP, 26), 24)
	_colors = Kit.chunky(_anchored(self, Control.PRESET_CENTER_TOP, 150), Kit.CREAM, 20, Vector2(12, 0))
	_swatches = Swatches.new()
	_swatches.game = game
	_colors.add_child(_swatches)
	var top := _anchored(self, Control.PRESET_CENTER_TOP, 16)
	_build_sign(top)
	_lobby = _pill(top, 18)
	_ready_top = Kit.chunky(top, Kit.CREAM, 24, Vector2(12, 6))
	_ready_top.add_child(_ready_cooks(36.0))


func say(text: String, seconds := 3.0) -> void:
	message.text = text
	_message_left = seconds


func update(delta: float) -> void:
	var service: Node = game.service
	var menu_open: bool = game.level_screen.visible or game.day_intro.visible
	_play.visible = service.started and not menu_open
	_aim.visible = (service.started or game.layout.editing) and not menu_open
	if _play.visible:
		_show_service(service)
	_purse.visible = game.layout.editing and not menu_open
	_building.visible = _purse.visible
	inventory.visible = _purse.visible and not game.on_a_screen()
	_bottom.offset_bottom = -OVER_INVENTORY if inventory.visible else -18
	_bottom.offset_top = _bottom.offset_bottom
	_savings.text = str(game.layout.savings())
	_colors.visible = game.layout.editing and _swatches.has_choice() and not game.decor.is_holding()
	_show_keys("" if menu_open or not game.in_game else _arranging() if game.layout.editing else _playing_with() if service.started else "choice" if game.network.is_host() else "waiting")
	_next_text.text = "" if menu_open or game.order_screen.visible or game.handbook.visible or game.robot_screen.visible or game.shop_screen.visible or game.layout.editing or not game.is_waiting_for_all() else "Commencer la journée" if service.preparing else "Finir la journée"
	_next.visible = _next_text.text != ""
	_message_left -= delta
	if _message_left <= 0.0:
		message.text = ""
	_center.text = "" if menu_open or not game.in_game else _center_text(service)
	_lobby.text = ""
	if not menu_open and game.in_game and game.network.online and game.network.is_host() and not service.started and not service.over:
		_lobby.text = "Cuisiniers · %d" % game.network.players.size()
	_ready_top.visible = game.layout.editing and game.everyone.count.y > 1
	var hand = game.hands.of(game.network.my_id())
	_held.show_hand(null if menu_open else hand)
	var cook: Node3D = game.network.local_player
	_show_prompt(cook.prompt() if cook != null else "")
	_show_seen({} if menu_open or cook == null or game.layout.editing else _dish_seen(cook.look()))
	_mount_does.text = cook.second_prompt() if cook != null else ""
	_mount.visible = _mount_does.text != ""
	for line: Control in _cards:
		_cards[line].visible = line.text != "" or line == _prompt and _mount.visible
	# always above the cards at the bottom
	var high := _aim.size.y
	var room := high + _bottom.offset_bottom - _bottom.get_combined_minimum_size().y - _prompt_place.get_combined_minimum_size().y - 12.0
	var top := minf(PROMPT_BELOW, room - high / 2.0)
	_prompt_place.offset_top = top
	_prompt_place.offset_bottom = top


func _center_text(service: Node) -> String:
	if service.started:
		var left := ceili(service.first_kid_in)
		return "Premier enfant · %d:%02d" % [int(left / 60.0), left % 60] if left > 0 and not service.preparing else ""
	return "" if game.network.is_host() or game.layout.editing else "En attente de l'hôte"


func _show_service(service: Node) -> void:
	_clock.visible = not service.preparing and service.first_kid_in <= 0.0 and not service.closing
	_kids_card.visible = service.kids_left > 0
	_change(_kids_left, str(service.kids_left))
	var left := int(service.time_left())
	_time.text = "%d:%02d" % [int(left / 60.0), left % 60]
	_warn(_time, left <= HURRY_TIME)
	_dial.share = service.time_left() / service.rules().time
	_dial.hurry = left <= HURRY_TIME
	_change(_missed, str(service.missed) if service.missed > 0 else "")
	_change(_money, str(service.money()))
	for dishes: Array in [[_plates, game.stations.plates.count], [_glasses, game.stations.glasses.count], [_trays, game.kids.trays_left()]]:
		var n: int = dishes[1]
		_change(dishes[0], str(n))
		_warn(dishes[0], n <= Config.TABLEWARE_LOW)
	_show_ingredients(service)


## Numbers hop when they change.
func _change(label: Label, text: String) -> void:
	if label.text == text:
		return
	label.text = text
	label.pivot_offset = label.size / 2.0
	var tween := label.create_tween()
	tween.tween_property(label, "scale", Vector2.ONE * 1.3, 0.08)
	tween.tween_property(label, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _warn(label: Label, on: bool) -> void:
	if label.get_meta("warns", not on) == on:  # setting a colour lays the text out again
		return
	label.set_meta("warns", on)
	label.add_theme_color_override("font_color", Kit.RED if on else Kit.INK)


## The food in the dish that is looked at, on the counter or anywhere else, as it would be in the hands.
func _dish_seen(look: Dictionary) -> Dictionary:
	if look.has("drop") and game.hands.drops.has(look.drop):
		return game.hands.drops[look.drop].h
	if look.has("station") and look.station.has_method("food") and look.station.food() != "":
		return {"t": Menu.FOODS[look.station.food()].ready, "n": look.station.count}
	return {}


func _show_seen(hand: Dictionary) -> void:
	var card: Array = [] if hand.is_empty() else Items.card(hand)
	_seen.visible = not card.is_empty() and card[3] > 0
	if _seen.visible:
		_seen_icon.show_picture(card[0])
		_change(_seen_left, "x%d" % card[3])


## The key cap shows only when there is something to press.
func _show_prompt(text: String) -> void:
	_key.visible = text.begins_with("E : ")
	var words := text.trim_prefix("E : ")
	_prompt.text = words.left(1).to_upper() + words.substr(1)


## A tile per ingredient: orange when there are few left, red when there are none.
## A truck over it when more is coming.
func _show_ingredients(service: Node) -> void:
	var goods: Array = service.goods_in_sight()
	if _stock.keys() != goods:
		_fill_list(goods)
	for good: String in _stock:
		var tile: Dictionary = _stock[good]
		var left: int = service.stock[good]
		var eta: float = service.delivery_eta(good)
		_change(tile.count, str(Menu.units(good, left)))
		var color := Kit.RED if left == 0 else Kit.ORANGE if left <= FEW or Menu.GOODS[good].has("per") and Menu.units(good, left) == 1 else Color.WHITE
		tile.look.bg_color = color.lerp(Color.WHITE, 0.55) if color != Color.WHITE else color
		tile.look.border_color = color if color != Color.WHITE else Kit.TRACK
		var boxed: int = service.in_crates(good)
		tile.truck.visible = eta >= 0.0 or boxed > 0
		tile.eta.text = "%d s" % ceili(eta) if eta >= 0.0 else "x%d" % Menu.units(good, boxed)


func _fill_list(goods: Array) -> void:
	for tile in _list.get_children():
		tile.queue_free()
	_stock.clear()
	for good: String in goods:
		var tile := Kit.chunky(_list, Color.WHITE, 14, Vector2(4, 4))
		tile.custom_minimum_size = TILE
		var column := Kit.column(tile, -2)
		var icon := Icon.new(good, 40)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		column.add_child(icon)
		var count := Kit.title(column, "", 18)
		# The truck hangs under the tile, with the seconds to wait.
		var hook := Control.new()
		hook.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(hook)
		var truck := Kit.card(hook, Kit.GREEN, 11, Vector2(5, 1))
		truck.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		truck.grow_horizontal = Control.GROW_DIRECTION_BOTH
		truck.offset_top = 6
		truck.z_index = 1
		var row := Kit.row(truck, 2)
		row.add_child(Icon.new("truck", 18))
		var eta := Kit.label(row, "", 14, Color.WHITE)
		_stock[good] = {"look": tile.get_theme_stylebox("panel"), "count": count, "truck": truck, "eta": eta}


# --- Building ---

func _build_stock() -> void:
	var left := Kit.column(_play, 34)  # room for the trucks
	left.position = Vector2(18, 16)
	_list = GridContainer.new()
	_list.columns = PER_ROW
	_list.add_theme_constant_override("h_separation", 6)
	_list.add_theme_constant_override("v_separation", 30)
	left.add_child(_list)
	_list.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var dishes := Kit.chunky(left, BLUE_CARD, 18, Vector2(14, 5))
	dishes.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var row := Kit.row(dishes, 8)
	_plates = _count(row, "plate", 36)
	_glasses = _count(row, "glass", 34)
	_trays = _count(row, "tray", 36)


## The ring sticks out of its card.
func _build_clock() -> void:
	var row := _anchored(_play, Control.PRESET_CENTER_TOP, 12)
	_clock = row
	row.add_theme_constant_override("separation", -30)
	_dial = Dial.new(80)
	row.add_child(_dial)
	var card := Kit.chunky(row, Kit.CREAM, 22, Vector2(18, 7))
	card.get_theme_stylebox("panel").content_margin_left = 42
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_time = Kit.title(card, "", 32)
	_time.custom_minimum_size.x = 86
	card.remove_child(_time)
	var line := Kit.row(card, 14)
	line.add_child(_time)
	_kids_card = Kit.row(line, 10)
	var between := ColorRect.new()
	between.color = Color(0.86, 0.76, 0.62)
	between.custom_minimum_size = Vector2(3, 34)
	between.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_kids_card.add_child(between)
	_kids_card.add_child(Icon.new("kid", 44))
	_kids_left = Kit.title(_kids_card, "", 32)
	_kids_left.custom_minimum_size.x = 40


## Money, and kids who left hungry (only once there is one).
func _build_money() -> void:
	var right := _anchored(_play, Control.PRESET_TOP_RIGHT, 18)
	right.add_theme_constant_override("separation", 14)
	right.offset_left = -18
	right.offset_right = -18
	var hungry := _badge(right, "sad", Color(0.98, 0.85, 0.81))
	_missed = hungry[1]
	_missed.add_theme_color_override("font_color", Kit.RED)
	_cards[_missed] = hungry[0]
	_money = _badge(right, "coin", Kit.CREAM)[1]


## What there is to pay with, while the kitchen is being arranged.
func _build_savings() -> void:
	var right := _anchored(self, Control.PRESET_TOP_RIGHT, 18)
	right.offset_left = -18
	right.offset_right = -18
	var badge := _badge(right, "coin", Kit.CREAM)
	_purse = badge[0]
	_savings = badge[1]


## A big icon sticking out of a card with a number: [both together, the number].
func _badge(parent: Node, icon: String, color: Color) -> Array:
	var row := Kit.row(parent, -26)
	var picture := Icon.new(icon, 60)
	picture.z_index = 1
	row.add_child(picture)
	var card := Kit.chunky(row, color, 20, Vector2(16, 5))
	card.get_theme_stylebox("panel").content_margin_left = 34
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var number := Kit.title(card, "", 26)
	number.custom_minimum_size.x = 34
	return [row, number]


func _build_sign(parent: Node) -> void:
	_building = Kit.chunky(parent, Kit.INK, 20, Vector2(22, 8))
	var row := Kit.row(_building, 12)
	row.add_child(Icon.new("arrange", 30))
	Kit.title(row, "Aménagement", 24, Color.WHITE)


func _build_inventory() -> void:
	inventory = Inventory.new()
	inventory.game = game
	add_child(inventory)
	inventory.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	inventory.grow_vertical = Control.GROW_DIRECTION_BEGIN
	inventory.offset_left = 24
	inventory.offset_top = -22
	inventory.offset_bottom = -22


## The controls, in a see-through panel in the bottom right corner.
func _build_keys() -> void:
	_keys = Kit.card(self, Color(Kit.INK, 0.28), 16, Vector2(14, 10))
	_keys.get_theme_stylebox("panel").shadow_size = 0
	_keys.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_keys.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		_keys.set_offset(side, -18)
	_key_lines = GridContainer.new()
	_key_lines.columns = 2
	_key_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_key_lines.add_theme_constant_override("h_separation", 10)
	_key_lines.add_theme_constant_override("v_separation", 5)
	_keys.add_child(_key_lines)


## Names the keys as they are now: they can be changed in the options.
func show_keys() -> void:
	_keys_for = ""


func _playing_with() -> String:
	var cook: Node3D = game.network.local_player
	if cook != null and game.service.preparing and not cook.rides() and cook.toy() == null and not game.hands.pushes_cart(cook.peer_id):
		return "before"
	if cook != null and not game.layout.new_ones().is_empty() and not cook.rides() and cook.toy() == null and not game.hands.pushes_cart(cook.peer_id):
		return "new " + game.layout.new_ones()[0]
	return "play" if cook == null else "ride" if cook.rides() else "toy" if cook.toy() != null else _pushing(game.hands.pushed_by(cook.peer_id))


func _arranging() -> String:
	if inventory.is_open:
		return "inventory"
	if game.decor.is_holding():
		return ("picture" if game.decor.holds_for_walls() else "decor") + (" store" if game.decor.is_paid() else "")
	if game.layout.is_carrying():
		return "held" + (" store" if game.layout.can_store() else "")
	var piece: String = game.layout.aimed(game.network.local_player.target())
	return "floor" if piece.begins_with("floor_") or piece.begins_with("walls_") or piece.begins_with("locker_") else "style" if game.layout.has_styles(piece) else "kitchen"


func _pushing(cart: Node3D) -> String:
	if game.hands.of(game.network.my_id()) != null and game.hands.of(game.network.my_id()).t == "extinguisher":
		return "spray"
	return "play" if cart == null else "push" if cart != game.stations.dolly else "push_empty" if cart.is_free() else "push_full"


## While playing, the options can hide them.
func _show_keys(what: String) -> void:
	_keys.visible = what != "" and (Settings.show_keys or not what in ["play", "before", "spray", "push", "push_empty", "push_full", "ride", "toy"])
	if what == "" or what == _keys_for:
		return
	_keys_for = what
	_key_name.text = Controls.name_of("interact")
	_mount_name.text = Controls.name_of("throw")
	for old in _key_lines.get_children():
		_key_lines.remove_child(old)
		old.queue_free()
	for key: Array in _keys_to_show():
		var cap := Kit.card(_key_lines, Color(1, 1, 1, 0.2), 7, Vector2(8, 1))
		cap.get_theme_stylebox("panel").shadow_size = 0
		cap.size_flags_horizontal = Control.SIZE_SHRINK_END
		if key[0] == ENTER:
			cap.add_child(EnterArrow.new(19))
		else:
			Kit.label(cap, key[0], 14, Color.WHITE)
		var what_for := RichLine.new(14, Color.WHITE)
		what_for.alignment = BoxContainer.ALIGNMENT_BEGIN
		what_for.text = key[1]
		_key_lines.add_child(what_for)


func _keys_to_show() -> Array:
	var act := Controls.name_of("interact") + " ou clic"
	var store := [[Controls.name_of("throw"), "Ranger"]] if _keys_for.ends_with(" store") else []
	if _keys_for.begins_with("new "):
		return [[act, "Agir"], [Controls.name_of("arrange"), "Placer · " + game.hud.inventory.name_of(_keys_for.trim_prefix("new "))], ["Échap", "Pause"]]
	var choose := [[Controls.name_of("inventory"), "Inventaire"], ["Retour arrière", "Tout remettre"], [ENTER, "Terminer"]]
	match _keys_for.trim_suffix(" store"):
		"decor":
			return [[act, "Poser"], [Controls.name_of("restart"), "Tourner"]] + store + [[ENTER, "Terminer"]]
		"picture":
			return [[act, "Poser"]] + store + [[ENTER, "Terminer"]]
		"held":
			return [[act, "Poser"], [Controls.name_of("restart"), "Tourner"], [Controls.name_of("colors"), "Couleur"]] + store + [[ENTER, "Terminer"]]
		"kitchen", "style":
			return [[act, "Déplacer"], [Controls.name_of("colors"), "Style" if _keys_for == "style" else "Couleur"]] + choose
		"inventory":
			return [["Clic", "Prendre"], [Controls.name_of("inventory"), "Fermer"]]
		"floor":
			return [[Controls.name_of("colors"), "Style"]] + choose
		"push":
			return [[act, "Lâcher"]]
		"push_full":
			return [[act, "Lâcher"], [Controls.name_of("throw") + " ou clic droit", "Lancer"]]
		"push_empty":
			return [[act, "Lâcher"], [Controls.name_of("throw"), "Monter"], ["Clic droit", "Lancer"]]
		"spray":
			return [[act, "Agir"], [Controls.name_of("throw") + " ou clic droit", "Pulvériser"], ["Échap", "Pause"]]
		"ride":
			return [[Controls.name_of("throw"), "Descendre"]]
		"toy":
			return [[act, "Descendre"]]
		"before":
			return [[act, "Agir"], [Controls.name_of("arrange"), "Aménager la cuisine"], [Controls.name_of("shop"), "Boutique"], ["Échap", "Pause"]]
		"waiting":
			return [["Échap", "Pause"]]
		"choice":
			return [[ENTER, "Choisir un jour"], ["Échap", "Pause"]]
	return [[Controls.walking_keys(), "Bouger"], [Controls.name_of("sprint"), "Courir"], [Controls.name_of("jump"), "Sauter"], [Controls.name_of("crouch"), "S'accroupir"],
		[act, "Agir"], [Controls.name_of("throw") + " ou clic droit", "Lancer"], ["Échap", "Pause"]]


## The aim dot, and the action under it.
func _build_aim() -> void:
	_aim = Control.new()
	_aim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_aim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_aim)
	var dot := Panel.new()
	var style := Kit.flat(Color(1, 1, 1, 0.95), 4)
	style.shadow_color = Color(0.2, 0.12, 0.12, 0.45)
	style.shadow_size = 2
	dot.add_theme_stylebox_override("panel", style)
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.offset_left = -4
	dot.offset_top = -4
	dot.offset_right = 4
	dot.offset_bottom = 4
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aim.add_child(dot)

	_prompt_place = _anchored(_aim, Control.PRESET_CENTER, PROMPT_BELOW)
	_seen = Kit.inset(_prompt_place, Color(Kit.CREAM, 0.92), 14, Vector2(9, 2))
	_seen.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var inside := Kit.row(_seen, 5)
	_seen_icon = Icon.new("tray", 30)
	inside.add_child(_seen_icon)
	_seen_left = Kit.title(inside, "", 17)
	var card := Kit.chunky(_prompt_place)
	var row := Kit.row(card)
	_key = _cap()
	row.add_child(_key)
	_key_name = Kit.title(_key, "", 17, Color.WHITE)
	_prompt = RichLine.new(17)
	row.add_child(_prompt)
	_cards[_prompt] = card
	_mount = Kit.row(row)  # a second key, for the trolley
	var second := _cap()
	_mount.add_child(second)
	_mount_name = Kit.title(second, "", 17, Color.WHITE)
	_mount_does = Kit.label(_mount, "", 17)


func _cap() -> PanelContainer:
	var key := PanelContainer.new()
	var cap := Kit.flat(Kit.ORANGE, 8)
	cap.border_width_bottom = 4
	cap.border_color = Kit.ORANGE.darkened(0.25)
	cap.content_margin_left = 10
	cap.content_margin_right = 10
	key.add_theme_stylebox_override("panel", cap)
	return key


## Messages, and under them what the cook holds.
func _build_bottom() -> void:
	var bottom := Kit.column(self, 8)
	_bottom = bottom
	bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_top = -18
	bottom.offset_bottom = -18
	message = RichLine.new(20, Kit.CREAM)
	var card := Kit.card(bottom, Color(Kit.INK, 0.92), 20, Vector2(20, 8))
	card.add_child(message)
	_cards[message] = card
	_held = HeldCard.new()
	bottom.add_child(_held)
	_build_next(bottom)


## Enter, for the host: a green button at the very bottom.
func _build_next(parent: Node) -> void:
	_next = Kit.chunky(parent, Kit.GREEN, 20, Vector2(20, 8))
	_next.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var row := Kit.row(_next, 12)
	var cap := Kit.card(row, Kit.GREEN.darkened(0.3), 9, Vector2(6, 4))
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cap.get_theme_stylebox("panel").shadow_size = 0
	cap.add_child(EnterArrow.new(26))
	_next_text = Kit.title(row, "", 23, Color.WHITE)
	_ready_next = _ready_cooks(36.0, _next)
	row.add_child(_ready_next)


func _ready_cooks(px: float, also: Control = null) -> ReadyCooks:
	var it := ReadyCooks.new(px)
	it.game = game
	it.also = also
	return it


func _anchored(parent: Node, preset: Control.LayoutPreset, top: float) -> HBoxContainer:
	var box := Kit.row(parent, 8)
	box.set_anchors_and_offsets_preset(preset)
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN if preset == Control.PRESET_TOP_RIGHT else Control.GROW_DIRECTION_BOTH
	box.offset_top = top
	box.offset_bottom = top
	return box


func _count(row: Node, icon: String, px := 38.0) -> Label:
	row.add_child(Icon.new(icon, px))
	return Kit.title(row, "", 21)


func _pill(parent: Node, px: int) -> Label:
	var card := Kit.chunky(parent, Kit.CREAM, 20, Vector2(20, 7))
	var label := Kit.label(card, "", px)
	_cards[label] = card
	return label
