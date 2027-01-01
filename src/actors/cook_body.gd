extends Node3D
## A small round cook facing -z: white double-breasted jacket, coloured apron and
## scarf, and a big head (cook_head.gd). Seen on friends' screens and on the cook screen.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Settle = preload("res://src/art/settle.gd")
const Materials = preload("res://src/art/materials.gd")
const CookArm = preload("res://src/actors/cook_arm.gd")
const CookHead = preload("res://src/actors/cook_head.gd")
const CookLook = preload("res://src/game/cook_look.gd")
const CookClothes = preload("res://src/actors/cook_clothes.gd")
const WalkCycle = preload("res://src/actors/walk_cycle.gd")

## Drawn taller, then made small and round; the head is not squeezed.
const BUILD := Vector3(1.04, 0.84, 1.04)
const HEAD_SIZE := 1.034
const SKULL := 0.12  # its middle, above the neck…
const IN_HEAD := 0.42  # …and how close to it eyes would be in it
const NECK := 1.42
const JACKET := Palette.COTTON
const TROUSERS := Color(0.4, 0.43, 0.52)
## The jacket from the bottom up: how wide, at what height. FLAT: thinner front to back.
const FIGURE := [Vector2(0.262, 0.41), Vector2(0.279, 0.5), Vector2(0.283, 0.6), Vector2(0.27, 0.7), Vector2(0.246, 0.8), Vector2(0.216, 0.9),
	Vector2(0.174, 0.985), Vector2(0.128, 1.045), Vector2(0.08, 1.075)]
const FLAT := 0.86
const SHOULDER := Vector2(0.196, 0.91)
const SPLAY := 0.27  # arms go around the belly
const ELBOWS_OUT := 0.8  # when they hold something: hands come from the sides
const ELBOWS_BAR := 0.25  # …and behind a trolley, straight from the body
const LIES := 0.2  # height of the hips of who is on the floor
const ON_BACK := 1.42
const CLEAR := 0.02  # between the jacket and the middle of a free hand
const ELBOW_IN := 0.01  # how deep an elbow may lie in its folds
const SHRUG := Vector3(0, 0.03, -0.04)
const LEANS := 0.18  # over what they carry with both hands
const SITTING := 0.13  # height of the hips
const FAST_RIDE := 1.8  # m/s: then who sits throws their arms up
const CROUCH := 0.15  # how much lower the hips are then, with the knees still under the apron…
const CROUCH_BACK := 0.07  # …and their feet a little behind…
const CROUCH_BENDS := 0.2  # …how far the chest leans…
const CROUCH_FOLDS := 0.07  # …and how much shorter it is
const HIP := 0.46  # heights at rest
const REACH := 0.19  # how far a foot lands in front of the hips
const TRAVEL := REACH * 2.0 * BUILD.z
const ANKLE := 0.09
const THIGH := 0.2
const SHIN := HIP - THIGH - ANKLE

var _skin: Color
var _apron: Color
var _has_bib := false
var _outfit := ""  # one of CookClothes.KINDS, or "" = the jacket and its apron
var _clothes := {}
var _flare := 0.016  # how much wider the bottom is
var _sleeve := JACKET
var _trousers := TROUSERS
var _trousers_cloth := "gingham"
var _upper: Node3D
var _head: Node3D
var _shadow: Node3D
var _hips: Node3D
var _hat: Node3D
var _legs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _wrists: Array[Node3D] = []
var _way := Vector2(0, 1)  # where the cook goes, seen from the cook: to the right, forward
var _time := 0.0
var _holding := 0.0
var _grips := []  # where their hands are on what they carry, in the world…
var _held := [null, null]  # …and where they were last: once they let go, hands leave from there…
var _held_here := []  # …as the body sees it, or they would stay behind, and the arms go through it
var _bar_here := []
var _thumbs := []  # which way their thumbs point there
var _bar_thumbs := []
var stretch := 0.0  # 0 to 1, to reach what they work on: shoulders up and forward
var _leaning := 0.0  # forward, with what both hands hold
var bend := 0.0  # over what they work on
var _open := [false, false]  # hands that lie flat on it
var _air := 0.0  # 0 on the ground, 1 in the air
var _gripping := 0.0  # 0 to 1: hands on the trolley's bar
var _bar: Array = []  # where they hold it, in the world
var kick := 1.0  # sitting on a swing: 1 = legs out, 0 = folded
var is_carried := false  # by a swing, a scooter…: off the ground, but not jumping
var _seat := -1  # on the flat trolley: 0 sitting in front, 1 standing behind them, -1 not on it
var _riding := 0.0
var _cheer := 0.0  # arms up
var low := 0.0  # 1 = crouching
var fall := 0.0  # 0 standing, 1 on their back
var is_falling := false  # or getting up again
var _landing := 0.0  # 1 when the feet touch the ground again, then back to 0


