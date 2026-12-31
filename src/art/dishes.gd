extends "res://src/art/food.gd"
## The food of the later weeks: stews and grains, sausages, omelettes, bread,
## and what feasts bring. Same rules as food.gd, which asks for it from here.

const LENTILS_RAW := Color(0.66, 0.62, 0.42)
const LENTILS := Color(0.5, 0.36, 0.2)
const SEMOLINA_RAW := Color(0.93, 0.82, 0.55)
const SEMOLINA := Color(0.9, 0.7, 0.33)
const KIDNEY_RAW := Color(0.72, 0.32, 0.3)
const KIDNEY := Color(0.56, 0.18, 0.15)
const CHILI := Color(0.5, 0.17, 0.1)
const RICE_RAW := Color(0.86, 0.83, 0.74)
const RICE := Color(0.92, 0.88, 0.77)
const SAFFRON := Color(0.88, 0.57, 0.16)
const CURRY := Color(0.8, 0.47, 0.11)
const EGG_RAW := Color(0.95, 0.72, 0.28)
const OMELETTE := Color(0.88, 0.54, 0.17)
const EGGSHELL := Color(0.85, 0.63, 0.46)
const SAUSAGE_RAW := Color(0.95, 0.68, 0.62)
const SAUSAGE := Color(0.7, 0.35, 0.2)
const MERGUEZ_RAW := Color(0.86, 0.36, 0.28)
const MERGUEZ := Color(0.58, 0.2, 0.12)
const PRAWN := Color(1.0, 0.57, 0.44)
const PRAWN_TAIL := Color(0.86, 0.33, 0.24)
const BATTER := Color(0.93, 0.83, 0.6)
const CREPE := Color(0.87, 0.6, 0.29)
const DOUGH_RAW := Color(0.92, 0.8, 0.57)
const DONUT := Color(0.8, 0.5, 0.22)
const CRUMB := Color(0.88, 0.71, 0.48)
const GLAZED := 0.2  # how golden a galette is with egg on it, not baked yet
const FRANGIPANE := Color(0.96, 0.82, 0.48)
const CREAM := Color(1.0, 0.96, 0.87)
const CHOCOLATE := Color(0.4, 0.24, 0.17)
const CORN := Color(1.0, 0.82, 0.32)

## What each stew lies on: [grain, its colour once served]
const Burger = preload("res://src/art/burger.gd")
const Rice = preload("res://src/art/rice.gd")

const STEWS := {"lentils": ["raw_lentils", LENTILS], "couscous": ["semolina", SEMOLINA], "chili": ["red_beans", CHILI], "curry": ["raw_rice", RICE], "paella": ["raw_rice", SAFFRON]}
## The size of one grain for a mound of radius 1, and how many show.
const GRAINS := {"raw_lentils": [Vector3(0.048, 0.027, 0.048), 210], "semolina": [Vector3(0.05, 0.045, 0.05), 80], "red_beans": [Vector3(0.17, 0.1, 0.1), 40], "raw_rice": [Vector3(0.12, 0.05, 0.05), 80]}


# --- Grains and stews ---

## A low mound with its grains showing, standing on `pos`.
static func mound(parent: Node, pos: Vector3, grain: String, radius := 0.055, color := Color.TRANSPARENT) -> MeshInstance3D:
	var colors := {"raw_lentils": LENTILS_RAW, "semolina": SEMOLINA_RAW, "red_beans": KIDNEY_RAW, "raw_rice": RICE_RAW}
	var pile := _plain(Shapes.part(parent, _mound_mesh(grain), pos, Color.WHITE), 0.0)
	pile.scale = Vector3.ONE * radius
	paint(pile, colors[grain] if color == Color.TRANSPARENT else color)
	return pile


