extends "res://src/stations/station.gd"
## The bin: leftovers, burnt food, and anything a cook wants to throw away.
## A tall one on wheels, with a lid hinged at the back.

const KEEP := ["plate", "dirty", "clean"] + Items.CARAFES + Items.TOOLS  # never thrown away
const RIM := 0.29  # height of the top of the body, from the middle

var _lid: Node3D


func _init() -> void:
	takes = Items.TRAY_CARTS


func prompt(hand) -> String:
	if _trays(hand) != null:
		return "E : vider un plateau" if _trays(hand).to_scrape() > 0 else ""
	if Items.is_unscraped(hand):
		return "E : vider un plateau"
	if _has_meal(hand):
		return "E : jeter ce repas"
	return "E : jeter" if hand != null and not hand.t in KEEP else ""


func _use(peer: int, hand) -> void:
	if _trays(hand) != null:
		if _trays(hand).to_scrape() > 0:
			_trays(hand).scrape()
			_uses += 1
	elif Items.is_unscraped(hand):
		hand.w -= 1
	elif _has_meal(hand):
		game.service.wasted += hand.on.size()
		hand.on = []
	elif hand != null and not hand.t in KEEP:
		game.service.wasted += hand.n
		game.hands.empty(peer)


## The robot emptied a tray here.
func scraped_one() -> void:
	_uses += 1
	refresh()


## The trolley of dirty trays a cook pushes here, or null.
func _trays(hand) -> Node3D:
	return game.stations[hand.t] if hand != null and hand.t in Items.TRAY_CARTS else null


## A plate filled with the wrong thing: only the food goes.
func _has_meal(hand) -> bool:
	return Items.is_type(hand, "plate") and not hand.on.is_empty()


func _build() -> void:
	_crate(self, Vector3(0.58, RIM + top - 0.06, 0.54), 0.06, 0.055, -top + 0.06)
	Shapes.rbox(self, Vector3(0.52, 0.012, 0.48), Vector3(0, RIM, 0), Palette.DARK.darkened(0.3), 0.005)  # the dark inside
	_build_wheels()
	_lid = Shapes.pivot(self, Vector3(0, RIM, 0.3))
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


func _on_used() -> void:
	_swing_open(_lid, "x", 1.2)
