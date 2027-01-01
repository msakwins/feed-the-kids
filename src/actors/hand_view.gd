extends Node3D
## What a hand holds, in a cook's hands or put down somewhere, and the
## gesture when it changes: reaching out, serving with the right tool.

const Config = preload("res://src/game/config.gd")
const Shapes = preload("res://src/art/shapes.gd")
const Settle = preload("res://src/art/settle.gd")
const Palette = preload("res://src/art/palette.gd")
const Materials = preload("res://src/art/materials.gd")
const Food = preload("res://src/art/food.gd")
const Burnt = preload("res://src/art/burnt.gd")
const Extinguisher = preload("res://src/art/extinguisher.gd")
const Wrench = preload("res://src/art/wrench.gd")
const Rubbish = preload("res://src/art/rubbish.gd")
const Crate = preload("res://src/art/crate.gd")
const Items = preload("res://src/game/items.gd")
const Menu = preload("res://src/game/menu.gd")
const Tableware = preload("res://src/art/tableware.gd")

const Dishes = preload("res://src/art/dishes.gd")
const Classics = preload("res://src/art/classics.gd")
const Market = preload("res://src/art/market.gd")
const Together = preload("res://src/game/together.gd")
const BigDish = preload("res://src/art/big_dish.gd")
const Served = preload("res://src/art/served.gd")
const Carafe = preload("res://src/world/carafe.gd")
const Packs = preload("res://src/art/packs.gd")
const Burger = preload("res://src/art/burger.gd")
const BurgerTray = preload("res://src/game/burger_tray.gd")
const LunchBag = preload("res://src/art/lunch_bag.gd")
const Washroom = preload("res://src/art/washroom.gd")
const Spaghetti = preload("res://src/art/spaghetti.gd")
const Stockpot = preload("res://src/art/stockpot.gd")
const Liquid = preload("res://src/art/liquid.gd")
const Steam = preload("res://src/stations/steam.gd")
const Lighting = preload("res://src/world/lighting.gd")

const REACH_TIME := 0.16  # seconds for what is taken to come up in the hands
const FROM_BELOW := Vector3(0, -0.13, 0.04)  # …from there, in one's own eyes
const GRATIN := Vector2(0.44, 0.3)
const ROUND := 0.19  # a pizza, a galette
const CLOSE_TIME := 0.7  # for the tops of the burgers to come down
const BROOM_FOOT := Vector3(-0.52, 0.03, -0.72)  # from the feet of the cook
const BROOM_TOP := Vector3(0.22, 0.875, -0.17)
const BROOM_GRIPS := [0.17, 0.39]  # along its stick…
const OWN_BROOM_GRIPS := [0.07, 0.45]  # …and in one's own eyes
const BROOM_END := 0.5  # of the stick, below its middle…
const BRUSH := 0.222  # …and how high its brush is under that
## One for each cook, in the order they are bought.
const BROOMS := [Palette.RED, Color(0.97, 0.76, 0.33), Color(0.36, 0.58, 0.8), Color(0.45, 0.68, 0.55)]
const HELD_FROM := Vector3(0, 0.62, -0.47)  # where a body carries things
## What one hand holds: where, along it, and which way the thumb points.
const ONE_HAND := {"wrench": [Vector3(0, -0.12, 0), Vector3.UP]}
const GratinDish = preload("res://src/art/gratin_dish.gd")
const PAN := Vector2(0.42, 0.29)  # the tray cooked food is carried in
const PAN_FLOOR := -0.02
const FRIES_LIT := Color(1.0, 0.66, 0.1)  # in the basket, whose wires take light from them
const GRATIN_HANDLES := Vector3(0.256, 0.049, 0.035)
const BASKET := Vector3(0.28, 0.11, 0.22)  # fries come in it
const BAG_TOP := 0.13
const LONG := ["raw_carrots", "peeled_carrots", "raw_cucumbers", "raw_courgettes", "raw_aubergines", "baguettes"]  # few of them lie along their crate
const ROUND_ONES := {"plate": 0.128, "toilet_paper": 0.062, "salad": 0.13, "rubbish": 0.213, "raw_pizza": 0.224, "raw_galette": 0.224, "baked_galette": 0.224, "raw_quiche": 0.224, "quiche": 0.224, "raw_tart": 0.224, "tart": 0.224, "slices": 0.205, "galette_slices": 0.205}  # how far out they are held
const ON_A_TRAY := ["dirty", "clean"]  # held by the tray, however high what is on it
const THUMB_UP := Vector3(0.1, 1.0, 0.1)  # of the right hand
const ON_RIM := Vector2(0.295, 0.114)  # of a plate: where the hands are around it, and how far from its middle
const FINGERS_IN := 0.525  # how much the fingers point to each other under it
const FINGERS_UP := 0.152  # …and up, to touch it
const ON_ROUND := 0.06  # the palms are where a round dish is the widest, the fingers go on around it…
const ROUND_IN := 0.158  # …pointing that much to each other…
const ROUND_FINGERS_UP := 0.138  # …and up
const ROUND_AT := Vector2(-0.004, 0.01)  # of the hand, from the edge: out, and up
const UNDER := 0.022  # how far below an edge the middle of the hand is: the thumb goes over it
const BOWL_HANDLES := 0.155
var slides := 0.0  # how much higher on the stick of a broom their hands are
const BASKET_HANDLE := Vector3(0, 0.055, 0.11)  # of the fryer: where it starts…
const FLAT_ONES := {"raw_pizza": 0.21, "raw_galette": 0.21, "baked_galette": 0.21, "slices": 0.21, "galette_slices": 0.21}  # round dishes on a thin board, which goes deep in the hands: how wide it is…
const FLAT_AT := Vector2(-0.0157, -0.0295)  # …of the hand, from its edge: out, and up…
const FLAT_IN := 0.499  # …how much the fingers point to each other…
const FLAT_FINGERS_UP := 0.124  # …and up
const BASKET_GRIP := 0.16  # …and how far along it the hand is
const SHEET_HANDLES := 0.226
const NOT_NEAR := 0.165  # `deep` of what stays as far as it is
const POT_SIZE := 0.72  # smaller than on the stove, or it would hide everything
const POT_AT := Vector3(0, -0.16, 0)
const TIPPED := 1.12  # how far the pot leans over the sink
const WATER := Color(0.74, 0.89, 0.94, 0.82)