func build(look: Dictionary) -> void:
	scale = BUILD
	_apron = CookLook.color(look)
	_skin = CookLook.skin(look)
	_has_bib = CookLook.APRONS[look.apron] == "bib"
	_outfit = CookLook.outfit(look)
	var wears := CookClothes.of(look)
	_clothes = wears
	_flare = wears.get("flare", _flare)
	if not wears.is_empty():
		_trousers = wears.legs
		_trousers_cloth = wears.cloth
	_shadow = Shapes.shadow(self, Vector2(0.6, 0.45), Vector3(0, 0.03, 0), 0.2, 0.5, true)
	_hips = Shapes.pivot(self, Vector3(0, HIP, 0))
	Shapes.sphere(_hips, 0.5, 1.0, Vector3(0, 0.02, 0), _trousers, _trousers_cloth).scale = Vector3(0.44, 0.22, 0.36)
	for x: float in [-0.112, 0.112]:
		_build_leg(x)
	_upper = Shapes.pivot(self)
	if wears.is_empty():
		_build_jacket()
		_build_apron()
		_build_scarf()
	else:
		CookClothes.wrap(_upper, _outfit, _girth, FLAT)
		CookClothes.finish(self, _upper, _outfit)
		if wears.has("scarf"):
			_build_scarf()
		if wears.has("apron"):
			_build_apron()
	for side: float in [-1.0, 1.0]:
		var shoulder := Shapes.pivot(_upper, Vector3(side * SHOULDER.x, SHOULDER.y, 0))
		CookArm.upper(shoulder, wears.get("sleeve", _sleeve), wears)
		var elbow := Shapes.pivot(shoulder, Vector3(0, -CookArm.UPPER, 0))
		_wrists.append(CookArm.lower(elbow, side, wears.get("sleeve", _sleeve), wears.get("cuff", _apron), _skin, wears))
		_arms.append(shoulder)
		_elbows.append(elbow)
	_head = Shapes.pivot(_upper, Vector3(0, NECK, 0))
	_head.scale = Vector3.ONE * HEAD_SIZE / BUILD
	var skull := Shapes.pivot(_head)
	skull.rotation.y = PI
	_hat = CookHead.build(skull, look)
	Materials.add_rim(self)
	Settle.still(self)


## Soft trousers that fall on a kitchen clog.
func _build_leg(x: float) -> void:
	var hip := Shapes.pivot(_hips, Vector3(x, 0, 0))
	Shapes.part(hip, Shapes.lathe(PackedVector2Array([Vector2(0, 0.07), Vector2(0.06, 0.06), Vector2(0.095, 0.02), Vector2(0.098, -0.04), Vector2(0.09, -0.12),
		Vector2(0.084, -THIGH), Vector2(0.062, -THIGH - 0.055), Vector2(0, -THIGH - 0.076)]), 32), Vector3.ZERO, _trousers, _trousers_cloth)
	var knee := Shapes.pivot(hip, Vector3(0, -THIGH, 0))
	Shapes.part(knee, Shapes.lathe(PackedVector2Array([Vector2(0, 0.076), Vector2(0.058, 0.056), Vector2(0.083, 0.012), Vector2(0.082, -0.05), Vector2(0.081, -0.11),
		Vector2(0.088, -0.135), Vector2(0.087, -0.15), Vector2(0.07, -0.153), Vector2(0, -0.14)]), 32), Vector3.ZERO, _trousers, _trousers_cloth)
	var foot := Shapes.pivot(knee, Vector3(0, -SHIN, 0))
	CookClothes.shoe(foot, _clothes.get("shoes", "clogs"), _apron)
	if _clothes.is_empty() and _sleeve == JACKET or _clothes.has("turned_up"):
		Shapes.part(knee, Shapes.lathe(PackedVector2Array([Vector2(0.08, -0.088), Vector2(0.096, -0.091), Vector2(0.101, -0.1), Vector2(0.103, -0.125), Vector2(0.1, -0.148), Vector2(0.09, -0.156), Vector2(0.07, -0.153)]), 32), Vector3.ZERO, _clothes.get("turned_up", _trousers.lightened(0.16)), _trousers_cloth if _clothes.has("turned_up") else "fabric")
	_legs.append(hip)
	_knees.append(knee)
	_feet.append(foot)


## How wide the jacket is at a height: round at the belly, narrow at the shoulders.
func _girth(y: float) -> float:
	return _figure(y) + _flare * pow(clampf((0.78 - y) / 0.37, 0.0, 1.0), 1.4)


static func _figure(y: float) -> float:
	for i in FIGURE.size() - 1:
		if y <= FIGURE[i + 1].y:
			var t := clampf(inverse_lerp(FIGURE[i].y, FIGURE[i + 1].y, y), 0.0, 1.0)
			return cubic_interpolate(FIGURE[i].x, FIGURE[i + 1].x, FIGURE[maxi(i - 1, 0)].x, FIGURE[mini(i + 2, FIGURE.size() - 1)].x, t)
	return FIGURE[-1].x


