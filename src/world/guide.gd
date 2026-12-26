extends Node3D
## A bouncing arrow over where to take the dishes in the hands: the bin for
## leftovers, then the dishwasher or the sink, then the plates' stand. Carafes: the sink, then their rack.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Materials = preload("res://src/art/materials.gd")
const Items = preload("res://src/game/items.gd")

const ABOVE := 0.08

var game: Node
var _clock := 0.0


func _ready() -> void:
	var profile := PackedVector2Array([Vector2(0, 0.34), Vector2(0.05, 0.34), Vector2(0.06, 0.33), Vector2(0.06, 0.17), Vector2(0.13, 0.17), Vector2(0.14, 0.155), Vector2(0.012, 0.0), Vector2(0, 0.0)])
	var arrow := Shapes.part(self, Shapes.lathe(profile, 28), Vector3.ZERO, Palette.YELLOW)
	arrow.material_override = Materials.glowing(Palette.YELLOW, Palette.YELLOW, 0.25)
	arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


func _process(delta: float) -> void:
	if not game.is_loaded:
		return
	var station: Node3D = game.stations.get(_goal(game.hands.of(game.network.my_id())))
	visible = station != null and game.service.started
	if visible:
		_clock += delta
		position = station.global_position + Vector3(0, station.top + ABOVE + 0.07 * absf(sin(_clock * 3.5)), 0)
		rotation.y = _clock * 1.5


func _goal(hand) -> String:
	if hand != null and hand.t in Items.TRAY_CARTS:
		var trays: Node3D = game.stations[hand.t]
		return "bin" if trays.to_scrape() > 0 else game.layout.washer() if trays.count > 0 else ""
	if Items.is_unscraped(hand):
		return "bin"
	if Items.is_type(hand, "dirty"):
		return game.layout.washer()
	if hand != null and hand.t in Items.CARAFES:
		return "sink" if hand.t == "used_carafe" else "carafes"
	if Items.is_type(hand, "rubbish"):
		return "yard_bins"
	return "plates" if Items.is_type(hand, "clean") else ""