static func _mound_mesh(grain: String) -> ArrayMesh:
	var key := "mound_" + grain
	if _sticks.has(key):
		return _sticks[key]
	const HIGH := 0.42
	var st := SurfaceTool.new()
	var profile := PackedVector2Array([Vector2(0, HIGH)])
	for i in 9:
		var a := (i + 1) / 9.0 * PI / 2.0
		profile.append(Vector2(sin(a), HIGH * cos(a)))
	profile.append(Vector2(0, 0))
	st.append_from(Shapes.lathe(profile, 24), 0, Transform3D.IDENTITY)
	var size: Vector3 = GRAINS[grain][0]
	var n: int = GRAINS[grain][1]
	var round := SphereMesh.new()
	round.radius = 1.0
	round.height = 2.0
	var many := n > 100  # tiny ones: a simpler shape is enough
	round.radial_segments = 6 if many else 7
	round.rings = 1 if many else 3
	var loose := SurfaceTool.new()  # without an index, like the lathe: the two kinds don't mix
	loose.create_from(round, 0)
	loose.deindex()
	var ball := Shapes.shared(loose)
	for i in n:
		var away := 0.98 * sqrt((i + 0.5) / n)
		var a := i * 2.4
		var at := Vector3(cos(a) * away, HIGH * sqrt(1.0 - away * away) + 0.01, sin(a) * away)
		var turn := Basis(Vector3(-sin(a), 0, cos(a)), -away * 0.7) * Basis(Vector3.UP, i * 1.9)
		st.append_from(ball, 0, Transform3D(turn.scaled_local(size), at))
	_sticks[key] = Shapes.painted(key, Shapes.shared(st), func(p: Vector3) -> Color:
		var k := 0.8 + 0.2 * smoothstep(0.0, HIGH, p.y) + 0.07 * sin(p.x * 23.0 + p.z * 5.0) * sin(p.z * 19.0)
		return Color(k, k * 0.985, k * 0.95))
	return _sticks[key]


## A helping of a dish cooked in the pot, with everything that goes in it.
static func stew(parent: Node, pos: Vector3, kind: String, radius := 0.06, turned := 0.0) -> Node3D:
	var whole := Shapes.pivot(parent, pos)
	whole.rotation.y = turned
	if STEWS[kind][0] == "raw_rice":
		Rice.mound(whole, radius, STEWS[kind][1])
	else:
		mound(whole, Vector3.ZERO, STEWS[kind][0], radius, STEWS[kind][1])
	var on := Shapes.pivot(whole, Vector3(0, radius * 0.4, 0))
	on.scale = Vector3.ONE * radius / 0.06
	match kind:
		"lentils":
			for side: float in [-1.0, 1.0]:
				sausage(on, Vector3(0.002, 0.007, side * 0.017), SAUSAGE, 0.085).rotation.y = 0.25 * side
			for i in 5:
				_cube(on, i, 0.044, CARROT_DONE, 0.008)
		"couscous":
			for side: float in [-1.0, 1.0]:
				sausage(on, Vector3(0.0, 0.006, side * 0.013), MERGUEZ, 0.09, 0.72).rotation.y = 0.5 + 0.2 * side
			for i in 3:
				Shapes.part(on, _carrot_round(0.75), _around(i * 2.1 + 0.4, 0.04, -0.006), CARROT_DONE).rotation = Vector3(0.4, i, 0.2)
			for i in 6:
				Shapes.sphere(on, 0.0058, 0.0116, _around(i * 1.05, 0.036 + 0.008 * (i % 2), -0.006), CRUST.lightened(0.2))
		"chili":
			for i in 12:
				_cube(on, i, 0.038, STEAK_DONE if i % 3 else CORN, 0.012 if i % 3 else 0.0085, 0.006)
			for i in 3:
				Shapes.sphere(on, 0.0055, 0.003, _around(i * 2.1, 0.015, 0.006), LEAF)
		"curry":
			Shapes.sphere(on, 0.043, 0.024, Vector3(0.006, -0.003, 0.004), CURRY)
			for i in 5:
				_cube(on, i, 0.024, CHICKEN_DONE.lightened(0.18), 0.017, 0.007)
			for i in 4:
				Shapes.sphere(on, 0.0045, 0.003, _around(i * 1.6 + 0.6, 0.019, 0.01), LEAF)
		"paella":
			for i in 2:
				prawn(on, _around(i * PI + 0.5, 0.024, 0.009), 0.056).rotation.y = i * 2.4
			for i in 7:
				Shapes.sphere(on, 0.005, 0.01, _around(i * 0.9 + 0.2, 0.04, -0.003), PEAS_DONE)
			for i in 3:
				Shapes.rbox(on, Vector3(0.028, 0.004, 0.006), _around(i * 2.1 + 1.3, 0.03, 0.0), TOMATO, 0.002).rotation.y = i * 1.4
			_cube(on, 1, 0.008, CHICKEN_DONE, 0.018, 0.006)
	Shapes.shadow(whole, Vector2.ONE * radius * 1.7, Vector3(0, 0.001, 0), radius * 0.4, 0.4, true)
	return whole