var look := {}  # of the cook, see cook_look.gd; not needed when put down
var animated := false  # only in a cook's hands
var is_laid := false  # put down somewhere
var is_served := false  # on the counter for kids
var reach := 0.0  # 0 at rest, 1 stretched out

var _shown := {}
var _items: Node3D
var _on_a_sheet := false  # side by side, one node for each
var _in_wood := false  # …or in a wooden crate
var _full: Node3D  # what fills a big dish…
var _full_of := ""
var _left := {}  # …and what takes its place, see leave(): is it the last helping -> it
var _dish_parts := 0  # how many of them are the sheet or the tray, before the food
var is_near := true  # in one's own eyes: drawn over what is behind
var _horn: Node3D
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


## `null` = empty hands.
func show_hand(hand) -> void:
	var now: Dictionary = {} if hand == null else hand
	if now == _shown:
		return
	if animated and not now.get("t") in Items.CARTS and not _shown.get("t") in Items.CARTS:  # a bar has its own gesture
		_time_left = REACH_TIME
	_straining = Config.STRAIN_TIME if animated and Items.STRAINS.has(_shown.get("t")) and now.get("t") == Items.STRAINS[_shown.t] else 0.0
	_closing = CLOSE_TIME if _shown.get("t") == "burger_tray" and now.get("t") == "burgers" else 0.0
	_shown = now.duplicate(true)
	_lids.clear()
	_dish_parts = 0
	_on_a_sheet = false
	_in_wood = false
	_full = null
	_left.clear()
	for item in _items.get_children():
		item.queue_free()
	_grips = []
	_horn = null
	_handles = Vector3.ZERO
	if hand != null and not now.t in Items.CARTS:
		_build(hand)
		if _is_two(hand):
			_make_two()
		if animated:
			_grips = _find_grips(now.t)
			deep = Shapes.bounds(_items).end.z if with_both() and now.t != "broom" else NOT_NEAR
		if is_near and animated:
			Materials.hold_near(_items)
		Lighting.light_evenly(_items, _lit())
	if _straining > 0.0:
		_time_left = 0.0
		_cover = Shapes.pivot(_items, POT_AT)
		_cover.scale = Vector3.ONE * POT_SIZE
		Stockpot.cover(_cover)
		Lighting.light_evenly(_cover, _lit())
	if _stream != null:
		_stream.visible = false


## Served from it: `n` pieces are left, those on the left side, where they were. A big dish is full, then half empty, then has one helping.
func leave(n: int) -> void:
	if _full != null:
		_leave_big(n)
		return
	var pieces := []
	match what():
		"croques", "quiche", "slices", "galette_slices":  # one node holds them all
			pieces = _items.get_child(0 if what() == "croques" else 1).get_children()
			if what() == "croques":
				pieces = pieces.filter(func(it): return it.has_meta("croque"))  # not its tray
		_:
			if _on_a_sheet or what() == "bread":
				pieces = _items.get_children().slice(_dish_parts)
	if not what() in ["quiche", "slices", "galette_slices"]:
		pieces.sort_custom(func(a, b): return a.position.x < b.position.x if absf(a.position.x - b.position.x) > 0.01 else a.position.z < b.position.z)
	for i in pieces.size():
		pieces[i].visible = i < n


func _leave_big(n: int) -> void:
	var is_full := n > Config.TRAY / 2
	var is_last := n == 1
	_full.visible = is_full
	if not is_full and not _left.has(is_last):
		if _full_of in Food.GRATINS:
			_left[is_last] = Served.gratin(_items, _full.position, _full_of, GRATIN, 1 if is_last else Config.TRAY / 2)
		else:
			_left[is_last] = Served.in_tray(_items, _full.position, _full_of, PAN - Vector2.ONE * 0.026, 0.046, Config.BATCH / 2, is_last)
		Lighting.light_evenly(_left[is_last], _lit())
	for last: bool in _left:
		_left[last].visible = not is_full and last == is_last


## The hands do something of their own (job.gd): no gesture on top.
func be_still() -> void:
	_time_left = 0.0


func shows(hand: Dictionary) -> bool:
	return hand == _shown


## A copy of what is held, or null.
func shown() -> Variant:
	return null if _shown.is_empty() or _shown.t in Items.CARTS else _shown.duplicate(true)


## What it is ("" = nothing).
func what() -> String:
	return _shown.get("t", "")


## The room it takes.
func bounds() -> AABB:
	return Shapes.bounds(_items)


## The lamps that are for it.
func _lit() -> int:
	return Lighting.HELD if is_near and animated else Lighting.EVEN


## What of it touches the counter or the floor: [box, is it round] for each part.
func feet() -> Array:
	var all := bounds()
	if what() == "fries" and not is_served:  # not under the handle of the basket
		return [[AABB(-BASKET / 2.0, BASKET), false]]
	if what() in Items.POTS:  # nor under its handles
		return [[AABB(Vector3(all.get_center().x - all.size.z / 2.0, all.position.y, all.position.z), Vector3(all.size.z, all.size.y, all.size.z)), true]]
	if what() == "broom":  # a thin stick, then the wide brush
		var brush := 0.21
		var at_end: Vector3 = _items.get_child(-1).transform * Vector3(0, -0.6, 0)
		var from := all.end.x - brush if at_end.x > all.get_center().x else all.position.x
		return [[AABB(Vector3(from, all.position.y, all.position.z), Vector3(brush, all.size.y, all.size.z)), false],
			[AABB(Vector3(all.position.x + (0.0 if from > all.position.x else brush), all.position.y, all.get_center().z - 0.025), Vector3(all.size.x - brush, all.size.y, 0.05)), false]]
	return [[all, absf(all.size.x - all.size.z) < 0.03]]


# --- Where it is held ---

## Is it held with both hands, in front of them?
func with_both() -> bool:
	return _grips.size() == 2


## Where the one hand that holds it is, from the middle of what it holds.
func grip() -> Vector3:
	return _grips[0] if _grips.size() == 1 else Vector3.ZERO


## In the world: left, then right; `null` for a hand that is not on it.
func grips() -> Array:
	if what() == "broom":  # wherever its stick goes
		var stick: Node3D = _items.get_child(-1)
		return _on_stick().map(func(high): return stick.to_global(Vector3(0, high, 0)) + stick.global_basis.y.normalized() * slides)
	match _grips.size():
		0:
			return []
		1:
			return [null, _items.to_global(_grips[0])]
	return [_items.to_global(_grips[0]), _items.to_global(_grips[1])]


