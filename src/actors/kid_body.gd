extends Node3D
## What a canteen kid looks like, and how they move: a big round head on a
## small body, simple arms, little thin legs, plain dot eyes. Clothes are in
## kid_clothes.gd, hair in kid_hair.gd, glasses, caps and so on in kid_extras.gd.
## The kid faces +z.

const Picket = preload("res://src/art/picket.gd")
const Config = preload("res://src/game/config.gd")
const Items = preload("res://src/game/items.gd")
const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Settle = preload("res://src/art/settle.gd")
const Materials = preload("res://src/art/materials.gd")
const Tableware = preload("res://src/art/tableware.gd")
const LunchBag = preload("res://src/art/lunch_bag.gd")
const KidHair = preload("res://src/actors/kid_hair.gd")
const KidClothes = preload("res://src/actors/kid_clothes.gd")
const KidExtras = preload("res://src/actors/kid_extras.gd")
const WalkCycle = preload("res://src/actors/walk_cycle.gd")
const Lighting = preload("res://src/world/lighting.gd")
const Characters = preload("res://src/game/characters.gd")
const Carafe = preload("res://src/world/carafe.gd")

const HIP := 0.48  # also the height of the benches
const WAIST := 0.18  # the torso's drawing starts this much lower than it stands
const MOUTH := -0.115
const TRAY := 0.88  # smaller than in a cook's hands
const BAG_IN_ARMS := Vector3(0, 0.67, 0.25)
const TRAY_IN_HANDS := Vector3(0, 0.69, 0.335)  # against the belly; grows with the kid, like their arms
const TRAY_ON_RAILS := Vector3(0, 0.78, 0.345)  # slid along the counter, whatever the kid's size
const COUNTER_LINE := -4.5  # closer to the counter than this, trays rest on the rails
const SIGN_HAND := Vector3(0.3, 0.78, 0.34)  # in front of the hair, whatever its size
const OVER_HAIR := 0.07  # from there to the board
const ARM := 0.268
const CARAFE_IN_HANDS := Vector3(0, 0.6, 0.29)
const SEAT := 0.045  # how high the hips are, sitting on the floor
const SLIP := 0.32  # seconds to land there…
const UP_AGAIN := 0.45  # …and to stand up
const SEATED := ["eating", "hurt"]
const TRAY_SEATED := 0.775  # on the table, whatever the kid's size

const WIDE := ["afro", "braids", "under_hat_braids"]  # these are not the tallest ones: they would not fit through doors
const STYLES := ["bob", "short", "curls", "braids", "spikes", "long", "crop", "bun", "under_hat_short", "wavy", "bowl", "two_buns", "afro", "under_hat_long", "ponytail"]
const HIDE_EARS := ["bob", "long", "wavy"]
const BEANIES := [Color(0.96, 0.57, 0.34), Color(0.91, 0.38, 0.4), Color(0.37, 0.64, 0.86)]
const MOUTH_COLOR := Color(0.55, 0.2, 0.22)

## Where things are on the counter (serving_line.gd, canteen.gd).
const ON_THE_COUNTER := {"tray": Vector3(-3.6, 0.81, -3.2), "cutlery": Vector3(-2.8, 0.93, -3.26), "glass": Vector3(-3.25, 0.88, -2.9)}
const FARTHEST := 0.6  # from their chest
const LEANS := 0.32

var meal := {}  # the pieces of the tray, see tableware.gd
var gets := 1.0  # 0 to 1: the plate comes from the counter to the tray
var _served := {}  # where plate and food are on it
var _taking := ""
var _taking_for := 0.0
var _rests := {}  # where the cutlery and the glass are on the tray
var tray_at := Vector3.INF  # where the tray waits, when they are not holding it

