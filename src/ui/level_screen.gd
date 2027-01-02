extends CanvasLayer
## The cards between services:
## - the day picker, Monday to Friday of the week cooks have reached: today's service in the middle with its start button,
##   the day before on the left and the next day on the right, smaller. They glide when the day changes;
## - the end-of-day card: the summary of the service;
## - in the demo, the last page, after its last day.
## Only the host chooses; meanwhile, friends can build and buy.

signal chosen(index: int)
signal levels_requested
signal menu_requested

const Kit = preload("res://src/ui/kit.gd")
const Icon = preload("res://src/ui/icon.gd")
const Calendar = preload("res://src/game/calendar.gd")
const Config = preload("res://src/game/config.gd")
const Controls = preload("res://src/game/controls.gd")
const Gifts = preload("res://src/game/gifts.gd")
const Settings = preload("res://src/game/settings.gd")
const Items = preload("res://src/game/items.gd")
const Silhouette = preload("res://src/ui/silhouette.gdshader")

const CARD_SIZE := Vector2(270, 322)
const CARD_HEAD := 78.0  # the coloured top, with the name of the day
const CARD_STEP := 300.0  # from one day to the next
const CARD_SMALL := 0.82  # the days around the chosen one
const GLIDE := 9.0  # how fast the cards reach their place
const LOCKED_COLOR := Color(0.73, 0.67, 0.65)
const LOCKED_DEEP := Color(0.42, 0.42, 0.48)
const END_TITLE := Vector2(1280, 460.0 / 1.5)  # the last page of the demo
const END_MARGIN := 43.0
const GIFT_PICTURE := Vector2(110, 84)  # what a day brings
## Seconds, once the day is over: the stars light up, then what it brings.
const FIRST_STAR := 0.5
const NEXT_STAR := 0.5
const GIFT_AFTER := 0.3
const TITLE_HEIGHT := 72.0  # of the end-of-day card
const PATH_CARD := Vector2(120, 60)
const CHIP := 40.0  # a day in the strip of the week
## The day's name, a deep version of its card's colour.
const TITLE_COLORS := [Color(0.68, 0.37, 0.04), Color(0.06, 0.4, 0.36), Color(0.66, 0.2, 0.18), Color(0.17, 0.29, 0.62), Color(0.36, 0.22, 0.58)]

var game: Node
var summary_seen := false  # this service's summary was already shown

var _progress: RefCounted
var _current := 0
var _picking := false
var _stage: Control  # holds the cards of the day picker
var _cards := {}  # day -> card
var _shown_day := 0.0  # the day in the middle right now, between two while gliding
var _week: Label
var _strip: HBoxContainer  # Monday to Friday
var _monday := 0  # the first day it shows
var _arrows: Array[Button] = []  # to the day before, and to the next one
var _go: Button


func _ready() -> void:
	layer = 5
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not _picking or game.unlock_screen.visible or game.pause_menu.visible:
		return
	if event.is_action_pressed("ui_left") or event.is_action_pressed("move_left"):
		_select(_current - 1)
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("move_right"):
		_select(_current + 1)


func close() -> void:
	visible = false
	summary_seen = false


## Clears the screen and shows it; returns the column to fill.
func _open(with_stickers := true) -> VBoxContainer:
	for c in get_children():
		c.queue_free()
	visible = true
	Controls.free_mouse()
	return Kit.screen(self, 14, with_stickers)


# --- The level picker ---

