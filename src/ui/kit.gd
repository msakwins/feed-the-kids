extends RefCounted
## The look of every screen: cream cards, round corners, one ink colour.

const CREAM := Color(1.0, 0.965, 0.89)
const INK := Color(0.31, 0.19, 0.27)  # plum: every text on a pale card
const SOFT_INK := Color(0.52, 0.4, 0.44)
const PEN := Color(0.18, 0.34, 0.69)  # the blue ink of the titles
const GREEN := Color(0.36, 0.71, 0.46)
const RED := Color(0.89, 0.36, 0.35)
const ORANGE := Color(0.97, 0.6, 0.34)
const BLUE := Color(0.36, 0.59, 0.89)
const TRACK := Color(0.88, 0.81, 0.71)
const DIM := Color(0.13, 0.17, 0.36, 0.5)
const PALE := Color(0.95, 0.91, 0.82)  # behind a picture, or a group of settings
const CORAL := Color(0.94, 0.5, 0.42)
## Buttons: blue for what one comes for, cream for the others, red to erase.
const MAIN := Color(0.25, 0.55, 0.86)
const PLAIN := Color(0.95, 0.9, 0.81)

## From Monday to Friday.
const DAYS := [Color(0.94, 0.69, 0.31), Color(0.29, 0.67, 0.59), Color(0.94, 0.49, 0.42), Color(0.4, 0.58, 0.92), Color(0.65, 0.51, 0.86)]

const KeyStyle = preload("res://src/ui/key_style.gd")
const Icon = preload("res://src/ui/icon.gd")
const LOGO := preload("res://assets/pictures/title.png")
const LOGO_BOARD := preload("res://assets/pictures/title_board.png")
const TITLE_FONT := preload("res://assets/fonts/title.tres")


static func flat(color: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.corner_detail = 8 if radius < 30 else 28  # big rounds must not show their sides
	s.set_corner_radius_all(radius)
	return s


## A card with a soft shadow. `margin` = space inside, `border` = white edge.
static func card(parent: Node, color := CREAM, radius := 16, margin := Vector2(14, 6)) -> PanelContainer:
	var s := flat(color, radius)
	s.content_margin_left = margin.x
	s.content_margin_right = margin.x
	s.content_margin_top = margin.y
	s.content_margin_bottom = margin.y
	s.shadow_color = Color(0.25, 0.15, 0.12, 0.22)
	s.shadow_size = 5
	s.shadow_offset = Vector2(0, 3)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", s)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	return panel


## A card with a thick edge below, like a tile you could press: for the HUD.
static func chunky(parent: Node, color := CREAM, radius := 18, margin := Vector2(14, 6)) -> PanelContainer:
	var panel := card(parent, color, radius, margin)
	var s: StyleBoxFlat = panel.get_theme_stylebox("panel")
	s.border_width_bottom = 5
	s.border_color = color.darkened(0.16)
	s.content_margin_bottom = margin.y + 5
	return panel


static func label(parent: Node, text: String, px: int, color := INK, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l


## Big and chunky, for titles.
static func title(parent: Node, text: String, px: int, color := INK) -> Label:
	var l := label(parent, text, px, color)
	l.add_theme_font_override("font", TITLE_FONT)
	return l


## The title of a page: in blue ink.
static func screen_title(parent: Node, text: String, px: int) -> Label:
	return title(parent, text, px, PEN)


## A title written by hand, as French children learn it, in blue ink: assets/pictures/title_<what>.svg.
static func handwritten(parent: Node, what: String, height: float) -> TextureRect:
	var image := TextureRect.new()
	image.texture = load("res://assets/pictures/title_%s.svg" % what)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.modulate = PEN
	image.custom_minimum_size = Vector2(height * image.texture.get_width() / image.texture.get_height(), height)
	image.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	parent.add_child(image)
	return image


## The name of the game in chalk, on an empty board. Returns what has the chalk on it.
## FRENCH comes on top later (french_stamp.gd).
static func logo(parent: Node, width: float) -> TextureRect:
	var board := logo_layer(parent, LOGO_BOARD)
	board.custom_minimum_size = Vector2(width, width * LOGO.get_height() / LOGO.get_width())
	board.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var chalk := logo_layer(board, LOGO)
	chalk.set_anchors_preset(Control.PRESET_FULL_RECT)
	return chalk


## One of the pictures that lie on each other.
static func logo_layer(parent: Node, picture: Texture2D) -> TextureRect:
	var it := TextureRect.new()
	it.texture = picture
	it.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	it.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	it.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(it)
	return it


static func button(parent: Node, text: String, color: Color, action: Callable, width := 340.0, icon := "") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 60)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", TITLE_FONT)
	b.add_theme_font_size_override("font_size", 24 if text.length() < 26 else 18)
	var words := INK if color.get_luminance() > 0.6 else Color.WHITE
	for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, words)
	b.add_theme_color_override("font_disabled_color", Color(INK, 0.4))
	if icon != "":
		b.icon = load("res://assets/icons/%s.svg" % icon)
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 28)
		b.add_theme_constant_override("h_separation", 12)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if icon != "coin":  # the others are drawn in white
			for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color", "icon_focus_color"]:
				b.add_theme_color_override(state, words)
			b.add_theme_color_override("icon_disabled_color", Color(INK, 0.4))
	b.add_theme_stylebox_override("normal", KeyStyle.new(color))
	b.add_theme_stylebox_override("hover", KeyStyle.new(color.lightened(0.12)))
	b.add_theme_stylebox_override("pressed", KeyStyle.new(color.darkened(0.04), true))
	b.add_theme_stylebox_override("disabled", KeyStyle.new(PLAIN.darkened(0.03), false, 0.0))
	var focus := flat(color, KeyStyle.RADIUS)
	focus.draw_center = false
	focus.set_border_width_all(3)
	focus.border_color = color.darkened(0.3)  # for the keyboard: which button is chosen
	b.add_theme_stylebox_override("focus", focus)
	if action.is_valid():
		b.pressed.connect(action)
	b.mouse_entered.connect(_grow.bind(b, 1.035))
	b.mouse_exited.connect(_grow.bind(b, 1.0))
	parent.add_child(b)
	return b


