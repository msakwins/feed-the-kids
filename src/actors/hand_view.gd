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
const Bits = preload("res://src/stations/bits.gd")

const REACH_TIME := 0.5
const GRATIN := Vector2(0.44, 0.3)
const ROUND := 0.19  # a pizza, a galette
const UPSIDE := 1.95  # …and a bag, which is open at the top
const LEANS := 0.95  # how far something leans to be poured
## The colour of what falls out of each thing.
const POURS := {
	"raw_pasta": Food.PASTA_RAW, "raw_lentils": Dishes.LENTILS_RAW, "semolina": Dishes.SEMOLINA_RAW, "red_beans": Dishes.KIDNEY_RAW, "raw_rice": Dishes.RICE_RAW,
	"raw_beans": Food.BEANS_RAW, "raw_peas": Food.PEAS_RAW, "raw_broccoli": Food.BROCCOLI_RAW, "raw_fries": Food.FRIES_RAW, "ragu": Food.RAGU, "sauce": Food.TOMATO,
	"carbo": Food.PASTA_CREAM, "cream": Food.PASTA_CREAM, "curry_sauce": Dishes.CURRY, "prawns": Color(0.96, 0.6, 0.5), "frangipane": Dishes.FRANGIPANE, "flour": Color(0.98, 0.96, 0.9),
	"bolognese": Food.PASTA_SAUCED, "napolitana": Food.PASTA_TOMATO, "carbonara": Food.PASTA_CREAM, "grated_carrots": Food.CARROT_PEELED, "cucumbers": Food.CUCUMBER, "cooked_broccoli": Food.BROCCOLI_DONE,
	"cooked_peas": Food.PEAS_DONE, "cooked_carrots": Food.CARROT_DONE, "cooked_beans": Food.BEANS_DONE, "fries": Food.FRIES_DONE, "bread": Dishes.CRUMB, "grated_cheese": Food.CHEESE,
}
const LIFTED := 0.06  # the extinguisher goes this much higher when it blows
const HEAD_AT := Vector3(0, 0.01, -0.24)  # the end of a tool, where food is
const HANDLE_AT := Vector3(0, 0.02, 0.0)  # where a hand holds the tool that serves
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
var is_near := true  # in one's own eyes: drawn over what is behind
var aims := false  # the extinguisher blows…
var aims_at := Vector3.ZERO  # …there, in the world
var _aimed := 0.0
var _hoses := []  # hanging, then held ahead
var _horn: Node3D
var _tool: Node3D  # what serves, in the right hand
var _tools := {}
var _time_left := 0.0
var _grips := []  # where hands hold it; one = with the right hand
var _thumbs := []  # which way the thumbs point there
var _handles := Vector3.ZERO  # where the right one is, if it has two
var deep := 0.0  # how far what both hands hold comes toward the cook
var _lids: Array[Node3D] = []  # of burgers being closed
var _closing := 0.0
var _full := AABB()  # the room it took before
var _tipped := 0.0  # how far it leans to pour what is in it
var _lifted := Vector3.ZERO  # …and how far it moves for that
var _slides := []  # each piece of what is in it: [node, where it lies]
var _falls: Bits  # small bits, under its edge
var _straining := 0.0  # seconds left with the pot over the sink
var _cover: Node3D  # its lid, which keeps the pasta in
var _stream: MeshInstance3D  # the water that pours out…
var pours_to := 0.0  # …down to this height in the world


func _ready() -> void:
	_items = Shapes.pivot(self)
	if animated:
		_build_tools()


## `null` = empty hands.
func show_hand(hand) -> void:
	var now: Dictionary = {} if hand == null else hand
	if now == _shown:
		return
	if animated and not now.get("t") in Items.CARTS and not _shown.get("t") in Items.CARTS:  # a bar has its own gesture
		_time_left = REACH_TIME
	_straining = Config.STRAIN_TIME if animated and _shown.get("t") == "boiled_pasta" and now.get("t") == "drained_pasta" else 0.0
	_closing = CLOSE_TIME if _shown.get("t") == "burger_tray" and now.get("t") == "burgers" else 0.0
	_shown = now.duplicate(true)
	_lids.clear()
	_dish_parts = 0
	_slides.clear()
	_lifted = Vector3.ZERO
	_tipped = 0.0
	for item in _items.get_children():
		item.queue_free()
	_grips = []
	_hoses = []
	_handles = Vector3.ZERO
	if hand != null and not now.t in Items.CARTS:
		_build(hand)
		if animated:
			_grips = _find_grips(now.t)
			deep = _bounds(_items, Transform3D.IDENTITY).end.z if with_both() and now.t != "broom" else NOT_NEAR
		if is_near and animated:
			Materials.hold_near(_items)
	if _straining > 0.0:
		_time_left = 0.0
		_cover = Shapes.pivot(_items, POT_AT)
		_cover.scale = Vector3.ONE * POT_SIZE
		Stockpot.cover(_cover)
	_falls = null
	if _stream != null:
		_stream.visible = false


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


