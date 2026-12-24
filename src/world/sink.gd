extends Node3D
## The sink: a deep white basin set in a wooden top, with a brass tap that drips,
## where pasta is strained (src/stations/sink.gd), and plates drying on the board. Along the wall is x, and z = 0 is the wall.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Blocks = preload("res://src/world/blocks.gd")
const Tableware = preload("res://src/art/tableware.gd")

const WIDE := 1.4
const DEEP := 0.8
const TOP := 0.9
const BASIN := Rect2(-0.07, -0.93, 0.66, 0.6)  # x and z; its front sticks out a little
const HIGH := 0.905  # its rim
const CLAY := Color(0.97, 0.95, 0.9)
const BRASS := Color(0.86, 0.66, 0.3)
const FLOOR := TOP - 0.203
const DRIP_EVERY := 2.4
const FALL := 5.0

var _drop: MeshInstance3D
var _ring: MeshInstance3D
var _clock := 0.0
var _spout := Vector3(0.26, TOP + 0.3, -0.45)


func _ready() -> void:
	Blocks.barrier(self, Vector3(WIDE, TOP, DEEP), Vector3(0, TOP / 2.0, -0.5))
	Shapes.shadow(self, Vector2(WIDE, DEEP), Vector3(0, Blocks.KITCHEN_FLOOR, -0.5), 0.14, 0.4)
	_build_cabinet()
	_build_top()
	_build_basin()
	_build_tap()
	_build_drying_plates()
	_build_soap()


func _build_cabinet() -> void:
	const LOW := 0.5
	var blue := Palette.COUNTER_BLUE
	Shapes.rbox(self, Vector3(WIDE - 0.012, LOW, DEEP - 0.072), Vector3(0, 0.1 + LOW / 2.0, -0.49), blue, 0.02, "enamel")
	Shapes.rbox(self, Vector3(WIDE / 2.0 - 0.09, TOP - 0.13, DEEP - 0.06), Vector3(-WIDE / 4.0 - 0.045, 0.1 + (TOP - 0.13) / 2.0, -0.49), blue, 0.02, "enamel")  # beside the basin
	Shapes.rbox(self, Vector3(0.1, TOP - 0.13, DEEP - 0.06), Vector3(WIDE / 2.0 - 0.05, 0.1 + (TOP - 0.13) / 2.0, -0.49), blue, 0.02, "enamel")
	Shapes.rbox(self, Vector3(WIDE - 0.06, 0.1, DEEP - 0.12), Vector3(0, 0.05, -0.47), Palette.DARK, 0.01)
	for door: Array in [[-0.39, 0.56, 0.68, 0.22], [0.09, 0.32, 0.46, 0.11], [0.43, 0.32, 0.46, -0.11]]:  # where, how wide, how high, where its knob is
		Shapes.rbox(self, Vector3(door[1], door[2], 0.025), Vector3(door[0], 0.13 + door[2] / 2.0, -0.868), blue.lightened(0.2), 0.012, "enamel")
		Shapes.sphere(self, 0.02, 0.04, Vector3(door[0] + door[3], 0.1 + door[2] * 0.86, -0.895), Palette.WOOD, "smooth")


## Oiled wood around the basin, and grooves so that the drying side drains into it.
func _build_top() -> void:
	var from := Vector2(-WIDE / 2.0 - 0.01, -0.92)
	var to := Vector2(WIDE / 2.0 + 0.01, -0.1)
	for area: Rect2 in [Rect2(from.x, from.y, BASIN.position.x - from.x, to.y - from.y), Rect2(BASIN.end.x, from.y, to.x - BASIN.end.x, to.y - from.y),
			Rect2(BASIN.position.x - 0.01, BASIN.end.y, BASIN.size.x + 0.02, to.y - BASIN.end.y)]:
		var middle := area.get_center()
		Shapes.rbox(self, Vector3(area.size.x, 0.05, area.size.y), Vector3(middle.x, TOP - 0.01, middle.y), Palette.WOOD, 0.012, "smooth")
	for i in 5:
		Shapes.rbox(self, Vector3(0.14, 0.006, 0.014), Vector3(-0.15, TOP + 0.014, -0.76 + i * 0.09), Palette.WOOD.darkened(0.14), 0.003)
	Shapes.rbox(self, Vector3(WIDE, 0.12, 0.03), Vector3(0, TOP + 0.07, -0.115), Palette.WOOD, 0.012, "smooth")


func _build_basin() -> void:
	var middle := Vector3(BASIN.get_center().x, HIGH, BASIN.get_center().y)
	var deep := HIGH - FLOOR + 0.05
	Shapes.part(self, Shapes.shell(BASIN.size, 0.05, PackedVector2Array([Vector2(9, 0.05 - deep), Vector2(0.06, 0.05 - deep), Vector2(0.03, 0.07 - deep), Vector2(0.024, -0.02), Vector2(0.018, 0.0),
		Vector2(0.008, 0.006), Vector2(0.0, 0.0), Vector2(0.0, 0.02 - deep), Vector2(0.03, -deep), Vector2(9, -deep)])), middle, CLAY, "enamel")
	var drain := Vector3(middle.x + 0.2, FLOOR + 0.002, middle.z + 0.16)
	Shapes.ring(self, 0.026, 0.036, drain, BRASS, "enamel")
	Shapes.cylinder(self, 0.027, 0.004, drain, Palette.DARK)


