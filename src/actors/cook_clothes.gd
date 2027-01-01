extends RefCounted
## The outfits of cooks, other than the jacket and apron. Each one is a cloth drawn flat (assets/clothes, the
## front in the middle), wrapped around the body, with what stands out of it: collars, buttons, fur, a belt.

const Fittings = preload("res://src/art/fittings.gd")
const Shapes = preload("res://src/art/shapes.gd")
const Textures = preload("res://src/art/textures.gd")
const CookLook = preload("res://src/game/cook_look.gd")

const CREAM := Color(0.97, 0.94, 0.87)
const FUR := Color(1.0, 0.98, 0.94)
const GOLD := Color(0.95, 0.75, 0.33)
const FELT := Color(0.8, 0.25, 0.22)
const NAVY := Color(0.22, 0.31, 0.5)
const WOOD := Color(0.72, 0.5, 0.32)
const YELLOW := Color(0.94, 0.77, 0.28)
const SUIT := Color(0.94, 0.91, 0.84)
const PIQUE := Color(0.87, 0.85, 0.79)
const DARK := Color(0.2, 0.18, 0.21)

## `legs`: trousers and their cloth. `cuff`: the end of the sleeves. `scarf`: whether they keep it.
const KINDS := {
	"stripes": {"sleeve": CREAM, "cuff": CREAM, "legs": NAVY, "cloth": "denim", "scarf": true, "rings": NAVY, "shoes": "rope", "turned_up": Color(0.36, 0.46, 0.66), "flare": 0.012},
	"dungarees": {"sleeve": Color(0.95, 0.75, 0.3), "cuff": Color(0.89, 0.67, 0.22), "legs": Color(0.36, 0.52, 0.75), "cloth": "denim", "shoes": "sneakers", "turned_up": Color(0.6, 0.72, 0.87), "flare": 0.02},
	"chef": {"sleeve": Color(0.26, 0.27, 0.32), "cuff": Color(0.33, 0.34, 0.4), "legs": Color(0.4, 0.42, 0.5), "cloth": "gingham", "shoes": "black", "apron": true, "flare": 0.012},
	"raincoat": {"sleeve": Color(0.96, 0.75, 0.2), "cuff": Color(0.98, 0.81, 0.33), "legs": NAVY, "cloth": "denim", "shoes": "boots", "flare": 0.055},
	"cardigan": {"sleeve": Color(0.31, 0.58, 0.41), "cuff": Color(0.25, 0.49, 0.34), "legs": Color(0.56, 0.43, 0.34), "cloth": "fabric", "weave": "knit", "shoes": "loafers", "turned_up": Color(0.66, 0.53, 0.42), "flare": 0.012},
	"sport": {"sleeve": Color(0.24, 0.45, 0.78), "cuff": Color(0.15, 0.29, 0.54), "legs": Color(0.15, 0.29, 0.54), "cloth": "fabric", "side": CREAM, "shoes": "sneakers", "flare": 0.0},
	"santa": {"sleeve": Color(0.8, 0.23, 0.2), "cuff": FUR, "legs": Color(0.74, 0.21, 0.19), "cloth": "fabric", "fur": true, "shoes": "black_boots", "flare": 0.03},
	"elf": {"sleeve": Color(0.29, 0.6, 0.35), "cuff": FELT, "legs": FELT, "cloth": "fabric", "shoes": "elf"},
	"jumper": {"sleeve": Color(0.76, 0.23, 0.21), "cuff": CREAM, "legs": NAVY, "cloth": "denim", "weave": "knit", "shoes": "loafers", "turned_up": Color(0.36, 0.46, 0.66)},
	"deer": {"sleeve": Color(0.58, 0.4, 0.25), "cuff": Color(0.48, 0.32, 0.19), "legs": Color(0.53, 0.36, 0.22), "cloth": "fleece", "weave": "fleece", "shoes": "hooves"},
	"fireman": {"sleeve": Color(0.23, 0.27, 0.4), "cuff": YELLOW, "legs": Color(0.21, 0.24, 0.36), "cloth": "denim", "rings": YELLOW, "one_ring": true, "shoes": "fire_boots", "flare": 0.035},
	"astronaut": {"sleeve": SUIT, "cuff": Color(0.36, 0.56, 0.81), "legs": SUIT, "cloth": "fabric", "rings": Color(0.93, 0.54, 0.31), "one_ring": true, "shoes": "moon_boots", "flare": 0.0},
	"pirate": {"sleeve": CREAM, "cuff": Color(0.9, 0.86, 0.76), "legs": Color(0.3, 0.27, 0.36), "cloth": "denim", "shoes": "pirate_boots", "flare": 0.03},
	"pyjamas": {"sleeve": Color(0.56, 0.7, 0.87), "cuff": CREAM, "legs": Color(0.56, 0.7, 0.87), "cloth": "fabric", "shoes": "bunnies", "flare": 0.02},
	"bee": {"sleeve": Color(0.29, 0.21, 0.22), "cuff": Color(0.95, 0.75, 0.24), "legs": Color(0.29, 0.21, 0.22), "cloth": "fleece", "weave": "fleece", "shoes": "bee_shoes", "flare": -0.02},
	"lumberjack": {"sleeve": Color(0.86, 0.36, 0.32), "cuff": Color(0.55, 0.19, 0.19), "legs": NAVY, "cloth": "denim", "weave": "gingham", "shoes": "hiking", "turned_up": Color(0.36, 0.46, 0.66), "flare": 0.0},
	"polo": {"sleeve": PIQUE, "cuff": Color(0.2, 0.43, 0.32), "legs": Color(0.83, 0.72, 0.53), "cloth": "fabric", "shoes": "sneakers", "turned_up": Color(0.9, 0.81, 0.64), "flare": 0.008},
	"painter": {"sleeve": Color(0.56, 0.66, 0.77), "cuff": Color(0.47, 0.57, 0.69), "legs": Color(0.45, 0.36, 0.33), "cloth": "fabric", "scarf": true, "shoes": "rope", "turned_up": Color(0.57, 0.47, 0.42), "flare": 0.06},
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
	_finish_more(body, on, kind)
	match kind:
		"stripes":
			_roll(on, CREAM, 0.125, 1.06, 0.022, "fabric")
			body._hem(NAVY, "knit", 0.017)
			for i in 3:
				body._round_button(-0.72, 0.985 - i * 0.034, GOLD, 0.0115, "enamel", 0.002)
		"dungarees":
			_tee_collar(on, Color(0.89, 0.67, 0.22))
			var denim := Color(0.36, 0.52, 0.75)
			body._hem(denim, "denim")
			body._patch(0.7, 0.935, 0.68, 0.016, denim, 0.0, "denim")
			body._band(0.7, 0.742, 0.02, denim.darkened(0.08))
			body._patch(0.775, 0.89, 0.34, 0.027, denim.lightened(0.14), 0.0, "denim")
			body._patch(0.868, 0.894, 0.35, 0.033, denim.lightened(0.05), 0.0, "denim")
			for side: float in [-1.0, 1.0]:
				body._line_down(side * 0.52, 0.94, 1.058, 0.014, denim.darkened(0.06), 0.021, side * 1.05)
				body._round_button(side * 0.54, 0.918, GOLD, 0.025, "enamel", 0.027)
				body._pocket(side * 0.95, 0.5, 0.64, 0.3, denim.lightened(0.1), denim.lightened(0.02))
			var spoon := Shapes.pivot(on, body._on_jacket(-0.16, 0.9, 0.03))  # in the pocket
			spoon.rotation = Vector3(-0.1, 0.16, 0.12)
			Shapes.rod(spoon, Vector3(0, -0.05, 0), Vector3(0, 0.05, 0), 0.009, WOOD, "wood")
			Shapes.sphere(spoon, 0.5, 1.0, Vector3(0, 0.07, 0), WOOD, "wood").scale = Vector3(0.05, 0.066, 0.02)
		"chef":
			_stand_collar(on, Color(0.3, 0.31, 0.37), GOLD)
			body._hem(Color(0.26, 0.27, 0.32))
			body._patch(0.42, 1.03, 0.66, 0.009, Color(0.3, 0.31, 0.37), -0.06)
			body._line_down(0.6, 1.035, 0.42, 0.0085, GOLD)
			for y: float in [0.805, 0.88, 0.955]:
				for turn: float in [-0.3, 0.3]:
					body._round_button(turn, y, GOLD, 0.02, "enamel")
		"raincoat":
			var oilskin := Color(0.96, 0.75, 0.2)
			_hood(on, oilskin)
			body._hem(oilskin.darkened(0.04), "fabric", 0.016)
			body._patch(0.41, 1.02, 0.24, 0.011, Color(0.98, 0.8, 0.3))
			for y: float in [0.5, 0.635, 0.77, 0.905]:  # toggles
				for side: float in [-1.0, 1.0]:
					Shapes.sphere(on, 0.5, 1.0, body._on_jacket(side * 0.1, y, 0.014), CREAM, "fabric").scale = Vector3(0.07, 0.011, 0.012)
				var toggle := Shapes.pivot(on, body._on_jacket(0.0, y, 0.026))
				Shapes.sphere(toggle, 0.5, 1.0, Vector3.ZERO, WOOD, "wood").scale = Vector3(0.066, 0.026, 0.026)
			for side: float in [-1.0, 1.0]:
				body._pocket(side * 0.82, 0.48, 0.625, 0.32, oilskin.lightened(0.08), oilskin.darkened(0.05))
		"cardigan":
			_shirt_collar(on)
			var wool := Color(0.25, 0.49, 0.34)
			body._hem(wool, "knit", 0.024)
			for side: float in [-1.0, 1.0]:  # its thick edge, from the neck to the first button
				body._line_down(side * 1.25, 1.05, 0.69, 0.008, wool, 0.026, side * 0.02)
				body._pocket(side * 0.8, 0.5, 0.63, 0.31, Color(0.35, 0.62, 0.45), wool)
			body._line_down(0.0, 0.7, 0.43, 0.006, wool, 0.027)
			for y: float in [0.49, 0.565, 0.64]:
				body._round_button(0.0, y, WOOD, 0.021, "wood", 0.032)
		"sport":
			_stand_collar(on, Color(0.15, 0.29, 0.54), CREAM)
			body._hem(Color(0.15, 0.29, 0.54), "knit", 0.022)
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


static func _finish_more(body: Node3D, on: Node3D, kind: String) -> void:
	match kind:
		"fireman":
			var coat := Color(0.21, 0.25, 0.37)
			_round(on, [Vector2(0.12, 1.135), Vector2(0.15, 1.142), Vector2(0.168, 1.125), Vector2(0.176, 1.06), Vector2(0.18, 1.02), Vector2(0.14, 1.01)], coat.lightened(0.06))
			_roll(on, YELLOW, 0.158, 1.13, 0.01, "fabric")
			body._hem(coat, "fabric", 0.016)
			for y: float in [0.6, 0.7, 0.9]:  # hooks
				Shapes.rbox(on, Vector3(0.07, 0.03, 0.014), body._on_jacket(0.0, y, 0.012), DARK, 0.007, "smooth")
				Shapes.rbox(on, Vector3(0.03, 0.045, 0.016), body._on_jacket(0.0, y, 0.018), GOLD, 0.007, "enamel")
			for side: float in [-1.0, 1.0]:
				body._pocket(side * 0.85, 0.55, 0.72, 0.31, Color(0.27, 0.32, 0.46), coat.lightened(0.05))
			var lamp := Shapes.pivot(on, body._on_jacket(-0.62, 0.9, 0.03))
			Shapes.rod(lamp, Vector3(0, -0.04, 0), Vector3(0, 0.035, 0), 0.019, Color(0.85, 0.33, 0.28))
			Shapes.sphere(lamp, 0.024, 0.036, Vector3(0, 0.045, 0), CREAM)
		"astronaut":
			var blue := Color(0.36, 0.56, 0.81)
			_roll(on, SUIT.darkened(0.06), 0.15, 1.045, 0.034, "smooth")
			_roll(on, blue, 0.155, 1.075, 0.02, "smooth")
			body._hem(SUIT, "fabric", 0.02)
			var box := Shapes.pivot(on, body._on_jacket(0.0, 0.81, 0.012))
			box.rotation.x = 0.22
			Shapes.rbox(box, Vector3(0.2, 0.13, 0.05), Vector3.ZERO, SUIT.lightened(0.3), 0.02, "smooth")
			Shapes.rbox(box, Vector3(0.076, 0.046, 0.012), Vector3(0.042, 0.02, -0.025), Color(0.2, 0.3, 0.45), 0.006, "smooth")
			for i in 3:
				Shapes.sphere(box, 0.013, 0.02, Vector3(-0.062 + i * 0.03, -0.034, -0.026), [Color(0.89, 0.38, 0.33), YELLOW, Color(0.45, 0.7, 0.45)][i], "enamel")
			Shapes.rbox(box, Vector3(0.05, 0.012, 0.012), Vector3(-0.05, 0.03, -0.024), Color(0.93, 0.54, 0.31), 0.005, "smooth")
			var pack := Shapes.pivot(on, body._on_jacket(PI, 0.8, 0.05))
			pack.rotation.x = -0.12
			Shapes.rbox(pack, Vector3(0.27, 0.34, 0.12), Vector3.ZERO, SUIT.lightened(0.25), 0.045, "smooth")
			Shapes.rbox(pack, Vector3(0.17, 0.05, 0.02), Vector3(0, 0.08, 0.058), blue, 0.01, "smooth")
			Shapes.rbox(pack, Vector3(0.17, 0.02, 0.02), Vector3(0, -0.02, 0.058), Color(0.93, 0.54, 0.31), 0.008, "smooth")
		"pirate":
			var plum := Color(0.36, 0.25, 0.33)
			_roll(on, CREAM, 0.125, 1.065, 0.026, "fabric")
			body._hem(plum, "fabric", 0.016)
			for side: float in [-1.0, 1.0]:
				for y: float in [0.52, 0.79, 0.86]:
					body._round_button(side * (0.52 if y < 0.8 else 0.6), y, GOLD, 0.018, "enamel", 0.006)
			var red := Color(0.8, 0.28, 0.25)
			for i in 3:  # a folded sash, knotted on the side
				body._band(0.6 + i * 0.034, 0.65 + i * 0.034, 0.026 - i * 0.003, red.darkened(0.06 * (i % 2)))
			var knot := Shapes.pivot(on, body._on_jacket(0.85, 0.66, 0.04))
			knot.rotation.y = -0.85
			Shapes.sphere(knot, 0.5, 1.0, Vector3.ZERO, red.darkened(0.08), "fabric").scale = Vector3(0.075, 0.075, 0.05)
			for side: float in [-1.0, 1.0]:
				var end := Shapes.sphere(knot, 0.5, 1.0, Vector3(side * 0.026, -0.1, -0.002), red, "fabric")
				end.scale = Vector3(0.056, 0.2, 0.026)
				end.rotation.z = side * 0.16
		"pyjamas":
			_shirt_collar(on)
			body._hem(CREAM, "fabric", 0.012)
			for y: float in [0.52, 0.64, 0.76, 0.88]:
				body._round_button(0.0, y, CREAM, 0.02, "smooth", 0.005)
			body._patch(0.8, 0.93, 0.27, 0.011, Color(0.65, 0.77, 0.91), -0.62)
			body._patch(0.915, 0.935, 0.275, 0.015, CREAM, -0.62)
		"bee":
			_ring_of_fur(on, 0.14, 1.045, 0.044)
			Shapes.part(on, Shapes.lathe(PackedVector2Array([Vector2(0, 0.075), Vector2(0.012, 0.06), Vector2(0.03, 0.02), Vector2(0.036, -0.01), Vector2(0, -0.012)]), 24), body._on_jacket(PI, 0.52, -0.006), DARK, "smooth").rotation.x = 1.75
			for side: float in [-1.0, 1.0]:
				for low: bool in [false, true]:
					var wing := Shapes.sphere(on, 0.5, 1.0, Vector3(side * (0.13 if low else 0.17), 0.76 if low else 0.92, 0.265 if low else 0.24), Color(0.9, 0.94, 0.95), "smooth")
					wing.scale = Vector3(0.17, 0.24, 0.022) if low else Vector3(0.21, 0.34, 0.024)
					wing.rotation = Vector3(0.12, side * 0.35, side * (0.95 if low else -0.75))
		"lumberjack":
			var down := Color(0.43, 0.51, 0.38)
			_shirt_collar(on, Color(0.77, 0.28, 0.25), "gingham", 1.0)
			for i in 7:  # padded, in rolls
				var y := 0.43 + i * 0.076
				for side: float in [-1.0, 1.0]:
					_quilt(body, on, side, y, down.darkened(0.04) if i == 0 else down.lightened(0.03 * (i % 2)))
			_vest_front(body, on, down)
		"polo":
			var green := Color(0.2, 0.43, 0.32)
			_polo_collar(body, on, green)
			body._hem(PIQUE, "knit", 0.014)
			body._patch(0.83, 1.0, 0.13, 0.008, PIQUE.darkened(0.03))
			for y: float in [0.875, 0.935]:
				body._round_button(0.0, y, green, 0.0125, "smooth", 0.01)
			var sewn := Shapes.pivot(on, body._on_jacket(-0.44, 0.88, 0.012))
			sewn.rotation = Vector3(-atan2(body._girth(0.83) - body._girth(0.93), 0.1), PI + 0.44, 0)  # along the chest
			badge(sewn, 0.115)
		"painter":
			body._hem(Color(0.5, 0.6, 0.72), "fabric", 0.015)
			var smock := Color(0.63, 0.73, 0.83)
			body._pocket(0.6, 0.5, 0.67, 0.36, smock, Color(0.5, 0.6, 0.72))
			body._pocket(-0.6, 0.5, 0.67, 0.36, smock, Color(0.5, 0.6, 0.72))
			for i in 3:  # brushes in a pocket
				var brush := Shapes.pivot(on, body._on_jacket(-0.72 + i * 0.13, 0.68, 0.022))
				brush.rotation = Vector3(0.06, 0, [0.16, -0.04, -0.2][i])
				Shapes.rod(brush, Vector3(0, -0.05, 0), Vector3(0, 0.06, 0), 0.008, WOOD.lightened(0.1), "wood")
				Shapes.rod(brush, Vector3(0, 0.055, 0), Vector3(0, 0.08, 0), 0.011, GOLD, "enamel")
				Shapes.sphere(brush, 0.014, 0.05, Vector3(0, 0.098, 0), [Color(0.89, 0.38, 0.31), Color(0.31, 0.47, 0.72), YELLOW][i], "fabric")


## The badge of the polo and of its cap: a little gecko, embroidered. It faces +z.
static func badge(to: Node3D, big: float) -> void:
	var it := Shapes.pivot(to)
	it.rotation.y = PI
	Fittings.picture(it, "badge_gecko", Vector3.ZERO, big)


## How far from the middle a sleeveless jacket opens: straight, then apart at the neck.
static func _opening(y: float) -> float:
	return 0.33 + 0.03 * clampf((y - 0.43) / 0.4, 0.0, 1.0) + 0.5 * pow(clampf((y - 0.83) / 0.2, 0.0, 1.0), 1.5)


## Its two straight edges, with flat snaps.
static func _vest_front(body: Node3D, on: Node3D, color: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var rings := []
		for i in 19:
			var y := lerpf(0.392, 0.995, i / 18.0)
			var turn := side * (_opening(y) + 0.035)
			var out := Vector3(sin(turn), 0, -cos(turn))
			var end := sqrt(clampf(minf(i, 18 - i) / 1.5, 0.0, 1.0)) * 0.9 + 0.1
			var wide := Vector3(cos(turn), 0, sin(turn)) * 0.027 * end
			rings.append([body._on_jacket(turn, y, 0.013), wide, out * 0.013 * end])
		Shapes.part(on, Shapes.loft("vest_edge%s" % side, rings, 2, 14), Vector3.ZERO, color.darkened(0.13), "fabric")
		var lining := []  # no shirt between the rolls
		for i in 19:
			var y := lerpf(0.4, 0.985, i / 18.0)
			var turn := side * (_opening(y) + 0.15)
			lining.append([body._on_jacket(turn, y, 0.001), Vector3(cos(turn), 0, sin(turn)) * 0.036, Vector3(sin(turn), 0, -cos(turn)) * 0.006])
		Shapes.part(on, Shapes.loft("vest_lining%s" % side, lining, 2, 14), Vector3.ZERO, color.darkened(0.1), "fabric")
		for y: float in [0.47, 0.585, 0.7, 0.815]:
			var turn := side * (_opening(y) + 0.035)
			var snap := Shapes.pivot(on, body._on_jacket(turn, y, 0.0255))
			snap.rotation = Vector3(0, -turn, 0)
			Shapes.sphere(snap, 0.5, 1.0, Vector3.ZERO, color.darkened(0.32), "smooth").scale = Vector3(0.017, 0.017, 0.005)


## One padded roll of a sleeveless jacket, open in front.
static func _quilt(body: Node3D, on: Node3D, side: float, y: float, color: Color) -> void:
	var from := _opening(y) - 0.01
	var rings := []
	for i in 17:
		var t := i / 16.0
		var turn := side * lerpf(from, PI + 0.02, t)
		var out := Vector3(sin(turn), 0, -cos(turn))
		var full := sqrt(sin(PI * clampf(t * 0.94 + 0.06, 0.0, 1.0) * 0.5)) if t < 0.5 else 1.0
		var high: Vector3 = (body._on_jacket(turn, y + 0.042, 0.004) - body._on_jacket(turn, y - 0.042, 0.004)) / 2.0  # it follows the shoulders
		rings.append([body._on_jacket(turn, y, 0.004), high * (0.55 + 0.45 * full), high.cross(out).cross(high).normalized() * 0.017 * full])
	Shapes.part(on, Shapes.loft("quilt%s" % [[side, y]], rings, 2, 14), Vector3.ZERO, color, "fabric")


static func _button(body: Node3D, on: Node3D, turn: float, y: float, color: Color, r: float, surface := "smooth") -> void:
	var it := Shapes.pivot(on, body._on_jacket(turn, y, 0.002))
	it.rotation.y = -turn
	Shapes.sphere(it, 0.5, 1.0, Vector3.ZERO, color, surface).scale = Vector3(r * 2.0, r * 2.0, r * 0.9)
	Shapes.sphere(it, 0.5, 1.0, Vector3(0, 0, -r * 0.33), color.darkened(0.14), surface).scale = Vector3(r * 1.15, r * 1.15, r * 0.36)


static func _round(on: Node3D, line: Array, color: Color, surface := "fabric") -> void:
	Shapes.part(on, Shapes.lathe(PackedVector2Array(line), 48), Vector3.ZERO, color, surface).scale.z = 0.9


## A soft roll of cloth around the body.
static func _roll(on: Node3D, color: Color, r: float, y: float, thick: float, surface: String, flat := 0.9) -> void:
	var line := []
	for i in 13:
		var a := PI * 0.5 - TAU * i / 12.0
		line.append(Vector2(r + cos(a) * thick, y + sin(a) * thick * 1.15))
	Shapes.part(on, Shapes.lathe(PackedVector2Array(line), 48), Vector3.ZERO, color, surface).scale.z = flat


static func _tee_collar(on: Node3D, color: Color) -> void:
	_roll(on, color, 0.118, 1.062, 0.02, "fabric")


## Standing, with an edge of another colour.
static func _stand_collar(on: Node3D, color: Color, edge: Color) -> void:
	_round(on, [Vector2(0.115, 1.12), Vector2(0.135, 1.126), Vector2(0.148, 1.112), Vector2(0.158, 1.05), Vector2(0.165, 1.02), Vector2(0.14, 1.01)], color)
	_roll(on, edge, 0.139, 1.12, 0.0085, "smooth")


## `open`: its two points are apart.
static func _shirt_collar(on: Node3D, color := CREAM, surface := "fabric", open := 0.0) -> void:
	_round(on, [Vector2(0.1, 1.11), Vector2(0.122, 1.115), Vector2(0.138, 1.095), Vector2(0.15, 1.05), Vector2(0.12, 1.03)], color, surface)
	for side: float in [-1.0, 1.0]:
		var outline := PackedVector2Array([Vector2(0.065, 0.045), Vector2(-0.045, 0.05), Vector2(-0.055, 0.01), Vector2(0.0, -0.062), Vector2(0.06, -0.01)] if open == 0.0 else
			[Vector2(0.06, 0.05), Vector2(-0.05, 0.055), Vector2(-0.072, 0.0), Vector2(-0.022, -0.078)])
		if side > 0.0:
			for i in outline.size():
				outline[i].x *= -1.0
			outline.reverse()
		var flap := Shapes.part(on, Shapes.slab("shirt_collar%s" % [[side, open]], outline, 0.016, 0.006), Vector3(side * 0.066, 1.04, -0.158 if open == 0.0 else -0.15), color, surface)
		flap.rotation = Vector3(0.62 if open == 0.0 else 0.42, -side * 0.42, 0)


## One soft piece folded down all around the neck, its two points apart in front.
static func _polo_collar(body: Node3D, on: Node3D, color: Color) -> void:
	_round(on, [Vector2(0.1, 1.11), Vector2(0.118, 1.113), Vector2(0.128, 1.095), Vector2(0.135, 1.05), Vector2(0.12, 1.03)], color.darkened(0.12))
	const ALONG := 72
	const DOWN := 8
	if not Shapes._has("polo_collar"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)
		var rows := []
		for k in DOWN * 2 + 2:  # down outside, then up inside
			var is_out := k <= DOWN
			var t := k / float(DOWN) if is_out else (DOWN * 2 + 1 - k) / float(DOWN)
			var row := []
			for i in ALONG + 1:
				var start := lerpf(0.06, 0.4, t)
				var turn := lerpf(start, TAU - start, i / float(ALONG))
				var front := 1.0 - smoothstep(0.35, 1.3, minf(turn, TAU - turn))
				var y := 1.112 - t * lerpf(0.098, 0.168, front)
				var r := lerpf(0.126, maxf(body._girth(y), 0.13) + 0.007 + 0.012 * front, smoothstep(0.0, 0.6, t)) + 0.006 * sin(PI * t)
				r -= 0.0 if is_out else 0.012
				row.append(Vector3(sin(turn) * r, y + (0.004 if is_out and k == 0 else 0.0), -cos(turn) * r * 0.9))
			rows.append(row)
		for k in rows.size():
			var next: Array = rows[(k + 1) % rows.size()]
			for i in ALONG:
				for p: Vector3 in [rows[k][i], next[i + 1], rows[k][i + 1], rows[k][i], next[i], next[i + 1]]:
					st.set_uv(Vector2(i / 12.0, k / 8.0))
					st.add_vertex(p)
		for i: int in [0, ALONG]:  # its two front edges
			for k in DOWN:
				var quad := [rows[k][i], rows[k + 1][i], rows[DOWN * 2 - k][i], rows[DOWN * 2 + 1 - k][i]]
				for q: int in ([0, 2, 1, 0, 3, 2] if i == 0 else [0, 1, 2, 0, 2, 3]):
					st.add_vertex(quad[q])
		st.generate_normals()
		Shapes._meshes["polo_collar"] = st.commit()
	Shapes.part(on, Shapes._meshes["polo_collar"], Vector3.ZERO, color, "fabric")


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


# --- Shoes ---

const CLOGS := Color(0.42, 0.31, 0.33)
const RUBBER := Color(0.93, 0.89, 0.81)


## `foot`: at the ankle, 9 cm over the ground; the toes are toward -z. `color`: the cook's own.
static func shoe(foot: Node3D, kind: String, color: Color) -> void:
	match kind:
		"clogs":
			_upper(foot, CLOGS)
			_sole(foot, CLOGS.lightened(0.45), 0.036)
			_strap(foot, CLOGS.darkened(0.18), -0.012, 0.03)
		"black":
			_upper(foot, Color(0.25, 0.24, 0.29))
			_sole(foot, Color(0.18, 0.17, 0.21), 0.034)
		"sneakers":
			_upper(foot, CREAM)
			_sole(foot, Color(1, 0.99, 0.96), 0.046)
			Shapes.sphere(foot, 0.5, 1.0, Vector3(0, -0.04, -0.125), color, "smooth").scale = Vector3(0.136, 0.074, 0.12)
			Shapes.sphere(foot, 0.5, 1.0, Vector3(0, -0.01, 0.062), color, "smooth").scale = Vector3(0.1, 0.09, 0.08)
			for i in 3:
				Shapes.rod(foot, Vector3(-0.034, 0.02 - i * 0.012, -0.062 - i * 0.02), Vector3(0.034, 0.02 - i * 0.012, -0.062 - i * 0.02), 0.0065, color.darkened(0.1), "fabric")
		"rope":
			_upper(foot, color, "fabric")
			_sole(foot, Color(0.86, 0.73, 0.52), 0.044, "knit")
		"loafers":
			_upper(foot, Color(0.55, 0.34, 0.24))
			_sole(foot, Color(0.35, 0.23, 0.2), 0.034)
			_strap(foot, Color(0.66, 0.43, 0.3), -0.05, 0.034)
		"bunnies":
			var fluff := Color(0.98, 0.93, 0.88)
			_upper(foot, fluff, "fleece")
			_sole(foot, Color(0.88, 0.8, 0.72), 0.03)
			for side: float in [-1.0, 1.0]:
				var ear := Shapes.pivot(foot, Vector3(side * 0.032, 0.012, -0.108))
				ear.rotation = Vector3(0.28, 0, -side * 0.22)
				Shapes.sphere(ear, 0.5, 1.0, Vector3(0, 0.04, 0), fluff, "fleece").scale = Vector3(0.036, 0.11, 0.022)
				Shapes.sphere(ear, 0.5, 1.0, Vector3(0, 0.042, -0.007), Color(0.95, 0.68, 0.68), "fabric").scale = Vector3(0.018, 0.076, 0.014)
				Shapes.sphere(foot, 0.0085, 0.017, Vector3(side * 0.034, -0.012, -0.152), DARK)
			Shapes.sphere(foot, 0.5, 1.0, Vector3(0, -0.028, -0.175), Color(0.93, 0.55, 0.55)).scale = Vector3(0.024, 0.018, 0.014)
		"bee_shoes":
			_upper(foot, YELLOW, "fleece")
			_sole(foot, Color(0.29, 0.21, 0.22), 0.036)
		"hiking":
			_upper(foot, Color(0.6, 0.41, 0.27), "fabric")
			_sole(foot, Color(0.32, 0.24, 0.22), 0.046)
			for i in 3:
				Shapes.rod(foot, Vector3(-0.034, 0.02 - i * 0.012, -0.062 - i * 0.02), Vector3(0.034, 0.02 - i * 0.012, -0.062 - i * 0.02), 0.0065, Color(0.86, 0.33, 0.28), "fabric")
		"boots", "black_boots", "fire_boots", "moon_boots", "pirate_boots":
			var rubber: Color = {"boots": Color(0.25, 0.42, 0.66), "black_boots": Color(0.22, 0.19, 0.22), "fire_boots": DARK, "moon_boots": SUIT.lightened(0.2), "pirate_boots": Color(0.4, 0.26, 0.2)}[kind]
			_upper(foot, rubber)
			_sole(foot, {"boots": RUBBER, "fire_boots": YELLOW, "moon_boots": Color(0.36, 0.56, 0.81)}.get(kind, rubber.darkened(0.3)), 0.04)
			Shapes.part(foot, Shapes.lathe(PackedVector2Array([Vector2(0.085, 0.158), Vector2(0.1, 0.162), Vector2(0.11, 0.154), Vector2(0.111, 0.136), Vector2(0.103, 0.124), Vector2(0.1, 0.08), Vector2(0.092, 0.02), Vector2(0.084, -0.03), Vector2(0.06, -0.06)]), 32), Vector3(0, -0.005, 0.004), rubber, "smooth")
			if kind == "black_boots":
				Shapes.part(foot, Shapes.lathe(PackedVector2Array([Vector2(0.09, 0.17), Vector2(0.112, 0.172), Vector2(0.126, 0.158), Vector2(0.126, 0.138), Vector2(0.112, 0.122), Vector2(0.09, 0.124)]), 48, 11, 0.02), Vector3(0, -0.005, 0.004), FUR, "fleece")
		"elf":
			_upper(foot, Color(0.29, 0.6, 0.35), "fabric")
			_sole(foot, Color(0.43, 0.28, 0.2), 0.03)
			Shapes.part(foot, Shapes.loft("elf_toe", [[Vector3(0, -0.035, -0.13), Vector3(0.056, 0, 0), Vector3(0, 0.036, 0)], [Vector3(0, -0.028, -0.185), Vector3(0.038, 0, 0), Vector3(0, 0.028, 0.008)],
				[Vector3(0, 0.0, -0.222), Vector3(0.024, 0, 0), Vector3(0, 0.012, 0.02)], [Vector3(0, 0.038, -0.215), Vector3(0.012, 0, 0), Vector3(0, 0.002, 0.012)]]), Vector3.ZERO, Color(0.29, 0.6, 0.35), "fabric")
			Shapes.sphere(foot, 0.017, 0.034, Vector3(0, 0.054, -0.206), GOLD, "enamel")
		"hooves":
			_upper(foot, Color(0.34, 0.23, 0.18))
			_sole(foot, Color(0.27, 0.18, 0.15), 0.036)
			Shapes.rbox(foot, Vector3(0.012, 0.09, 0.06), Vector3(0, -0.035, -0.152), Color(0.2, 0.13, 0.11), 0.005)


static func _upper(foot: Node3D, color: Color, surface := "smooth") -> void:
	Shapes.sphere(foot, 0.5, 1.0, Vector3(0, -0.026, -0.045), color, surface).scale = Vector3(0.168, 0.118, 0.262)
	Shapes.sphere(foot, 0.5, 1.0, Vector3(0, -0.018, 0.02), color, surface).scale = Vector3(0.15, 0.115, 0.15)


static func _sole(foot: Node3D, color: Color, thick: float, surface := "smooth") -> void:
	var line := PackedVector2Array([Vector2(0, 0.5), Vector2(0.46, 0.5), Vector2(0.5, 0.1), Vector2(0.49, -0.4), Vector2(0.45, -0.5), Vector2(0, -0.5)])
	Shapes.part(foot, Shapes.lathe(line, 32), Vector3(0, -0.088 + thick / 2.0, -0.04), color, surface).scale = Vector3(0.172, thick, 0.272)


## Over the foot.
static func _strap(foot: Node3D, color: Color, z: float, wide: float) -> void:
	var rings := []
	for i in 9:
		var a := lerpf(-1.35, 1.35, i / 8.0)
		rings.append([Vector3(sin(a) * 0.082, -0.026 + cos(a) * 0.06, z), Vector3(0, 0, wide / 2.0), Vector3(sin(a), cos(a), 0) * 0.006])
	Shapes.part(foot, Shapes.loft("strap%s%s" % [z, wide], rings, 2, 10), Vector3.ZERO, color, "smooth")
