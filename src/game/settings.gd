extends RefCounted
## What the player chose in the options, remembered on this computer.
## Volumes are kept by src/audio/sounds.gd.

const CookLook = preload("res://src/game/cook_look.gd")
const Controls = preload("res://src/game/controls.gd")
const Gifts = preload("res://src/game/gifts.gd")

const SAVE := "user://settings.cfg"

static var look_speed := 0.5  # 0 to 1
static var look_inverted := false
static var wide_view := 0.5  # 0 to 1
static var fullscreen := false
static var show_keys := true
static var christmas := false  # the decor. Until the player chooses, it is there in December
static var _chose_christmas := false
static var cook := {}  # how this player's cook looks, see cook_look.gd
static var wardrobe := []  # what this player won to wear, like ["hat", 5]: see gifts.gd


static func read() -> void:
	var file := ConfigFile.new()
	file.load(SAVE)
	look_speed = file.get_value("mouse", "speed", look_speed)
	look_inverted = file.get_value("mouse", "inverted", look_inverted)
	wide_view = file.get_value("screen", "wide_view", wide_view)
	fullscreen = file.get_value("screen", "fullscreen", fullscreen)
	show_keys = file.get_value("screen", "show_keys", show_keys)
	_chose_christmas = file.has_section_key("screen", "christmas")
	var today := Time.get_date_dict_from_system()
	christmas = file.get_value("screen", "christmas", today.month == Time.MONTH_DECEMBER or today.month == Time.MONTH_JANUARY and today.day <= 6)
	cook = CookLook.checked(file.get_value("cook", "look", CookLook.of_number(randi() % 60)))
	wardrobe = file.get_value("cook", "wardrobe", [])
	for what: String in Gifts.TO_WEAR:
		if Gifts.to_wear(what, cook[what]):  # chosen before clothes had to be won
			_keep([what, cook[what]])
	Controls.setup(file.get_value("keys", "chosen", {}))
	if fullscreen and not OS.has_feature("web"):  # a browser only allows it after a click
		show_fullscreen()


static func save() -> void:
	var file := ConfigFile.new()
	file.set_value("mouse", "speed", look_speed)
	file.set_value("mouse", "inverted", look_inverted)
	file.set_value("screen", "wide_view", wide_view)
	file.set_value("screen", "fullscreen", fullscreen)
	file.set_value("screen", "show_keys", show_keys)
	if _chose_christmas:
		file.set_value("screen", "christmas", christmas)
	file.set_value("cook", "look", cook)
	file.set_value("cook", "wardrobe", wardrobe)
	file.set_value("keys", "chosen", Controls.chosen)
	file.save(SAVE)


static func win(what: String, n: int) -> void:
	_keep([what, n])
	save()


static func _keep(clothes: Array) -> void:
	if not clothes in wardrobe:
		wardrobe.append(clothes)


static func can_wear(what: String, n: int) -> bool:
	return not Gifts.to_wear(what, n) or [what, n] in wardrobe


## What the days won in a save brought.
static func remember(progress: RefCounted) -> void:
	for gift: Array in Gifts.DAYS:
		if gift[0] in Gifts.TO_WEAR and Gifts.has(progress, gift):
			_keep(gift)


static func choose_christmas(on: bool) -> void:
	christmas = on
	_chose_christmas = true


static func show_fullscreen() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_MAXIMIZED)


## How much the view turns for a move of the mouse, up and down in y.
static func look_factor() -> Vector2:
	var speed := 0.0025 * pow(4.0, look_speed * 2.0 - 1.0)
	return Vector2(speed, -speed if look_inverted else speed)


## In degrees.
static func field_of_view() -> float:
	return lerpf(60.0, 90.0, wide_view)
