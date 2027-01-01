extends RefCounted
## The keys, and which ones the player chose instead. They are physical keys, so
## the same places work on every keyboard: ZQSD here is WASD elsewhere.

const KEYS := {
	"move_forward": [KEY_W, KEY_UP],
	"move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"sprint": [KEY_SHIFT],
	"jump": [KEY_SPACE],
	"crouch": [KEY_CTRL],
	"interact": [KEY_E],
	"throw": [KEY_F],
	"restart": [KEY_R],
	"colors": [KEY_C],
	"reset_kitchen": [KEY_BACKSPACE],
	"inventory": [KEY_TAB, KEY_I],
	"shop": [KEY_B],
	"arrange": [KEY_T],
	"start": [KEY_ENTER, KEY_KP_ENTER],
}
## What the options let the player change, and how it is called there.
const CHANGEABLE := {
	"move_forward": "Avancer", "move_back": "Reculer", "move_left": "Aller à gauche", "move_right": "Aller à droite",
	"sprint": "Courir", "jump": "Sauter", "crouch": "S'accroupir", "interact": "Agir", "throw": "Lancer", "restart": "Tourner un meuble", "colors": "Changer les couleurs",
	"shop": "Boutique", "arrange": "Aménager la cuisine",
}
const RESERVED := [KEY_ESCAPE, KEY_TAB, KEY_I, KEY_ENTER, KEY_KP_ENTER, KEY_BACKSPACE, KEY_META]
const NAMES := {
	KEY_SHIFT: "Maj", KEY_SPACE: "Espace", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_TAB: "Tab", KEY_CAPSLOCK: "Verr. maj",
	KEY_UP: "Haut", KEY_DOWN: "Bas", KEY_LEFT: "Gauche", KEY_RIGHT: "Droite", KEY_DELETE: "Suppr", KEY_INSERT: "Inser",
	KEY_HOME: "Début", KEY_END: "Fin", KEY_PAGEUP: "Page haut", KEY_PAGEDOWN: "Page bas",
}
## Browsers (and checks without a screen) don't tell what is printed on a key: a French keyboard, then.
const FRENCH := {KEY_W: KEY_Z, KEY_Z: KEY_W, KEY_A: KEY_Q, KEY_Q: KEY_A, KEY_SEMICOLON: KEY_M, KEY_M: KEY_COMMA}

static var chosen := {}  # action -> its key, when it isn't the first one of KEYS


## `keys`: what the player chose, see `chosen`.
static func setup(keys := {}) -> void:
	chosen = keys
	for action: String in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		for key: Key in _keys_of(action):
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)


static func key_of(action: String) -> Key:
	return chosen.get(action, KEYS[action][0])


## Its key, and the arrows unless they now do something else.
static func _keys_of(action: String) -> Array:
	var taken := CHANGEABLE.keys().map(key_of)
	return [key_of(action)] + KEYS[action].slice(1).filter(func(key): return not key in taken)


## Two actions never share a key: the other one gets the old key in exchange.
static func change(action: String, key: Key) -> bool:
	if key in RESERVED or key == KEY_NONE:
		return false
	for other: String in CHANGEABLE:
		if other != action and key_of(other) == key:
			chosen[other] = key_of(action)
	chosen[action] = key
	setup(chosen)
	return true


## What is printed on the key.
static func name_of(action: String) -> String:
	var key := key_of(action)
	if NAMES.has(key):
		return NAMES[key]
	key = FRENCH.get(key, key) if OS.has_feature("web") or DisplayServer.get_name() == "headless" else DisplayServer.keyboard_get_label_from_physical(key)
	return OS.get_keycode_string(key).replace("Kp ", "Pavé ")


## The four keys to walk, as short as possible: "ZQSD".
static func walking_keys() -> String:
	var names := ["move_forward", "move_left", "move_back", "move_right"].map(name_of)
	return ("" if names.all(func(text): return text.length() == 1) else " ").join(names)


static func capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


static func has_mouse() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


static func free_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
