extends Translation
## The game in English. Every text is written in French in the code; Godot asks for each one right before it is shown, so
## nothing else changes, and cooks who don't play in the same language can be in the same kitchen.
## A text made of several parts is cut at its signs, and its numbers are set aside.

const Words = preload("res://src/game/english_words.gd")

const LINKS := ["\n", " › ", " · ", " : ", ", ", " ou ", " x"]
const LINKS_IN_ENGLISH := {" : ": ": ", " ou ": " or "}

static var missing := {}  # for tests: what stays in French

var _known := {}  # what was already asked
var _all := {}
var _names := {}  # those that are written with a small letter inside a sentence
var _digits := RegEx.create_from_string("\\d+")
var _pack := RegEx.create_from_string("^(\\d+) (\\S+) (?:de |d')(.+)$")


func _init() -> void:
	locale = "en"
	for text: String in Words.ALL:
		_all[_digits.sub(text, "%d", true).to_lower()] = Words.ALL[text]  # inside a sentence, or in capitals
	for text: String in Words.ALL:
		var key := _low(_digits.sub(text, "%d", true))
		_all[key] = Words.ALL[text]
		if text.left(1) != key.left(1) and not Words.ALL[text].get_slice(" ", 0).trim_suffix("'s") in Words.PROPER:
			_names[key] = true


func _get_message(text: StringName, _context: StringName) -> StringName:
	if not _known.has(text):
		if _known.size() > 4000:
			_known.clear()
		var found := _english(str(text))
		if found == "":
			missing[str(text)] = true
		_known[text] = found if found != "" else str(text)
	return _known[text]


## "" = not known.
func _english(text: String) -> String:
	if text.to_lower() == text.to_upper() or text.length() < 2 or text == text.to_upper() and _digits.search(text) != null:  # no words
		return text
	if text.begins_with(" ") or text.ends_with(" "):
		var inside := _english(text.strip_edges())
		return "" if inside == "" else text.replace(text.strip_edges(), inside)
	if text.begins_with("E : "):
		var rest := _english(text.trim_prefix("E : "))
		return "" if rest == "" else "E : " + rest
	if text == text.to_upper() and text.length() > 3:
		return _english(text.to_lower()).to_upper()
	var found := _whole(text)
	if found != "":
		return found
	for link: String in LINKS:
		if text.contains(link):
			var parts := Array(text.split(link)).map(_english)
			return "" if "" in parts else LINKS_IN_ENGLISH.get(link, link).join(parts)
	for start: String in Words.STARTS:
		if text.to_lower().begins_with(start + " "):
			var rest := _english(text.substr(start.length() + 1))
			if rest != "":
				return _like(text, Words.STARTS[start] + " " + rest)
	return ""


func _whole(text: String) -> String:
	var numbers := _digits.search_all(text).map(func(it): return it.get_string())
	var key := _low(_digits.sub(text, "%d", true))
	if not _all.has(key):
		key = key.to_lower()
	if _all.has(key):
		var out: String = _all[key]
		for n: String in numbers:
			var at := out.find("%d")
			if at >= 0:
				out = out.substr(0, at) + n + out.substr(at + 2)
		if numbers == ["1"]:
			for many: String in Words.ONE:
				out = out.replace(many, Words.ONE[many])
		return _like(text, out.left(1).to_lower() + out.substr(1) if _names.has(key) else out)
	var pack := _pack.search(text)
	if pack != null:
		var unit := pack.get_string(2).trim_suffix("s")
		var good := _whole(pack.get_string(3))
		if Words.UNITS.has(unit) and good != "":
			return "%s %s of %s" % [pack.get_string(1), Words.UNITS[unit][0 if pack.get_string(1) == "1" else 1], good]
	return ""


static func _low(text: String) -> String:
	return text.left(1).to_lower() + text.substr(1)


## With a capital if the French has one.
static func _like(text: String, out: String) -> String:
	var first := text.left(1)
	return out.left(1).to_upper() + out.substr(1) if first != first.to_lower() else out
