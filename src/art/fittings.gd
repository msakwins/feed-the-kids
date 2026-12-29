extends RefCounted
## The parts every kitchen machine is made of, each merged into one mesh: panelled doors, bar handles,
## knobs, worktops. Fronts face -z; `at` is a point on the surface.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")

const SEAM := Color(0.5, 0.42, 0.39)
const DOOR_FRAME := 0.055  # width of the raised frame around a door panel
const DOOR_DEEP := 0.036  # how far a door stands out

const COUNT_FONT = preload("res://assets/fonts/title.tres")
const COUNT_INK := Color(0.29, 0.18, 0.25)


## One thick panel with soft edges, in a dark joint.
static func door(parent: Node, at: Vector3, size: Vector2, color: Color) -> void:
	var whole := Shapes.pivot(parent)
	Shapes.rbox(whole, Vector3(size.x + 0.024, size.y + 0.024, 0.012), at, SEAM, 0.005)
	Shapes.rbox(whole, Vector3(size.x, size.y, DOOR_DEEP * 2.0), Vector3(at.x, at.y, at.z), color, 0.03, "enamel")
	Shapes.merge(whole)


## A thick round bar on two mounts.
static func handle(parent: Node, at: Vector3, length: float, upright: bool, color: Color, thick := 0.016) -> void:
	var n := Shapes.pivot(parent, at)
	if not upright:
		n.rotation.z = PI / 2.0
	thick *= 1.6
	var bar := CapsuleMesh.new()
	bar.radius = thick
	bar.height = length
	Shapes.part(n, bar, Vector3(0, 0, -0.056), color, "enamel")
	for side: float in [-1.0, 1.0]:
		var y := side * (length / 2.0 - 0.05)
		Shapes.cylinder(n, thick * 0.75, 0.056, Vector3(0, y, -0.028), color.darkened(0.12), "enamel").rotation.x = PI / 2.0
	Shapes.merge(n)


## A big round button with a pale mark. Returns the part that turns.
static func knob(parent: Node, at: Vector3) -> Node3D:
	var n := Shapes.pivot(parent, at)
	var body := Shapes.lathe(PackedVector2Array([Vector2(0, 0.05), Vector2(0.024, 0.05), Vector2(0.034, 0.046), Vector2(0.04, 0.036), Vector2(0.044, 0.014),
		Vector2(0.05, 0.008), Vector2(0.05, 0.0), Vector2(0, 0.0)]))
	Shapes.part(n, body, Vector3.ZERO, Palette.CREAM.lightened(0.35), "enamel").rotation.x = -PI / 2.0
	Shapes.rbox(n, Vector3(0.013, 0.036, 0.008), Vector3(0, 0.014, -0.05), Palette.DARK, 0.004)
	Shapes.merge(n)
	return n


## A thick top with soft edges. `size` is the machine's.
static func worktop(parent: Node, size: Vector2, y: float) -> void:
	Shapes.rbox(parent, Vector3(size.x + 0.04, 0.076, size.y + 0.04), Vector3(0, y - 0.005, 0), Palette.STEEL.lightened(0.28), 0.034, "steel")


## A few wide slots.
static func vent(parent: Node, at: Vector3, width: float, slots: int, color: Color) -> void:
	var whole := Shapes.pivot(parent)
	for i in mini(slots, 3):
		Shapes.rbox(whole, Vector3(width, 0.018, 0.014), at + Vector3(0, i * 0.036, 0), color.darkened(0.3), 0.0068, "enamel")
	Shapes.merge(whole)


## A small oval maker's plate, without a name.
static func badge(parent: Node, at: Vector3, color: Color) -> void:
	var whole := Shapes.pivot(parent)
	for look: Array in [[1.0, Palette.STEEL.lightened(0.35)], [0.78, color]]:
		var oval := Shapes.cylinder(whole, 0.04 * look[0], 0.012 + 0.004 * (1.0 - look[0]) * 5.0, at, look[1], "enamel")
		oval.rotation.x = PI / 2.0
		oval.scale.x = 2.0
	Shapes.merge(whole)