static func _around(turn: float, away: float, y: float) -> Vector3:
	return Vector3(cos(turn) * away, y, sin(turn) * away)


static func _cube(parent: Node, i: int, away: float, color: Color, px: float, y := 0.0) -> void:
	var reach := away * (sqrt((i + 1) / 6.0) if i < 6 else 0.35 + 0.1 * (i - 6))
	var cube := Shapes.rbox(parent, Vector3(px * 1.25, px * 0.8, px), _around(i * 2.4, reach, y - reach * 0.18), Materials.shaded(color, 0.08 * sin(i * 1.7)), px * 0.28)
	cube.rotation = Vector3(0.3 * sin(i * 2.0), i * 1.3, 0.3 * cos(i * 3.0))


## One piece of what is added to the pot.
static func bit(parent: Node, pos: Vector3, thing: String) -> Node3D:
	match thing:
		"sausages":
			return sausage(parent, pos, SAUSAGE, 0.13)
		"merguez":
			return sausage(parent, pos, MERGUEZ, 0.14, 0.72)
		"prawns":
			return prawn(parent, pos, 0.075)
		"roast_chicken":
			return Shapes.rbox(parent, Vector3(0.05, 0.03, 0.04), pos, CHICKEN_DONE, 0.012, "bread")
		"cut_onions":
			var ring: MeshInstance3D = load(CLASSICS).moon_piece(parent, pos, 0.036)
			ring.material_override = Materials.of(Color(0.99, 0.94, 0.9))
			return ring
		"cut_courgettes":
			return load(CLASSICS).round_pile(parent, pos, "courgette", 2, 0.03, 1)
		"cut_peppers":
			return Shapes.rbox(parent, Vector3(0.05, 0.012, 0.014), pos, Color(0.88, 0.27, 0.2), 0.005)
	return Shapes.rbox(parent, Vector3(0.035, 0.02, 0.028), pos, STEAK_DONE, 0.009)


# --- From the griddle ---

## Lies along x, a little bent, tied at both ends.
static func sausage(parent: Node, pos: Vector3, color: Color, length := 0.12, thick := 1.0) -> Node3D:
	var rings := []
	for i in 11:
		var t := i / 5.0 - 1.0
		var r := 0.135 * sqrt(maxf(0.0, 1.0 - pow(absf(t), 5.0)))
		rings.append([Vector3(t * 0.47, 0, 0.09 * t * t), Vector3(0, 0, r), Vector3(0, r, 0)])
	var skin := Shapes.painted("sausage", Shapes.loft("sausage", rings, 3, 18), func(p: Vector3) -> Color:
		var k := 0.84 + 0.2 * smoothstep(-0.1, 0.12, p.y) - 0.16 * smoothstep(0.35, 0.47, absf(p.x))
		return Color(k, k * 0.97, k * 0.94))
	var whole := Shapes.pivot(parent, pos)
	whole.scale = Vector3(1.0, thick, thick) * length
	_plain(Shapes.part(whole, skin, Vector3.ZERO, color), 0.0)
	for side: float in [-1.0, 1.0]:
		_plain(Shapes.sphere(whole, 0.035, 0.07, Vector3(side * 0.49, 0, 0.095), color), 0.2)
	paint(whole, color)
	return whole


