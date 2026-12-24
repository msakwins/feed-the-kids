extends RefCounted
## The sets of colours a kitchen can have. The code everywhere names a colour of
## the palette by its role (what is hot, what is cold, the cupboards…); a set
## says what that role looks like. materials.gd paints with it.

const Palette = preload("res://src/art/palette.gd")

## The first one is there until the player picks another.
const ALL := [
	{  # soleil
		Palette.TERRACOTTA: Color(0.88, 0.36, 0.22),
		Palette.SAGE: Color(0.9, 0.63, 0.14),
		Palette.MUSTARD: Color(0.9, 0.62, 0.15),
		Palette.COUNTER_BLUE: Color(0.26, 0.48, 0.72),
		Palette.CUPBOARD: Color(0.2, 0.41, 0.68),
		Palette.DEEP_BLUE: Color(0.2, 0.4, 0.67),
		Palette.CORAL: Color(0.88, 0.35, 0.24),
		Palette.WORKTOP: Color(0.74, 0.62, 0.48),
		Palette.CREAM: Color(0.85, 0.81, 0.74),
		Palette.KITCHEN_WALL: Color(0.52, 0.71, 0.82),
		Palette.HALL_WALL: Color(0.9, 0.74, 0.5),
		Palette.HALL_BAND: Color(0.27, 0.49, 0.71),
		Palette.HALL_FLOOR: Color(0.76, 0.58, 0.4),
		Palette.TRAY: Color(0.3, 0.56, 0.78),
		"floor": [Color(0.77, 0.72, 0.64), Color(0.42, 0.59, 0.72)], "wall": [Color(0.84, 0.8, 0.74), Color(0.54, 0.72, 0.83)],
	},
]
## The colours an appliance or a counter can be painted with, one by one.
const PAINTS := [
	Color(0.9, 0.66, 0.2),  # yellow
	Color(0.91, 0.55, 0.32),  # apricot
	Color(0.82, 0.34, 0.26),  # tomato
	Color(0.88, 0.58, 0.55),  # pink
	Color(0.87, 0.8, 0.67),  # cream
	Color(0.45, 0.69, 0.6),  # mint
	Color(0.5, 0.69, 0.82),  # light blue
	Color(0.26, 0.47, 0.71),  # blue
]
## What gets that paint on them.
const PAINTED := [Palette.TERRACOTTA, Palette.SAGE, Palette.MUSTARD, Palette.COUNTER_BLUE, Palette.CUPBOARD, Palette.DEEP_BLUE]
const NEAR := 0.004  # two colours this close are the same
const FAR := 0.62  # beyond, a tint is too close to white or black to tell its role

static var chosen := 0


## The colours of today's checkered tiles: "floor" or "wall".
static func tiles(what: String) -> Array:
	return ALL[chosen][what]


## What a colour of the palette looks like now. Its lighter and darker shades
## follow it; any other colour stays as it is.
static func now(color: Color) -> Color:
	var shade := _shade(color, ALL[chosen].keys())
	return color if shade.is_empty() else _shaded(ALL[chosen][shade[0]], shade, color.a)


## The same for something painted with `paint`.
static func painted(color: Color, paint: Color) -> Color:
	var shade := _shade(color, PAINTED)
	return now(color) if shade.is_empty() else _shaded(paint, shade, color.a)


static func takes_paint(color: Color) -> bool:
	return not _shade(color, PAINTED).is_empty()


static func _shaded(color: Color, shade: Array, alpha: float) -> Color:
	return Color(color.lerp(shade[1], shade[2]), alpha)


## Which of the `roles` this colour is a tint of: [role, white or black, how far], or [].
static func _shade(color: Color, roles: Array) -> Array:
	var best := NEAR
	var out := []
	for role in roles:
		if not role is Color:
			continue
		for end: Color in [Color.WHITE, Color.BLACK]:
			var way := _rgb(end) - _rgb(role)
			var t := clampf((_rgb(color) - _rgb(role)).dot(way) / way.length_squared(), 0.0, FAR)
			var off := (_rgb(role) + way * t).distance_to(_rgb(color))
			if off < best:
				best = off
				out = [role, end, t]
	return out


static func _rgb(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)