## A point on the jacket. `turn`: 0 in front, to the cook's right when positive.
func _on_jacket(turn: float, y: float, out := 0.0) -> Vector3:
	var r := _girth(y) + out
	return Vector3(sin(turn) * r, y, -cos(turn) * r * FLAT)


## A band of cloth all around, close to the jacket.
func _band(low: float, high: float, out: float, color: Color) -> void:
	var middle := (low + high) / 2.0
	var ring := PackedVector2Array([Vector2(_girth(high) - 0.01, high), Vector2(_girth(high) + out * 0.7, high), Vector2(_girth(middle) + out, middle),
		Vector2(_girth(low) + out * 0.7, low), Vector2(_girth(low) - 0.01, low)])
	Shapes.part(_upper, Shapes.lathe(ring, 48), Vector3.ZERO, color, "fabric").scale.z = FLAT


## A piece of cloth laid on the front, between two heights. `half`: how far it
## goes around at the top. Its lower corners are round.
func _patch(low: float, high: float, half: float, out: float, color: Color, turn := 0.0, surface := "fabric") -> void:
	const ROWS := 12
	const COLUMNS := 20
	var at := func(row: int, column: int) -> Vector3:
		var up := row / float(ROWS)
		var corner := sqrt(1.0 - pow(1.0 - minf(1.0, up / 0.3), 2.0))
		var edge := absf(column / float(COLUMNS) * 2.0 - 1.0)
		return _on_jacket(turn + (column / float(COLUMNS) * 2.0 - 1.0) * half * lerpf(0.86, 1.0, corner), lerpf(low, high, up), out * (1.0 - pow(edge, 8.0) * 0.8))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for row in ROWS:
		for column in COLUMNS:
			for corner: Array in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
				st.add_vertex(at.call(row + corner[0], column + corner[1]))
	st.generate_normals()
	Shapes.part(_upper, st.commit(), Vector3.ZERO, color, surface)


## A double-breasted jacket: a pear shape, two rows of buttons.
func _build_jacket() -> void:
	var outline := PackedVector2Array([Vector2(0, 1.085)])
	for i in 25:
		var y := lerpf(FIGURE[-1].y, FIGURE[0].y, i / 24.0)
		outline.append(Vector2(_girth(y), y))
	outline.append_array([Vector2(_girth(FIGURE[0].y) - 0.02, FIGURE[0].y - 0.014), Vector2(0, FIGURE[0].y + 0.01)])
	Shapes.part(_upper, Shapes.lathe(outline, 48), Vector3.ZERO, JACKET, "fabric").scale.z = FLAT
	_hem(JACKET)
	_patch(0.42, 1.03, 0.66, 0.009, JACKET, -0.06)  # the front, one side over the other
	_line_down(0.6, 1.035, 0.42, 0.0085, _apron)
	for turn: float in ([] if _has_bib else [-0.3, 0.3]):
		for y: float in [0.805, 0.88, 0.955]:
			_round_button(turn, y, _apron, 0.02)


## Thick cloth, turned over at the bottom.
func _hem(color: Color, surface := "fabric", thick := 0.013) -> void:
	CookClothes._roll(_upper, color, _girth(0.415) - 0.002, 0.415, thick, surface, FLAT)


## A cord sewn on the front, from one height to another.
func _line_down(turn: float, high: float, low: float, out: float, color: Color, thick := 0.0065, turns_to := INF) -> void:
	var rings := []
	for i in 11:
		var t := i / 10.0
		rings.append([_on_jacket(turn if turns_to == INF else lerpf(turn, turns_to, t), lerpf(high, low, t), out), Vector3(thick, 0, 0), Vector3(0, 0, -thick)])
	Shapes.part(_upper, Shapes.loft("down%s" % [[turn, high, low, out, thick, turns_to, _flare]], rings, 2, 10), Vector3.ZERO, color, "fabric")


func _round_button(turn: float, y: float, color: Color, r: float, surface := "smooth", out := 0.011) -> void:
	var it := Shapes.pivot(_upper, _on_jacket(turn, y, out))
	it.rotation.y = -turn
	Shapes.sphere(it, 0.5, 1.0, Vector3.ZERO, color, surface).scale = Vector3(r * 2.0, r * 2.0, r * 0.95)
	Shapes.sphere(it, 0.5, 1.0, Vector3(0, 0, -r * 0.36), color.darkened(0.14), surface).scale = Vector3(r * 1.1, r * 1.1, r * 0.3)