## Folded in two, with herbs.
static func omelette(parent: Node, pos: Vector3, color: Color, length := 0.13) -> Node3D:
	var rings := []
	for i in 11:
		var t := i / 5.0 - 1.0
		var round_off := sqrt(maxf(0.0, 1.0 - t * t))
		rings.append([Vector3(t * 0.5, 0, 0.2 * t * t - 0.06), Vector3(0, 0, 0.29 * round_off), Vector3(0, 0.125 * pow(round_off, 0.7), 0)])
	var skin := Shapes.painted("omelette", Shapes.loft("omelette", rings, 3, 24), func(p: Vector3) -> Color:
		var toasted := smoothstep(0.1, 0.9, 0.5 + 0.5 * sin(p.x * 13.0 + 1.0) * sin(p.z * 15.0)) * smoothstep(0.02, 0.1, p.y)
		var k := 0.86 + 0.14 * smoothstep(-0.08, 0.08, p.y)
		return Color(k, k, k).lerp(Color(0.86, 0.66, 0.5), 0.7 * toasted))
	var whole := Shapes.pivot(parent, pos)
	whole.scale = Vector3.ONE * length
	_plain(Shapes.part(whole, skin, Vector3.ZERO, color), 0.0)
	var fold := _plain(Shapes.sphere(whole, 0.4, 0.05, Vector3(0, -0.045, 0.17), color), -0.12)
	fold.scale.z = 0.36
	for i in 7:
		Shapes.rbox(whole, Vector3(0.05, 0.012, 0.018), Vector3(0.3 * sin(i * 2.4), 0.118 - 0.02 * (i % 2), -0.05 + 0.1 * cos(i * 3.1)), LEAF, 0.005).rotation.y = i * 1.3
	paint(whole, color)
	Shapes.shadow(whole, Vector2(0.95, 0.55), Vector3(0, -0.1, 0.02), 0.15, 0.4, true)
	return whole


## A thin round crêpe, with the lace of the pan.
static func crepe(parent: Node, pos: Vector3, color: Color, radius := 0.12) -> MeshInstance3D:
	var profile := PackedVector2Array()
	for i in 14:
		profile.append(Vector2(i / 13.0, 0.03 + 0.012 * sin(i * 2.6)))
	profile.append(Vector2(1.0, 0.0))
	profile.append(Vector2(0, 0.0))
	var disc := Shapes.painted("crepe", Shapes.lathe(profile, 40), _lace)
	var one := _plain(Shapes.part(parent, disc, pos, color), 0.0)
	one.scale = Vector3.ONE * radius
	paint(one, color)
	return one


static func _lace(p: Vector3) -> Color:
	var spots := smoothstep(0.35, 0.8, sin(p.x * 9.0 + 2.0 * sin(p.z * 6.0)) * sin(p.z * 10.0 + 1.0))
	return Color.WHITE.lerp(Color(0.86, 0.66, 0.48), 0.75 * spots)


## Folded in four, its point toward -z, with sugar.
static func folded_crepe(parent: Node, pos: Vector3, radius := 0.095) -> Node3D:
	var whole := Shapes.pivot(parent, pos + Vector3(0, 0, -radius * 0.55))
	whole.scale = Vector3.ONE * radius
	for i in 4:
		var fold := Shapes.part(whole, Shapes.wedge(1.0 - 0.025 * i, 1.45, 0.045), Vector3(0, i * 0.047, 0), Materials.shaded(CREPE, 0.07 if i % 2 else -0.05), "bread")
		fold.rotation.y = (i - 1.5) * 0.045
	for i in 9:
		Shapes.rbox(whole, Vector3.ONE * 0.034, Vector3(0.36 * sin(i * 2.4) * (0.4 + i * 0.06), 0.19, 0.6 + 0.25 * cos(i * 1.9)), Color.WHITE, 0.006).rotation.y = i
	Shapes.shadow(whole, Vector2(1.0, 0.8), Vector3(0, 0.004, 0.6), 0.2, 0.35, true)
	return whole