func _on_stick() -> Array:
	return OWN_BROOM_GRIPS if is_near else BROOM_GRIPS


## Which way the thumbs point there, in the world: like the grips.
func thumbs() -> Array:
	var way := _items.global_basis.orthonormalized()
	if _grips.is_empty():
		return []
	if what() == "broom":
		var up := (_items.get_child(-1) as Node3D).global_basis.y.normalized()
		return [up, up]
	return [way * _thumbs[0], way * _thumbs[-1]]


## Where the extinguisher blows from.
func nozzle(otherwise: Vector3) -> Vector3:
	return _horn.global_position if _horn != null else otherwise


## How both hands hold it, in the view of the local cook: "under" a plate, by the "sides" of a crate, on the "edge" of a dish which is between their palms,
## the basket of the fryer by its "handle", or "" as anything else.
func hold() -> String:
	if what() == "plate":
		return "under"
	if _in_wood or what() == "crate":
		return "sides"
	if not is_near or _shown.is_empty() or _is_two(_shown):
		return ""
	if what() == "fries":
		return "handle"
	return "edge" if what() in ON_A_TRAY or what() in ROUND_ONES and not what() in ["rubbish", "toilet_paper", "salad"] or _is_bowl() or _is_sheet() or _handles.x > 0.2 and not what() in Items.POTS else ""


func is_flat() -> bool:
	return hold() == "edge" and what() in FLAT_ONES


func is_round() -> bool:
	return hold() == "edge" and what() in ROUND_ONES


func _is_bowl() -> bool:
	return absf(_handles.x - BOWL_HANDLES) < 0.001


func _is_sheet() -> bool:
	return absf(_handles.x - SHEET_HANDLES) < 0.001


## Where the right palm is, on the side of a dish.
func _palm() -> Vector3:
	if _is_bowl():
		return Vector3(0.166, _handles.y - 0.03, 0.0)
	if what() in ROUND_ONES:
		var at := FLAT_AT + Vector2(FLAT_ONES[what()], 0) if what() in FLAT_ONES else ROUND_AT + Vector2(ROUND_ONES[what()], 0)
		return Vector3(cos(ON_ROUND) * at.x, at.y, sin(ON_ROUND) * at.x)
	if what() in ON_A_TRAY:
		return Vector3(0.216, -0.012, 0.08)
	if _is_sheet():
		return Vector3(SHEET_HANDLES, 0.0, 0.06)
	return Vector3(_handles.x, _handles.y - 0.02, 0.06)


# --- Repairing ---

## The jaw of the wrench around `point`; `out`: away from the machine. `turn`: its handle goes that much to the right. `share`: 0 = still as it is held.
func wrench_on(point: Vector3, out: Vector3, turn: float, share: float) -> void:
	var one: Node3D = _items.get_child(-1)
	var way := (Vector3.UP * cos(turn) - Vector3.UP.cross(out) * sin(turn) - out * 0.3).normalized()
	var across := way.cross(out).normalized()
	var on := Transform3D(Basis(across, way, across.cross(way)) * scale.x, point)
	on.origin -= on.basis * Vector3(Wrench.HEAD.x, Wrench.HEAD.y, 0)
	global_transform = global_transform.interpolate_with(on * (global_transform.affine_inverse() * one.global_transform).affine_inverse(), share)


func _find_grips(what: String) -> Array:
	_thumbs = [Vector3.FORWARD]
	if is_near and hold() == "under":
		var rim := Vector3(cos(ON_RIM.x), 0, sin(ON_RIM.x)) * ON_RIM.y + Vector3(0, -0.009, 0)
		_thumbs = [Vector3(sin(FINGERS_IN), FINGERS_UP, -cos(FINGERS_IN)), Vector3(-sin(FINGERS_IN), FINGERS_UP, -cos(FINGERS_IN))]
		return [rim * Vector3(-1, 1, 1), rim]
	if hold() == "handle":
		_thumbs = [Vector3.FORWARD]
		return [BASKET_HANDLE + Vector3(0, 0.002, BASKET_GRIP)]
	if hold() == "edge":
		var palm := _palm()
		var inward := FLAT_IN if is_flat() else ROUND_IN if is_round() else 0.0 if _is_bowl() or _handles.x > SHEET_HANDLES + 0.001 and not what in ROUND_ONES else 0.2  # along what is deep, or they would be in it
		var upward := FLAT_FINGERS_UP if is_flat() else ROUND_FINGERS_UP if is_round() else 0.0
		_thumbs = [Vector3(sin(inward), upward, -cos(inward)), Vector3(-sin(inward), upward, -cos(inward))]
		return [palm * Vector3(-1, 1, 1), palm]
	if is_near and hold() == "sides":
		var all := Shapes.bounds(_items)
		var side := Vector3(all.size.x / 2.0 + 0.002, all.end.y - 0.036, all.end.z * 0.1)
		_thumbs = [Vector3(0, 0.12, -1).normalized(), Vector3(0, 0.12, -1).normalized()]
		return [side * Vector3(-1, 1, 1), side]
	if what == "broom":
		var stick: Node3D = _items.get_child(-1)
		_thumbs = [stick.basis.y.normalized()]
		return _on_stick().map(func(high): return stick.transform * Vector3(0, high, 0))
	if what in ONE_HAND:
		var held: Transform3D = _items.get_child(-1).transform
		_thumbs = [(held.basis * ONE_HAND[what][1]).normalized()]
		return [held * ONE_HAND[what][0]]
	# With both hands: palms toward each other, thumbs up, over the edge or the handle.
	_thumbs = [THUMB_UP * Vector3(-1, 1, 1), THUMB_UP]
	if what in Items.POTS:
		_handles = POT_AT + Vector3(Stockpot.HANDLES.x, Stockpot.HANDLES.y, 0.13) * POT_SIZE
	if _handles == Vector3.ZERO:
		var box := Shapes.bounds(_items)
		var tall := box.size.y > 0.14 and not what in ON_A_TRAY
		var half := clampf(box.size.x / 2.0, 0.05, 0.27) if not what in ["clean", "dirty"] else 0.216
		var back := maxf(minf(0.12, box.size.z * 0.32), box.end.z - 0.1)
		if what in ROUND_ONES and not _is_two(_shown):  # not as wide there as in the middle
			half = ROUND_ONES[what]
			back = half - 0.1 if half > 0.13 else 0.03
			half = sqrt(half * half - back * back)
		_handles = Vector3(half + (0.014 if tall else 0.006), maxf(box.position.y + (0.09 if tall else 0.015), -0.07), back)
	var at := _handles - Vector3(0, UNDER, 0)
	return [at * Vector3(-1, 1, 1), at]