## How far its underside is below its middle.
func low() -> float:
	return maxf(0.0, -bounds().position.y)


## The room it takes. Loose food does not count: what it lies in does.
func bounds() -> AABB:
	return _full if not _slides.is_empty() else _bounds(_items, Transform3D.IDENTITY)  # not what is falling out of it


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
	var right := _items.to_global(_grips[1])
	return [_items.to_global(_grips[0]), right if _aimed == 0.0 else right.lerp(_horn.to_global(Vector3(0, 0.1, 0)), smoothstep(0.0, 1.0, _aimed))]


## Which way the thumbs point there, in the world: like the grips.
func thumbs() -> Array:
	var way := (_items if _tipped <= LEANS else self).global_basis.orthonormalized()  # wrists don't turn over with a bag
	if _grips.is_empty():
		return []
	return [way * _thumbs[0], way * _thumbs[-1] if _aimed < 0.5 else -_horn.global_basis.y.normalized()]


## Where the extinguisher blows from.
func nozzle(otherwise: Vector3) -> Vector3:
	return _horn.global_position if not _hoses.is_empty() else otherwise


# --- Serving ---

## The tool in the right hand: its end in the world, and which way its handle goes from there. No food = put away.
func serve_with(food: String, head := Vector3.ZERO, handle := Vector3.BACK, is_full := false) -> void:
	_tool.visible = food != ""
	if food == "":
		return
	for each: String in _tools:
		_tools[each].visible = each == food
	_tools[food].get_child(-1).visible = is_full
	var along := handle.normalized()
	var across := Vector3.UP.cross(along).normalized()
	_tool.global_transform = Transform3D(Basis(across, along.cross(across), along), head)
	_tool.global_position -= _tool.global_basis * HEAD_AT


## [where the hand is on it, which way its thumb points]
func tool_grip() -> Array:
	return [_tool.to_global(HANDLE_AT), -_tool.global_basis.z.normalized()]


## The jaw of the wrench around `point`; `out`: away from the machine. `turn`: its handle goes that much to the right. `share`: 0 = still as it is held.
func wrench_on(point: Vector3, out: Vector3, turn: float, share: float) -> void:
	var one: Node3D = _items.get_child(-1)
	var way := (Vector3.UP * cos(turn) - Vector3.UP.cross(out) * sin(turn) - out * 0.3).normalized()
	var across := way.cross(out).normalized()
	var on := Transform3D(Basis(across, way, across.cross(way)) * scale.x, point)
	on.origin -= on.basis * Vector3(Wrench.HEAD.x, Wrench.HEAD.y, 0)
	global_transform = global_transform.interpolate_with(on * (global_transform.affine_inverse() * one.global_transform).affine_inverse(), share)


func shift_tool(by: Vector3) -> void:
	_tool.global_position += by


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
	reach = sin(_time_left / REACH_TIME * PI)
	_items.position = Vector3(0, -0.05, -0.12) * reach + _lifted
	_aimed = move_toward(_aimed, 1.0 if aims and not _hoses.is_empty() else 0.0, delta * 6.0) if not _hoses.is_empty() else 0.0
	for i in _hoses.size():
		_hoses[i].visible = (_aimed > 0.4) == (i == 1)
	if _aimed > 0.0:
		_items.position += Vector3(0, LIFTED, 0) * smoothstep(0.0, 1.0, _aimed)
		var turns: Node3D = _horn.get_parent()
		if turns.global_position.distance_to(aims_at) > 0.2:
			turns.look_at(aims_at)
	_strain(delta)


# --- Pouring what is in it ---

