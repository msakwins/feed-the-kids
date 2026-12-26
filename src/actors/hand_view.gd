extends Node3D
## What a hand holds, in a cook's hands or put down somewhere, and the
## gesture when it changes: reaching out, serving with the right tool.

const Config = preload("res://src/game/config.gd")
const Shapes = preload("res://src/art/shapes.gd")
const Settle = preload("res://src/art/settle.gd")
const Palette = preload("res://src/art/palette.gd")
const Materials = preload("res://src/art/materials.gd")
const Food = preload("res://src/art/food.gd")
const Extinguisher = preload("res://src/art/extinguisher.gd")
const Wrench = preload("res://src/art/wrench.gd")
const Rubbish = preload("res://src/art/rubbish.gd")
const CookLook = preload("res://src/game/cook_look.gd")
const CookArm = preload("res://src/actors/cook_arm.gd")
const CookClothes = preload("res://src/actors/cook_clothes.gd")
const Crate = preload("res://src/art/crate.gd")
const Items = preload("res://src/game/items.gd")
const Menu = preload("res://src/game/menu.gd")
const Tableware = preload("res://src/art/tableware.gd")

const Dishes = preload("res://src/art/dishes.gd")
const Carafe = preload("res://src/world/carafe.gd")
const Packs = preload("res://src/art/packs.gd")
const Burger = preload("res://src/art/burger.gd")
const Stockpot = preload("res://src/art/stockpot.gd")
const Liquid = preload("res://src/art/liquid.gd")
const Steam = preload("res://src/stations/steam.gd")

const REACH_TIME := 0.5
const SERVE_TIME := 0.7
const CLOSE_TIME := 0.7  # for the tops of the burgers to come down
const BROOM_FOOT := Vector3(-0.52, 0.03, -0.72)  # from the feet of the cook
const BROOM_TOP := Vector3(0.22, 0.875, -0.17)
const BROOM_GRIPS := [0.17, 0.39]  # along its stick
const HELD_FROM := Vector3(0, 0.62, -0.47)  # where a body carries things
## What one hand holds: where, along it, and which way the thumb points.
const ONE_HAND := {"wrench": [Vector3(0, -0.12, 0), Vector3.UP]}
const PAN := Vector2(0.42, 0.29)  # the tray cooked food is carried in
const PAN_FLOOR := -0.02
const GRATIN_HANDLES := Vector3(0.256, 0.049, 0.035)
const BASKET := Vector3(0.28, 0.11, 0.22)  # fries come in it
const ROUND_ONES := {"plate": 0.128, "salad": 0.174, "frangipane": 0.134, "rubbish": 0.213, "raw_pizza": 0.224, "baked_pizza": 0.224, "raw_galette": 0.224, "baked_galette": 0.224}  # how far out they are held
const ON_A_TRAY := ["dirty", "clean"]  # held by the tray, however high what is on it
const THUMB_UP := Vector3(0.1, 1.0, 0.1)  # of the right hand
const UNDER := 0.022  # how far below an edge the middle of the hand is: the thumb goes over it
const NOT_NEAR := 0.165  # `deep` of what stays as far as it is
const POT_SIZE := 0.72  # smaller than on the stove, or it would hide everything
const POT_AT := Vector3(0, -0.16, 0)
const TIPPED := 1.12  # how far the pot leans over the sink
const WATER := Color(0.74, 0.89, 0.94, 0.82)
const SERVED := ["steak", "fish", "chicken", "pizza", "lasagna", "hachis", "pasta", "tomato_pasta", "carbonara", "omelette", "lentils", "couscous", "chili", "curry", "paella", "dauphinois", "bread", "burger",
	"fries", "mash", "carrots", "beans", "broccoli", "peas"]  # from the big dishes

var look := {}  # of the cook, see cook_look.gd; not needed when put down
var animated := false  # only in a cook's hands
var is_laid := false  # put down somewhere
var reach := 0.0  # 0 at rest, 1 stretched out

var _shown := {}
var _items: Node3D
var _dish_parts := 0  # how many of them are the sheet or the tray, before the food
var is_serving := false  # one hand holds the plate, the other has a tool
var with_arms := true  # false: they are those of the body it goes with
var _arm: Node3D  # the free hand that comes in, with its tool
var _tools := {}
var _time_left := 0.0
var _grips := []  # where hands hold it; one = with the right hand
var _thumbs := []  # which way the thumbs point there
var _handles := Vector3.ZERO  # where the right one is, if it has two
var deep := 0.0  # how far what both hands hold comes toward the cook
var _lids: Array[Node3D] = []  # of burgers being closed
var _closing := 0.0
var _straining := 0.0  # seconds left with the pot over the sink
var _cover: Node3D  # its lid, which keeps the pasta in
var _stream: MeshInstance3D  # the water that pours out…
var pours_to := 0.0  # …down to this height in the world