# --- Gestures ---

func _process(delta: float) -> void:
	if _closing > 0.0:
		_closing = maxf(0.0, _closing - delta)
		Burger.lower(_lids, 0.044, 1.0 - _closing / CLOSE_TIME)
	if not animated:
		return
	_time_left = maxf(0.0, _time_left - delta)
	reach = sin(_time_left / REACH_TIME * PI)
	_items.position = FROM_BELOW * pow(_time_left / REACH_TIME, 2.0) if is_near else Vector3(0, -0.05, -0.12) * reach
	_strain(delta)




# --- Straining pasta ---

func strains() -> bool:
	return _straining > 0.0


## How far the pot is on its way over the sink, 0 to 1.
func over_sink() -> float:
	var t := Config.STRAIN_TIME - _straining
	return smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(Config.STRAIN_TIME - 0.25, Config.STRAIN_TIME, t)) if strains() else 0.0


## The lid goes on, a little back; the pot leans, water pours out at the front, and a few shakes get the last drops.
func _strain(delta: float) -> void:
	if not strains():
		_items.rotation.x = 0.0
		return
	_straining = maxf(0.0, _straining - delta)
	var t := 2.3 * (1.0 - _straining / Config.STRAIN_TIME)
	var tipped := smoothstep(0.3, 0.8, t) * (1.0 - smoothstep(1.75, 2.15, t))
	var shaken := smoothstep(1.2, 1.3, t) * (1.0 - smoothstep(1.7, 1.8, t))
	_items.rotation.x = -TIPPED * tipped + 0.07 * sin(t * 26.0) * shaken
	_cover.visible = t < 2.2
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


## For the right hand, one for each food.
# --- What is held ---