var _foods := []  # what is shown on the plate
var _carafe: Carafe
var _plasters: Array[Node3D] = []
var _crown: Node3D
var _bag: Node3D
var _in_bag: Variant = null
var _character := ""
var _extras := []  # what is shown of the starter and the dessert
var _outfit := ""
var _clothes: KidClothes
var _extra := ""
var _style := ""
var _skin: Color
var _hair: Color
var _walk: WalkCycle
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _upper: Node3D
var _torso: Node3D
var _head: Node3D
var _eyes: Array[Node3D] = []
var _brows: Array[Node3D] = []
var _mouth: Array[Node3D] = []
var _sign: Node3D  # only on strike
var _sign_for := ""
var _time := 0.0
var _blink_in := 2.0
var _sitting := 0.0
var _down := 0.0  # 1 = sitting on the floor
var _fallen_for := 0.0
var _on_rails := 0.0


func build(kid_id: int, start: Vector3, character: String) -> void:
	_character = character
	_walk = WalkCycle.new(start, 4.5)
	_time = kid_id * 1.7  # so they don't all move together
	var outfits := KidClothes.WEAR.keys()
	_outfit = outfits[kid_id % outfits.size()]
	_style = STYLES[(kid_id * 7 + int(kid_id / 12.0)) % STYLES.size()]  # so the same clothes come with other hair
	_extra = KidExtras.pick(kid_id, _style, _outfit, character)
	if _extra == "cap" and not _style.begins_with("under_hat"):
		_style = "under_hat_short"
	_skin = Palette.SKINS[kid_id % Palette.SKINS.size()]
	_hair = Palette.HAIR[int(kid_id / 2.0) % Palette.HAIR.size()]
	_clothes = KidClothes.new(_outfit, _skin)
	scale = Vector3.ONE * minf(0.9 + (kid_id % 5) * 0.05, 1.0 if _style in WIDE else 1.1)

	Shapes.shadow(self, Vector2(0.36, 0.3), Vector3(0, 0.008, 0), 0.16, 0.5, true)
	for x: float in [-0.065, 0.065]:
		_build_leg(x)
	_upper = Shapes.pivot(self)
	_torso = Shapes.pivot(_upper, Vector3(0, WAIST, 0))
	_once(_torso, "torso|%s|%s|%s" % [_outfit, _character, _extra == "scarf"], _build_torso)
	for x: float in [-0.185, 0.185]:
		_build_arm(x)
	_head = Shapes.pivot(_torso, Vector3(0, 0.62, 0))
	_build_head(kid_id)
	Materials.add_rim(self)
	meal = Tableware.meal(_upper, [], TRAY_IN_HANDS)
	meal.tray.scale = Vector3.ONE * TRAY
	for piece in ["plate", "food"]:
		_served[piece] = meal[piece].position
	for piece: String in ["cutlery", "glass"]:
		_rests[piece] = meal[piece].position
	_carafe = Carafe.new()
	_carafe.position = CARAFE_IN_HANDS
	_carafe.visible = false
	_upper.add_child(_carafe)
	Lighting.belongs_to_hall(self)


# --- Building ---

## Kids who look the same share their pieces, each part in one: a full hall stays light to draw.
func _once(part: Node3D, key: String, make: Callable) -> void:
	key = "kid|" + key
	if Settle.again(part, key):
		return
	make.call()
	Materials.add_rim(part)
	Settle.whole(part, key)


func _build_torso() -> void:
	_clothes.dress_torso(_torso, _extra == "scarf")
	_dress_character()