## A pocket sewn on, with its flap.
func _pocket(turn: float, low: float, high: float, half: float, color: Color, flap: Color, out := 0.012) -> void:
	_patch(low, high, half, out, color, turn)
	_patch(high - 0.038, high + 0.012, half * 1.08, out + 0.009, flap, turn)


## Around the neck, in the cook's colour.
func _build_scarf() -> void:
	Shapes.part(_upper, Shapes.lathe(PackedVector2Array([Vector2(0.09, 1.09), Vector2(0.125, 1.088), Vector2(0.158, 1.07), Vector2(0.166, 1.045),
		Vector2(0.155, 1.022), Vector2(0.12, 1.012), Vector2(0.09, 1.02)]), 40), Vector3.ZERO, _apron, "fabric").scale.z = 0.92
	var knot := Shapes.pivot(_upper, Vector3(0, 1.038, -0.152))
	Shapes.sphere(knot, 0.5, 1.0, Vector3.ZERO, _apron.darkened(0.08), "fabric").scale = Vector3(0.062, 0.056, 0.046)
	for side: float in [-1.0, 1.0]:  # the two ends of the scarf
		var end := Shapes.sphere(knot, 0.5, 1.0, Vector3(side * 0.03, -0.046, -0.004), _apron, "fabric")
		end.scale = Vector3(0.05, 0.096, 0.024)
		end.rotation = Vector3(0.12, 0, side * 0.42)


## Tied at the waist: wrapped around the belly, a pocket in front, a bow behind.
func _build_apron() -> void:
	_patch(0.35, 0.745, 1.3, 0.026, _apron)
	_patch(0.352, 0.375, 1.22, 0.031, _apron.darkened(0.1))
	if _has_bib:
		_patch(0.74, 0.975, 0.62, 0.024, _apron)
		for side: float in [-1.0, 1.0]:
			_line_down(side * 0.5, 0.96, 1.062, 0.018, _apron.darkened(0.1), 0.015, side * 0.95)
			_round_button(side * 0.5, 0.945, CookClothes.GOLD, 0.017, "enamel", 0.028)
	_patch(0.47, 0.625, 0.42, 0.036, _apron.lightened(0.12))
	_patch(0.602, 0.632, 0.43, 0.042, _apron.darkened(0.06))
	# A towel through the belt.
	var towel := Shapes.pivot(_upper, _on_jacket(2.25, 0.665, 0.036))
	towel.rotation = Vector3(-0.04, -2.25, 0.03)
	Shapes.rbox(towel, Vector3(0.105, 0.2, 0.022), Vector3(0, -0.035, 0), CookClothes.CREAM, 0.01, "fabric")
	Shapes.rbox(towel, Vector3(0.085, 0.14, 0.02), Vector3(0.018, 0.0, -0.014), CookClothes.CREAM, 0.009, "fabric")
	for y: float in [-0.1, -0.118]:
		Shapes.rbox(towel, Vector3(0.107, 0.008, 0.024), Vector3(0, y, 0), _apron.darkened(0.05), 0.003, "fabric")
	_band(0.722, 0.764, 0.034, _apron.darkened(0.1))
	var bow := Shapes.pivot(_upper, _on_jacket(PI, 0.742, 0.036))
	for side: float in [-1.0, 1.0]:
		var loop := Shapes.sphere(bow, 0.5, 1.0, Vector3(side * 0.052, 0.006, 0.004), _apron, "fabric")
		loop.scale = Vector3(0.1, 0.066, 0.034)
		loop.rotation.z = side * 0.3
		var end := Shapes.sphere(bow, 0.5, 1.0, Vector3(side * 0.03, -0.072, 0.012), _apron, "fabric")
		end.scale = Vector3(0.034, 0.13, 0.018)
		end.rotation = Vector3(-0.1, 0, side * 0.22)
	Shapes.sphere(bow, 0.5, 1.0, Vector3(0, 0, 0.012), _apron.darkened(0.1), "fabric").scale = Vector3(0.044, 0.048, 0.036)