func show_levels(progress: RefCounted) -> void:
	_progress = progress
	_picking = true
	_current = mini(progress.next_day(), Config.DEMO_DAYS - 1) if Config.is_demo() else progress.next_day()
	_monday = _current - _current % Kit.DAYS.size()
	_arrows.clear()
	_shown_day = _current
	_cards.clear()
	var column := _open(false)
	_week = Kit.screen_title(column, "", 44)
	_strip = Kit.row(column, 10)
	_path(column)
	var middle := Kit.row(column, 10)
	_arrow(middle, "return", -1)
	_stage = Control.new()
	_stage.custom_minimum_size = Vector2(CARD_STEP * 3.0, CARD_SIZE.y + 36.0)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(_stage)
	_arrow(middle, "return", 1)
	var buttons := Kit.row(column, 14)
	Kit.button(buttons, "Retour", Kit.PLAIN, func(): menu_requested.emit(), 190.0, "return").focus_mode = Control.FOCUS_NONE
	_go = Kit.button(buttons, "", Kit.MAIN, func(): chosen.emit(_current), 340.0, "go")
	game.friends_screen.add_button(self)
	# Without focus, or the arrow keys would go to this button instead of changing day.
	_select(_current)


func _select(i: int) -> void:
	var friday := _monday + Kit.DAYS.size() - 1
	if i < _monday or i > friday:
		return
	_current = i
	_week.text = "Semaine %d" % Calendar.day(i).week
	_show_week()
	var open: bool = _progress.is_unlocked(i)
	_go.text = "Jouer !" if open else "1 étoile la veille pour débloquer"
	_go.disabled = not open
	_go.grab_focus.call_deferred()
	_arrows[0].disabled = i == _monday
	_arrows[1].disabled = i == friday
	for k in range(maxi(_monday, i - 2), mini(friday, i + 2) + 1):
		if not _cards.has(k):
			_cards[k] = _level_card(k)
	_place_cards()


## Something was unlocked while it is on screen.
func refresh() -> void:
	if visible and _picking:
		show_levels(_progress)


## The machines: those that are there, then the others in shadow with the stars or the school they take.
func _path(parent: Node) -> void:
	var there: Array = ["grill"] + _progress.next_owned() + (["dishwasher"] if _progress.has_dishwasher else [])
	var row := Kit.row(parent, 16)
	for kind: String in there + (Config.MACHINES.keys() + ["dishwasher"]).filter(func(one): return not one in there):
		var step := Kit.column(row, 5)
		var card := Kit.card(step, Kit.CREAM.lightened(0.5), 16, Vector2(10, 5))
		card.custom_minimum_size = PATH_CARD
		var foot := Kit.row(step, 6)
		foot.custom_minimum_size.y = 24
		card.add_child(Icon.new(("at_" if kind in there else "next_") + kind, 50))
		if kind in there:
			foot.add_child(Icon.new("truck" if kind == _progress.coming else "tick", 20))
		elif game.layout.has_room_for(kind, _progress.next_owned()):
			foot.add_child(Icon.new("star", 20))
			Kit.title(foot, "%d / %d" % [mini(_progress.stars_left(), Config.STARS_FOR_ONE), Config.STARS_FOR_ONE], 15)
			if game.unlock_screen.can_open():
				_on_click(card, game.unlock_screen.open)
		else:
			foot.add_child(Icon.new("lock", 18))
			foot.add_child(Icon.new("school", 22))


func _on_click(it: Control, action: Callable) -> void:
	it.mouse_filter = Control.MOUSE_FILTER_STOP
	it.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	Kit.Soft.pressable(it)
	it.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			action.call_deferred())


## A round button beside the cards.
func _arrow(parent: Node, icon: String, way: int) -> void:
	var button := Kit.button(parent, "", Kit.PLAIN, func(): _select(_current + way), 60.0, icon)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_arrows.append(button)
	if way > 0:
		button.icon = load("res://assets/icons/next.svg")


## The five days of the shown week: the chosen one is full, locked ones are grey.
func _show_week() -> void:
	for chip in _strip.get_children():
		_strip.remove_child(chip)
		chip.queue_free()
	for i in range(_monday, _monday + Kit.DAYS.size()):
		var here := i == _current
		var open: bool = _progress.is_unlocked(i)
		var chip := Kit.inset(_strip, _color_of(i) if here and open else _color_of(i).lightened(0.68) if open else LOCKED_COLOR, int(CHIP / 2.0), Vector2.ZERO)
		chip.custom_minimum_size = Vector2.ONE * CHIP
		Kit.title(chip, tr(Calendar.day(i).day).left(1), 18, Color.WHITE if here or not open else _title_color(i))
		_on_click(chip, _select.bind(i))