## Something to tell each character by, whatever they wear.
func _dress_character() -> void:
	match _character:
		Characters.HUNGRY:  # a napkin round the neck
			var bib := Shapes.rbox(_torso, Vector3(0.21, 0.2, 0.014), Vector3(0, 0.52, 0.163), Palette.COTTON, 0.007, "fabric")
			bib.rotation.x = -0.1
			for x: float in [-0.06, 0.0, 0.06]:
				Shapes.rbox(bib, Vector3(0.012, 0.18, 0.004), Vector3(x, 0, 0.007), Palette.RED, 0.002, "fabric")
			_clothes.band(0.625, 0.105, 0.03, Palette.COTTON, "fabric")
		Characters.POLITE:  # a bow tie
			for side: float in [-1.0, 1.0]:
				var wing := Shapes.sphere(_torso, 0.036, 0.062, Vector3(side * 0.04, 0.598, 0.152), Palette.RED, "fabric")
				wing.scale = Vector3(1.15, 1.0, 0.45)
			Shapes.sphere(_torso, 0.018, 0.034, Vector3(0, 0.598, 0.166), Palette.RED.darkened(0.2), "fabric")
		Characters.HURRIED:  # a school bag, never taken off
			var bag := Shapes.rbox(_torso, Vector3(0.26, 0.27, 0.12), Vector3(0, 0.44, -0.2), Palette.BLUE, 0.035, "fabric")
			Shapes.rbox(bag, Vector3(0.27, 0.13, 0.13), Vector3(0, 0.075, -0.004), Palette.BLUE.darkened(0.16), 0.03, "fabric")
			Shapes.rbox(bag, Vector3(0.05, 0.045, 0.02), Vector3(0, 0.005, -0.068), Palette.YELLOW, 0.008)
			for x: float in [-0.1, 0.1]:
				Shapes.rbox(_torso, Vector3(0.034, 0.2, 0.016), Vector3(x, 0.52, 0.148), Palette.BLUE.darkened(0.16), 0.007, "fabric")


func _plaster(parent: Node3D, at: Vector3, turn: Vector3, scale_by := 1.0) -> Node3D:
	var strip := Shapes.rbox(parent, Vector3(0.075, 0.027, 0.008), at, Color(0.93, 0.72, 0.55), 0.004, "fabric")
	strip.rotation = turn
	strip.scale = Vector3.ONE * scale_by
	Shapes.rbox(strip, Vector3(0.026, 0.024, 0.004), Vector3(0, 0, 0.004), Palette.COTTON, 0.002, "fabric")
	return strip


## A thin leg on its hip, a turned-down sock and a shoe with a white sole.
func _build_leg(x: float) -> void:
	var hip := Shapes.pivot(self, Vector3(x, HIP, 0))
	_legs.append(hip)
	_once(hip, "leg|%s|%s" % [_outfit, _skin], _clothes.dress_leg.bind(hip))


## Sleeve, cuff and a round hand, on a shoulder.
func _build_arm(x: float) -> void:
	var shoulder := Shapes.pivot(_torso, Vector3(x, 0.58, 0))
	_arms.append(shoulder)
	_once(shoulder, "arm|%s|%s" % [_outfit, _skin], _clothes.dress_arm.bind(shoulder))


## A big round head: rosy cheeks (and freckles for some) are painted on it.
func _build_head(kid_id: int) -> void:
	var skull := Shapes.pivot(_head, Vector3(0, 0.33, 0))
	var still := Shapes.pivot(skull)
	Shapes.sphere(skull, 0.33, 0.66, Vector3.ZERO, _skin, "face_freckles" if kid_id % 3 == 1 else "face").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hair := Shapes.part(skull, KidHair.mesh(_style), Vector3.ZERO, _hair, "hair")
	hair.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cast_round_shadow(skull, hair.mesh.get_aabb())
	_once(still, "head|%s|%s|%s|%s|%s" % [_worn_with_hair(kid_id), _style in HIDE_EARS, _skin, _extra, _character == Characters.CLUMSY], _dress_head.bind(still, kid_id))
	for x: float in [-1.0, 1.0]:
		_eyes.append(Shapes.sphere(skull, 0.028, 0.05, Vector3(x * 0.11, 0, 0.306), Palette.INK))
		var brow := Shapes.rbox(skull, Vector3(0.06, 0.013, 0.012), Vector3(x * 0.112, 0.072, 0.305), _hair.darkened(0.25), 0.006)
		brow.rotation.x = -0.2
		_brows.append(brow)
	for x: float in [-0.022, 0.0, 0.022]:
		_mouth.append(Shapes.rbox(skull, Vector3(0.026, 0.013, 0.01), Vector3(x, MOUTH, 0.309), MOUTH_COLOR, 0.005))


