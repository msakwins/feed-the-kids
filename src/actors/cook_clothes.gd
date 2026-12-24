extends RefCounted
## The outfits of cooks, other than the jacket and apron. Each one is a cloth drawn flat (assets/clothes, the
## front in the middle), wrapped around the body, with what stands out of it: collars, buttons, fur, a belt.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Textures = preload("res://src/art/textures.gd")
const CookLook = preload("res://src/game/cook_look.gd")

const CREAM := Color(0.97, 0.94, 0.87)
const FUR := Color(1.0, 0.98, 0.94)
const GOLD := Color(0.95, 0.75, 0.33)
const FELT := Color(0.8, 0.25, 0.22)
const NAVY := Color(0.22, 0.31, 0.5)
const WOOD := Color(0.72, 0.5, 0.32)

## `legs`: trousers and their cloth. `cuff`: the end of the sleeves. `scarf`: whether they keep it.
const KINDS := {
	"stripes": {"sleeve": CREAM, "cuff": CREAM, "legs": NAVY, "cloth": "denim", "scarf": true, "rings": NAVY},
	"dungarees": {"sleeve": Color(0.95, 0.75, 0.3), "cuff": Color(0.89, 0.67, 0.22), "legs": Color(0.36, 0.52, 0.75), "cloth": "denim"},
	"chef": {"sleeve": Color(0.26, 0.27, 0.32), "cuff": Color(0.33, 0.34, 0.4), "legs": Color(0.4, 0.42, 0.5), "cloth": "gingham"},
	"raincoat": {"sleeve": Color(0.96, 0.75, 0.2), "cuff": Color(0.98, 0.81, 0.33), "legs": NAVY, "cloth": "denim"},
	"cardigan": {"sleeve": Color(0.31, 0.58, 0.41), "cuff": Color(0.25, 0.49, 0.34), "legs": Color(0.56, 0.43, 0.34), "cloth": "fabric", "weave": "knit"},
	"sport": {"sleeve": Color(0.24, 0.45, 0.78), "cuff": Color(0.15, 0.29, 0.54), "legs": Color(0.15, 0.29, 0.54), "cloth": "fabric", "side": CREAM},
	"santa": {"sleeve": Color(0.8, 0.23, 0.2), "cuff": FUR, "legs": Color(0.74, 0.21, 0.19), "cloth": "fabric", "fur": true},
	"elf": {"sleeve": Color(0.29, 0.6, 0.35), "cuff": FELT, "legs": FELT, "cloth": "fabric"},
	"jumper": {"sleeve": Color(0.76, 0.23, 0.21), "cuff": CREAM, "legs": NAVY, "cloth": "denim", "weave": "knit"},
	"deer": {"sleeve": Color(0.58, 0.4, 0.25), "cuff": Color(0.48, 0.32, 0.19), "legs": Color(0.53, 0.36, 0.22), "cloth": "fleece", "weave": "fleece"},
}

static var _cloths := {}


## What a cook wears, or {} = the jacket and its apron.
static func of(look: Dictionary) -> Dictionary:
	return KINDS.get(CookLook.outfit(look), {})


## The drawn cloth of an outfit, with the relief of its fabric.
static func cloth(kind: String) -> StandardMaterial3D:
	if not _cloths.has(kind):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/clothes/%s.png" % kind)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.roughness = 0.95
		if kind != "jumper":  # its stitches are drawn
			m.detail_enabled = true
			m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
			m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
			m.detail_albedo = Textures.surface("fabric")
			m.uv2_triplanar = true
			m.uv2_scale = Vector3.ONE * 5.0
		_cloths[kind] = m
	return _cloths[kind]


## The body wrapped in the cloth: `girth` gives its width at a height, `flat` how much thinner it is front to back.
static func wrap(parent: Node3D, kind: String, girth: Callable, flat: float) -> void:
	const LOW := 0.395
	const HIGH := 1.085
	const ROWS := 40
	const AROUND := 64
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var at := func(row: int, column: int) -> void:
		var y := lerpf(LOW, HIGH, row / float(ROWS))
		var turn := TAU * (column / float(AROUND) - 0.5)
		var wide: float = girth.call(clampf(y, 0.41, 1.075))
		if row == 0:
			wide -= 0.012
		elif row == ROWS:
			wide = 0.02
		st.set_uv(Vector2(column / float(AROUND), 1.0 - row / float(ROWS)))
		st.add_vertex(Vector3(-sin(turn) * wide, y, -cos(turn) * wide * flat))
	for row in ROWS:
		for column in AROUND:
			for c: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				at.call(row + c[0], column + c[1])
	st.generate_normals()
	var it := MeshInstance3D.new()
	it.mesh = Shapes.shared(st)
	it.material_override = cloth(kind)
	parent.add_child(it)
	Shapes.cylinder(parent, girth.call(0.41) - 0.014, 0.01, Vector3(0, 0.4, 0), KINDS[kind].sleeve.darkened(0.35)).scale.z = flat