func _process(delta: float) -> void:
	if not visible or not _picking or is_equal_approx(_shown_day, _current):
		return
	_shown_day = lerpf(_shown_day, _current, 1.0 - exp(-GLIDE * delta))
	if absf(_shown_day - _current) < 0.002:
		_shown_day = _current
	_place_cards()


## The nearer to the middle, the bigger and brighter. Two days away, a card is gone.
func _place_cards() -> void:
	for k: int in _cards.keys():
		var card: PanelContainer = _cards[k]
		var off := k - _shown_day
		var away := smoothstep(0.0, 1.0, absf(off))
		if absf(off) > 2.5 and absi(k - _current) > 2:
			card.queue_free()
			_cards.erase(k)
			continue
		card.visible = absf(off) < 2.0
		card.reset_size()
		card.pivot_offset = card.size / 2.0
		card.scale = Vector2.ONE * lerpf(1.0, CARD_SMALL, away)
		card.position = _stage.custom_minimum_size / 2.0 + Vector2(off * CARD_STEP, 0) - card.size / 2.0
		var light := lerpf(1.0, 0.96, away)
		card.modulate = Color(light, light, light, clampf(2.0 - absf(off), 0.0, 1.0))
		card.z_index = 1 if absf(off) < 0.5 else 0


## A page of the calendar: the day in white on its colour, its number, its stars. The menu is a surprise.
func _level_card(i: int) -> PanelContainer:
	var open: bool = _progress.is_unlocked(i)
	var color := _color_of(i) if open else LOCKED_COLOR
	var card := Kit.card(_stage, Kit.CREAM.lightened(0.5), 24, Vector2.ZERO)
	card.custom_minimum_size = CARD_SIZE
	var page := Kit.column(card, 0)
	page.alignment = BoxContainer.ALIGNMENT_BEGIN
	var head := Kit.inset(page, color, 24, Vector2.ZERO)
	head.custom_minimum_size = Vector2(CARD_SIZE.x, CARD_HEAD)
	var look: StyleBoxFlat = head.get_theme_stylebox("panel")
	look.corner_radius_bottom_left = 0
	look.corner_radius_bottom_right = 0
	Kit.on_color(Kit.title(head, Calendar.day(i).day, 38))
	Kit.title(page, str(i + 1), 112, color)
	if open:
		_stars(page, _progress.best.get(i, 0), 56)
	else:
		var closed := Icon.new("lock", 56)
		closed.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		page.add_child(closed)
	card.minimum_size_changed.connect(_place_cards, CONNECT_DEFERRED)  # once its texts are wrapped
	_on_click(card, _select.bind(i))
	return card


# --- The end-of-day card ---

func show_summary(service: Node, is_host: bool) -> void:
	summary_seen = true
	_picking = false
	var rules: Dictionary = service.rules()
	var column := _open()
	if Settings.language == "en":  # the handwriting is a picture, in French
		Kit.screen_title(column, "Fin de la journée", 52)
	else:
		Kit.handwritten(column, "end", TITLE_HEIGHT)
	var parts := Kit.headed(column, _color_of(service.level), 440.0)
	Kit.on_color(Kit.title(parts[1], rules.day, 34))
	_stars(parts[2], service.stars, 52, true)
	Kit.line(parts[2], "kid", "Enfants servis", "%d / %d" % [service.served, rules.kids], 19)
	Kit.line(parts[2], "sad", "Repartis sans manger", str(service.missed), 19)
	Kit.line(parts[2], "plate", "Mal servis", str(service.mistakes), 19)
	Kit.line(parts[2], "broom", "Salle propre", "+%d" % service.clean, 19)
	if game.inspector.grade >= 0:
		Kit.line(parts[2], "inspection", "Inspection", "%d / 20" % game.inspector.grade, 19)
	Kit.line(parts[2], "coin", "Économies", "+%d" % service.earned, 19)
	if not service.gift.is_empty():
		_show_gift(parts[2], service.gift, service.stars)
	var is_last: bool = Config.is_demo() and service.level == Config.DEMO_DAYS - 1 and service.stars > 0
	if not is_host and is_last:
		Kit.button(column, "Jour suivant", Kit.MAIN, show_demo_end, 260, "calendar").grab_focus.call_deferred()
		return
	if not is_host:
		Kit.label(column, "En attente de l'hôte", 18)
		return
	var buttons := Kit.row(column, 16)
	Kit.button(buttons, "Rejouer", Kit.PLAIN, func(): chosen.emit(service.level), 260, "again")
	var next := Kit.button(buttons, "Jour suivant" if service.stars > 0 else "Les jours", Kit.MAIN, show_demo_end if is_last else func(): levels_requested.emit(), 260, "calendar")
	next.grab_focus.call_deferred()