## What cooks there: `put` = the raw thing.
static func on_grill(parent: Node, pos: Vector3, put: String) -> Node3D:
	match put:
		"beaten_eggs":
			return omelette(parent, pos, EGG_RAW, 0.19)
		"raw_sausage":
			return sausage(parent, pos, SAUSAGE_RAW, 0.175)
		"raw_merguez":
			return sausage(parent, pos, MERGUEZ_RAW, 0.19, 0.72)
		"raw_beef":
			return load(CLASSICS).beef(parent, pos + Vector3(0, 0.012, 0), load(CLASSICS).BEEF_RAW, 0.13)
		"bacon":
			var bits := Shapes.pivot(parent, pos)
			for i in 14:
				var one := _plain(Shapes.rbox(bits, Vector3(0.026, 0.017, 0.02), Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * 0.026 * sqrt(i) + Vector3(0, 0.002, 0), load(CLASSICS).BACON_RAW, 0.005), 0.12 * (i % 3) - 0.12)
				one.rotation.y = i * 1.3
			return bits
	return crepe(parent, pos, BATTER, 0.135)


# --- The rest of the meal ---

## Curled and peeled: thick at one end, thin at the other with its tail, pale stripes across. `size` wide.
static func prawn(parent: Node, pos: Vector3, size := 0.05) -> Node3D:
	var from := -2.35  # turn where its tail is
	var rings := []
	for i in 22:
		var t := i / 21.0
		var a := lerpf(from, 1.35, t)
		var out := Vector3(sin(a), 0, cos(a))
		var r := 0.068 + 0.112 * pow(t, 0.75)
		if t > 0.78:  # rounded at the end
			r *= sqrt(maxf(0.0, 1.0 - pow((t - 0.78) / 0.22, 2.0)))
		if i == 0:
			r = 0.0
		rings.append([out * 0.3, out * r * 0.95, Vector3(0, r, 0)])
	var skin := Shapes.painted("prawn", Shapes.loft("prawn", rings, 2, 16), func(p: Vector3) -> Color:
		var t := (atan2(p.x, p.z) - from) / 3.7
		var stripe := smoothstep(0.62, 0.9, cos(t * 6.0 * TAU)) if t > 0.1 and t < 0.8 else 0.0
		return Color.WHITE.lerp(Color(1.0, 1.4, 1.65), stripe))
	var whole := Shapes.pivot(parent, pos)
	whole.scale = Vector3.ONE * size
	Shapes.part(whole, skin, Vector3.ZERO, PRAWN)
	var end := Vector3(sin(from), 0, cos(from)) * 0.3
	var behind := Vector3(-cos(from), 0, sin(from))
	for side: float in [-1.0, 1.0]:  # two petals
		var way := behind.rotated(Vector3.UP, side * 0.45)
		var fin := Shapes.sphere(whole, 0.5, 1.0, end + way * 0.07, PRAWN_TAIL)
		fin.scale = Vector3(0.12, 0.06, 0.24)
		fin.rotation.y = atan2(way.x, way.z)
	return whole


## A loaf lying along x, with its slashes.
static func baguette(parent: Node, pos: Vector3, length := 0.3) -> Node3D:
	var rings := []
	for i in 13:
		var t := i / 6.0 - 1.0
		var r := 0.14 * sqrt(maxf(0.0, 1.0 - pow(absf(t), 3.5))) * (1.0 + 0.06 * cos(i * PI))
		rings.append([Vector3(t * 0.5, 0, 0), Vector3(0, 0, r), Vector3(0, r * 0.8, 0)])
	var skin := Shapes.painted("baguette", Shapes.loft("baguette", rings, 3, 20), func(p: Vector3) -> Color:
		var k := 0.8 + 0.2 * smoothstep(-0.08, 0.08, p.y) - 0.12 * smoothstep(0.34, 0.5, absf(p.x))
		return Color(k, k * 0.96, k * 0.9))
	var whole := Shapes.pivot(parent, pos)
	whole.scale = Vector3.ONE * length
	Shapes.part(whole, skin, Vector3.ZERO, CRUST, "bread")
	for i in 5:
		var slash := Shapes.sphere(whole, 0.075, 0.03, Vector3((i - 2) * 0.17, 0.103, 0), CRUMB.darkened(0.06))
		slash.scale.z = 0.36
		slash.rotation.y = 0.65
	return whole


## Lying flat, `radius` wide.
static func bread_slice(parent: Node, pos: Vector3, radius := 0.032) -> MeshInstance3D:
	var one := Shapes.part(parent, _bread_round(), pos, CRUMB)
	one.scale = Vector3(1.25, 1.0, 1.0) * radius / 0.028
	return one