func _build(hand: Dictionary) -> void:
	match hand.t:
		"cart", "dolly", "trolley_1", "trolley_2":
			pass  # it is in front of them
		"crate":
			Crate.build(_items, Vector3(0, -0.14, 0), hand.good, 0.0, hand.n)
		"plate":
			Tableware.plate(_items, Vector3.ZERO, 0.135).get_child(-1).visible = not animated  # its shadow, on what it stands on
			Tableware.put_food(Shapes.pivot(_items, Vector3(0, 0.001, 0)), hand.on)
		"bag":
			LunchBag.build(_items, hand.on).position.y = BAG_TOP
		"toilet_paper":
			Washroom.roll(_items, Vector3(0, -0.055, 0), 0.6)
		"soap":
			Washroom.bottle(_items, Vector3(0, -0.1, 0))
		"burnt":
			_build_burnt(hand.get("of", "steaks"), hand.n)
		"raw_steak", "steaks":
			var color := Food.STEAK_RAW if hand.t == "raw_steak" else Food.STEAK_DONE
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Food.patty(on, at, color, 0.053))
		"raw_fish", "cooked_fish":
			var color := Food.FISH_RAW if hand.t == "raw_fish" else Food.FISH_DONE
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Food.fish(on, at, color, 0.125).rotation.y = -0.95)
		"fillets":
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Market.fillet(on, at, 0.13).rotation.y = -0.95)
		"raw_chicken", "herb_chicken", "roast_chicken":
			var color := Food.CHICKEN_DONE if hand.t == "roast_chicken" else Food.CHICKEN_RAW
			_on_sheet(hand.n, func(on: Node3D, at: Vector3):
				var leg := Food.drumstick(on, at + Vector3(0, 0.01, 0), color, 0.158)
				if hand.t == "herb_chicken":
					Market.sprinkle_herbs(leg)
				leg.rotation.y = -0.9)
		"bolognese":
			_big_dish("pasta", hand.n)
		"napolitana":
			_big_dish("tomato_pasta", hand.n)
		"grated_carrots":
			_in_pan("grated", Food.CARROT_PEELED, 300, hand.n, Config.TRAY)
		"cucumbers":
			_in_pan("cucumber", Food.CUCUMBER, 110, hand.n, Config.TRAY)
		"boiled_pasta", "drained_pasta", "boiled_spaghetti", "drained_spaghetti":
			_in_pot(Items.STRAINS.has(hand.t), "spaghetti" in hand.t)
		"carbonara":
			_big_dish("carbonara", hand.n)
		"mash":
			_big_dish("mash", hand.n)
		"cooked_broccoli":
			_big_dish("broccoli", hand.n)
		"cooked_peas":
			_big_dish("peas", hand.n)
		"raw_lasagna", "lasagna", "raw_hachis", "hachis", "raw_dauphinois", "dauphinois", "raw_tartiflette", "tartiflette":
			var baked := Food.gratin(_items, Vector3(0, -0.03, 0), hand.t.trim_prefix("raw_"), GRATIN, 3, 0.0 if hand.t.begins_with("raw_") else 1.0)
			if not hand.t.begins_with("raw_"):
				_full = baked
				_full_of = hand.t
				leave(hand.n)
			_handles = GRATIN_HANDLES
		"sheets":
			Food.sample(_items, Vector3.ZERO, "sheets").scale *= 1.25
			_handles = Vector3(0.081, 0.0, 0.074)
		"raw_broccoli":
			_in_crate(hand.n, func(on: Node3D, at: Vector3): Food.head_of_broccoli(on, at, 0.86))
		"raw_beans", "raw_peas":
			_in_crate(0, func(_on: Node3D, _at: Vector3): pass)
			Food.poured(_items, Vector3(0, 0.012, 0), hand.t, Vector2(0.346, 0.246))
		"raw_cucumbers":
			_in_crate(hand.n, func(on: Node3D, at: Vector3): Food.cucumber(on, at, 0.15).rotation.y = PI / 2.0)
		"slices":
			Shapes.cylinder(_items, 0.205, 0.014, Vector3.ZERO, Palette.STEEL)
			_keep_slices(Food.pizza(_items, Vector3(0, 0.008, 0), ROUND, 3, 1.0), hand.n)
		"raw_pizza":
			Shapes.cylinder(_items, 0.21, 0.015, Vector3.ZERO, Palette.WOOD)
			Food.pizza(_items, Vector3(0, 0.01, 0), ROUND, 3, 0.0)
		"cheese":
			Food.sample(_items, Vector3(0, 0.02, 0.03), "cheese").scale *= 1.25
			_handles = Vector3(0.12, 0.033, 0.12)
		"grated_cheese":
			Packs.bowl(_items, 0.17, 0.1, Palette.CHINA)
			_dish_parts = _items.get_child_count()
			_handles = Vector3(0.155, 0.04, 0.06)
			Food.heap(_items, Vector3(0, -0.01, 0), "grated", Food.CHEESE, 260, Vector2(0.3, 0.3), true)
		"cooked_carrots":
			_big_dish("carrots", hand.n)
		"plain_beans", "plain_peas", "plain_broccoli", "plain_carrots", "cut_cucumbers", "shredded_carrots":  # not finished: in a bowl
			var look: Array = {"plain_beans": ["beans", Food.BEANS_DONE, 70], "plain_peas": ["peas", Food.PEAS_DONE, 170], "plain_broccoli": ["broccoli", Food.BROCCOLI_DONE, 30], "plain_carrots": ["carrots", Food.CARROT_DONE, 90],
				"cut_cucumbers": ["cucumber", Food.CUCUMBER, 80], "shredded_carrots": ["grated", Food.CARROT_PEELED, 260]}[hand.t]
			_in_bowl(look[0], look[1], look[2])
		"cooked_beans":
			_big_dish("beans", hand.n)
		"raw_fries":
			Packs.bowl(_items, 0.17, 0.1, Palette.CHINA)
			_dish_parts = _items.get_child_count()
			_handles = Vector3(0.155, 0.04, 0.06)
			Food.heap(_items, Vector3(0, -0.02, 0), "fries", Food.FRIES_RAW, 46, Vector2(0.26, 0.26), true)
		"fries" when is_served:
			_big_dish("fries", hand.n)
		"fries":  # the fryer's basket
			_handles = Vector3(BASKET.x / 2.0 + 0.004, BASKET.y / 2.0, 0.05)
			Shapes.part(_items, Shapes.wire_basket(BASKET, 0.03), Vector3.ZERO, Palette.STEEL_DARK)
			Shapes.frame(_items, Vector2(BASKET.x + 0.014, BASKET.z + 0.014), BASKET.y / 2.0 - 0.006, 0.014, 0.014, Palette.STEEL)
			var handle := Shapes.pivot(_items, BASKET_HANDLE)
			Shapes.rbox(handle, Vector3(0.02, 0.016, 0.1), Vector3(0, 0, 0.04), Palette.STEEL, 0.006)
			Shapes.rbox(handle, Vector3(0.027, 0.027, 0.13), Vector3(0, 0.002, 0.14), Palette.TERRACOTTA, 0.013)
			_dish_parts = _items.get_child_count()
			Food.heap(_items, Vector3(0, -0.052, 0), "fries", FRIES_LIT, 60, Vector2(0.26, 0.2))
		"raw_potatoes":
			_in_crate(hand.n, func(on: Node3D, at: Vector3): Food.potato(on, 0.043, at, Food.POTATO_SKIN).rotation.y = 1.25)
		"peeled":
			_in_crate(hand.n, func(on: Node3D, at: Vector3): Food.potato(on, 0.043, at, Food.POTATO_PEELED).rotation.y = 1.25)
		"boiled_potatoes":
			_in_crate(hand.n, func(on: Node3D, at: Vector3): Food.potato(on, 0.043, at, Food.MASH).rotation.y = 1.25)
		"raw_carrots":
			_in_crate(hand.n, func(on: Node3D, at: Vector3): Food.carrot(on, at, Food.CARROT_RAW, 0.145).rotation.y = PI / 2.0)
		"peeled_carrots":
			_in_crate(hand.n, func(on: Node3D, at: Vector3): Food.carrot(on, at, Food.CARROT_PEELED, 0.145, false).rotation.y = PI / 2.0)
		"used_carafe", "clean_carafe":
			for i in hand.n:
				var carafe := Carafe.new()
				carafe.position = Vector3(-0.024, -0.04, 0) if hand.n == 1 else Vector3((i % 2 - 0.5) * 0.19, -0.04, (int(i / 2.0) - 0.5) * 0.17 if hand.n > 2 else 0.0)
				_items.add_child(carafe)
		"dirty", "clean":
			_build_dishes(hand)
		"broom":
			var one := Shapes.pivot(_items)
			broom(one, hand.get("look", 0))
			if animated:  # its brush ahead, on the floor
				var up := (BROOM_TOP - BROOM_FOOT).normalized()
				var across := Vector3(up.z, 0, -up.x).normalized()
				one.basis = Basis(across, up, across.cross(up))
				one.position = BROOM_FOOT + up * 0.7 - HELD_FROM
				one.set_meta("held", one.transform)
			else:
				one.rotation = Vector3(PI / 2.0, 0, PI / 2.0)
				one.scale = Vector3.ONE * (1.0 if is_laid else 0.62)
		"extinguisher":
			var one := Shapes.pivot(_items)
			_horn = Extinguisher.build(one, animated)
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
			_big_dish("lentils" if hand.t == "lentil_dish" else hand.t, hand.n)
		"bread":
			_pan()
			for i in mini(hand.n, 8):
				Dishes.in_dish(Shapes.pivot(_items, Vector3(Shapes.from_left(i).x * 0.096, PAN_FLOOR, Shapes.from_left(i).y * 0.12)), Vector3(0, -0.012, 0), "bread", i)
		"baguettes":
			_in_crate(Menu.units("baguettes", hand.n), func(on: Node3D, at: Vector3): Dishes.baguette(on, at + Vector3(0, 0.01, 0), 0.2).rotation.y = PI / 2.0)
		"burgers":
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): _lids.append(Burger.lid(Burger.open(on, at + Vector3(0, -0.01, 0), 0.044, Burger.PARTS), 0.044)))
			Burger.lower(_lids, 0.044, 0.0 if _closing > 0.0 else 1.0)
		"burger_tray":
			var has: Array = range(BurgerTray.most(hand)).map(func(i): return hand.in.filter(func(part): return BurgerTray.amounts(hand)[part] > i))
			_on_sheet(has.size(), func(on: Node3D, at: Vector3): Burger.open(on, at + Vector3(0, -0.01, 0), 0.044, has.pop_front()))
		"buns":
			_in_crate(hand.n, func(on: Node3D, at: Vector3): Burger.bun(on, at + Vector3(0, -0.02, 0), 0.05))
		"tomatoes":
			_in_crate(hand.n, func(on: Node3D, at: Vector3): Burger.tomato(on, at, 0.045))
		"omelettes":
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Dishes.omelette(on, at, Dishes.OMELETTE, 0.115).rotation.y = 0.3)
		"raw_sausage", "sausages":
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Dishes.sausage(on, at, Dishes.SAUSAGE if hand.t == "sausages" else Dishes.SAUSAGE_RAW, 0.15).rotation.y = 0.9)
		"raw_merguez", "merguez":
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Dishes.sausage(on, at, Dishes.MERGUEZ if hand.t == "merguez" else Dishes.MERGUEZ_RAW, 0.155, 0.8).rotation.y = 0.9)
		"plain_crepes":
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Dishes.crepe(on, at + Vector3(0, -0.006, 0), Dishes.CREPE, 0.05))
		"crepes":
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Dishes.folded_crepe(on, at + Vector3(0, -0.008, 0.02), 0.08))
		"raw_donuts", "plain_donuts", "donuts":
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Dishes.donut(on, at + Vector3(0, 0.018, 0), 0.04, Dishes.DOUGH_RAW if hand.t == "raw_donuts" else Dishes.DONUT, hand.t == "donuts"))
		"galette_slices":
			Shapes.cylinder(_items, 0.205, 0.014, Vector3.ZERO, Palette.STEEL)
			_keep_slices(Dishes.galette(_items, Vector3(0, 0.008, 0), ROUND, 3, 1.0), hand.n)
		"log_slices":
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Dishes.log_slice(on, at + Vector3(0, -0.008, 0), 0.044))
		"raw_galette", "baked_galette":
			Shapes.cylinder(_items, 0.21, 0.015, Vector3.ZERO, Palette.WOOD)
			Dishes.galette(_items, Vector3(0, 0.01, 0), ROUND, 3, Dishes.GLAZED if hand.t == "raw_galette" else 1.0)
		"raw_log":
			Shapes.rbox(_items, Vector3(0.46, 0.02, 0.2), Vector3.ZERO, Palette.WOOD, 0.008, "wood")
			Dishes.log_cake(_items, Vector3(0, 0.01, 0), 0.4)
		"sponge":
			Shapes.rbox(_items, Vector3(0.44, 0.02, 0.3), Vector3.ZERO, Palette.WOOD, 0.008, "wood")
			Market.sponge(_items, Vector3(0, 0.006, 0), Vector2(0.38, 0.24), 1.0)
		"raw_croque", "croques":
			Classics.croques(_items, Vector3(0, -0.01, 0), 0.46, hand.n, 3, 0.0 if hand.t == "raw_croque" else 1.0, true)
			_handles = Vector3(0.236, 0.006, 0.08)
		"raw_quiche", "quiche", "raw_tart", "tart":
			_in_tin(hand.t.trim_prefix("raw_"), Food.SLICES if hand.t.begins_with("raw_") else hand.n, 0.0 if hand.t.begins_with("raw_") else 1.0)
		"raw_cordon", "cordons":
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Classics.cordon(on, at + Vector3(0, 0.006, 0), Classics.CORDON_DONE if hand.t == "cordons" else Classics.CORDON_RAW, 0.12).rotation.y = 0.75)
		"raw_beef", "beef":
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): Classics.beef(on, at + Vector3(0, 0.01, 0), Classics.BEEF_DONE if hand.t == "beef" else Classics.BEEF_RAW, 0.088).rotation.y = 0.4)
		"beef_stew", "ratatouille":
			_big_dish("beef_carrots" if hand.t == "beef_stew" else hand.t, hand.n)
		"raw_courgettes":
			_in_crate(hand.n, func(on: Node3D, at: Vector3): Classics.courgette(on, at, 0.15).rotation.y = PI / 2.0)
		"raw_aubergines":
			_in_crate(hand.n, func(on: Node3D, at: Vector3): Classics.aubergine(on, at, 0.145).rotation.y = PI / 2.0)
		"cut_courgettes":
			_in_pan("courgette", Classics.COURGETTE, 90, hand.n)
		"cut_aubergines":
			_in_pan("aubergine", Classics.AUBERGINE, 90, hand.n)
		"cut_tomatoes":
			_in_pan("tomato", Classics.CUT_TOMATO, 90, hand.n)
		"cut_apples":
			_in_bowl("apple", Classics.FLESH, 70)
		"diced_ham":
			_in_bowl("ham", Classics.HAM, 110)
		"grilled_bacon":
			_in_bowl("ham", Classics.BACON_DONE, 110)
		"cut_onions":
			_in_bowl("onion", Market.ONION, 80)
		"cut_peppers":
			_in_bowl("pepper", Market.PEPPER, 60)
		"onions":
			_in_crate(hand.n, func(on: Node3D, at: Vector3): Market.onion(on, at, 0.042))
		"peppers":
			_in_crate(hand.n, func(on: Node3D, at: Vector3): Market.pepper(on, at, 0.041))
		"lemons":
			_in_crate(hand.n, func(on: Node3D, at: Vector3): Market.lemon(on, at, 0.034).rotation.y = 1.2)
		Together.STARTED:
			_build_started(hand.in)
		"peeled_apples":
			_in_crate(hand.n, func(on: Node3D, at: Vector3): Classics.bare_apple(on, at, 0.043, Classics.FLESH))
		"boiled_eggs":
			_in_crate(hand.n, func(on: Node3D, at: Vector3): Dishes.egg(on, at, 0.03, Classics.WHITE))
		"melted_chocolate":
			Classics.mixing_bowl(_items, Vector3.ZERO, 1).scale *= 0.85
			_handles = Vector3(0.155, 0.04, 0.06)
			_dish_parts = 0
		"beaten_eggs", "batter", "dough", "white_sauce", "frangipane", "pizza_dough", "log_batter", "carbo", "sauce":
			Classics.mixed_bowl(_items, Vector3.ZERO, hand.t).scale *= 0.85
			_handles = Vector3(0.155, 0.04, 0.06)
			_dish_parts = 0
		"ragu":
			if hand.get("fresh", false):
				Classics.mixed_bowl(_items, Vector3.ZERO, hand.t).scale *= 0.85
				_handles = Vector3(0.155, 0.04, 0.06)
			else:
				Packs.held(_items, hand.t)
		"soup", "egg_mayo", "mousse", "compote":
			var make: Callable = {"soup": Classics.soup, "egg_mayo": Classics.egg_mayo, "mousse": Classics.mousse, "compote": Classics.compote}[hand.t]
			_on_sheet(hand.n, func(on: Node3D, at: Vector3): make.call(on, at + Vector3(0, -0.009, 0)))
		_:
			if Packs.has(hand.t):
				Packs.held(_items, hand.t)
			else:
				Dishes.whole(_items, hand.t)