## What stands out of the cloth. `body`: the cook, for its shape. `on`: the chest.
static func finish(body: Node3D, on: Node3D, kind: String) -> void:
	match kind:
		"stripes":
			for i in 3:
				_button(body, on, -0.62, 0.99 - i * 0.022, NAVY, 0.009)
		"dungarees":
			_tee_collar(on, Color(0.89, 0.67, 0.22))
			for side: float in [-1.0, 1.0]:
				_button(body, on, side * 0.545, 0.925, GOLD, 0.022, "enamel")
				_button(body, on, side * 1.42, 0.66, GOLD, 0.015, "enamel")
		"chef":
			_stand_collar(on, Color(0.3, 0.31, 0.37), GOLD)
			for y: float in [0.56, 0.67, 0.78, 0.89]:
				_button(body, on, -0.62, y, GOLD, 0.019, "enamel")
				_button(body, on, 0.16, y, GOLD, 0.019, "enamel")
		"raincoat":
			_hood(on, Color(0.96, 0.75, 0.2))
			for y: float in [0.5, 0.62, 0.74, 0.86, 0.965]:
				_button(body, on, 0.0, y, CREAM, 0.021)
		"cardigan":
			_shirt_collar(on)
			for y: float in [0.49, 0.56, 0.63]:
				_button(body, on, 0.0, y, WOOD, 0.021)
		"sport":
			_stand_collar(on, Color(0.15, 0.29, 0.54), CREAM)
			Shapes.rbox(on, Vector3(0.017, 0.045, 0.009), body._on_jacket(0.0, 0.95, 0.008), CREAM, 0.004, "smooth").rotation.x = 0.35
		"santa":
			_fur(body, on, 0.435, 0.048)
			_ring_of_fur(on, 0.145, 1.045, 0.046)
			_strip_of_fur(body, on)
			_belt(body, on, Color(0.2, 0.16, 0.18), 0.635)
		"elf":
			_petals(on, 9, Vector2(0.1, 1.07), Vector2(0.255, 0.955), FELT, GOLD)
			_petals(on, 11, Vector2(0.255, 0.445), Vector2(0.33, 0.33), FELT, GOLD)
			_belt(body, on, Color(0.43, 0.28, 0.2), 0.66)
			for y: float in [0.76, 0.85]:
				_button(body, on, 0.0, y, GOLD, 0.021, "enamel")
		"jumper":
			_roll(on, CREAM, 0.118, 1.07, 0.034, "knit")
			_roll(on, CREAM, 0.262, 0.425, 0.022, "knit")
		"deer":
			_roll(on, FELT, 0.135, 1.045, 0.036, "fabric")
			var bell := Shapes.pivot(on, Vector3(0, 0.985, -0.2))
			Shapes.sphere(bell, 0.04, 0.08, Vector3.ZERO, GOLD, "enamel")
			Shapes.rbox(bell, Vector3(0.05, 0.007, 0.01), Vector3(0, -0.012, -0.036), Color(0.45, 0.3, 0.16), 0.003)
			Shapes.sphere(on, 0.05, 0.1, body._on_jacket(PI, 0.5, 0.03), FUR, "fleece")


static func _button(body: Node3D, on: Node3D, turn: float, y: float, color: Color, r: float, surface := "smooth") -> void:
	var it := Shapes.pivot(on, body._on_jacket(turn, y, 0.002))
	it.rotation.y = -turn
	Shapes.sphere(it, 0.5, 1.0, Vector3.ZERO, color, surface).scale = Vector3(r * 2.0, r * 2.0, r * 0.9)
	Shapes.sphere(it, 0.5, 1.0, Vector3(0, 0, -r * 0.33), color.darkened(0.14), surface).scale = Vector3(r * 1.15, r * 1.15, r * 0.36)


static func _round(on: Node3D, line: Array, color: Color, surface := "fabric") -> void:
	Shapes.part(on, Shapes.lathe(PackedVector2Array(line), 48), Vector3.ZERO, color, surface).scale.z = 0.9


## A soft roll of cloth around the body.
static func _roll(on: Node3D, color: Color, r: float, y: float, thick: float, surface: String) -> void:
	var line := []
	for i in 13:
		var a := PI * 0.5 - TAU * i / 12.0
		line.append(Vector2(r + cos(a) * thick, y + sin(a) * thick * 1.15))
	_round(on, line, color, surface)


static func _tee_collar(on: Node3D, color: Color) -> void:
	_roll(on, color, 0.118, 1.062, 0.02, "fabric")


## Standing, with an edge of another colour.
static func _stand_collar(on: Node3D, color: Color, edge: Color) -> void:
	_round(on, [Vector2(0.115, 1.12), Vector2(0.135, 1.126), Vector2(0.148, 1.112), Vector2(0.158, 1.05), Vector2(0.165, 1.02), Vector2(0.14, 1.01)], color)
	_roll(on, edge, 0.139, 1.12, 0.0085, "smooth")