## The demo is over: what the other weeks look like, and the way to the whole game.
func show_demo_end() -> void:
	_picking = false
	for c in get_children():
		c.queue_free()
	visible = true
	Controls.free_mouse()
	var page := Control.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(page)
	var scenes := Kit.photo(page, "demo_end", Vector2.ZERO)
	scenes.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	scenes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var words := Kit.photo(page, "demo_end_title_en" if Settings.language == "en" else "demo_end_title", END_TITLE)
	words.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	var buttons := Kit.row(page, 23)
	var whole := Kit.button(buttons, "Jeu complet", Kit.MAIN, func(): OS.shell_open(Config.SHOP_PAGE), 260.0)
	Kit.button(buttons, "Menu", Kit.PLAIN, func(): menu_requested.emit(), 260.0)
	buttons.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, int(END_MARGIN))
	whole.grab_focus.call_deferred()


## What the day brings: a shadow, then its picture once the stars are lit.
func _show_gift(parent: Node, gift: Array, stars: int) -> void:
	var picture: TextureRect
	if gift[0] == "recipe":
		picture = Kit.drawing(parent, Items.icon_of_food(gift[1]), GIFT_PICTURE)
	else:
		picture = Kit.photo(parent, Gifts.picture_of(gift), GIFT_PICTURE)
	picture.name = "Gift"
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	picture.pivot_offset = GIFT_PICTURE / 2.0
	var look := ShaderMaterial.new()
	look.shader = Silhouette
	look.set_shader_parameter("dark", 1.0)
	picture.material = look
	var tween := picture.create_tween()
	tween.tween_interval(FIRST_STAR + stars * NEXT_STAR + GIFT_AFTER)
	tween.tween_property(picture, "scale", Vector2.ONE * 0.86, 0.18).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func(): game.sounds.play("ding"))
	tween.tween_property(look, "shader_parameter/dark", 0.0, 0.3)
	tween.parallel().tween_property(picture, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- Pieces ---

func _color_of(i: int) -> Color:
	return Kit.DAYS[i % Kit.DAYS.size()]


func _title_color(i: int) -> Color:
	return TITLE_COLORS[i % TITLE_COLORS.size()] if _progress == null or _progress.is_unlocked(i) else LOCKED_DEEP


## `light_up`: all are grey, then those that were won light up one after the other.
func _stars(parent: Node, n: int, px: int, light_up := false) -> void:
	var row := Kit.row(parent, 6)
	for i in 3:
		var star := Icon.new("star" if i < n and not light_up else "no_star", px)
		row.add_child(star)
		if light_up and i < n:
			var lit := Icon.new("star", px)
			star.add_child(lit)
			lit.set_anchors_preset(Control.PRESET_FULL_RECT)
			lit.pivot_offset = Vector2.ONE * px / 2.0
			lit.scale = Vector2.ZERO
			var tween := lit.create_tween()
			tween.tween_interval(FIRST_STAR + i * NEXT_STAR)
			tween.tween_property(lit, "scale", Vector2.ONE * 1.3, 0.16).set_ease(Tween.EASE_OUT)
			tween.tween_property(lit, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