## Standing, held by its middle.
static func broom(parent: Node3D, number := 0) -> void:
	var color: Color = BROOMS[clampi(number, 0, BROOMS.size() - 1)]
	Shapes.cylinder(parent, 0.016, 1.2, Vector3(0, 0.12, 0), Palette.WOOD, "wood")
	Shapes.sphere(parent, 0.021, 0.042, Vector3(0, 0.72, 0), color)
	Shapes.cylinder(parent, 0.027, 0.09, Vector3(0, -0.47, 0), color, "enamel")
	var brush := Shapes.pivot(parent, Vector3(0, -BROOM_END, 0))
	brush.name = "brush"
	Shapes.rbox(brush, Vector3(0.36, 0.06, 0.07), Vector3(0, -0.03, 0), color, 0.022, "enamel")
	for i in 13:  # bristles, fanned out
		var x := (i - 6) * 0.027
		var tuft := Shapes.rbox(brush, Vector3(0.024, 0.17, 0.058), Vector3(x * 1.06, -0.13, 0), Palette.MUSTARD.lightened(0.1 if i % 2 == 0 else 0.0), 0.007, "jute")
		tuft.rotation.z = x * 0.75


## Its brush flat on the floor, whatever the cook does with the stick.
func rest_broom(floor_y: float) -> void:
	aim_broom(_rests(), 0.0, floor_y, true)


