extends "res://src/stations/station.gd"
## Clean carafes, by the fountain. A kid whose table has none takes one and fills it;
## cooks bring it back once it was washed in the sink. `count` = how many are there.

const Carafe = preload("res://src/world/carafe.gd")
const APART := Vector2(0.2, 0.21)


func reset() -> void:
	super()
	count = Config.CARAFES
	refresh()


func take_one() -> bool:
	if count == 0:
		return false
	count -= 1
	refresh()
	return true


func put_back(n: int) -> void:
	count = mini(Config.CARAFES, count + n)
	refresh()


func prompt(hand) -> String:
	return "E : ranger les carafes" if Items.is_type(hand, "clean_carafe") else ""


func _use(peer: int, hand) -> void:
	if Items.is_type(hand, "clean_carafe"):
		put_back(hand.n)
		game.hands.empty(peer)


## A cabinet like the one of the fountain, with a tray on top.
func _build() -> void:
	Shapes.rbox(self, size, Vector3.ZERO, Palette.CREAM, 0.035, "enamel")
	Shapes.rbox(self, Vector3(size.x + 0.04, 0.03, size.z + 0.04), Vector3(0, top + 0.015, 0), Palette.WOOD, 0.012, "wood")
	Fittings.door(self, Vector3(0, -0.02, front), Vector2(size.x - 0.12, size.y - 0.2), Palette.CREAM.lightened(0.25))
	for i in Config.CARAFES:
		var carafe := Carafe.new()
		carafe.position = Vector3((i % 3 - 1) * APART.x - 0.015, top + 0.03, (0.5 - int(i / 3.0)) * APART.y)
		add_child(carafe)
		units.append(carafe)