## A button swells a little under the mouse.
static func _grow(b: Button, to: float) -> void:
	b.pivot_offset = b.size / 2.0
	b.create_tween().tween_property(b, "scale", Vector2.ONE * (to if not b.disabled else 1.0), 0.1)


## A place to type.
static func field(parent: Node, hint: String, width: float) -> LineEdit:
	var f := LineEdit.new()
	f.placeholder_text = hint
	f.custom_minimum_size = Vector2(width, 60)
	f.add_theme_font_size_override("font_size", 20)
	var box := flat(PALE.darkened(0.04), 18)
	box.content_margin_left = 14
	box.content_margin_right = 14
	for look: String in ["normal", "focus"]:
		f.add_theme_stylebox_override(look, box)
	for text_color: String in ["font_color", "caret_color"]:
		f.add_theme_color_override(text_color, INK)
	f.add_theme_color_override("font_placeholder_color", SOFT_INK)
	parent.add_child(f)
	return f


## A line to slide along, green up to a round grip.
static func slider(parent: Node, value: float, width: float) -> HSlider:
	var s := HSlider.new()
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(width, 32)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for part: Array in [["slider", TRACK], ["grabber_area", GREEN], ["grabber_area_highlight", GREEN]]:
		var line := flat(part[1], 6)
		line.content_margin_top = 6
		line.content_margin_bottom = 6
		s.add_theme_stylebox_override(part[0], line)
	var grip := _picture("grab", Vector2i(28, 28))
	for look: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		s.add_theme_icon_override(look, grip)
	parent.add_child(s)
	return s


## Yes or no.
static func switch(parent: Node, on: bool) -> CheckButton:
	var s := CheckButton.new()
	s.button_pressed = on
	s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for look: String in ["checked", "unchecked"]:
		s.add_theme_icon_override(look, _picture("switch_on" if look == "checked" else "switch_off", Vector2i(60, 34)))
	for look: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		s.add_theme_stylebox_override(look, StyleBoxEmpty.new())
	parent.add_child(s)
	return s


## A few words side by side, one of them chosen. `on_change` gets its number.
static func choice(parent: Node, names: Array, chosen: int, on_change: Callable) -> void:
	var words := row(inset(parent, TRACK.lightened(0.25), 20, Vector2(4, 4)), 2)
	var parts: Array[PanelContainer] = []
	var show := func(which: int) -> void:
		for i in parts.size():
			parts[i].get_theme_stylebox("panel").bg_color = CREAM.lightened(0.6) if i == which else Color.TRANSPARENT
			parts[i].get_child(0).add_theme_color_override("font_color", INK if i == which else SOFT_INK)
	for i in names.size():
		var part := inset(words, Color.TRANSPARENT, 16, Vector2(16, 3))
		title(part, names[i], 17)
		part.mouse_filter = Control.MOUSE_FILTER_STOP
		part.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		part.gui_input.connect(func(event: InputEvent):
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				show.call(i)
				on_change.call(i))
		parts.append(part)
	show.call(chosen)


## A card of a whole page, with its name on a coloured top; returns the column to fill.
static func named_card(parent: Node, text: String, color: Color, size: Vector2, head_high: float) -> VBoxContainer:
	var it := card(parent, CREAM.lightened(0.5), 24, Vector2.ZERO)
	it.custom_minimum_size = size
	var page := column(it, 16)
	page.alignment = BoxContainer.ALIGNMENT_BEGIN
	var head := inset(page, color, 24, Vector2.ZERO)
	head.custom_minimum_size = Vector2(size.x, head_high)
	var look: StyleBoxFlat = head.get_theme_stylebox("panel")
	look.corner_radius_bottom_left = 0
	look.corner_radius_bottom_right = 0
	on_color(title(head, text, 28))
	return page