static func _shirt_collar(on: Node3D) -> void:
	_round(on, [Vector2(0.1, 1.11), Vector2(0.122, 1.115), Vector2(0.138, 1.095), Vector2(0.15, 1.05), Vector2(0.12, 1.03)], CREAM)
	for side: float in [-1.0, 1.0]:
		var outline := PackedVector2Array([Vector2(0.065, 0.045), Vector2(-0.045, 0.05), Vector2(-0.055, 0.01), Vector2(0.0, -0.062), Vector2(0.06, -0.01)])
		if side > 0.0:
			for i in outline.size():
				outline[i].x *= -1.0
			outline.reverse()
		var flap := Shapes.part(on, Shapes.slab("shirt_collar%d" % int(side), outline, 0.016, 0.006), Vector3(side * 0.066, 1.04, -0.158), CREAM, "fabric")
		flap.rotation = Vector3(0.62, -side * 0.42, 0)


## Lies on the back, open at the front.
static func _hood(on: Node3D, color: Color) -> void:
	_roll(on, color, 0.15, 1.045, 0.036, "fabric")
	var back := Shapes.sphere(on, 0.5, 1.0, Vector3(0, 1.0, 0.185), color, "fabric")
	back.scale = Vector3(0.33, 0.2, 0.13)
	back.rotation.x = 0.35
	var fold := Shapes.sphere(on, 0.5, 1.0, Vector3(0, 1.055, 0.185), color.darkened(0.16), "fabric")
	fold.scale = Vector3(0.23, 0.07, 0.1)
	for side: float in [-1.0, 1.0]:  # its two strings
		Shapes.rbox(on, Vector3(0.011, 0.1, 0.011), Vector3(side * 0.055, 0.975, -0.2), CREAM, 0.005).rotation = Vector3(0.45, 0, side * 0.12)
		Shapes.sphere(on, 0.012, 0.028, Vector3(side * 0.061, 0.925, -0.224), WOOD, "smooth")


## Thick and fluffy: a ring that swells and thins.
static func _ring_of_fur(on: Node3D, r: float, y: float, thick: float) -> void:
	var line := PackedVector2Array()
	for i in 13:
		var a := PI * 0.5 - TAU * i / 12.0
		line.append(Vector2(r + cos(a) * thick, sin(a) * thick))
	Shapes.part(on, Shapes.lathe(line, 96, 17, 0.022), Vector3(0, y, 0), FUR, "fleece").scale.z = 0.9


static func _fur(body: Node3D, on: Node3D, y: float, thick: float) -> void:
	_ring_of_fur(on, body._girth(y) - 0.006, y, thick)


## Down the front, from the neck to the hem.
static func _strip_of_fur(body: Node3D, on: Node3D) -> void:
	var rings := []
	for i in 15:
		var y := lerpf(0.45, 1.02, i / 14.0)
		var wide := 0.036 + 0.004 * sin(i * 2.4)
		rings.append([body._on_jacket(0.0, y, 0.0), Vector3(wide, 0, 0), Vector3(0, 0, -0.03)])
	Shapes.part(on, Shapes.loft("santa_strip", rings, 3, 16), Vector3.ZERO, FUR, "fleece")


static func _belt(body: Node3D, on: Node3D, color: Color, y: float) -> void:
	body._band(y - 0.034, y + 0.034, 0.017, color)
	var buckle := Shapes.pivot(on, body._on_jacket(0.0, y, 0.026))
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(buckle, Vector3(0.02, 0.1, 0.018), Vector3(side * 0.048, 0, 0), GOLD, 0.008, "enamel")
		Shapes.rbox(buckle, Vector3(0.116, 0.02, 0.018), Vector3(0, side * 0.04, 0), GOLD, 0.008, "enamel")
	Shapes.rbox(buckle, Vector3(0.05, 0.013, 0.02), Vector3(0.018, 0, -0.002), GOLD, 0.006, "enamel")


## Pointed pieces of felt all around, from an inner to an outer circle (radius, height), a bell at each tip.
static func _petals(on: Node3D, count: int, inner: Vector2, outer: Vector2, color: Color, bell: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	const ACROSS := 12
	const STEPS := 8
	var at := func(n: int, step: int, side: int, under: float) -> Vector3:
		var t := step / float(STEPS)
		var u := side / float(ACROSS) * 2.0 - 1.0  # -1 to 1 across a petal
		var long := 1.0 - 0.62 * pow(absf(u), 1.35)  # shorter between two points
		var line := inner.lerp(outer, t * long)
		var a := TAU * (n + 0.5 + u * 0.5) / count
		var up := (0.013 * sin(t * PI) + 0.012 * (1.0 - absf(u)) * t) - under
		return Vector3(sin(a) * (line.x + up * 0.6), line.y + up, -cos(a) * (line.x + up * 0.6) * 0.9)
	for n in count:
		for step in STEPS:
			for side in ACROSS:
				for c: Array in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
					st.add_vertex(at.call(n, step + c[0], side + c[1], 0.0))
				for c: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
					st.add_vertex(at.call(n, step + c[0], side + c[1], 0.013))
	st.generate_normals()
	Shapes.part(on, Shapes.shared(st), Vector3.ZERO, color, "fabric")
	for n in count:
		var a := TAU * (n + 0.5) / count
		Shapes.sphere(on, 0.015, 0.03, Vector3(sin(a) * outer.x, outer.y - 0.004, -cos(a) * outer.x * 0.9), bell, "enamel")
