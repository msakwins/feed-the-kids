extends RefCounted
## What makes each kid different: what they ask for, if they come back
## for a second plate, and what they must not eat. The host picks it when a kid comes in.

const Config = preload("res://src/game/config.gd")
const Menu = preload("res://src/game/menu.gd")

const ALLERGIC_TO := ["beans", "carrots", "mash", "broccoli", "peas", "carbonara", "dauphinois"]


## {"wants", "hungry", "allergy", "choice", "bag"}: see kid.gd. `level` = which day, `allergic`: how likely they are to be.
static func pick(day: Dictionary, level: int, allergic := Config.ALLERGY_CHANCE) -> Dictionary:
	var kid := {"wants": Menu.pick(day), "hungry": false, "allergy": "", "choice": [], "bag": day.picnic and randf() < Config.PICNIC_CHANCE}
	if level >= Config.FROM_DAY.allergies and randf() < allergic and _make_allergic(kid, day):
		return kid
	kid.hungry = level >= Config.FROM_DAY.seconds and not kid.bag and randf() < Config.SECONDS_CHANCE  # with a bag, they are gone
	return kid


## The foods a kid who has this main dish chooses between: the sides, or the main dishes when there are none.
static func options(day: Dictionary, main: String) -> Array:
	return day.mains if day.sides.is_empty() else Menu.sides_with(main, day)


## Can a kid who has this main dish be allergic to a side, and eat another?
static func has_choice(day: Dictionary, main: String) -> bool:
	var some := options(day, main)
	return not day.sides.is_empty() and some.size() > 1 and some.any(func(food): return food in ALLERGIC_TO)


## They take anything but one side: cooks choose the rest. Only on days with a choice.
static func _make_allergic(kid: Dictionary, day: Dictionary) -> bool:
	if not has_choice(day, kid.wants[0]):
		return false
	var some := options(day, kid.wants[0])
	var risky := some.filter(func(food): return food in ALLERGIC_TO)
	kid.allergy = risky.pick_random()
	kid.choice = some
	kid.wants = kid.wants.filter(func(food): return not food in some)
	return true
