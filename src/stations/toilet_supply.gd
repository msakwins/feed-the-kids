extends "res://src/stations/station.gd"
## What runs out in the kids' toilets: the roll of each cabin, and the soap by the sinks. `count` = how many kids can still use it.
## Cooks put a new one, from the shelves there (toilet_refills.gd).

const Washroom = preload("res://src/art/washroom.gd")

const REFILLS := {"paper": "toilet_paper", "soap": "soap"}
const WORDS := {"paper": "E : mettre le papier", "soap": "E : mettre le savon"}
const THIN := 0.55  # what a roll keeps of its size, before the last sheets

var _is_soap := false
var _full: Node3D


func setup(station_kind: String, the_game: Node, box: Vector3) -> void:
	super(station_kind, the_game, box)
	_is_soap = kind == "soap"


func reset() -> void:
	super()
	count = holds()
	refresh()


func holds() -> int:
	return Config.SOAP_USES if _is_soap else Config.PAPER_USES


func used_today() -> bool:
	return true


## A kid uses it. False when there is none left.
func help() -> bool:
	if count == 0:
		return false
	count -= 1
	_uses += 1
	refresh()
	return true


func prompt(hand) -> String:
	return WORDS[_what()] if count < holds() and Items.is_type(hand, REFILLS[_what()]) else ""


func _use(peer: int, hand) -> void:
	if prompt(hand) != "":
		count = holds()
		game.hands.empty(peer)


## Host: the robot does it.
func fill_up() -> void:
	count = holds()
	_uses += 1
	refresh()


func _what() -> String:
	return "soap" if _is_soap else "paper"


func _build() -> void:
	if _is_soap:
		_build_soap()
	else:
		_build_holder()


## Two wooden arms and a tube, against the panel of the cabin.
func _build_holder() -> void:
	Shapes.rbox(self, Vector3(0.2, 0.13, 0.02), Vector3(0, 0.03, 0.046), Palette.WOOD, 0.01, "wood")
	for side: float in [-0.078, 0.078]:
		Shapes.rbox(self, Vector3(0.016, 0.04, 0.09), Vector3(side, 0, 0.002), Palette.WOOD, 0.007, "wood")
	Shapes.cylinder(self, 0.018, 0.15, Vector3(0, 0, -0.02), Palette.CARDBOARD.darkened(0.1)).rotation.z = PI / 2.0
	_full = Shapes.pivot(self, Vector3(0, 0, -0.02))
	Shapes.cylinder(_full, 0.062, 0.125, Vector3.ZERO, Palette.COTTON, "smooth").rotation.z = PI / 2.0
	Shapes.rbox(_full, Vector3(0.122, 0.13, 0.004), Vector3(0, -0.065, -0.061), Palette.COTTON, 0.002, "smooth")


## A white box on the wall, with a window: the soap goes down in it.
func _build_soap() -> void:
	Shapes.rbox(self, Vector3(0.12, 0.2, 0.08), Vector3(0, 0, 0.015), Palette.CHINA, 0.03, "enamel")
	Shapes.rbox(self, Vector3(0.062, 0.115, 0.01), Vector3(0, 0.02, -0.024), Color(0.72, 0.74, 0.74), 0.012, "enamel")
	Shapes.rbox(self, Vector3(0.07, 0.03, 0.05), Vector3(0, -0.1, -0.005), Palette.COUNTER_BLUE, 0.012, "enamel")
	_full = Shapes.pivot(self, Vector3(0, -0.033, -0.026))
	Shapes.rbox(_full, Vector3(0.052, 0.09, 0.012), Vector3(0, 0.045, 0), Washroom.SOAP, 0.01, "enamel")


func _update_look() -> void:
	var left := count / float(holds())
	_full.visible = count > 0
	if _is_soap:
		_full.scale.y = maxf(left, 0.1)
	else:
		_full.scale = Vector3(1, lerpf(THIN, 1.0, left), lerpf(THIN, 1.0, left))


func job(before, _after, _was: String) -> String:
	return "put" if before != null else ""