## A ball of fried dough, pale in the middle, with sugar once it is done.
static func donut(parent: Node, pos: Vector3, radius := 0.04, color := DONUT, sugar := true) -> Node3D:
	var whole := Shapes.pivot(parent, pos)
	whole.scale = Vector3.ONE * radius
	_plain(Shapes.sphere(whole, 1.0, 1.5, Vector3.ZERO, color, "bread"), 0.0, "bread")
	_plain(Shapes.cylinder(whole, 1.004, 0.17, Vector3.ZERO, color), -0.35)
	if sugar:
		Shapes.sphere(whole, 0.8, 0.5, Vector3(0, 0.52, 0), Color(0.9, 0.85, 0.78))
		for i in 14:
			Shapes.sphere(whole, 0.06, 0.1, _around(i * 2.4, 0.82 + 0.06 * (i % 3), 0.42 - 0.08 * (i % 3)), Color.WHITE)
	paint(whole, color)
	Shapes.shadow(whole, Vector2.ONE * 1.5, Vector3(0, -0.73, 0), 0.5, 0.35, true)
	return whole


## A galette, in slices like a pizza. `layers`: 1 = pastry, 2 = with frangipane, 3 = covered.
static func galette(parent: Node, pos: Vector3, radius: float, layers := 3, baked := 1.0) -> Node3D:
	var whole := Shapes.pivot(parent, pos)
	for i in SLICES:
		galette_slice(whole, Vector3.ZERO, radius, layers, baked).rotation.y = i * TAU / SLICES
	return whole


## How high the puffed top of a galette is, from its middle (0) to its edge (1).
static func _puffed(r: float) -> float:
	return 0.05 + 0.19 * sqrt(maxf(0.0, 1.0 - pow(r, 6.0))) + 0.08 * (1.0 - r * r)


## The top of a slice, golden, with a leaf scored on it with a knife.
static func _galette_top(angle: float) -> ArrayMesh:
	return Shapes.sheet("galette_top", 44, 36, func(u: float, v: float) -> Vector3:
		var r := 1.0 - pow(1.0 - u, 1.8)
		var a := (v - 0.5) * angle
		var out := r * (0.965 + 0.022 * cos(a * 48.0) * smoothstep(0.86, 1.0, r))
		return Vector3(sin(a) * out, _puffed(r) - 0.022 * _scored(r, a, angle), cos(a) * out),
	func(u: float, v: float) -> Color:
		var r := 1.0 - pow(1.0 - u, 1.8)
		return Color(1, 0.95, 0.86).lerp(Color(0.93, 0.76, 0.55), smoothstep(0.8, 1.0, r)).lerp(Color(0.66, 0.4, 0.22), 0.85 * _scored(r, (v - 0.5) * angle, angle)))


## Both sides of a slice, as the knife leaves them: the frangipane (`part` 0), and the pastry on it (1).
static func _galette_cut(angle: float, part: int) -> ArrayMesh:
	return Shapes.walls("galette_cut%d" % part, angle, 16, func(r: float) -> Vector2:
		var under := maxf(0.05, _puffed(r) - 0.05)
		return Vector2(0.05, under) if part == 0 else Vector2(under, _puffed(r)))


## How deep the knife went there, 0 to 1.
static func _scored(r: float, a: float, angle: float) -> float:
	var on := smoothstep(0.05, 0.16, r) * (1.0 - smoothstep(0.86, 0.92, r))
	var half := angle * 0.43 * pow(sin(PI * clampf((r - 0.1) / 0.8, 0.0, 1.0)), 0.7)
	var side := absf(a)
	var far := minf(side, absf(side - half)) * r
	if side < half:
		var vein := r - side * r * 1.1
		far = minf(far, absf(vein - roundf(vein / 0.125) * 0.125) * 0.75)
	return exp(-pow(far / 0.0125, 2.0)) * on