## A dial: a thick rim, a coloured arc and a needle.
static func gauge(parent: Node, at: Vector3, radius: float, color: Color, needle := 0.7) -> void:
	var n := Shapes.pivot(parent, at)
	n.scale = Vector3.ONE * radius * 1.25
	var rim := Shapes.lathe(PackedVector2Array([Vector2(0.74, 0.22), Vector2(0.8, 0.4), Vector2(0.92, 0.44), Vector2(1.03, 0.36), Vector2(1.08, 0.1), Vector2(1.08, 0.0)]))
	Shapes.part(n, rim, Vector3.ZERO, Palette.STEEL.lightened(0.25), "steel").rotation.x = -PI / 2.0
	Shapes.cylinder(n, 0.8, 0.2, Vector3(0, 0, -0.1), Palette.PAPER, "enamel").rotation.x = PI / 2.0
	var hand := Shapes.pivot(n, Vector3(0, 0, -0.25))
	hand.rotation.z = needle
	Shapes.rbox(hand, Vector3(0.15, 0.6, 0.06), Vector3(0, 0.2, 0), color, 0.03)
	Shapes.sphere(n, 0.17, 0.18, Vector3(0, 0, -0.26), Palette.DARK)
	Shapes.merge(n)


## A soft raised panel on both sides of a machine, from `low` to `high`.
static func side_panels(parent: Node, size: Vector3, low: float, high: float, color: Color) -> void:
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(parent, Vector3(0.036, high - low - 0.06, size.z - 0.2), Vector3(side * size.x / 2.0, (low + high) / 2.0, 0), color.lightened(0.08), 0.017, "enamel")


## A short thick foot standing on the floor at `at`.
static func foot(parent: Node, at: Vector3) -> void:
	Shapes.part(parent, Shapes.lathe(PackedVector2Array([Vector2(0, 0.1), Vector2(0.05, 0.1), Vector2(0.052, 0.03), Vector2(0.044, 0.008), Vector2(0.03, 0.0), Vector2(0, 0)]), 40), at, Palette.DARK, "enamel")


## A checked cloth folded over a bar; `at` is on top of the bar.
static func towel(parent: Node, at: Vector3, width: float, color: Color) -> void:
	var cloth := Shapes.pivot(parent, at)
	Shapes.rbox(cloth, Vector3(width, 0.022, 0.062), Vector3(0, 0.004, 0), color, 0.01, "fabric")
	for fold: Array in [[-0.028, 0.27], [0.026, 0.2]]:
		Shapes.rbox(cloth, Vector3(width, fold[1], 0.012), Vector3(0, -fold[1] / 2.0 + 0.008, fold[0]), color, 0.005, "fabric")
	for y: float in [-0.2, -0.225]:
		Shapes.rbox(cloth, Vector3(width + 0.002, 0.012, 0.004), Vector3(0, y, -0.034), Palette.TERRACOTTA, 0.001, "fabric")
	Shapes.merge(cloth)


## One of the game's icons, printed on a front.
static func picture(parent: Node, icon: String, at: Vector3, px: float) -> void:
	var sprite := Sprite3D.new()
	sprite.texture = load("res://assets/icons/%s.svg" % icon)
	sprite.pixel_size = px / sprite.texture.get_width()
	sprite.position = at
	sprite.rotation.y = PI
	sprite.double_sided = false  # or it shows through what is held
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	parent.add_child(sprite)


## A white card with a number on it, facing -z. Returns the number, on its card.
static func count_card(parent: Node, at: Vector3, card: Vector2) -> Label3D:
	var it := Shapes.pivot(parent, at)
	Shapes.rbox(it, Vector3(card.x, card.y, 0.01), Vector3.ZERO, Palette.CHINA, 0.005)
	var number := count_text(card.y)
	number.position.z = -0.0065
	it.add_child(number)
	return number


## `high`: of the card it is written on.
static func count_text(high: float) -> Label3D:
	var number := Label3D.new()
	number.font = COUNT_FONT
	number.font_size = 96
	number.outline_size = 0
	number.pixel_size = high * 0.0085
	number.modulate = COUNT_INK
	number.rotation.y = PI
	return number
