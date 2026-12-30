extends Node3D
## What a machine looks like when it is out of order: its door hangs crooked over a dark hole, a knob
## pops out on its spring, and puffs of smoke rise under a sign with a wrench.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")
const Materials = preload("res://src/art/materials.gd")
const Sign = preload("res://assets/icons/to_repair.svg")

const HANGS := Vector3(-0.12, 0.05, -0.3)  # how the door is turned
const SPRING := 9  # coils
const POPPED := Vector3(0, 0.045, -0.2)
const PUFFS := 3
const RISE := 0.62
const LIFE := 2.4  # seconds
const SIGN_WIDE := 0.42
const DARK := Color(0.52, 0.47, 0.5)
const LIGHT := Color(0.8, 0.76, 0.77)

var broken := false:
	set(value):
		if value != broken:
			broken = value
			_show()

var _door: Node3D
var _door_at: Vector3
var _door_wide := 0.0
var _knob: Node3D
var _knob_at: Vector3
var _puffs: Array[Node3D] = []
var _sign: Sprite3D
var _clock := 0.0
var _hit := 0.0  # 1 just after a turn of the wrench, then back to 0


## `door`: where it is, and its size. `high` is the top of the machine.
func _init(door: Array, knob: Node3D, front: float, high: float) -> void:
	var at: Vector2 = door[0]
	var wide: Vector2 = door[1]
	_door_wide = wide.x
	_door_at = Vector3(at.x + wide.x / 2.0, at.y + wide.y / 2.0, front)
	Shapes.rbox(self, Vector3(wide.x, wide.y, 0.02), Vector3(at.x, at.y, front - 0.005), Color(0.2, 0.15, 0.2), 0.02)
	_knob = knob
	_knob_at = knob.position
	var spring := Shapes.pivot(self, _knob_at)
	var coil := TorusMesh.new()
	coil.inner_radius = 0.019
	coil.outer_radius = 0.029
	coil.rings = 20
	coil.ring_segments = 8
	for i in SPRING:
		var share := float(i) / SPRING
		Shapes.part(spring, coil, POPPED * share * Vector3(1, share, 1), Palette.STEEL).rotation.x = PI / 2.0 + 0.1
	Shapes.merge(spring)
	for i in PUFFS:
		_puffs.append(_puff())
	_sign = Sprite3D.new()
	_sign.texture = Sign
	_sign.pixel_size = SIGN_WIDE / Sign.get_width()
	_sign.position = Vector3(0.05, high + 0.48, 0)
	_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sign.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	add_child(_sign)
	visible = false


## Puts the parts of the door on one hinge, in its corner. They stay in the machine.
func hang(machine: Node3D, parts: Array) -> void:
	_door = Shapes.pivot(machine, _door_at)
	for part: Node3D in parts:
		machine.remove_child(part)
		_door.add_child(part)
		part.position -= _door_at
	set_process(false)


## The machine is taller now.
func raise(by: float) -> void:
	_sign.position.y += by


## The wrench turned once.
func hit() -> void:
	_hit = 1.0


func _puff() -> Node3D:
	var puff := Shapes.pivot(self)
	var own := Materials.of(DARK).duplicate()
	for lobe: Array in [[Vector3.ZERO, 0.1], [Vector3(0.09, -0.02, 0.02), 0.07], [Vector3(-0.085, -0.025, 0.01), 0.075], [Vector3(0.03, 0.06, 0), 0.075]]:
		Shapes.sphere(puff, lobe[1], lobe[1] * 2.0, lobe[0], DARK).material_override = own
	puff.set_meta("paint", own)
	return puff


func _show() -> void:
	visible = broken
	set_process(broken)
	_clock = 0.0
	_hit = 0.0
	if not broken:
		_door.transform = Transform3D(Basis.IDENTITY, _door_at)
		_knob.position = _knob_at
	else:
		_process(0.0)


func _process(delta: float) -> void:
	_clock += delta
	_hit = move_toward(_hit, 0.0, delta * 3.0)
	var shake := sin(_clock * 45.0) * _hit
	_door.position = _door_at + Vector3(0, 0, -0.05)
	_door.rotation = HANGS + Vector3(0, 0, 0.012 * sin(_clock * 2.1) + 0.06 * shake)
	_knob.position = _knob_at + POPPED + Vector3(0, 0.008 * sin(_clock * 5.0) + 0.02 * shake, 0)
	_sign.scale = Vector3.ONE * minf(1.0, _clock * 5.0) * (1.0 + 0.12 * _hit)
	for i in PUFFS:
		var age := fposmod(_clock / LIFE + float(i) / PUFFS, 1.0)
		var puff := _puffs[i]
		puff.position = _door_at + Vector3(-_door_wide * 0.8 + 0.05 * sin(age * 5.0 + i), 0.04 + age * RISE, -0.1)
		puff.scale = Vector3.ONE * maxf(0.001, sin(PI * pow(age, 0.7)))
		puff.get_meta("paint").albedo_color = DARK.lerp(LIGHT, age)