## The shadow of a head is soft: a simple egg makes it, not thousands of curls.
func _cast_round_shadow(skull: Node3D, hair: AABB) -> void:
	var egg := SphereMesh.new()
	egg.radial_segments = 20
	egg.rings = 10
	var it := MeshInstance3D.new()
	it.mesh = egg
	it.position = hair.get_center()
	it.scale = hair.size * 0.97
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	skull.add_child(it)


## Ears, nose, and what they wear on their head.
func _dress_head(skull: Node3D, kid_id: int) -> void:
	for x: float in [-1.0, 1.0]:
		if not _style in HIDE_EARS:  # which hides the ears
			var ear := Shapes.sphere(skull, 0.055, 0.11, Vector3(x * 0.325, -0.02, 0.01), _skin)
			ear.scale = Vector3(0.6, 1, 0.8)
			Shapes.sphere(skull, 0.03, 0.06, Vector3(x * 0.345, -0.02, 0.025), _skin.darkened(0.12)).scale.x = 0.5
	Shapes.sphere(skull, 0.024, 0.034, Vector3(0, -0.05, 0.328), _skin.darkened(0.07))
	if _character == Characters.CLUMSY:  # already a plaster on the cheek
		_plaster(skull, Vector3(-0.15, -0.105, 0.281), Vector3(0.2, -0.48, 0.5), 1.15)
	_dress_hair(skull, kid_id)
	KidExtras.add(skull, _extra, MOUTH)


## Which of them, "" for none: kids with the same share the piece, whatever their hair.
func _worn_with_hair(kid_id: int) -> String:
	if _style.begins_with("under_hat"):
		return "" if _extra == "cap" else "beanie%d" % (kid_id % 3)
	return _style if _style in ["bob", "braids", "bun"] else ""


## What goes with the hair (see kid_hair.gd).
func _dress_hair(skull: Node3D, kid_id: int) -> void:
	var pink := Color(0.93, 0.44, 0.6)
	match _style:
		"bob":
			Shapes.sphere(skull, 0.035, 0.07, Vector3(0.265, 0.2, 0.215), Palette.RED)  # a hair clip
		"braids":
			for side: float in [-1.0, 1.0]:
				Shapes.sphere(skull, 0.05, 0.08, Vector3(side * 0.362, 0.015, -0.07), pink, "fabric")
		"bun":
			Shapes.ring(skull, 0.06, 0.12, Vector3(0, 0.35, -0.05), pink, "fabric")
		"under_hat_long", "under_hat_short":
			if _extra != "cap":
				_add_beanie(skull, BEANIES[kid_id % 3])


## Knitted: a round dome, a rolled cuff and a pompom, worn a little to the back
## so that the fringe shows. The hair is made to slip under the cuff.
func _add_beanie(skull: Node3D, wool: Color) -> void:
	var hat := Shapes.pivot(skull)
	hat.rotation.x = -KidHair.HAT_TILT
	var dome := PackedVector2Array()
	for i in 13:
		var a := PI / 2.0 * i / 12.0
		dome.append(Vector2(0.366 * sin(a), 0.16 + 0.315 * cos(a)))
	Shapes.part(hat, Shapes.lathe(dome), Vector3.ZERO, wool, "knit")
	var cuff := Shapes.lathe(PackedVector2Array([Vector2(0.34, 0.215), Vector2(0.366, 0.224), Vector2(0.384, 0.212), Vector2(0.392, 0.185),
		Vector2(0.392, 0.155), Vector2(0.385, 0.13), Vector2(0.368, 0.118), Vector2(0.33, 0.122)]))
	Shapes.part(hat, cuff, Vector3.ZERO, wool.darkened(0.1), "knit")
	Shapes.sphere(hat, 0.075, 0.145, Vector3(0, 0.505, 0), Palette.COTTON, "knit")