## It leans forward, all that lies in it slides over the front edge, then it comes level again, empty. `share`: 0 to 1.
func tip(share: float) -> void:
	var box := bounds() if _slides.is_empty() else _full
	if _slides.is_empty():
		_full = box
		for i in range(_dish_parts, _items.get_child_count() if _dish_parts > 0 else 0):
			_slides.append([_items.get_child(i), _items.get_child(i).position])
		_slides.sort_custom(func(a, b): return a[1].z < b[1].z)  # what is in front goes first
		if _slides.is_empty():
			_slides.append([null, Vector3.ZERO])
	_tipped = LEANS * smoothstep(0.0, 0.3, share) * (1.0 - smoothstep(0.84, 1.0, share))
	_lifted = Vector3(0, -box.position.z * sin(_tipped) * 0.8, 0)  # its edge stays where it is
	_items.rotation.x = -_tipped
	_items.position = _lifted
	if box.size.y > box.size.z * 1.15 and _slides[0][0] == null:  # a bag turns over, and its opening comes over the edge
		var way := _tipped / LEANS
		var mouth := Vector3(0, box.end.y, box.position.z)
		_tipped = UPSIDE * way
		_items.rotation.x = -_tipped
		_lifted = mouth.lerp(Vector3(0, box.position.y + 0.07, box.position.z), way) - _items.basis * mouth
		_items.position = _lifted
	var n := _slides.size()
	for i in n:
		var piece: Node3D = _slides[i][0]
		if piece == null:
			continue
		var from: Vector3 = _slides[i][1]
		if n == 1:  # one heap: it gets shorter toward the edge
			var gone := smoothstep(0.22, 0.85, share)
			piece.scale.z = maxf(0.02, 1.0 - gone)
			piece.position.z = lerpf(from.z, box.position.z * 0.9, gone)
			piece.visible = gone < 0.98
			continue
		var slid := clampf((share - 0.2 - 0.4 * i / n) / 0.26, 0.0, 1.0)
		piece.position = from + Vector3(0, 0, (box.position.z - 0.03 - from.z) * minf(1.0, slid * 1.6))
		piece.global_position.y -= 0.22 * pow(maxf(0.0, slid - 0.55) / 0.45, 2.0)
		piece.visible = slid < 1.0
	if n == 1 and POURS.has(what()):
		if _falls == null:
			_falls = Bits.new(Bits.ball(0.011), POURS[what()], Vector2(0.09, 0.02), 40, 0.26, 0.05, 7.0)
			_items.add_child(_falls)
			_falls.position = Vector3(0, box.end.y if _slides[0][0] == null else 0.0, box.position.z)
		_falls.emitting = share > 0.25 and share < 0.82


## A tray that leans while it goes from left to right, and loses what lies on it from the left. `gone`: 0 to 1.
func lean_out(share: float, starts: float, gone: float) -> void:
	_tipped = 0.5 * smoothstep(0.0, starts, share) * (1.0 - smoothstep(0.88, 1.0, share))
	_items.rotation.x = -_tipped
	for piece: Node3D in _items.get_children().slice(_dish_parts):
		piece.visible = piece.position.x > lerpf(-0.17, 0.17, gone)


## The middle of its front edge, in the world.
func edge() -> Vector3:
	return _items.to_global(Vector3(0, 0.02, -PAN.y / 2.0 - 0.015))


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
		_items.rotation.x = -_tipped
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


## For the right hand, one for each food.
func _build_tools() -> void:
	_tool = Shapes.pivot(self)
	_tool.top_level = true
	for food: String in SERVED:
		_tools[food] = _build_tool(food)
	if is_near:
		Materials.hold_near(_tool)
	_tool.visible = false


## A spatula for the main dishes, tongs for fries, a big spoon for vegetables.
func _build_tool(food: String) -> Node3D:
	var tool := Shapes.pivot(_tool)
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
			Food.gratin(_items, Vector3(0, -0.03, 0), hand.t.trim_prefix("raw_"), GRATIN, 3, 0.0 if hand.t.begins_with("raw_") else 1.0)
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
			Food.pizza(_items, Vector3(0, 0.01, 0), ROUND, 3, 0.0 if hand.t == "raw_pizza" else 1.0)
		"cheese":
			Food.sample(_items, Vector3(0, 0.02, 0.03), "cheese").scale *= 1.7
			_handles = Vector3(0.162, 0.045, 0.165)
		"grated_cheese":
			Packs.bowl(_items, 0.17, 0.1, Palette.CHINA)
			_dish_parts = _items.get_child_count()
			_handles = Vector3(0.155, 0.04, 0.06)
			Food.heap(_items, Vector3(0, -0.01, 0), "grated", Food.CHEESE, 260, Vector2(0.3, 0.3), true)
		"cooked_carrots":
			_in_pan("carrots", Food.CARROT_DONE, 130, hand.n)
		"cooked_beans":
			_in_pan("beans", Food.BEANS_DONE, 110, hand.n)
		"raw_fries":
			if hand.get("fresh", false):
				Packs.bowl(_items, 0.17, 0.1, Palette.STEEL)
				_dish_parts = _items.get_child_count()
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
			_dish_parts = _items.get_child_count()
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
				_hoses = [one.get_child(-1), Shapes.pivot(one)]
				_horn = Extinguisher.aimed(_hoses[1])
				_hoses[1].visible = false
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
			Dishes.galette(_items, Vector3(0, 0.01, 0), ROUND, 3, 0.0 if hand.t == "raw_galette" else 1.0)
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
			Dishes.galette(_items, Vector3(0, 0.01, 0), ROUND, 3, 2.0)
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
	_dish_parts = _items.get_child_count()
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