## A brass swan-neck tap with two white knobs, and a drop that falls.
func _build_tap() -> void:
	var foot := Vector3(_spout.x, TOP + 0.02, -0.21)
	Shapes.cylinder(self, 0.042, 0.03, foot + Vector3(0, 0.005, 0), BRASS, "smooth")
	Shapes.cylinder(self, 0.02, 0.32, foot + Vector3(0, 0.16, 0), BRASS, "smooth")
	var reach := (foot.z - _spout.z) / 2.0
	for i in 17:  # the bend, from the foot to over the basin
		var a := i * PI / 16.0
		Shapes.sphere(self, 0.02, 0.04, foot + Vector3(0, 0.32 + sin(a) * reach, -reach + cos(a) * reach), BRASS, "smooth")
		if i < 16:
			var b := (i + 0.5) * PI / 16.0
			var piece := Shapes.cylinder(self, 0.02, 0.03, foot + Vector3(0, 0.32 + sin(b) * reach, -reach + cos(b) * reach), BRASS, "smooth")
			piece.rotation.x = -b
	Shapes.cylinder(self, 0.025, 0.05, _spout + Vector3(0, 0.025, 0), BRASS, "smooth")
	for side: float in [-1.0, 1.0]:
		var at := foot + Vector3(side * 0.13, 0, 0)
		Shapes.cylinder(self, 0.02, 0.07, at + Vector3(0, 0.03, 0), BRASS, "smooth")
		Shapes.sphere(self, 0.032, 0.03, at + Vector3(0, 0.075, 0), CLAY)
	_drop = Shapes.sphere(self, 0.011, 0.028, _spout, Color(0.65, 0.86, 0.95))
	_ring = Shapes.ring(self, 0.024, 0.03, Vector3(_spout.x, FLOOR + 0.004, _spout.z), Color(0.95, 0.99, 1.0))
	for piece: MeshInstance3D in [_drop, _ring]:
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Plates standing in a wooden rack, and two glasses upside down.
func _build_drying_plates() -> void:
	var at := Vector3(-0.42, TOP + 0.03, -0.42)
	for z: float in [-0.09, 0.09]:
		Shapes.rbox(self, Vector3(0.42, 0.022, 0.022), at + Vector3(0, 0.015, z), Palette.WOOD, 0.008)
	for i in 7:
		for z: float in [-0.09, 0.09]:
			Shapes.cylinder(self, 0.008, 0.1, at + Vector3(-0.19 + i * 0.063, 0.06, z), Palette.WOOD)
	for i in 5:
		var plate := Tableware.plate(self, at + Vector3(-0.15 + i * 0.063, 0.14, 0), 0.12)
		plate.rotation.z = -1.35
	for i in 2:
		Tableware.glass(self, Vector3(-0.55 + i * 0.12, TOP + 0.065, -0.76), true)


func _build_soap() -> void:
	var at := Vector3(0.65, TOP + 0.02, -0.2)
	Shapes.rbox(self, Vector3(0.075, 0.15, 0.055), at + Vector3(-0.02, 0.08, 0), Palette.GREEN, 0.024)
	Shapes.cylinder(self, 0.015, 0.04, at + Vector3(-0.02, 0.17, 0), Palette.PAPER)
	Shapes.rbox(self, Vector3(0.05, 0.016, 0.02), at + Vector3(-0.02, 0.195, -0.012), Palette.PAPER, 0.007)
	var sponge := Vector3(0.0, TOP + 0.045, -0.2)
	Shapes.rbox(self, Vector3(0.13, 0.03, 0.08), sponge, Palette.YELLOW, 0.012)
	Shapes.rbox(self, Vector3(0.13, 0.012, 0.08), sponge + Vector3(0, 0.02, 0), Palette.GREEN.darkened(0.15), 0.005)


## A drop swells under the tap, falls, and makes a ring at the bottom.
func _process(delta: float) -> void:
	_clock = fmod(_clock + delta, DRIP_EVERY)
	var height := _spout.y - FLOOR
	var landing := sqrt(2.0 * height / FALL)
	var since := _clock - 1.2
	_drop.visible = since < landing
	_drop.scale = Vector3.ONE * clampf(_clock / 1.1, 0.05, 1.0)
	_drop.position.y = _spout.y - 0.005 - (0.5 * FALL * since * since if since > 0.0 else 0.0)
	var wave := (since - landing) / 0.8
	_ring.visible = wave > 0.0 and wave < 1.0
	if _ring.visible:
		_ring.scale = Vector3(0.4 + 2.4 * wave, 1.0 - wave, 0.4 + 2.4 * wave)