# --- Moving ---

## `state` and `mood` come from the kid; `left` is the patience left, 0 to 1.
func animate(delta: float, at: Vector3, state: String, mood: int, left: float) -> void:
	_time += delta
	_walk.update(at, delta)
	var idle := 1.0 - _walk.amount
	_sitting = move_toward(_sitting, 1.0 if state in SEATED else 0.0, delta * 4.0)

	var swing := _walk.swing()
	_legs[0].rotation.x = lerpf(swing, -1.45, _sitting)
	_legs[1].rotation.x = lerpf(-swing, -1.45, _sitting)
	if state == "queue" and (left < 0.35 or _character == Characters.HURRIED):
		_legs[1].rotation.x -= absf(sin(_time * 7.0)) * 0.25 * idle  # an impatient foot

	_upper.position.y = _walk.bob()
	_upper.rotation.z = _walk.sway()
	_bend(0.16 * _walk.amount if _character == Characters.HURRIED else 0.0)
	var at_counter := state in ["queue", "choosing"] and at.z > COUNTER_LINE and not _walk.is_walking()
	_on_rails = move_toward(_on_rails, 1.0 if at_counter else 0.0, delta * 4.0)
	var there := TRAY_IN_HANDS.lerp(TRAY_ON_RAILS / scale.y, smoothstep(0.0, 1.0, _on_rails))
	meal.tray.position = there.lerp(Vector3(0, TRAY_SEATED / scale.y, 0.44), _sitting)
	if tray_at.is_finite():
		meal.tray.global_position = tray_at + Vector3(0, 0.02, 0)
		meal.tray.global_rotation = Vector3.ZERO
	else:
		meal.tray.rotation = Vector3.ZERO
	# Arms hang along the body, or hold the tray by its sides.
	for i in 2:
		if _carafe.visible:
			_reach(i, _carafe.position + Vector3((i * 2 - 1) * 0.085, 0.09, 0.0))
		elif meal.tray.visible and not tray_at.is_finite():
			_hold_tray(i)
		elif _bag != null:
			_hug_bag()
		else:
			_arms[i].rotation = Vector3(swing * (0.8 if i == 1 else -0.8), 0, 0)
			_arms[i].scale = Vector3.ONE

	_animate_taking(delta)
	_fall(delta, state == "fall")

	_head.rotation = Vector3(0, sin(_time * 0.7) * 0.35, sin(_time * 0.45) * 0.08) * idle * (1.0 - _sitting)
	_animate_face(delta, mood, left)
	if state == "eating":
		_animate_eating()
	elif state == "hurt":
		_animate_hurt()
	elif state == "wild":
		_animate_wild()
	elif state == "fight":
		_animate_fight()
	elif state == "fall":
		var landed := smoothstep(0.7, 1.0, _down)
		for i in 2:  # thrown up, then on the floor behind
			_arms[i].scale = Vector3.ONE
			_arms[i].rotation = Vector3(lerpf(-2.3, 0.75, landed), 0, (-0.45 if i == 0 else 0.45))
		_head.rotation = Vector3(0.15 * landed, 0, 0.13 * sin(_time * 7.0) * landed)
	elif state == "washing":
		_animate_washing()
	elif state == "strike" and _sign != null:
		_animate_strike()


## Feet slip ahead and they land sitting on the floor; they are up again when the fall ends.
func _fall(delta: float, falls: bool) -> void:
	_fallen_for = _fallen_for + delta if falls else 0.0
	var is_down := falls and _fallen_for < Config.FALL_TIME - UP_AGAIN
	_down = move_toward(_down, 1.0 if is_down else 0.0, delta / (SLIP if is_down else UP_AGAIN))
	if _down == 0.0:
		rotation.x = 0.0
		position.y = 0.0
		return
	var low := _down * _down
	position.y = -(HIP - SEAT) * scale.y * low
	rotation.x = -0.4 * sin(PI * _down)  # flat again once they sit, or their feet would hang in the air
	_bend(-0.12 * low)
	for i in 2:
		_legs[i].rotation = Vector3(lerpf(_legs[i].rotation.x, -1.5, sqrt(_down)), (0.16 if i else -0.16) * low, 0)