## Its point at the origin and its edge toward +z.
static func galette_slice(parent: Node, pos: Vector3, radius: float, layers := 3, baked := 1.0) -> Node3D:
	const ANGLE := TAU / SLICES
	var slice := Shapes.pivot(parent, pos)
	slice.scale = Vector3.ONE * radius
	Shapes.part(slice, Shapes.wedge(0.98, ANGLE, 0.05), Vector3.ZERO, DOUGH).add_to_group(PIZZA_DOUGH)
	if layers >= 2:
		Shapes.part(slice, Shapes.wedge(0.88, ANGLE, 0.05), Vector3(0, 0.05, 0), FRANGIPANE)
	if layers >= 3:
		for top in 2:
			var cut := Shapes.part(slice, _galette_cut(ANGLE, top), Vector3.ZERO, [FRANGIPANE, DOUGH][top])
			if top == 1:
				cut.add_to_group(PIZZA_DOUGH)
		Shapes.part(slice, _galette_top(ANGLE), Vector3.ZERO, DOUGH).add_to_group(PIZZA_DOUGH)
	bake_pizza(slice, baked)
	return slice


## A Christmas log lying along x, in eight slices with `gap` between them.
static func log_cake(parent: Node, pos: Vector3, length := 0.5, gap := 0.0) -> Node3D:
	var whole := Shapes.pivot(parent, pos + Vector3(0, length * 0.13, 0))
	var one := length / SLICES
	for i in SLICES:
		var piece := Shapes.pivot(whole, Vector3((i - 3.5) * (one + gap), 0, 0))
		piece.rotation.z = PI / 2.0
		_log_round(piece, length * 0.13, one)
		for k in 7:  # the bark
			var a := (k - 3) * 0.42
			var line := Shapes.rbox(piece, Vector3(0.007, one * (0.96 if (i + k) % 3 else 0.6), 0.007), Vector3(cos(a), 0, sin(a)) * length * 0.13, CHOCOLATE.lightened(0.14), 0.003)
			line.rotation.y = -a
	for x: float in [-0.22, 0.24]:  # holly
		for side: float in [-1.0, 1.0]:
			var leaf := Shapes.sphere(whole, length * 0.05, length * 0.022, Vector3(x * length + side * length * 0.045, length * 0.136, 0), LEAF.darkened(0.15))
			leaf.scale.z = 0.5
			leaf.rotation.y = side * 0.4
		for i in 3:
			Shapes.sphere(whole, length * 0.013, length * 0.026, Vector3(x * length, length * 0.145, 0) + _around(i * 2.1, length * 0.014, 0.0), TOMATO)
	return whole


## Lying flat on `pos`: chocolate around a roll of sponge and cream.
static func log_slice(parent: Node, pos: Vector3, radius := 0.045) -> Node3D:
	var whole := Shapes.pivot(parent, pos + Vector3(0, 0.012, 0))
	_log_round(whole, radius, 0.024)
	Shapes.shadow(whole, Vector2.ONE * radius * 1.7, Vector3(0, -0.011, 0), radius * 0.4, 0.4, true)
	return whole


static func _log_round(parent: Node, radius: float, thick: float) -> void:
	Shapes.cylinder(parent, radius, thick, Vector3.ZERO, CHOCOLATE)
	Shapes.cylinder(parent, radius * 0.86, thick + 0.002, Vector3.ZERO, CREAM)
	Shapes.cylinder(parent, radius * 0.76, thick + 0.004, Vector3.ZERO, FRANGIPANE)
	Shapes.cylinder(parent, radius * 0.5, thick + 0.006, Vector3(radius * 0.05, 0, 0), CREAM)
	Shapes.cylinder(parent, radius * 0.4, thick + 0.008, Vector3(radius * 0.05, 0, 0), FRANGIPANE)
	Shapes.cylinder(parent, radius * 0.14, thick + 0.01, Vector3(radius * 0.1, 0, 0), CREAM)


# --- Where it goes ---

## One of the sixteen helpings of a dish on the counter.
static func in_dish(parent: Node, at: Vector3, food: String, i: int) -> Node3D:
	match food:
		"burger":
			var one := Burger.whole(parent, at, 0.062)
			one.rotation.y = 0.3 * sin(i * 2.3)
			return one
		"omelette":
			var one := omelette(parent, at + Vector3(0, 0.024, 0), OMELETTE, 0.14)
			one.rotation.y = 0.35
			return one
		"bread":
			var slice := bread_slice(parent, at + Vector3(0, 0.034 + 0.004 * (i % 2), 0), 0.056)
			slice.rotation = Vector3(0.62, 0.35 * sin(i * 2.0), 0.0)
			return slice
	if not STEWS.has(food):
		return load(CLASSICS).served(parent, at, food, i)
	return stew(parent, at, food, 0.098, i * 1.7)


