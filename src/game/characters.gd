extends RefCounted
## What makes each kid different: what they ask for, their character, and
## what they must not eat. The host picks it when a kid comes in.

const Config = preload("res://src/game/config.gd")
const Menu = preload("res://src/game/menu.gd")

const HURRIED := "hurried"  # runs, and gives up sooner
const HUNGRY := "hungry"  # comes back for a second plate
const UNDECIDED := "undecided"  # asks for something else while in line
const CLUMSY := "clumsy"  # drops food by the table
const POLITE := "polite"  # patient, and leaves a tip
const PATIENCE := {HURRIED: 0.72, POLITE: 1.35}  # compared with the others
const PACE := {HURRIED: 1.45}
const ALLERGIC_TO := ["beans", "carrots", "mash", "broccoli", "peas", "carbonara", "dauphinois"]


## {"wants", "trait", "allergy", "choice", "bag"}: see kid.gd. `level` = which day.
static func pick(day: Dictionary, level: int) -> Dictionary:
	var kid := {"wants": Menu.pick(day), "trait": "", "allergy": "", "choice": [], "bag": day.picnic and randf() < Config.PICNIC_CHANCE}
	if level >= Config.FROM_DAY.allergies and randf() < Config.ALLERGY_CHANCE and _make_allergic(kid, day):
		return kid
	if level >= Config.FROM_DAY.traits and randf() < Config.TRAIT_CHANCE:
		var some := [HURRIED, POLITE]
		if not kid.bag:  # those are gone with it
			some.append(HUNGRY)
		if options(day, kid.wants[0]).size() > 1:
			some.append(UNDECIDED)
		if level >= Config.FROM_DAY.messes:
			some.append(CLUMSY)
		kid["trait"] = some.pick_random()
	return kid


## The foods a kid who has this main dish chooses between: the sides, or the main dishes when there are none.
static func options(day: Dictionary, main: String) -> Array:
	return day.mains if day.sides.is_empty() else Menu.sides_with(main, day)


## They take anything but one side: cooks choose the rest. Only on days with a choice.
static func _make_allergic(kid: Dictionary, day: Dictionary) -> bool:
	var some := options(day, kid.wants[0])
	var risky := some.filter(func(food): return food in ALLERGIC_TO)
	if day.sides.is_empty() or some.size() < 2 or risky.is_empty():
		return false
	kid.allergy = risky.pick_random()
	kid.choice = some
	kid.wants = kid.wants.filter(func(food): return not food in some)
	return true