## Forward, from the hips: the legs stay where they are.
func _bend(angle: float) -> void:
	_upper.rotation.x = angle
	_upper.position.z = -HIP * sin(angle)


## `foods`: what is in the bag they hug, null = none.
func show_bag(foods: Variant) -> void:
	if foods == _in_bag:
		return
	_in_bag = null if foods == null else foods.duplicate()
	if _bag != null:
		_bag.queue_free()
		_bag = null
	if foods != null:
		_bag = LunchBag.build(_upper, foods)
		Materials.add_rim(_bag)


## From the counter to their arms.
func _hug_bag() -> void:
	_bag.position = BAG_IN_ARMS + Vector3(0, 0.1, 0.25) * (1.0 - smoothstep(0.0, 1.0, gets))
	for i in 2:
		_reach(i, _bag.position + Vector3((i * 2 - 1) * LunchBag.HALF.x, -0.15, 0))


## What they reach for on the counter: "tray", "cutlery", "glass" or nothing.
func take(what: String) -> void:
	if what != _taking:
		_taking = what
		_taking_for = 0.0


## They lean over, and it goes from the counter to their hands, or to their tray.
func _animate_taking(delta: float) -> void:
	for piece: String in _rests:
		meal[piece].position = _rests[piece]
	if _taking == "":
		_pull_plate()
		return
	_taking_for += delta
	var t := minf(1.0, _taking_for / Config.TAKE_TIME)
	var out := sin(t * PI)
	_bend((LEANS if _taking == "tray" else 0.14) * out)
	meal.tray.rotation.x = -_upper.rotation.x  # flat, whatever they do
	var chest := Vector3(0, 0.6, 0)
	var there := chest + (_upper.to_local(ON_THE_COUNTER[_taking]) - chest).limit_length(FARTHEST)
	var home := smoothstep(0.5, 1.0, t)
	if _taking == "tray":
		if meal.tray.visible:
			meal.tray.position = there.lerp(meal.tray.position, home)
		for i in 2:
			if meal.tray.visible:
				_hold_tray(i)
			else:
				var side := i * 2.0 - 1.0
				_reach(i, Vector3(side * 0.22, 0.34, 0.05).lerp(there + Vector3(side * 0.18, 0, -0.07), out))
		return
	var it: Node3D = meal[_taking]
	if t > 0.5:
		it.global_position = _upper.to_global(there).lerp(it.global_position, home)
	var held: Vector3 = meal.tray.position + Vector3(Tableware.TRAY.x * TRAY / 2.0, 0, -0.07)
	_reach(1, held.lerp(there, sin(minf(1.0, t * 1.25) * PI / 2.0) if t < 0.8 else (1.0 - t) * 5.0) if t < 0.5 else _upper.to_local(it.global_position).lerp(held, smoothstep(0.85, 1.0, t)))


## The plate a cook holds out over the counter: a hand pulls it on the tray.
func _pull_plate() -> void:
	var off := Vector3(0, 0.05, 0.25) * (1.0 - smoothstep(0.0, 1.0, gets))
	for piece in ["plate", "food"]:
		meal[piece].position = _served[piece] + off
	if gets > 0.0 and gets < 1.0 and _bag == null:
		_reach(1, _upper.to_local(meal.plate.to_global(Vector3(-0.1, 0, -0.06))))


func _hold_tray(i: int) -> void:
	var side := -1.0 if i == 0 else 1.0
	var hand: Vector3 = meal.tray.position + Vector3(side * (Tableware.TRAY.x * TRAY / 2.0 + 0.004), -0.004, -0.07)
	_reach(i, hand)