## See `helping` in food.gd.
static func serving(parent: Node, pos: Vector3, food: String) -> Node3D:
	match food:
		"omelette":
			return omelette(parent, pos + Vector3(0, 0.014, 0), OMELETTE, 0.13)
		"bread":
			var pair := Shapes.pivot(parent, pos)
			bread_slice(pair, Vector3(-0.012, 0.01, 0), 0.03)
			bread_slice(pair, Vector3(0.018, 0.019, 0.006), 0.03).rotation = Vector3(0, 0.6, 0.3)
			return pair
		"galette":
			return galette_slice(parent, pos + Vector3(0, 0, -0.045), 0.095)
		"crepes":
			return folded_crepe(parent, pos)
		"donuts":
			return donut(parent, pos + Vector3(0, 0.03, 0), 0.04)
		"log":
			return log_slice(parent, pos)
	if not STEWS.has(food):
		return load(CLASSICS).on_plate(parent, pos, food)
	return stew(parent, pos, food, 0.074)


## See `sample` in food.gd.
static func good_sample(n: Node3D, good: String) -> void:
	match good:
		"buns":
			Burger.bun(n, Vector3(0, -0.026, 0), 0.05)
		"salad":
			Burger.lettuce(n, Vector3.ZERO, 0.085)
		"tomatoes":
			Burger.tomato(n, Vector3.ZERO, 0.042)
		"eggs":
			for i in 6:
				egg(n, Vector3(-0.05 + (i % 3) * 0.05, 0.02, -0.026 + int(i / 3.0) * 0.052), 0.023)
			Shapes.rbox(n, Vector3(0.17, 0.04, 0.12), Vector3(0, -0.008, 0), Palette.CARDBOARD, 0.012)
		"raw_sausage", "raw_merguez":
			for i in 3:
				sausage(n, Vector3(0, 0, (i - 1) * 0.045), SAUSAGE_RAW if good == "raw_sausage" else MERGUEZ_RAW, 0.17)
		"cream", "milk", "butter", "almonds", "raw_lentils", "semolina", "red_beans", "raw_rice", "curry_sauce":
			load("res://src/art/packs.gd").stored(n, good)
		"baguettes":
			for i in 2:
				baguette(n, Vector3(0, 0, (i - 0.5) * 0.07), 0.23)
		"pastry":
			_roll(n, 0.19, 0.036)
		_:
			load(CLASSICS).good(n, good)


static func egg(parent: Node, pos: Vector3, radius: float, color := EGGSHELL) -> void:
	var shell := Shapes.sphere(parent, radius, radius * 2.55, pos, color)
	shell.rotation.z = 0.08


## Pastry rolled in its paper.
static func _roll(parent: Node, length: float, radius: float) -> void:
	for look: Array in [[radius, length, DOUGH], [radius * 1.04, length * 0.55, Palette.PAPER], [radius * 0.6, length + 0.003, DOUGH.darkened(0.18)], [radius * 0.42, length + 0.006, DOUGH]]:
		Shapes.cylinder(parent, look[0], look[1], Vector3.ZERO, look[2]).rotation.z = PI / 2.0


## The other things carried from the shelves just as they are.
static func whole(parent: Node, good: String) -> void:
	match good:
		"salad":
			Burger.lettuce(parent, Vector3.ZERO, 0.126)
		"pastry":
			_roll(parent, 0.27, 0.048)
		"eggs":
			Shapes.rbox(parent, Vector3(0.225, 0.07, 0.225), Vector3.ZERO, Palette.CARDBOARD, 0.02)
			for i in 4:  # what one press takes, Config.LOT
				egg(parent, Vector3(-0.048 + (i % 2) * 0.096, 0.045, -0.048 + int(i / 2.0) * 0.096), 0.038)
		_:
			load(CLASSICS).carried(parent, good)