func _ready() -> void:
	_items = Shapes.pivot(self)
	if animated:
		_build_arm()


## `null` = empty hands.
func show_hand(hand) -> void:
	var now: Dictionary = {} if hand == null else hand
	if now == _shown:
		return
	if animated and not now.get("t") in Items.CARTS and not _shown.get("t") in Items.CARTS:  # a bar has its own gesture
		_start_gesture(_tool_for(_shown, now))
	_straining = Config.STRAIN_TIME if animated and _shown.get("t") == "boiled_pasta" and now.get("t") == "drained_pasta" else 0.0
	_closing = CLOSE_TIME if _shown.get("t") == "burger_tray" and now.get("t") == "burgers" else 0.0
	_shown = now.duplicate(true)
	_lids.clear()
	for item in _items.get_children():
		item.queue_free()
	_grips = []
	_handles = Vector3.ZERO
	if hand != null and not now.t in Items.CARTS:
		_build(hand)
		if animated:
			_grips = _find_grips(now.t)
			deep = _bounds(_items, Transform3D.IDENTITY).end.z if with_both() and now.t != "broom" else NOT_NEAR
		if with_arms and animated:
			Materials.hold_near(_items)
	if _straining > 0.0:
		_time_left = 0.0
		_cover = Shapes.pivot(_items, POT_AT)
		_cover.scale = Vector3.ONE * POT_SIZE
		Stockpot.cover(_cover)
	if _stream != null:
		_stream.visible = false


## The hands do something of their own (job.gd): no gesture on top.
func be_still() -> void:
	if not is_serving:
		_time_left = 0.0


func shows(hand: Dictionary) -> bool:
	return hand == _shown


## The room it takes. Loose food does not count: what it lies in does.
func bounds() -> AABB:
	return _bounds(_items, Transform3D.IDENTITY)


# --- Where it is held ---

## Is it held with both hands, in front of them?
func with_both() -> bool:
	return _grips.size() == 2


## Where the one hand that holds it is, from the middle of what it holds.
func grip() -> Vector3:
	return _grips[0] if _grips.size() == 1 else Vector3.ZERO


## In the world: left, then right; `null` for a hand that is not on it.
func grips() -> Array:
	match _grips.size():
		0:
			return []
		1:
			return [null, _items.to_global(_grips[0])]
	return [_items.to_global(_grips[0]), null if is_serving else _items.to_global(_grips[1])]


## Which way the thumbs point there, in the world: like the grips.
func thumbs() -> Array:
	var way := _items.global_basis.orthonormalized()
	return [way * _thumbs[0], way * _thumbs[-1]] if not _grips.is_empty() else []


func _find_grips(what: String) -> Array:
	_thumbs = [Vector3.FORWARD]
	if what == "broom":
		var stick: Node3D = _items.get_child(-1)
		_thumbs = [stick.basis.y.normalized()]
		return BROOM_GRIPS.map(func(high): return stick.transform * Vector3(0, high, 0))
	if what in ONE_HAND:
		var held: Transform3D = _items.get_child(-1).transform
		_thumbs = [(held.basis * ONE_HAND[what][1]).normalized()]
		return [held * ONE_HAND[what][0]]
	# With both hands: palms toward each other, thumbs up, over the edge or the handle.
	_thumbs = [THUMB_UP * Vector3(-1, 1, 1), THUMB_UP]
	if what in Items.POTS:
		_handles = POT_AT + Vector3(Stockpot.HANDLES.x, Stockpot.HANDLES.y, 0.13) * POT_SIZE
	if _handles == Vector3.ZERO:
		var box := _bounds(_items, Transform3D.IDENTITY)
		var tall := box.size.y > 0.14 and not what in ON_A_TRAY
		var half := clampf(box.size.x / 2.0, 0.07, 0.27) if not what in ["clean", "dirty"] else 0.216
		var back := maxf(minf(0.12, box.size.z * 0.32), box.end.z - 0.1)
		if what in ROUND_ONES:  # not as wide there as in the middle
			half = ROUND_ONES[what]
			back = half - 0.1 if half > 0.13 else 0.03
			half = sqrt(half * half - back * back)
		_handles = Vector3(half + (0.014 if tall else 0.006), maxf(box.position.y + (0.09 if tall else 0.015), -0.07), back)
	var at := _handles - Vector3(0, UNDER, 0)
	return [at * Vector3(-1, 1, 1), at]


