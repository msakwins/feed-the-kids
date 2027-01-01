extends RefCounted
## How a cook looks: a number for each choice made on the cook screen. Remembered
## with the options, and sent to friends.

const Palette = preload("res://src/art/palette.gd")

const HATS := ["toque", "cap", "scarf", "visor", "none", "beret", "boater", "straw", "beanie", "santa", "elf", "deer", "holly", "black_toque", "rain", "flat_cap", "headband", "fire_helmet", "space_helmet", "tricorn", "nightcap", "antennae", "chapka", "badge_cap"]  # new ones last: looks are saved as numbers
const FACES := ["", "round", "square", "freckles", "moustache", "plaster"]  # cook_face.gd
const HAIRS := ["short", "bob", "bun", "braids", "curls"]
const APRONS := ["waist", "bib"]
## "" = the jacket and its apron; the others are in cook_clothes.gd.
const OUTFITS := ["", "stripes", "dungarees", "chef", "raincoat", "cardigan", "sport", "santa", "elf", "jumper", "deer", "fireman", "astronaut", "pirate", "pyjamas", "bee", "lumberjack", "painter", "polo"]
const COLORS := [Color(0.95, 0.5, 0.48), Color(0.47, 0.67, 0.93), Color(0.5, 0.78, 0.55), Color(0.96, 0.75, 0.38), Color(0.36, 0.38, 0.46), Color(0.86, 0.78, 0.66)]
## What can be chosen -> how many there are.
const CHOICES := {"hat": 24, "hair": 5, "face": 6, "outfit": 19, "apron": 2, "color": 6, "hair_color": 5, "skin": 5}

## Only there with the Christmas decor.
## The hat that comes with an outfit: nobody has it before.
const COMES_WITH := {13: 3, 14: 4, 15: 5, 16: 6, 17: 11, 18: 12, 19: 13, 20: 14, 21: 15, 22: 16}
const CHRISTMAS := {"hat": [9, 10, 11, 12], "outfit": [7, 8, 9, 10]}

const NAMES := {
	"hat": ["Toque", "Calot", "Bandana", "Casquette", "Aucun", "Béret", "Canotier", "Chapeau de paille", "Bonnet", "Père Noël", "Lutin", "Renne", "Toque de Noël", "Toque noire", "Chapeau de pluie", "Casquette plate", "Bandeau", "Casque de pompier", "Casque d'astronaute", "Tricorne", "Bonnet de nuit", "Antennes", "Chapka", "Casquette blanche"],
	"hair": ["Court", "Carré", "Chignon", "Couettes", "Bouclé"],
	"face": ["Rien", "Lunettes rondes", "Lunettes carrées", "Taches de rousseur", "Moustache", "Pansement"],
	"outfit": ["Veste", "Marinière", "Salopette", "Veste noire", "Ciré", "Gilet", "Survêtement", "Père Noël", "Lutin", "Pull de Noël", "Renne", "Pompier", "Astronaute", "Pirate", "Pyjama", "Abeille", "Bûcheron", "Peintre", "Polo"],
	"apron": ["Court", "Long"],
}


## Someone who has not chosen yet: always the same for the same number.
static func of_number(n: int) -> Dictionary:
	return {"hat": n % 4, "hair": (n / 4 + n) % 5, "face": 0, "outfit": 0, "apron": n % 2, "color": n % 4, "hair_color": n % 5, "skin": n % 5}


## Only choices that exist, whatever a file or a friend's game says.
static func checked(look: Dictionary) -> Dictionary:
	var out := {}
	for what: String in CHOICES:
		var n = look.get(what, 0)
		out[what] = clampi(n, 0, CHOICES[what] - 1) if n is int else 0
	return out


static func outfit(look: Dictionary) -> String:
	return OUTFITS[look.get("outfit", 0)]


## The two jackets have one.
static func has_apron(look: Dictionary) -> bool:
	return outfit(look) in ["", "chef"]


static func color(look: Dictionary) -> Color:
	return COLORS[look.color]


static func skin(look: Dictionary) -> Color:
	return Palette.SKINS[look.skin]


static func hair(look: Dictionary) -> Color:
	return Palette.HAIR[look.hair_color]