## Puts a hand somewhere, from the middle of the body.
func _reach(i: int, hand: Vector3) -> void:
	var way: Vector3 = hand - (_torso.position + _arms[i].position)
	var turn := Basis(Quaternion(Vector3.DOWN, way.normalized()))
	_arms[i].basis = turn * Basis.from_scale(Vector3(1.0, clampf(way.length() / ARM, 0.85, 1.4), 1.0))


## Puts what was served on the plate.
func show_meal(foods: Array) -> void:
	if foods == _foods:
		return
	_foods = foods.duplicate()
	for piece in meal.food.get_children():
		piece.queue_free()
	Tableware.put_food(meal.food, foods)


## What they are on strike for ("" = they are not). `against`: their sign is a crossed vegetable instead.
func show_sign(food: String, against: bool) -> void:
	if food == _sign_for:
		return
	_sign_for = food
	if _sign != null:
		_sign.queue_free()
		_sign = null
	if food != "":
		_sign = Shapes.pivot(_upper)
		Picket.build(_sign, "raw_broccoli" if against else Items.icon_of_food(food), against, _top_of_head() + OVER_HAIR - SIGN_HAND.y)


## With the hair and the hat, from where the body starts.
func _top_of_head() -> float:
	var top := 0.0
	for piece: MeshInstance3D in _head.find_children("*", "MeshInstance3D", true, false):
		top = maxf(top, (_upper.global_transform.affine_inverse() * piece.global_transform * piece.get_aabb()).end.y)
	return top


## `n` = glasses in the carafe they carry, -1 = none.
func show_carafe(n: int) -> void:
	_carafe.visible = n >= 0
	_carafe.show_water(n)


## Of gold paper, for who found the charm in the galette.
func show_crown(on: bool) -> void:
	if not on or _crown != null:
		return
	_crown = Shapes.pivot(_eyes[0].get_parent(), Vector3(0, 0.36, -0.01))
	_crown.rotation = Vector3(-0.08, 0, 0.1)
	for i in 9:  # gold paper, a point and a dot on each panel
		var panel := Shapes.pivot(_crown)
		panel.rotation.y = i * TAU / 9.0
		Shapes.rbox(panel, Vector3(0.142, 0.085, 0.01), Vector3(0, 0, 0.19), Palette.YELLOW, 0.004)
		var point := Shapes.rbox(panel, Vector3(0.09, 0.09, 0.009), Vector3(0, 0.048, 0.19), Palette.YELLOW, 0.004)
		point.rotation.z = PI / 4.0
		Shapes.sphere(panel, 0.017, 0.034, Vector3(0, 0.02, 0.196), [Palette.RED, Palette.BLUE, Palette.GREEN][i % 3])
		Shapes.sphere(panel, 0.014, 0.028, Vector3(0, 0.112, 0.19), Palette.PAPER)


## On the finger they cut.
func show_plaster(on: bool) -> void:
	if on and _plasters.is_empty():
		_plasters.append(_plaster(_arms[1], Vector3(0, -0.275, 0.043), Vector3.ZERO, 0.95))


## Puts the starter and the dessert on the tray.
func show_extras(extras: Array) -> void:
	if extras == _extras:
		return
	_extras = extras.duplicate()
	for piece in meal.extras.get_children():
		piece.queue_free()
	for i in extras.size():
		Tableware.Food.helping(meal.extras, Vector3(0, 0, i * 0.095), extras[i]).scale *= 0.85


## Which way the kid walks, or null when standing.
func heading():
	return _walk.heading if _walk.is_walking() else null