static func _bounds(node: Node3D, at: Transform3D) -> AABB:
	var out := AABB()
	for piece in node.get_children():
		if not piece is Node3D or piece.is_queued_for_deletion():
			continue
		var there: Transform3D = at * piece.transform
		var its := _bounds(piece, there)
		if piece is MeshInstance3D and piece.mesh != null:
			var own: AABB = there * piece.mesh.get_aabb()
			its = own if its.size == Vector3.ZERO else its.merge(own)
		if its.size != Vector3.ZERO:
			out = its if out.size == Vector3.ZERO else out.merge(its)
	return out


# --- Gestures ---

func _process(delta: float) -> void:
	if _closing > 0.0:
		_closing = maxf(0.0, _closing - delta)
		Burger.lower(_lids, 0.044, 1.0 - _closing / CLOSE_TIME)
	if not animated:
		return
	_time_left = maxf(0.0, _time_left - delta)
	is_serving = is_serving and _time_left > 0.0
	reach = sin(_time_left / (SERVE_TIME if is_serving else REACH_TIME) * PI)
	_arm.visible = is_serving
	_arm.position = Vector3(0.2, 0.05 + 0.12 * reach, 0.25 - 0.5 * reach)
	_arm.rotation = Vector3(-0.2 - 0.3 * reach, 0.35, 0.0)
	_items.position = Vector3(0, -0.05, -0.12) * reach * (0.25 if is_serving else 1.0)
	_strain(delta)


# --- Straining pasta ---

func strains() -> bool:
	return _straining > 0.0


## How far the pot is on its way over the sink, 0 to 1.
func over_sink() -> float:
	var t := Config.STRAIN_TIME - _straining
	return smoothstep(0.0, 0.4, t) * (1.0 - smoothstep(Config.STRAIN_TIME - 0.4, Config.STRAIN_TIME, t)) if strains() else 0.0


## The lid goes on, a little back; the pot leans, water pours out at the front, and a few shakes get the last drops.
func _strain(delta: float) -> void:
	if not strains():
		_items.rotation.x = 0.0
		return
	_straining = maxf(0.0, _straining - delta)
	var t := Config.STRAIN_TIME - _straining
	var tipped := smoothstep(0.3, 0.8, t) * (1.0 - smoothstep(1.75, 2.15, t))
	var shaken := smoothstep(1.2, 1.3, t) * (1.0 - smoothstep(1.7, 1.8, t))
	_items.rotation.x = -TIPPED * tipped + 0.07 * sin(t * 26.0) * shaken
	_cover.visible = t < Config.STRAIN_TIME - 0.12
	_cover.position = POT_AT + Vector3(0, 0.314 + 0.16 * (1.0 - smoothstep(0.05, 0.3, t)) + 0.1 * smoothstep(2.05, 2.2, t), 0.03) * POT_SIZE
	_pour(smoothstep(0.6, 0.8, t) * (1.0 - smoothstep(1.35, 1.75, t)), t)


## `flow`: 0 nothing, 1 as much as it can.
func _pour(flow: float, t: float) -> void:
	if _stream == null:
		_stream = MeshInstance3D.new()
		_stream.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, -0.004), Vector2(0.042, -0.05), Vector2(0.036, -0.3), Vector2(0.03, -0.6), Vector2(0.034, -0.85), Vector2(0.055, -1.0), Vector2(0, -1.0)]))
		var look_of := StandardMaterial3D.new()
		look_of.albedo_color = WATER
		look_of.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look_of.roughness = 1.0
		look_of.cull_mode = BaseMaterial3D.CULL_DISABLED
		_stream.material_override = look_of
		_stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_stream.top_level = true
		add_child(_stream)
	_stream.visible = flow > 0.02
	var lip := _items.to_global(POT_AT + Vector3(0, Stockpot.RIM.y, -Stockpot.RIM.x) * POT_SIZE)
	var turned := Basis(Vector3.UP, global_rotation.y)
	var wide := flow * (1.0 + 0.12 * sin(t * 31.0))
	_stream.global_transform = Transform3D(turned.scaled_local(Vector3(2.0 * wide, maxf(0.02, lip.y - pours_to), wide)), lip)


func _start_gesture(tool_name: String) -> void:
	_time_left = SERVE_TIME if tool_name != "" else REACH_TIME
	is_serving = tool_name != ""
	for key in _tools:
		_tools[key].visible = key == tool_name


## The food just put on a plate: each has its tool.
static func _tool_for(before: Dictionary, now: Dictionary) -> String:
	if before.get("t") == "plate" and now.get("t") == "plate":
		if now.on.size() > before.on.size():
			return now.on.back()
	return ""