## `reach` (0 to 1) stretches the arms toward what the cook takes.
## `height`: how far the feet are from the ground, in a jump.
func animate(delta: float, walk: WalkCycle, reach: float, height: float) -> void:
	_time += delta
	_holding = move_toward(_holding, 0.0 if _grips.is_empty() else 1.0, delta * (4.0 if _grips.is_empty() else 6.0))
	_landing = move_toward(_landing, 0.0, delta * 4.5)
	var was_up := _air > 0.5
	_air = move_toward(_air, 1.0 if height > 0.06 and not is_carried else 0.0, delta * 14.0)
	if was_up and _air <= 0.5:
		_landing = 1.0
	var on := smoothstep(0.0, 1.0, walk.amount)
	var turned := walk.heading - global_rotation.y
	_way = _way.lerp(Vector2(sin(turned), -cos(turned)), minf(1.0, 12.0 * delta))  # x = to the right, y = forward

	# Hips: low when the weight is on a leg, high between two steps, when both feet are up.
	var beat := walk.phase()
	var down := walk.ground
	var rise := 0.5 - 0.5 * cos(2.0 * (beat - PI * down))
	var crouch := 0.09 * sin(_landing * PI) * (1.0 - low) + CROUCH * low
	_hips.position = Vector3(-0.022 * sin(beat) * on, HIP + lerpf(0.0, lerpf(-0.05, -0.07, walk.run) + rise * lerpf(0.085, 0.15, walk.run), on * (1.0 - low)) - crouch, 0)
	_hips.rotation.y = -0.22 * cos(beat) * on * _way.y
	for i in 2:
		_step(i, walk, on, down)

	# The chest turns against the hips, leans where the cook goes, and rocks over each foot.
	var lean := lerpf(0.09, 0.24, walk.run) * on
	_leaning = move_toward(_leaning, 1.0 - stretch if _grips.size() == 2 and _grips[0] != null else 0.0, delta * 4.0)
	_upper.rotation = Vector3(-0.12 * reach - bend - CROUCH_BENDS * low - LEANS * _leaning - lean * _way.y, 0.2 * cos(beat) * on * _way.y * (1.0 - 0.7 * _holding),
		0.055 * sin(beat) * on * (1.0 - 0.5 * _holding) - lean * 0.7 * _way.x)
	_upper.position = _hips.position - Basis.from_euler(_upper.rotation) * Vector3(0, HIP, 0)  # it bends at the hips
	var squash := 0.05 * (rise - 0.5) * on - 0.06 * sin(_landing * PI) + 0.045 * _air + 0.008 * sin(_time * 2.2) * (1.0 - on) - CROUCH_FOLDS * low
	_upper.scale = Vector3(1.0 - squash * 0.5, 1.0 + squash, 1.0 - squash * 0.5)
	# The head stays level and looks ahead; the hat follows a little late.
	_head.rotation = Vector3(-_upper.rotation.x * 0.8 - 0.2 * reach, -_upper.rotation.y, -_upper.rotation.z * 0.7)
	_hat.rotation = Vector3(-0.03 * sin(2.0 * beat - 1.0) * on, 0, 0.03 * sin(beat - 0.8) * on)

	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var swing := side * cos(beat - 0.3) * on * _way.y  # against the leg of the same side
		var free := lerpf(swing * lerpf(0.7, 1.05, walk.run) + 0.12 * on * walk.run, 0.35, _air)
		CookArm.rest(_wrists[i], side)
		_arms[i].position = Vector3(side * SHOULDER.x, SHOULDER.y, 0) + SHRUG * stretch
		_arms[i].rotation = Vector3(free, 0, side * lerpf(SPLAY, 0.85, _air))  # all of it: what it held before turned it
		var bend := lerpf(0.12, lerpf(0.75, 1.4, walk.run) + 0.3 * maxf(0.0, swing), on)
		_elbows[i].rotation.x = lerpf(bend, 0.55, _air)
		if _holding > 0.0:
			if _held[i] != null:
				_grab(i, _held, _thumbs, _holding)
				if _open[i]:
					CookArm.close(_wrists[i], false)
		if _gripping > 0.0:
			_grab(i, _bar, _bar_thumbs, _gripping, ELBOWS_BAR if _bar_thumbs.is_empty() else ELBOWS_OUT)
		if _grips.is_empty():
			_arms[i].rotation.x += reach * 0.5
	if _riding > 0.0:
		if _seat == 2:
			_on_scooter()
		else:
			_ride_along(walk)
		if _gripping > 0.0:
			for i in 2:
				_grab(i, _bar, _bar_thumbs, _gripping, ELBOWS_BAR if _bar_thumbs.is_empty() else ELBOWS_OUT)
	if fall > 0.0:
		_lie_down()
	elif _gripping <= 0.0:
		_keep_out()
	_shadow.position.y = 0.03 - height / BUILD.y


## Its own shadow on the ground, unless what it is on makes it.
func show_shadow(shown: bool) -> void:
	_shadow.visible = shown


## Free arms go around the jacket, never through it: as far aside as it takes.
func _keep_out() -> void:
	for i in 2:
		if not _grips.is_empty() and _grips[i] != null:
			continue
		var side := -1.0 if i == 0 else 1.0
		for again in 9:
			var fore := _arms[i].transform * _elbows[i].transform
			var wrist := fore * _wrists[i].position
			var hand := fore * Vector3(0, -CookArm.LOWER, 0)
			var deep := maxf(_depth(hand), maxf(_depth(wrist), _depth(fore.origin.lerp(wrist, 0.5)))) + CLEAR
			deep = maxf(deep, _depth(fore.origin) - ELBOW_IN)
			if deep < 0.002:
				break
			if _holding > 0.0:  # just let go, so in front of the belly: straight away from it
				var out := Vector3(hand.x, 0, hand.z / FLAT).normalized() * deep
				var way := hand - _arms[i].position
				_arms[i].quaternion = Quaternion(way.normalized(), (way + out).normalized()) * _arms[i].quaternion
				continue
			_arms[i].quaternion = Quaternion(Vector3.BACK, side * deep * 2.6) * _arms[i].quaternion


