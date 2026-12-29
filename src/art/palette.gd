extends RefCounted
## The canteen's colours, by role, and which surface each one is made of.
## What the kitchen's own colours look like depends on the set chosen: see themes.gd.

# Rooms: mint kitchen, apricot dining hall.
const KITCHEN_WALL := Color(0.75, 0.81, 0.75)
const HALL_WALL := Color(0.93, 0.79, 0.64)
const HALL_BAND := Color(0.52, 0.7, 0.66)
const HALL_FLOOR := Color(0.79, 0.64, 0.49)
const CEILING := Color(0.87, 0.84, 0.8)
const CUPBOARD := Color(0.44, 0.58, 0.58)  # the counters cooks work on
const FRAME := Color(0.6, 0.5, 0.72)  # the legs of those counters; no colour of its own, see themes.gd
const WORKTOP := Color(0.62, 0.57, 0.52)
const KNOB := Color(0.45, 0.38, 0.36)
const COUNTER_BLUE := Color(0.53, 0.67, 0.7)  # counters, and what washes: sink, dishwasher
const WOOD := Color(0.86, 0.68, 0.48)
const OAK := Color(0.76, 0.56, 0.36)

# Machines and tools. They share one off-white, and each zone of the
# kitchen has one muted colour, all about as strong as each other.
const CREAM := Color(0.84, 0.8, 0.75)  # the body of the machines
const STEEL := Color(0.73, 0.7, 0.68)  # worktops and metal parts, on the warm side
const STEEL_DARK := Color(0.6, 0.54, 0.52)
const DARK := Color(0.33, 0.27, 0.31)
const BRICK := Color(0.76, 0.42, 0.34)
const TERRACOTTA := Color(0.78, 0.5, 0.41)  # what is hot: grill, fryer, oven, stove
const SAGE := Color(0.6, 0.71, 0.58)  # what is cold: fridges, freezer
const MUSTARD := Color(0.84, 0.66, 0.36)  # what prepares: peeler, fry cutter
const CORAL := Color(0.86, 0.52, 0.48)  # small things: the pot
const DEEP_BLUE := Color(0.33, 0.54, 0.57)  # the bin
const TRAY := Color(0.55, 0.7, 0.8)
const CHINA := Color(0.97, 0.97, 0.95)
const PAPER := Color(1.0, 0.95, 0.82)
const CARDBOARD := Color(0.85, 0.75, 0.55)
const JUTE := Color(0.72, 0.6, 0.4)
const BASKET := Color(0.75, 0.55, 0.32)
const BREAD := Color(0.92, 0.7, 0.4)

# Little touches of colour, used everywhere.
const RED := Color(0.9, 0.45, 0.4)
const YELLOW := Color(0.95, 0.77, 0.38)
const ORANGE := Color(0.95, 0.6, 0.36)
const GREEN := Color(0.55, 0.75, 0.52)
const BLUE := Color(0.45, 0.65, 0.9)

# People.
const SKINS := [Color(1.0, 0.85, 0.72), Color(0.79, 0.56, 0.42), Color(1.0, 0.88, 0.77), Color(0.93, 0.72, 0.56), Color(0.6, 0.42, 0.31)]
const HAIR := [Color(0.36, 0.24, 0.19), Color(0.95, 0.72, 0.3), Color(0.24, 0.2, 0.21), Color(0.82, 0.47, 0.22), Color(0.52, 0.34, 0.22)]
const DENIM := Color(0.36, 0.51, 0.74)
const COTTON := Color(0.98, 0.96, 0.91)
const INK := Color(0.14, 0.11, 0.16)

## Colour -> surface (see textures.gd). Everything else is lightly grained.
static var surfaces := {
	KITCHEN_WALL: "plaster", HALL_WALL: "plaster", HALL_BAND: "plaster", CEILING: "ceiling", HALL_FLOOR: "lino",
	COUNTER_BLUE: "enamel", SAGE: "enamel", TERRACOTTA: "enamel", MUSTARD: "enamel", CORAL: "enamel", DEEP_BLUE: "enamel", WOOD: "wood",
	CREAM: "enamel", STEEL: "steel", STEEL_DARK: "steel", CARDBOARD: "cardboard", JUTE: "jute", BASKET: "jute", BREAD: "bread",
	DENIM: "denim", COTTON: "fabric",
}