## The right one, reaching toward -z with a tool.
func _build_arm() -> void:
	_arm = Shapes.pivot(self)
	if with_arms:
		_forearm()
	for food: String in SERVED:
		_tools[food] = _build_tool(food)
	if with_arms:
		Materials.hold_near(_arm)
	_arm.visible = false


func _forearm() -> void:
	var wears := CookClothes.of(look)
	var sleeve: Color = wears.get("sleeve", Palette.COTTON)
	var it := Shapes.pivot(_arm, Vector3(0, 0, 0.2))
	it.rotation.x = PI / 2.0  # arms hang toward -y, this one points to -z
	Shapes.cylinder(it, 0.066, 0.6, Vector3(0, 0.28, 0), sleeve, wears.get("weave", "fabric"))
	var wrist := CookArm.lower(it, 1.0, sleeve, wears.get("cuff", CookLook.color(look)), CookLook.skin(look), wears)
	wrist.quaternion = CookArm.grasp(it.basis, Vector3.FORWARD, Vector3.ZERO, 1.0)
	CookArm.close(wrist, true)
	it.position -= it.basis * CookArm.inside(wrist.quaternion, 1.0) + Vector3(0, 0, 0.2)


## In the hand of the body it goes with.
func hold_tool_at(hand: Vector3) -> void:
	_arm.global_position = hand
	_arm.rotation = Vector3(-0.7 + 0.35 * reach, 0.12, 0.0)


## A spatula for the main dishes, tongs for fries, a big spoon for vegetables.
func _build_tool(food: String) -> Node3D:
	var tool := Shapes.pivot(_arm)
	match food:
		"steak", "fish", "chicken", "pizza", "lasagna", "hachis", "dauphinois", "omelette", "burger":
			Shapes.rbox(tool, Vector3(0.03, 0.03, 0.18), Vector3(0, 0.02, -0.08), Palette.RED, 0.012)
			Shapes.rbox(tool, Vector3(0.12, 0.01, 0.13), Vector3(0, 0.01, -0.23), Palette.STEEL, 0.004)
		"fries", "bread":
			for side: float in [-1.0, 1.0]:
				Shapes.rbox(tool, Vector3(0.018, 0.02, 0.26), Vector3(side * 0.025, 0.02, -0.13), Palette.STEEL, 0.008).rotation.y = side * 0.09
		_:
			Shapes.rbox(tool, Vector3(0.022, 0.016, 0.24), Vector3(0, 0.02, -0.1), Palette.STEEL, 0.007)
			Shapes.sphere(tool, 0.055, 0.04, Vector3(0, 0.008, -0.24), Palette.STEEL)
	Food.helping(tool, Vector3(0, 0.015, -0.24), food).scale *= 0.8
	return tool


# --- What is held ---