## Which way the stick goes down to the floor: in front of a cook, and a little aside.
func _rests() -> Vector3:
	var ahead := (-global_basis.z * Vector3(1, 0, 1)).normalized()
	return (ahead * 0.42 + Vector3.UP.cross(ahead) * 0.14 + Vector3.DOWN).normalized()


## It is held as usual again.
func stop_aiming() -> void:
	slides = 0.0
	if what() == "broom" and _items.get_child(-1).has_meta("held"):
		_items.get_child(-1).transform = _items.get_child(-1).get_meta("held")


## The whole broom turns around their hands until its stick goes `ahead`. `share`: 0 = as it was.
func aim_broom(ahead: Vector3, share: float, floor_y: float, on_floor: bool) -> void:
	stop_aiming()
	if on_floor:  # from where it rests, always in one piece
		ahead = _rests().slerp(ahead, share)
		share = 1.0
	var stick: Node3D = _items.get_child(-1)
	var middle := Vector3(0, (_on_stick()[0] + _on_stick()[1]) / 2.0, 0)
	var around: Vector3 = stick.to_global(middle)
	var size := stick.global_basis.get_scale()
	var across := ahead.cross(Vector3.UP).normalized()
	if across.dot(stick.global_basis.x) < 0.0:
		across = -across
	var aimed := Basis(across, -ahead, across.cross(-ahead))
	stick.global_basis = Basis(stick.global_basis.orthonormalized().get_rotation_quaternion().slerp(aimed.get_rotation_quaternion(), share)).scaled(size)
	var up := stick.global_basis.y.normalized()
	stick.global_position += around - stick.to_global(middle)
	var brush: Node3D = stick.get_node("brush")
	var farther := 0.0
	if on_floor:
		var leans := sqrt(maxf(0.0, 1.0 - up.y * up.y))
		var lowest := floor_y + BRUSH * up.y + 0.035 * leans
		farther = clampf((brush.global_position.y - lowest) / maxf(up.y, 0.3), -0.3, 0.3)
	stick.global_position -= up * farther
	slides = farther  # their hands stay where they are


## Where its stick points to, in the world.
func stick_points() -> Vector3:
	return -(_items.get_child(-1) as Node3D).global_basis.y.normalized()


## Where its brush is, in the world.
func brush_at() -> Vector3:
	return (_items.get_child(-1).get_node("brush") as Node3D).global_position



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


## Two packs of the same, one beside the other.
func _is_two(hand: Dictionary) -> bool:
	return Menu.GOODS.get(hand.t, {}).has("per") and not hand.t in ["baguettes", "raw_beans", "raw_peas"] and not hand.get("fresh", false) and Menu.units(hand.t, hand.get("n", 0)) == 2


func _make_two() -> void:
	var box := Shapes.bounds(_items)
	var aside := Vector3(box.size.x / 2.0 + 0.003, 0, 0)
	var one := Shapes.pivot(_items, -box.get_center() * Vector3(1, 0, 0) - aside)
	for part in _items.get_children():
		if part != one and not part.is_queued_for_deletion():
			part.reparent(one, false)
	var other := one.duplicate()
	other.position += aside * 2.0
	_items.add_child(other)
	if _handles != Vector3.ZERO:
		_handles.x += aside.x


## The same dish, burnt. `what`: what it was to be.
func _build_burnt(what: String, n: int) -> void:
	match what:
		"lasagna", "hachis", "dauphinois", "tartiflette":
			Food.gratin(_items, Vector3(0, -0.03, 0), what, Vector2(0.44, 0.3), 3, 2.0)
			_handles = GRATIN_HANDLES
		"croques":
			Classics.croques(_items, Vector3(0, -0.01, 0), 0.46, n, 3, 2.0, true)
			_handles = Vector3(0.236, 0.006, 0.08)
		"tart":
			_in_tin(what, Food.SLICES, 2.0)
		"quiche":
			_in_tin(what, Food.SLICES, 1.0)
			_burn_after(1)
		"slices":
			_on_sheet(n, func(on: Node3D, at: Vector3): Burnt.burn(Food.pizza_slice(on, at + Vector3(0, -0.005, -0.06), 0.125)))
		"baked_galette":
			Shapes.cylinder(_items, 0.21, 0.015, Vector3.ZERO, Palette.WOOD)
			Dishes.galette(_items, Vector3(0, 0.01, 0), ROUND, 3, 1.0)
			_burn_after(1)
		_:
			_build({"t": what, "n": n})
			_burn_after(_dish_parts)