## An icon at the size it is shown, for controls that don't resize theirs.
static func _picture(icon: String, size: Vector2i) -> ImageTexture:
	var image: Image = (load("res://assets/icons/%s.svg" % icon) as Texture2D).get_image()
	image.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(image)


## An icon drawn large, in the middle of `size`.
static func drawing(parent: Node, icon: String, size: Vector2) -> TextureRect:
	var image := TextureRect.new()
	image.texture = load("res://assets/icons/%s.svg" % icon)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.custom_minimum_size = size
	parent.add_child(image)
	return image


## A flat area inside a card.
static func inset(parent: Node, color := PALE, radius := 16, margin := Vector2(14, 10)) -> PanelContainer:
	var panel := card(parent, color, radius, margin)
	panel.get_theme_stylebox("panel").shadow_size = 0
	return panel


## White words on a colour.
static func on_color(l: Label) -> void:
	l.add_theme_color_override("font_color", Color.WHITE)


## A card framed in a colour, with a head: returns [the card, the column in its head, the column in its body].
static func headed(parent: Node, color: Color, width: float) -> Array:
	var panel := card(parent, CREAM, 28, Vector2(5, 5))
	panel.custom_minimum_size.x = width
	var frame: StyleBoxFlat = panel.get_theme_stylebox("panel")
	frame.border_color = color
	frame.set_border_width_all(5)
	frame.shadow_size += 5
	frame.border_width_bottom = 10
	frame.content_margin_bottom = 10
	var whole := column(panel, 0)
	whole.alignment = BoxContainer.ALIGNMENT_BEGIN
	var head := inset(whole, color, 20, Vector2(14, 8))
	head.size_flags_horizontal = Control.SIZE_FILL
	var look: StyleBoxFlat = head.get_theme_stylebox("panel")
	look.corner_radius_bottom_left = 0
	look.corner_radius_bottom_right = 0
	var body := inset(whole, Color.TRANSPARENT, 0, Vector2(12, 12))
	body.size_flags_horizontal = Control.SIZE_FILL
	return [panel, column(head, -2), column(body, 7)]


## One line of a card: an icon, some words, and maybe a number at the end.
static func line(parent: Node, icon: String, text: String, value := "", px := 17) -> void:
	var tag := inset(parent, Color(1, 1, 1, 0.75), 12, Vector2(10, 3))
	tag.size_flags_horizontal = Control.SIZE_FILL
	var inside := row(tag, 10)
	inside.add_child(Icon.new(icon, px * 1.7))
	var words := label(inside, text, px)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if value != "":
		title(inside, value, px + 4)


## A bar that fills up.
static func bar(parent: Node, size: Vector2) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = size
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_stylebox_override("background", flat(TRACK, int(size.y / 2.0)))
	b.add_theme_stylebox_override("fill", flat(GREEN, int(size.y / 2.0)))
	parent.add_child(b)
	return b


static func row(parent: Node, gap := 10) -> HBoxContainer:
	return _box(parent, HBoxContainer.new(), gap)


static func column(parent: Node, gap := 14) -> VBoxContainer:
	return _box(parent, VBoxContainer.new(), gap)


## A veil over the whole screen, with a column in the middle to fill.
static func overlay(parent: Node, color := DIM) -> VBoxContainer:
	var veil := ColorRect.new()
	veil.color = color
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(veil)
	return centered(veil, 20)


## A card in the middle of the screen, that pops up; returns the column to fill.
static func pop_up(parent: Node, size: Vector2) -> VBoxContainer:
	var it := chunky(overlay(parent), CREAM.lightened(0.5), 30, Vector2(28, 26))
	it.custom_minimum_size = size
	it.scale = Vector2.ZERO
	(func() -> void:  # once everything has its size
		it.pivot_offset = it.size / 2.0
		it.scale = Vector2.ONE * 0.8
		it.create_tween().tween_property(it, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)).call_deferred()
	return column(it, 22)


## One of assets/pictures.
static func photo(parent: Node, picture: String, size: Vector2) -> TextureRect:
	var image := TextureRect.new()
	image.texture = load("res://assets/pictures/%s.png" % picture)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.custom_minimum_size = size
	parent.add_child(image)
	return image


## A whole screen of its own, in front of the kitchen; returns the column to fill.
static func screen(parent: Node, gap := 16, with_stickers := true) -> VBoxContainer:
	var backdrop := preload("res://src/ui/backdrop.gd").new(with_stickers)
	parent.add_child(backdrop)
	return centered(backdrop, gap)


## A column in the middle of `parent`.
static func centered(parent: Control, gap: int) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(center)
	return column(center, gap)


static func _box(parent: Node, box: BoxContainer, gap: int) -> BoxContainer:
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", gap)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	return box