func _build(hand: Dictionary) -> void:
	match hand.t:
		"cart", "dolly", "trolley_1", "trolley_2":
			pass  # it is in front of them
		"crate":
			Crate.build(_items, Vector3(0, -0.14, 0), hand.good)
		"plate":
			Tableware.plate(_items, Vector3.ZERO, 0.135)
			Tableware.put_food(Shapes.pivot(_items, Vector3(0, 0.001, 0)), hand.on)
		"burnt":
			_build_burnt(hand.get("of", "steaks"), hand.n)
		"raw_steak", "steaks":
			var color := Food.STEAK_RAW if hand.t == "raw_steak" else Food.STEAK_DONE
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Food.patty(on, at, color, 0.045))
		"raw_fish", "cooked_fish":
			var color := Food.FISH_RAW if hand.t == "raw_fish" else Food.FISH_DONE
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Food.fish(on, at, color, 0.09))
		"raw_chicken", "roast_chicken":
			var color := Food.CHICKEN_RAW if hand.t == "raw_chicken" else Food.CHICKEN_DONE
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Food.drumstick(on, at + Vector3(0, 0.01, 0), color, 0.15).rotation.y = -0.9)
		"bolognese":
			_in_pan("pasta", Food.PASTA_SAUCED, 150, hand.n)
		"napolitana":
			_in_pan("tomato_pasta", Food.PASTA_TOMATO, 150, hand.n)
		"grated_carrots":
			_in_pan("grated", Food.CARROT_PEELED, 300, hand.n)
		"cucumbers":
			_in_pan("cucumber", Food.CUCUMBER, 110, hand.n)
		"boiled_pasta", "drained_pasta":
			_in_pot(hand.t == "boiled_pasta")
		"carbonara":
			_in_pan("carbonara", Food.PASTA_CREAM, 150, hand.n)
		"mash":
			_pan()
			for i in mini(hand.n, Config.BATCH):
				Food.mash(_items, Vector3(-0.144 + (i % 4) * 0.096, PAN_FLOOR, -0.062 + int(i / 4.0) * 0.124), 0.054)
		"cooked_broccoli":
			_in_pan("broccoli", Food.BROCCOLI_DONE, 42, hand.n)
		"cooked_peas":
			_in_pan("peas", Food.PEAS_DONE, 200, hand.n)
		"raw_lasagna", "lasagna", "raw_hachis", "hachis", "raw_dauphinois", "dauphinois":
			Food.gratin(_items, Vector3(0, -0.03, 0), hand.t.trim_prefix("raw_"), Vector2(0.44, 0.3), 3, 0.0 if hand.t.begins_with("raw_") else 1.0)
			_handles = GRATIN_HANDLES
		"sheets":
			Food.sample(_items, Vector3.ZERO, "sheets").scale *= 1.7
			_handles = Vector3(0.107, 0.0, 0.1)
		"raw_cucumbers":
			_in_crate(hand.n, func(on: Node3D, at: Vector3): Food.cucumber(on, at, 0.15).rotation.y = PI / 2.0)
		"slices":
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Food.pizza_slice(on, at + Vector3(0, -0.005, -0.06), 0.125))
		"raw_pizza", "baked_pizza":
			Shapes.cylinder(_items, 0.21, 0.015, Vector3.ZERO, Palette.WOOD)
			Food.pizza(_items, Vector3(0, 0.01, 0), 0.19, 3, 0.0 if hand.t == "raw_pizza" else 1.0)
		"cheese":
			Food.sample(_items, Vector3(0, 0.02, 0.03), "cheese").scale *= 1.7
			_handles = Vector3(0.162, 0.045, 0.165)
		"grated_cheese":
			Packs.bowl(_items, 0.17, 0.1, Palette.CHINA)
			_handles = Vector3(0.155, 0.04, 0.06)
			Food.heap(_items, Vector3(0, -0.01, 0), "grated", Food.CHEESE, 260, Vector2(0.3, 0.3), true)
		"cooked_carrots":
			_in_pan("carrots", Food.CARROT_DONE, 130, hand.n)
		"cooked_beans":
			_in_pan("beans", Food.BEANS_DONE, 110, hand.n)
		"raw_fries":
			if hand.get("fresh", false):
				Packs.bowl(_items, 0.17, 0.1, Palette.STEEL)
				_handles = Vector3(0.155, 0.04, 0.06)
				Food.heap(_items, Vector3(0, -0.02, 0), "fries", Food.FRIES_RAW, 46, Vector2(0.26, 0.26), true)
			else:
				Packs.build(_items, hand.t)
		"fries":  # the fryer's basket
			_handles = Vector3(BASKET.x / 2.0 + 0.004, BASKET.y / 2.0, 0.05)
			Shapes.part(_items, Shapes.wire_basket(BASKET, 0.03), Vector3.ZERO, Palette.STEEL_DARK)
			Shapes.frame(_items, Vector2(BASKET.x + 0.014, BASKET.z + 0.014), BASKET.y / 2.0 - 0.006, 0.014, 0.014, Palette.STEEL)
			Shapes.rbox(_items, Vector3(0.02, 0.016, 0.1), Vector3(0, 0.055, 0.15), Palette.STEEL, 0.006)
			Shapes.rbox(_items, Vector3(0.036, 0.036, 0.13), Vector3(0, 0.057, 0.25), Palette.TERRACOTTA, 0.016)
			Food.heap(_items, Vector3(0, -0.052, 0), "fries", Food.FRIES_DONE, 60, Vector2(0.26, 0.2))
		"raw_potatoes":
			_in_crate(hand.n, func(on: Node3D, at: Vector3): Food.potato(on, 0.043, at, Food.POTATO_SKIN))
		"peeled":
			_in_crate(hand.n, func(on: Node3D, at: Vector3): Food.potato(on, 0.043, at, Food.POTATO_PEELED))
		"raw_carrots":
			_in_crate(hand.n, func(on: Node3D, at: Vector3): Food.carrot(on, at, Food.CARROT_RAW, 0.13).rotation.y = PI / 2.0)
		"peeled_carrots":
			_in_crate(hand.n, func(on: Node3D, at: Vector3): Food.carrot(on, at, Food.CARROT_PEELED, 0.13, false).rotation.y = PI / 2.0)
		"used_carafe", "clean_carafe":
			for i in hand.n:
				var carafe := Carafe.new()
				carafe.position = Vector3(-0.024, -0.04, 0) if hand.n == 1 else Vector3((i % 2 - 0.5) * 0.19, -0.04, (int(i / 2.0) - 0.5) * 0.17 if hand.n > 2 else 0.0)
				_items.add_child(carafe)
		"dirty", "clean":
			_build_dishes(hand)
		"broom":
			var one := Shapes.pivot(_items)
			broom(one)
			if animated:  # its brush ahead, on the floor
				var up := (BROOM_TOP - BROOM_FOOT).normalized()
				var across := Vector3(up.z, 0, -up.x).normalized()
				one.basis = Basis(across, up, across.cross(up))
				one.position = BROOM_FOOT + up * 0.7 - HELD_FROM
			else:
				one.rotation = Vector3(PI / 2.0, 0, PI / 2.0)
				one.scale = Vector3.ONE * (1.0 if is_laid else 0.62)
		"extinguisher":
			var one := Shapes.pivot(_items)
			Extinguisher.build(one)
			if animated:  # upright, seen from behind, a hand on each side of it
				one.position = Vector3(0, -0.3, 0)
				one.rotation.y = 0.3
				_handles = Vector3(0.088, -0.04, 0.01)
				one.scale = Vector3.ONE * 0.8
			else:
				one.position = Vector3(0.24, 0.06, 0)
				one.rotation = Vector3(0, 0, PI / 2.0)
				one.scale = Vector3.ONE * 0.8
		"medikit":
			medikit(_items)
			_handles = Vector3(0.174, 0.02, 0.03)  # by its two sides
		"wrench":
			var one := Shapes.pivot(_items)
			Wrench.build(one)
			if animated:  # upright, tipped forward
				one.position = Vector3(0.05, -0.02, -0.08)
				one.rotation = Vector3(-0.45, 0.25, -0.12)
			else:
				one.rotation = Vector3(PI / 2.0, 0, PI / 2.0)
		"rubbish":
			Rubbish.bag(_items, Vector3(0, -0.22, 0) if animated else Vector3.ZERO, 0.72 if animated else 0.9)
		"lentil_dish", "couscous", "chili", "curry", "paella":
			_pan()
			var kind: String = "lentils" if hand.t == "lentil_dish" else hand.t
			for i in mini(hand.n, Config.BATCH):
				Dishes.stew(_items, Vector3(-0.144 + (i % 4) * 0.096, PAN_FLOOR, -0.066 + int(i / 4.0) * 0.132), kind, 0.062, i * 1.7)
		"bread":
			_in_pan("bread", Dishes.CRUMB, 34, hand.n)
		"baguettes":
			_in_crate(Menu.units("baguettes", hand.n), func(on: Node3D, at: Vector3): Dishes.baguette(on, at + Vector3(0, 0.01, 0), 0.2).rotation.y = PI / 2.0)
		"burgers":
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): _lids.append(Burger.lid(Burger.open(on, at + Vector3(0, -0.01, 0), 0.044, Burger.PARTS), 0.044)))
			Burger.lower(_lids, 0.044, 0.0 if _closing > 0.0 else 1.0)
		"burger_tray":
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Burger.open(on, at + Vector3(0, -0.01, 0), 0.044, hand.in))
		"buns":
			_in_crate(hand.n, func(on: Node3D, at: Vector3): Burger.bun(on, at + Vector3(0, -0.02, 0), 0.05))
		"tomatoes":
			_in_crate(hand.n, func(on: Node3D, at: Vector3): Burger.tomato(on, at, 0.045))
		"omelettes":
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Dishes.omelette(on, at, Dishes.OMELETTE, 0.1).rotation.y = 0.3)
		"raw_sausage", "sausages":
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Dishes.sausage(on, at, Dishes.SAUSAGE if hand.t == "sausages" else Dishes.SAUSAGE_RAW, 0.14).rotation.y = 0.9)
		"raw_merguez", "merguez":
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Dishes.sausage(on, at, Dishes.MERGUEZ if hand.t == "merguez" else Dishes.MERGUEZ_RAW, 0.155, 0.8).rotation.y = 0.9)
		"crepes":
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Dishes.folded_crepe(on, at + Vector3(0, -0.008, 0.02), 0.08))
		"dough", "donuts":
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Dishes.donut(on, at + Vector3(0, 0.018, 0), 0.04, Dishes.DONUT if hand.t == "donuts" else Dishes.DOUGH_RAW, hand.t == "donuts"))
		"galette_slices":
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Dishes.galette_slice(on, at + Vector3(0, -0.005, -0.06), 0.12))
		"log_slices":
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Dishes.log_slice(on, at + Vector3(0, -0.008, 0), 0.044))
		"raw_galette", "baked_galette":
			Shapes.cylinder(_items, 0.21, 0.015, Vector3.ZERO, Palette.WOOD)
			Dishes.galette(_items, Vector3(0, 0.01, 0), 0.19, 3, 0.0 if hand.t == "raw_galette" else 1.0)
		"raw_log":
			Shapes.rbox(_items, Vector3(0.46, 0.02, 0.2), Vector3.ZERO, Palette.WOOD, 0.008, "wood")
			Dishes.log_cake(_items, Vector3(0, 0.01, 0), 0.4)
		_:
			if Packs.has(hand.t):
				Packs.build(_items, hand.t)
			else:
				Dishes.whole(_items, hand.t)


