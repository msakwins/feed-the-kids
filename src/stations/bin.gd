extends "res://src/stations/station.gd"
## The bin: leftovers, burnt food, and anything a cook wants to throw away. `count`: how full its bag is.
## Once it is full, a cook has to take the bag out to the yard. A tall one on wheels, with a lid hinged at the back.

const Rubbish = preload("res://src/art/rubbish.gd")

const KEEP := ["plate", "bag", "dirty", "clean", "rubbish"] + Items.CARAFES + Items.TOOLS + Items.FOR_TOILETS  # never thrown away
const RIM := 0.24  # height of the top of the body, from the middle

const AJAR := 0.75  # how far its lid stays open over a full bag
const BAG_SIZE := Vector3(0.46, 0.34, 0.42)
const LOWEST := 0.42  # how far under the rim the middle of the bag is when it is almost empty
const HINGE := 0.3  # z
const OPEN := 1.2  # when something is thrown in
const UNDER_LID := 0.045  # its thickness under the hinge, and a little air

var _lid: Node3D
var _bag: Node3D
var _lid_was := 0.0
var _pressed := []  # [how far the lid is open, how full] when the bag was last put in its place


func _init() -> void:
	takes = Items.TRAY_CARTS


func is_full() -> bool:
	return count >= Config.BIN_HOLDS and game.service.happens("rubbish")


func prompt(hand) -> String:
	if hand == null:
		return "E : prendre le sac" if count > 0 and game.service.happens("rubbish") else ""
	if is_full():
		return "Poubelle pleine" if _takes(hand) else ""
	if _trays(hand) != null:
		return "E : vider un plateau" if _trays(hand).to_scrape() > 0 else ""
	if Items.is_unscraped(hand):
		return "E : vider un plateau"
	if _has_meal(hand):
		return "E : jeter ce repas"
	return "E : jeter" if hand != null and not hand.t in KEEP else ""


func _use(peer: int, hand) -> void:
	if hand == null:
		if count > 0 and game.service.happens("rubbish"):
			count = 0
			game.hands.give(peer, {"t": "rubbish", "n": 1})
		return
	if is_full() or not _takes(hand):
		return
	count = mini(count + 1, Config.BIN_HOLDS)
	if _trays(hand) != null:
		_trays(hand).scrape()
	elif Items.is_unscraped(hand):
		hand.w -= 1
	elif _has_meal(hand):
		hand.on = []
	else:
		game.hands.empty(peer)


## Does something of it go in the bin?
func _takes(hand: Dictionary) -> bool:
	if _trays(hand) != null:
		return _trays(hand).to_scrape() > 0
	return Items.is_unscraped(hand) or _has_meal(hand) or not hand.t in KEEP


## The trolley of dirty trays a cook pushes here, or null.
func _trays(hand) -> Node3D:
	return game.stations[hand.t] if hand != null and hand.t in Items.TRAY_CARTS else null


## A plate filled with the wrong thing: only the food goes.
func _has_meal(hand) -> bool:
	return Items.is_meal(hand) and not hand.on.is_empty()


func _build() -> void:
	_crate(self, Vector3(0.58, RIM + top - 0.06, 0.54), 0.06, 0.055, -top + 0.06)
	Shapes.rbox(self, Vector3(0.52, 0.012, 0.48), Vector3(0, RIM, 0), Palette.DARK.darkened(0.3), 0.005)  # the dark inside
	_build_wheels()
	_bag = Shapes.pivot(self, Vector3(0, RIM, 0))
	Shapes.sphere(_bag, 0.5, 1.0, Vector3.ZERO, Rubbish.BAG, "smooth").scale = BAG_SIZE
	_lid = Shapes.pivot(self, Vector3(0, RIM, HINGE))
	_crate(_lid, Vector3(0.64, 0.05, 0.62), 0.07, 0.0, 0.0, 0.2)
	_crate(_lid, Vector3(0.52, 0.03, 0.48), 0.07, -0.03, 0.045, 0.2)
	var bar := CapsuleMesh.new()  # to pull it
	bar.radius = 0.024
	bar.height = 0.46
	Shapes.part(self, bar, Vector3(0, RIM + 0.02, 0.34), Palette.DARK, "smooth").rotation.z = PI / 2.0


## A box with round corners that gets narrower by `taper` towards its foot, at `y`.
func _crate(parent: Node, box: Vector3, corner: float, taper: float, y: float, darker := 0.0) -> void:
	var sides := Shapes.shell(Vector2(box.x, box.z), corner, PackedVector2Array([Vector2(9, box.y), Vector2(0.03, box.y), Vector2(0.012, box.y - 0.006), Vector2(0.0, box.y - 0.024),
		Vector2(taper, minf(0.03, box.y / 2.0)), Vector2(taper + 0.012, 0.008), Vector2(taper + 0.03, 0.0), Vector2(9, 0.0)]))
	Shapes.part(parent, sides, Vector3(0, y, -0.3 if parent == _lid else 0.0), Palette.SAGE.darkened(darker), "smooth")


func _build_wheels() -> void:
	var tyre := Shapes.lathe(PackedVector2Array([Vector2(0, 0.035), Vector2(0.07, 0.035), Vector2(0.095, 0.024), Vector2(0.1, 0.0), Vector2(0.095, -0.024), Vector2(0.07, -0.035), Vector2(0, -0.035)]))
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 0.27, -top + 0.1, 0.2)
		Shapes.part(self, tyre, at, Palette.DARK, "smooth").rotation.z = PI / 2.0
		Shapes.cylinder(self, 0.04, 0.09, at, Palette.MUSTARD, "smooth").rotation.z = PI / 2.0


func _look() -> Array:
	return [count, is_full()]


func _update_look() -> void:
	_bag.visible = count > 0 and game.service.happens("rubbish")
	if not _swings.has(_lid) or not _swings[_lid].is_running():
		_lid.rotation.x = AJAR if is_full() else 0.0


func _process(_delta: float) -> void:
	var lid := _lid.rotation.x
	var rest := AJAR if is_full() else 0.0
	var now := [rest if lid < _lid_was and lid < OPEN - 0.02 else lid, count]  # as it falls, the bag is down at once
	_lid_was = lid
	if _bag.visible and now != _pressed:
		_pressed = now
		_bag.position.y = RIM - maxf(_pushed_down(now[0]), LOWEST * (1.0 - minf(1.0, count / float(Config.BIN_HOLDS))))


## How far under the rim the lid keeps the middle of the bag, so that the bag never goes through it.
static func _pushed_down(open: float) -> float:
	var down := 0.0
	for i in 21:
		var z := (i / 10.0 - 1.0) * BAG_SIZE.z / 2.0
		var over := BAG_SIZE.y / 2.0 * sqrt(1.0 - pow(z / (BAG_SIZE.z / 2.0), 2.0))
		down = maxf(down, over - (HINGE - z) * tan(minf(open, 1.4)) + UNDER_LID / cos(minf(open, 1.4)))
	return down


func _on_used() -> void:
	_swing_open(_lid, "x", OPEN, AJAR if is_full() else 0.0, 0.7)