## The first `parts` are the dish itself.
func _burn_after(parts: int) -> void:
	for food: Node3D in _items.get_children().slice(parts):
		Burnt.burn(food)


## `n` helpings are left of a round one, that was cut in slices.
func _keep_slices(whole: Node3D, n: int) -> void:
	for i in whole.get_child_count():
		whole.get_child(i).visible = i < n


## A tart in its tin; `n` slices of it.
func _in_tin(kind: String, n: int, baked: float) -> void:
	GratinDish.round_one(_items, Vector3(0, -0.012, 0))
	Classics.tart(_items, Vector3(0, GratinDish.ROUND_FLOOR - 0.012, 0), 0.188, kind, 4, baked, mini(n, Food.SLICES))


## What is there of something that is being put together, side by side on a board.
func _build_started(things: Array) -> void:
	Shapes.rbox(_items, Vector3(0.42, 0.022, 0.26), Vector3.ZERO, Palette.WOOD, 0.01, "wood")
	_handles = Vector3(0.214, 0.0, 0.07)
	for i in things.size():
		Market.some(Shapes.pivot(_items, Vector3((i - (things.size() - 1) / 2.0) * 0.145, 0.011, 0)), things[i])


## Something cut in small pieces.
func _in_bowl(kind: String, color: Color, n: int) -> void:
	Packs.bowl(_items, 0.17, 0.1, Palette.CHINA)
	_dish_parts = _items.get_child_count()
	_handles = Vector3(0.155, 0.04, 0.06)
	Food.heap(_items, Vector3(0, -0.01, 0), kind, color, n, Vector2(0.27, 0.27), true)


## Up to eight pieces on a steel sheet. `put` makes one at a place.
func _on_sheet(n: int, put: Callable) -> void:
	Tableware.oven_tray(_items, Vector2(0.45, 0.33), Vector3(0, 0.0155 - Tableware.ON_TRAY, 0))
	_dish_parts = _items.get_child_count()
	_handles = Vector3(0.226, 0.0, 0.1)  # its edge, whatever sticks out of it
	_on_a_sheet = true
	for i in mini(n, 8):
		var at := Shapes.from_left(i) * Vector2(0.106, 0.144)
		_one_of_many(put, Vector3(at.x, 0.025, at.y))


## Up to eight vegetables in a wooden crate.
func _in_crate(n: int, put: Callable) -> void:
	_in_wood = true
	var wood := Shapes.pivot(_items, Vector3(0, -0.06, 0))
	if not Settle.again(wood, "held|crate"):
		Crate.wood(wood, Vector3(0.38, 0.155, 0.28), 0.07)
		Settle.whole(wood, "held|crate")
	_dish_parts = _items.get_child_count()
	for i in mini(n, 8):
		var at := Shapes.in_rows(i, n) * Vector2(0.08, 0.1)
		_one_of_many(put, Vector3(at.x, 0.055, at.y))
		if n <= 4 and _shown.t in LONG:
			_items.get_child(-1).rotation.y = PI / 2.0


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


## Loose cooked food filling a serving tray; `n` pieces make a full one, of `most` helpings.
func _in_pan(kind: String, color: Color, n: int, portions: int, most := Config.BATCH) -> void:
	_pan()
	Food.heap(_items, Vector3(0, PAN_FLOOR, 0), kind, color, n, PAN - Vector2.ONE * 0.03, false).show_part(minf(portions / float(most), 1.0))


## The same with a dish from the pot, see big_dish.gd.
func _big_dish(kind: String, portions: int) -> void:
	_pan()
	_full = BigDish.new().fill(_items, Vector3(0, PAN_FLOOR, 0), kind, PAN - Vector2.ONE * 0.026, Config.BATCH, 0.046)
	_full_of = kind
	leave(portions)


## The pot from the stove, with its water until it is strained.
func _in_pot(is_wet: bool, is_long: bool) -> void:
	var pot := Shapes.pivot(_items, POT_AT)
	pot.scale = Vector3.ONE * POT_SIZE
	if not Settle.again(pot, "held|pot"):
		Stockpot.body(pot)
		Settle.whole(pot, "held|pot")
	var inside := Shapes.pivot(_items, POT_AT)
	inside.scale = pot.scale
	if is_long:
		Shapes.cylinder(inside, 0.255, 0.02, Vector3(0, 0.166, 0), Spaghetti.NOODLE.darkened(0.2), "smooth")
		for i in 8:  # nests, as on the stove
			var at := Vector3.ZERO if i == 0 else Vector3(cos(i * TAU / 7.0), 0, sin(i * TAU / 7.0)) * 0.17
			Spaghetti.nest(inside, at + Vector3(0, 0.2 if is_wet else 0.178, 0), 0.2 if is_wet else 0.27, 26 if is_wet else 46, 0.0048 if is_wet else 0.0056)
	else:
		Food.heap(inside, Vector3(0, 0.168, 0), "pasta", Food.PASTA_DONE, 260, Vector2(0.46, 0.46), true)
	if is_wet:
		var water := Liquid.new(Vector2.ONE * 0.52, Color(0.55, 0.76, 0.84), Color(0.9, 0.97, 1.0), true)  # the water of pot.gd
		water.position.y = 0.2
		inside.add_child(water)
		var steam := Steam.new(Vector2(0.2, 0.2), 6)
		steam.position.y = 0.3
		inside.add_child(steam)
		steam.emitting = true
	_dish_parts = _items.get_child_count()


## A deep dish like those of the counter, with a rolled edge and two handles.
func _pan() -> void:
	Tableware.deep_dish(_items, PAN + Vector2.ONE * 0.034, Vector3(0, PAN_FLOOR - 0.008, 0), 0.066, 0.008)
	for side: float in [-1.0, 1.0]:
		Shapes.rbox(_items, Vector3(0.05, 0.012, 0.13), Vector3(side * (PAN.x / 2.0 + 0.03), PAN_FLOOR + 0.05, 0), Tableware.DISH_BLUE, 0.006)
	_dish_parts = _items.get_child_count()
	_handles = Vector3(PAN.x / 2.0 + 0.045, PAN_FLOOR + 0.05, 0.035)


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