## Standing, held by its middle.
static func broom(parent: Node3D) -> void:
	Shapes.cylinder(parent, 0.016, 1.2, Vector3(0, 0.12, 0), Palette.WOOD, "wood")
	Shapes.sphere(parent, 0.021, 0.042, Vector3(0, 0.72, 0), Palette.RED)
	Shapes.cylinder(parent, 0.027, 0.09, Vector3(0, -0.47, 0), Palette.RED, "enamel")
	Shapes.rbox(parent, Vector3(0.36, 0.06, 0.07), Vector3(0, -0.53, 0), Palette.RED, 0.022, "enamel")
	for i in 13:  # bristles, fanned out
		var x := (i - 6) * 0.027
		var tuft := Shapes.rbox(parent, Vector3(0.024, 0.17, 0.058), Vector3(x * 1.06, -0.63, 0), Palette.MUSTARD.lightened(0.1 if i % 2 == 0 else 0.0), 0.007, "jute")
		tuft.rotation.z = x * 0.75


## A white case with the green cross of French chemists.
static func medikit(parent: Node3D) -> void:
	Shapes.rbox(parent, Vector3(0.32, 0.21, 0.13), Vector3.ZERO, Palette.COTTON, 0.035, "enamel")
	Shapes.rbox(parent, Vector3(0.324, 0.008, 0.134), Vector3(0, 0.045, 0), Palette.STEEL_DARK, 0.003)
	Shapes.rbox(parent, Vector3(0.032, 0.105, 0.012), Vector3(0, -0.015, 0.064), Palette.GREEN.darkened(0.15), 0.005)
	Shapes.rbox(parent, Vector3(0.105, 0.032, 0.012), Vector3(0, -0.015, 0.064), Palette.GREEN.darkened(0.15), 0.005)
	for x: float in [-0.1, 0.1]:
		Shapes.rbox(parent, Vector3(0.03, 0.035, 0.014), Vector3(x, 0.045, 0.064), Palette.STEEL, 0.005, "steel")
	for x: float in [-0.05, 0.05]:
		Shapes.rbox(parent, Vector3(0.016, 0.045, 0.022), Vector3(x, 0.12, 0), Palette.GREEN.darkened(0.15), 0.007)
	Shapes.rbox(parent, Vector3(0.116, 0.018, 0.026), Vector3(0, 0.145, 0), Palette.GREEN.darkened(0.15), 0.008)