## How far under the jacket a place is, seen from the chest; less than 0 = out of it.
func _depth(at: Vector3) -> float:
	if at.y < FIGURE[0].y or at.y > FIGURE[-1].y:
		return -1.0
	var wide := _girth(at.y)
	return (1.0 - Vector2(at.x, at.z / FLAT).length() / wide) * wide * FLAT


## Their feet slip ahead, they land sitting, then on their back. To get up they sit first, then push on their legs.
func _lie_down() -> void:
	var low := fall * fall if is_falling else smoothstep(0.0, 0.62, fall)
	var back := smoothstep(0.3, 1.0, fall) if is_falling else smoothstep(0.5, 1.0, fall)
	var kick := sin(PI * fall) if is_falling else 0.0
	var pushes := 0.0 if is_falling else sin(PI * low)
	var on := smoothstep(0.0, 0.15, fall)
	_hips.position = Vector3(0, lerpf(HIP, LIES, low), 0.1 * kick)
	_hips.rotation = Vector3.ZERO
	_upper.rotation = Vector3(ON_BACK * back - 0.5 * pushes, 0, 0)
	_upper.position = _hips.position - Basis.from_euler(_upper.rotation) * Vector3(0, HIP, 0)
	_upper.scale = Vector3.ONE
	_head.rotation = Vector3(-0.3 * back - _upper.rotation.x * 0.25 * (1.0 - back), 0, 0.05 * sin(_time * 5.0) * back)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var ahead := lerpf(0.0, 1.5, low) + 0.55 * kick + 0.35 * pushes
		var knee := -0.12 * low - 0.5 * kick - 1.5 * pushes
		_legs[i].rotation = _legs[i].rotation.lerp(Vector3(ahead, 0, side * 0.16 * low), on)
		_knees[i].rotation.x = lerpf(_knees[i].rotation.x, knee, on)
		_feet[i].rotation.x = lerpf(_feet[i].rotation.x, 0.15 * low - (ahead + knee) * (1.0 - low), on)
		_arms[i].rotation = _arms[i].rotation.lerp(Vector3(lerpf(0.5 * kick, -0.1, back), 0, side * (0.35 + 0.75 * low + 0.7 * kick)), on)
		_elbows[i].rotation.x = lerpf(_elbows[i].rotation.x, 0.2 + 0.4 * kick, on)


## The hands again on what they hold, once it has moved: nothing is late.
func regrip(places: Array, thumbs: Array) -> void:
	if not places.is_empty():
		_held_here = _here(places, thumbs)
	if _gripping > 0.0 or _riding > 0.0 or fall > 0.0 or places.is_empty():
		return
	for i in 2:
		if places[i] != null and _holding > 0.0:
			_grab(i, places, thumbs, _holding)
			if _open[i]:
				CookArm.close(_wrists[i], false)


## On the flat trolley, in one of its two places, on a scooter (2), or off it. `speed`: how fast it rolls.
func ride(delta: float, seat: int, speed: float) -> void:
	_riding = move_toward(_riding, 1.0 if seat >= 0 else 0.0, delta * 5.0)
	_cheer = move_toward(_cheer, 1.0 if speed > FAST_RIDE else 0.0, delta * 3.5)
	if seat >= 0:
		_seat = seat


## One foot in front of the other on the deck; the right one pushes while it rolls.
func _on_scooter() -> void:
	var share := smoothstep(0.0, 1.0, _riding)
	var beat := _time * 6.5
	var pushes := _cheer * (0.5 - 0.5 * cos(beat * 0.5))
	_hips.position.y = lerpf(_hips.position.y, HIP - 0.03, share)
	_upper.rotation = _upper.rotation.lerp(Vector3(-0.12 - 0.08 * pushes, 0, 0), share)
	_upper.position = _hips.position - Basis.from_euler(_upper.rotation) * Vector3(0, HIP, 0)
	_head.rotation.x = lerpf(_head.rotation.x, -_upper.rotation.x * 0.8, share)
	for i in 2:
		var ahead := 0.42 if i == 0 else lerpf(-0.12, 0.1 + 0.6 * sin(beat), pushes)
		var knee := -0.4 if i == 0 else lerpf(-0.32, -0.25 - 0.3 * maxf(0.0, cos(beat)), pushes)
		var inward := 0.2 if i == 0 else lerpf(-0.2, 0.12, pushes)
		_legs[i].rotation = _legs[i].rotation.lerp(Vector3(ahead, 0, inward), share)
		_knees[i].rotation.x = lerpf(_knees[i].rotation.x, knee, share)
		_feet[i].rotation.x = lerpf(_feet[i].rotation.x, -ahead - knee, share)