## Bite after bite: a hand goes to the mouth, the kid leans in and chews.
func _animate_eating() -> void:
	var bite := pow(maxf(0.0, sin(_time * 3.2)), 2.0)
	for arm in _arms:
		arm.scale = Vector3.ONE
	_arms[1].rotation = Vector3(lerpf(-1.2, -2.5, bite), 0, lerpf(0.0, -0.45, bite))
	_arms[0].rotation = Vector3(-1.2, 0, 0)
	_head.rotation.x = 0.16 - 0.1 * bite
	for piece in _mouth:
		piece.scale.y = 1.0 + 1.2 * absf(sin(_time * 9.0)) * (1.0 - bite)


## Arms out and waving, head from side to side, a hop at each step.
func _animate_wild() -> void:
	for i in 2:
		_arms[i].scale = Vector3.ONE
		_arms[i].rotation = Vector3(0, 0, (-1.0 if i == 0 else 1.0) * (2.1 + 0.35 * sin(_time * 13.0 + i * 1.6)))
	_upper.position.y += 0.05 * absf(sin(_time * 11.0))
	_head.rotation = Vector3(-0.12, 0, 0.2 * sin(_time * 8.0))


## The sign goes up and down, the other fist too.
func _animate_strike() -> void:
	var up := absf(sin(_time * 5.0))
	_sign.position = SIGN_HAND + Vector3(0, 0.08 * up, 0)
	_sign.rotation = Vector3(0.03, 0, 0.05 * sin(_time * 5.0) - 0.05)
	_reach(1, _sign.position)
	_arms[0].scale = Vector3.ONE
	_arms[0].rotation = Vector3(0, 0, -2.3 + 0.5 * up)
	_upper.position.y += 0.035 * up


## Over the sink, one hand around the other.
func _animate_washing() -> void:
	_bend(0.2)
	for i in 2:
		var a := _time * 9.0 + i * PI
		_reach(i, _upper.to_local(to_global(Vector3((i * 2 - 1) * 0.03 + 0.012 * cos(a), 0.74, 0.4 + 0.02 * sin(a)))))
	_head.rotation.x = 0.2


## Pushing and slapping, one arm after the other, leaning in.
func _animate_fight() -> void:
	for i in 2:
		_arms[i].scale = Vector3.ONE
		_arms[i].rotation = Vector3(-1.55 + 0.75 * sin(_time * 15.0 + i * PI), 0, (0.25 if i == 0 else -0.25))
	_bend(0.2 + 0.09 * sin(_time * 15.0))
	_upper.position.y += 0.03 * absf(sin(_time * 12.0))
	_head.rotation = Vector3(-0.1, 0.18 * sin(_time * 9.0), 0)


## Holds the sore finger up, sobbing. No blood.
func _animate_hurt() -> void:
	for arm in _arms:
		arm.scale = Vector3.ONE
	var sob := sin(_time * 9.0)
	_arms[1].rotation = Vector3(-2.0 + 0.05 * sob, 0, -0.3)
	_arms[0].rotation = Vector3(-1.75, 0, 0.55)
	_head.rotation = Vector3(0.12 + 0.035 * sob, sin(_time * 2.2) * 0.22, 0)


func _animate_face(delta: float, mood: int, left: float) -> void:
	_blink_in -= delta
	if _blink_in < -0.12:
		_blink_in = randf_range(2.0, 5.0)
	for eye in _eyes:
		eye.scale.y = 0.12 if _blink_in < 0.0 else 1.0
	var smile := smile_for(mood, left)
	var worry := clampf(-smile, 0.0, 1.0)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_mouth[i * 2].rotation.z = side * smile * 0.55
		_mouth[i * 2].position.y = MOUTH + smile * 0.007
		_brows[i].rotation.z = -side * (0.1 + worry * 0.4)
	for piece in _mouth:
		piece.scale.y = 1.0


## -1 (about to leave, or left hungry) to 1 (served).
static func smile_for(mood: int, left: float) -> float:
	match mood:
		1:
			return 1.0
		2:
			return -1.0
	return lerpf(-0.8, 0.6, smoothstep(0.15, 0.7, left))