## The same dish, all black. `what`: what it was to be.
func _build_burnt(what: String, n: int) -> void:
	match what:
		"lasagna", "hachis", "dauphinois":
			Food.gratin(_items, Vector3(0, -0.03, 0), what, Vector2(0.44, 0.3), 3, 2.0)
			_handles = GRATIN_HANDLES
		"baked_pizza":
			Shapes.cylinder(_items, 0.21, 0.015, Vector3.ZERO, Palette.WOOD)
			Food.burn(Food.pizza(_items, Vector3(0, 0.01, 0), 0.19))
		"baked_galette":
			Shapes.cylinder(_items, 0.21, 0.015, Vector3.ZERO, Palette.WOOD)
			Dishes.galette(_items, Vector3(0, 0.01, 0), 0.19, 3, 2.0)
		_:
			_build({"t": what, "n": n})
			for food: Node3D in _items.get_children().slice(_dish_parts):
				Food.burn(food)


## Up to eight pieces on a steel sheet. `put` makes one at a place.
func _on_sheet(n: int, put: Callable) -> void:
	Shapes.rbox(_items, Vector3(0.44, 0.03, 0.32), Vector3.ZERO, Palette.STEEL, 0.012)
	Shapes.frame(_items, Vector2(0.44, 0.32), 0.013, 0.012, 0.016, Palette.STEEL.lightened(0.2))
	_dish_parts = _items.get_child_count()
	_handles = Vector3(0.226, 0.0, 0.1)  # its edge, whatever sticks out of it
	for i in mini(n, 8):
		_one_of_many(put, Vector3(-0.15 + (i % 4) * 0.1, 0.025, -0.07 if i < 4 else 0.07))