## In front they sit, legs ahead, and throw their arms up when it goes fast; behind, they stand on
## bent knees, one foot ahead, arms out.
func _ride_along(_walk: WalkCycle) -> void:
	var share := smoothstep(0.0, 1.0, _riding)
	var sits := _seat == 0
	var rock := sin(_time * (9.0 if _cheer > 0.5 else 2.6))
	var high := SITTING if sits else HIP - 0.05 + 0.012 * rock * _cheer
	_hips.position.y = lerpf(_hips.position.y, high, share)
	_upper.rotation = _upper.rotation.lerp(Vector3(-0.06 if sits else -0.03, 0, 0.03 * rock), share)
	_upper.position = _hips.position - Basis.from_euler(_upper.rotation) * Vector3(0, HIP, 0)
	_head.rotation.x = lerpf(_head.rotation.x, -_upper.rotation.x * 0.8, share)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var ahead := 1.38 + 0.06 * sin(_time * 5.0 + i * PI) if sits else (0.75 if i == 0 else 0.05)
		var knee := lerpf(-1.5, -0.12, kick) if sits else (-0.62 if i == 0 else -0.72)
		_legs[i].rotation = _legs[i].rotation.lerp(Vector3(ahead, 0, side * (0.12 if sits else 0.1)), share)
		_knees[i].rotation.x = lerpf(_knees[i].rotation.x, knee, share)
		_feet[i].rotation.x = lerpf(_feet[i].rotation.x, lerpf(0.3, 0.1, kick) if sits else -ahead - knee, share)
		var rest := Vector3(0.75, 0, side * 0.12) if sits else Vector3(0.25, 0, side * (0.75 + 0.1 * side * rock))
		var up := Vector3(0.35 + 0.12 * rock, 0, side * (2.45 + 0.12 * rock)) if sits else Vector3(0.1, 0, side * (1.3 + 0.16 * side * rock))
		_arms[i].rotation = _arms[i].rotation.lerp(rest.lerp(up, _cheer), share)
		_elbows[i].rotation.x = lerpf(_elbows[i].rotation.x, lerpf(0.45, 0.15, _cheer), share)


## Hands on what they carry: left, then right, `null` for one that is free; none = nothing.
## `thumbs`: which way they point; none = toward each other.
func hold(grips: Array, thumbs := [], open := [false, false]) -> void:
	_grips = grips
	_open = open
	if grips.is_empty():
		if not _held_here.is_empty():
			_held = _there(_held_here[0])
			_thumbs = _ways_there(_held_here[1])
		return
	_held = grips
	_thumbs = thumbs
	_held_here = _here(grips, thumbs)


## Both hands on the trolley's push bar, or letting go of it.
func hold_bar(delta: float, pushing: bool, bar: Array, thumbs := []) -> void:
	_gripping = move_toward(_gripping, 1.0 if pushing else 0.0, delta * 5.0)
	if pushing:
		_bar = bar
		_bar_thumbs = thumbs
		_bar_here = _here(bar, thumbs)
	elif not _bar_here.is_empty():
		_bar = _there(_bar_here[0])
		_bar_thumbs = _ways_there(_bar_here[1])


## Places and directions of the world as this body sees them, and back.
func _here(places: Array, ways: Array) -> Array:
	var turned := global_basis.inverse()
	return [places.map(func(at): return null if at == null else to_local(at)), ways.map(func(way): return turned * way)]


func _there(places: Array) -> Array:
	return places.map(func(at): return null if at == null else to_global(at))


func _ways_there(ways: Array) -> Array:
	return ways.map(func(way): return global_basis * way)


## A hand goes round one of the places to hold.
func _grab(i: int, places: Array, thumbs: Array, share: float, elbows := ELBOWS_OUT) -> void:
	var there := _upper.global_basis.inverse()
	var inward := Vector3.ZERO
	if places[1 - i] != null:
		inward = (there * (places[1 - i] - places[i])).normalized()
	var thumb: Vector3 = inward if thumbs.is_empty() else (there * thumbs[i]).normalized()
	_reach_for(i, _upper.to_local(places[i]), share, thumb, inward, elbows)


## From the places where hands should be to where they are, the longer way of the two.
func misses(places: Array) -> Vector3:
	var out := Vector3.ZERO
	for i in 2:
		if places.size() == 2 and places[i] != null and _holding >= 1.0:
			var side := -1.0 if i == 0 else 1.0
			var off: Vector3 = _wrists[i].global_transform * (CookArm.ROUND * Vector3(-side, 1, 1)) - places[i]
			if off.length() > out.length():
				out = off
	return out