## Up to eight vegetables in a wooden crate.
func _in_crate(n: int, put: Callable) -> void:
	var wood := Shapes.pivot(_items, Vector3(0, -0.06, 0))
	if not Settle.again(wood, "held|crate"):
		Crate.wood(wood, Vector3(0.38, 0.13, 0.28), 0.085)
		Settle.whole(wood, "held|crate")
	for i in mini(n, 8):
		_one_of_many(put, Vector3(-0.12 + (i % 4) * 0.08, 0.07, -0.05 + int(i / 4.0) * 0.1))


## Each piece is made once, then shown again: taking food must not make the game wait.
func _one_of_many(put: Callable, at: Vector3) -> void:
	var what: String = _shown.t
	if what in ["burnt", "burgers", "burger_tray"]:  # they change once made
		put.call(_items, at)
		return
	var on := Shapes.pivot(_items, at)
	var key := "held|" + what
	if not Settle.again(on, key):
		put.call(on, Vector3.ZERO)
		Settle.whole(on, key)


## Loose cooked food filling a serving tray; `n` pieces make a full one.
func _in_pan(kind: String, color: Color, n: int, portions: int) -> void:
	_pan()
	Food.heap(_items, Vector3(0, PAN_FLOOR, 0), kind, color, n, PAN - Vector2.ONE * 0.03, false).show_part(portions / float(Config.BATCH))


## The pot from the stove, with its water until it is strained.
func _in_pot(is_wet: bool) -> void:
	var pot := Shapes.pivot(_items, POT_AT)
	pot.scale = Vector3.ONE * POT_SIZE
	if not Settle.again(pot, "held|pot"):
		Stockpot.body(pot)
		Settle.whole(pot, "held|pot")
	var inside := Shapes.pivot(_items, POT_AT)
	inside.scale = pot.scale
	Food.heap(inside, Vector3(0, 0.168, 0), "pasta", Food.PASTA_DONE, 260, Vector2(0.46, 0.46), true)
	if is_wet:
		var water := Liquid.new(Vector2.ONE * 0.52, Color(0.72, 0.84, 0.84), Color(0.92, 0.97, 1.0), true)
		water.position.y = 0.2
		inside.add_child(water)
		var steam := Steam.new(Vector2(0.2, 0.2), 6)
		steam.position.y = 0.3
		inside.add_child(steam)
		steam.emitting = true
	_dish_parts = _items.get_child_count()


## A low steel tray like those of the counter, with a rolled edge and two handles.
func _pan() -> void:
	Shapes.rbox(_items, Vector3(PAN.x - 0.006, 0.008, PAN.y - 0.006), Vector3(0, PAN_FLOOR - 0.004, 0), Palette.STEEL, 0.002)
	Shapes.frame(_items, PAN, PAN_FLOOR - 0.012, 0.012, 0.07, Palette.STEEL)
	Shapes.frame(_items, PAN + Vector2.ONE * 0.022, PAN_FLOOR + 0.052, 0.024, 0.01, Palette.STEEL.lightened(0.25))
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(_items, Vector3(0.045, 0.014, 0.12), Vector3(side * (PAN.x / 2.0 + 0.026), PAN_FLOOR + 0.05, 0), Palette.STEEL_DARK, 0.006)
	_dish_parts = _items.get_child_count()
	_handles = Vector3(PAN.x / 2.0 + 0.036, PAN_FLOOR + 0.05, 0.035)


## Trays, plates and glasses, each in its own straight stack. Clean dishes
## come on one tray; leftovers show on the top plate.
func _build_dishes(hand: Dictionary) -> void:
	var is_dirty: bool = hand.t == "dirty"
	var on_tray := Tableware.tray_stack(_items, Vector2(0.44, 0.3), hand.n if is_dirty else 1)
	var plates := Tableware.plate_stack(on_tray, Vector3(-0.075, 0.0, 0), 0.115, hand.n, is_dirty)
	if is_dirty and hand.w > 0:
		Tableware.leftovers(plates.back(), 0)
	var behind := ceili(hand.n / 2.0)
	Tableware.glass_stack(on_tray, Vector3(0.13, -0.006, -0.06), behind)
	Tableware.glass_stack(on_tray, Vector3(0.13, -0.006, 0.05), hand.n - behind)