## Bends an arm so that its hand is around `point`, its thumb toward `thumb`, seen from the chest. `share`: how far it has got.
func _reach_for(i: int, point: Vector3, share: float, thumb: Vector3, inward: Vector3, elbows := ELBOWS_OUT) -> void:
	share = smoothstep(0.0, 1.0, share)
	var side := -1.0 if i == 0 else 1.0
	var way := point - _arms[i].position
	var arm_from := _arms[i].quaternion
	var elbow_from := _elbows[i].rotation.x
	var turned := Quaternion(Vector3.UP, side * CookArm.TURNED)
	var aside := lerpf(elbows, 0.35, stretch)  # …and further, for an elbow that would go in the jacket
	for again in 8:  # how the wrist turns depends on the arm, and the arm on where that brings the hand
		var held := CookArm.inside(turned, side)
		var lower := held.length()
		var upper := CookArm.UPPER
		var far := clampf(way.length(), 0.1, upper + lower - 0.001)
		var at_shoulder := acos(clampf((upper * upper + far * far - lower * lower) / (2.0 * upper * far), -1.0, 1.0))
		var at_elbow := PI - acos(clampf((upper * upper + lower * lower - far * far) / (2.0 * upper * lower), -1.0, 1.0))
		var arm := Quaternion.from_euler(Vector3(atan2(-way.z, -way.y) - at_shoulder, 0, atan2(way.x, Vector2(way.y, way.z).length())))
		var elbow := at_elbow - atan2(-held.z, -held.y)
		# A bent arm held aside points a little off: turned so that the hand is right there.
		var hand := arm * (Vector3(0, -upper, 0) + Quaternion(Vector3.RIGHT, elbow) * held)
		arm = Quaternion(hand.normalized(), way.normalized()) * arm
		arm = Quaternion(way.normalized(), -side * aside) * arm
		var deep := _depth(_arms[i].position + arm * Vector3(0, -upper * 0.8, 0)) - ELBOW_IN
		if deep > 0.0:
			aside = minf(aside + deep * 5.0, 1.3)
		_arms[i].quaternion = arm_from.slerp(arm, share)
		_elbows[i].rotation.x = lerpf(elbow_from, elbow, share)
		if again < 7:
			turned = turned.slerp(CookArm.grasp(Basis(arm * Quaternion(Vector3.RIGHT, elbow)), thumb, inward, side), 0.8)
	_wrists[i].quaternion = Quaternion(Vector3.UP, side * CookArm.TURNED).slerp(turned, share)
	CookArm.close(_wrists[i], share > 0.6)


## How far the chest is above its place at rest: what is held moves with it.
func lift() -> float:
	return _upper.position.y * BUILD.y


## …and how much of it is from crouching.
func lowers() -> float:
	return CROUCH * low * BUILD.y


## Bends a leg so that its foot follows its path, whichever way the cook goes.
func _step(i: int, walk: WalkCycle, on: float, down_share: float) -> void:
	var path := walk.foot(-1.0 if i == 0 else 1.0, down_share)
	var forward := path.x * REACH * _way.y * on
	var across := path.x * 0.1 * _way.x * on
	var lifted := path.y * lerpf(0.12, 0.2, walk.run) * on
	var toes := path.z * on * _way.y
	# In the air: both knees a little bent, one foot ahead, toes down.
	forward = lerpf(forward, 0.07 if i == 0 else -0.07, _air)
	lifted = lerpf(lifted, 0.1 if i == 0 else 0.05, _air)
	toes = lerpf(toes, -0.3, _air)
	forward -= CROUCH_BACK * low
	var down := maxf(0.1, _hips.position.y - ANKLE - lifted)
	var far := clampf(Vector2(forward, down).length(), 0.12, THIGH + SHIN - 0.0005)
	var at_hip := acos(clampf((THIGH * THIGH + far * far - SHIN * SHIN) / (2.0 * THIGH * far), -1.0, 1.0))
	var at_knee := PI - acos(clampf((THIGH * THIGH + SHIN * SHIN - far * far) / (2.0 * THIGH * SHIN), -1.0, 1.0))
	_legs[i].rotation = Vector3(atan2(forward, down) + at_hip, 0, atan2(across, down))
	_knees[i].rotation.x = -at_knee
	_feet[i].rotation.x = at_knee - _legs[i].rotation.x + toes


## Eyes that are inside their head see nothing of it.
func show_head_to(eyes: Camera3D) -> void:
	_head.visible = eyes == null or eyes.global_position.distance_to(_head.to_global(Vector3(0, SKULL, 0))) > IN_HEAD


## How far ahead their head goes, by how much they lean.
func leans_over() -> float:
	return maxf(0.0, sin(-_upper.rotation.x)) * 0.9
