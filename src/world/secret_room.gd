extends Node3D
## The starry room behind the painting of the dining hall. A trolley goes through the wall there, with
## who pushes it and who is on it; from inside, anyone can walk out. Anyone can wear a hat from the chair.
## Built along x, from the way in to the round window. It is behind the right wall of the hall.


const Shapes = preload("res://src/art/shapes.gd")
const Config = preload("res://src/game/config.gd")
const Palette = preload("res://src/art/palette.gd")
const Materials = preload("res://src/art/materials.gd")
const Blocks = preload("res://src/world/blocks.gd")
const WitchHat = preload("res://src/art/witch_hat.gd")
const Lighting = preload("res://src/world/lighting.gd")

const LEFT := 0.0  # the way in
const RIGHT := 3.6
const FRONT := -1.75
const BACK := 1.75
const HIGH := 3.0
const WOOD := Color(0.5, 0.33, 0.24)
const FELT := WitchHat.FELT
const GOLD := WitchHat.GOLD
const WALL := Color(0.25, 0.27, 0.45)
const FLOOR := Color(0.42, 0.38, 0.45)
const AT_Z := [-6.5, -5.1]  # its middle, in the canteen: in the first two schools, then in the big one…
const PAINTING_Z := [-7.35, -5.1]  # …and the painting it is behind. There is no table in front
const WAY_IN := 1.6  # as wide as a trolley and who holds it
const CHAIR := Vector3(2.7, 0, 0)

static var _place := Vector3(INF, 0, 0)  # where its way in is

var _floating: Array[Node3D] = []
var _gate: StaticBody3D
var _time := 0.0


## Is this place in it?
static func holds(at: Vector3) -> bool:
	return at.x > _place.x - 0.05 and absf(at.z - _place.z) < BACK


## `right`: x of the wall it is behind. `school`: a number in Config.SCHOOLS.
func place(right: float, school: int, hats: Node3D) -> void:
	var size := 1 if Config.is_big(school) else 0
	position = Vector3(right + 0.31, 0, AT_Z[size])
	_gate.position.z = PAINTING_Z[size] - AT_Z[size]
	_place = position
	if hats != null:
		hats.position = position + CHAIR + Vector3(0, hats.size.y / 2.0, 0)
		hats.refresh()


func _ready() -> void:
	var middle := Vector3((LEFT + RIGHT) / 2.0, 0, (FRONT + BACK) / 2.0)
	var wide := RIGHT - LEFT
	var deep := BACK - FRONT
	var wall := WALL
	_flat(Vector3(wide, 0.02, deep), Vector3(middle.x, 0.0, middle.z), FLOOR.darkened(0.35))
	for i in 9:
		var x := LEFT + (i + 0.5) * wide / 9.0
		Shapes.rbox(self, Vector3(wide / 9.0 - 0.012, 0.03, deep), Vector3(x, 0.012, middle.z), FLOOR.lightened(0.05 * (i % 3)), 0.008, "wood")
	_flat(Vector3(wide, 0.1, deep), Vector3(middle.x, HIGH + 0.04, middle.z), wall.darkened(0.3))  # just under the ceiling of the hall
	_flat(Vector3(0.1, HIGH, deep), Vector3(RIGHT + 0.05, HIGH / 2.0, middle.z), wall, "plaster")
	_flat(Vector3(0.1, HIGH, deep), Vector3(LEFT - 0.05, HIGH / 2.0, middle.z), wall, "plaster")
	_flat(Vector3(wide, HIGH, 0.1), Vector3(middle.x, HIGH / 2.0, BACK + 0.05), wall, "plaster")
	_flat(Vector3(wide, HIGH, 0.1), Vector3(middle.x, HIGH / 2.0, FRONT - 0.05), wall, "plaster")
	for z: float in [FRONT + 0.03, BACK - 0.03]:
		Shapes.rbox(self, Vector3(wide, 0.16, 0.05), Vector3(middle.x, 0.1, z), WOOD, 0.012, "wood")
	Shapes.rbox(self, Vector3(0.05, 0.16, deep), Vector3(RIGHT - 0.03, 0.1, middle.z), WOOD, 0.012, "wood")
	for x: float in [LEFT + 0.6, middle.x, RIGHT - 0.6]:
		Shapes.rbox(self, Vector3(0.16, 0.18, deep), Vector3(x, HIGH - 0.09, middle.z), WOOD, 0.03, "wood")
	_stars()
	_make_solid()
	_window(Vector3(RIGHT - 0.02, 1.85, 0))
	_rug(Vector3(1.90, 0.03, 0.00))
	_chair(Vector3(2.70, 0, 0.00))
	_trunk(Vector3(2.90, 0, -1.30))
	_broom(Vector3(2.22, 0, -1.57))
	_perch(Vector3(3.05, 0, 1.30))
	_books(Vector3(3.02, 0.6, -1.30))
	for at: Vector3 in [Vector3(1.50, 2.15, -0.85), Vector3(2.00, 2.4, 0.95), Vector3(2.80, 2.25, -0.50), Vector3(3.10, 2.0, 0.55), Vector3(1.10, 2.3, 0.55), Vector3(2.30, 2.05, -1.35)]:
		_candle(at)
	Lighting.lamp(self, Vector3(2.00, 2.1, -0.05), 0.55, 3.4, Color(1.0, 0.8, 0.55))


## Cooks and trolleys stay in; the way in is a wall of its own, which players and trolleys may ignore.
func _make_solid() -> void:
	Blocks.barrier(self, Vector3(RIGHT, 0.2, BACK - FRONT), Vector3(RIGHT / 2.0, -0.1, 0))
	Blocks.barrier(self, Vector3(0.2, HIGH, BACK - FRONT), Vector3(RIGHT + 0.1, HIGH / 2.0, 0))
	for side: float in [-1.0, 1.0]:
		Blocks.barrier(self, Vector3(RIGHT + 0.4, HIGH, 0.2), Vector3(RIGHT / 2.0, HIGH / 2.0, side * (BACK + 0.1)))
	Blocks.barrier(self, Vector3(0.95, 0.6, 0.5), Vector3(2.9, 0.3, -1.3))
	_gate = StaticBody3D.new()
	_gate.position = Vector3(-0.16, 1.5, 0)
	Blocks.shape(_gate, Vector3(0.3, 3, WAY_IN))
	_gate.add_to_group("secret_way")
	add_child(_gate)


func _process(delta: float) -> void:
	_time += delta
	for i in _floating.size():
		_floating[i].position.y = _floating[i].get_meta("y") + 0.05 * sin(_time * 1.1 + i * 1.7)


func _flat(size: Vector3, at: Vector3, color: Color, surface := "") -> void:
	var box := BoxMesh.new()
	box.size = size
	Shapes.part(self, box, at, color, surface).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _stars() -> void:
	for i in 60:
		var on_back := i % 5 < 2
		var a := fposmod(i * 0.754877, 1.0)
		var y := 1.0 + 1.75 * fposmod(i * 0.569840 + 0.2, 1.0)
		var at := Vector3(RIGHT - 0.004, y, lerpf(FRONT + 0.2, BACK - 0.2, a)) if on_back else Vector3(lerpf(LEFT + 0.2, RIGHT - 0.2, a), y, (FRONT + 0.004) if i % 2 == 0 else (BACK - 0.004))
		var star := Shapes.part(self, Shapes.slab("star", _star(5, 0.5), 0.1, 0.02), at, GOLD)
		star.scale = Vector3.ONE * (0.05 + 0.04 * (i % 3))
		star.rotation = Vector3(0, PI / 2.0 if on_back else 0.0, 0)
		star.rotate_object_local(Vector3.BACK, i * 0.7)


func _star(points: int, inner: float) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i in points * 2:
		var a := i * PI / points + PI / 2.0
		line.append(Vector2(cos(a), sin(a)) * (0.5 if i % 2 == 0 else 0.5 * inner))
	return line


## Round, with the moon outside.
func _window(at: Vector3) -> void:
	var w := Shapes.pivot(self, at)
	w.rotation.z = PI / 2.0
	var night := Shapes.cylinder(w, 0.52, 0.02, Vector3.ZERO, Color.WHITE)
	night.material_override = Materials.glowing(Color(0.2, 0.27, 0.5), Color(0.13, 0.18, 0.38), 0.6)
	var moon := Shapes.cylinder(w, 0.15, 0.03, Vector3(0.12, 0.0, 0.14), Color.WHITE)
	moon.material_override = Materials.glowing(Color(1.0, 0.95, 0.75), Color(0.9, 0.82, 0.55), 0.7)
	Shapes.ring(w, 0.5, 0.62, Vector3(0, 0.02, 0), WOOD, "wood")
	Shapes.rbox(w, Vector3(1.04, 0.035, 0.04), Vector3(0, 0.03, 0), WOOD, 0.01, "wood")
	Shapes.rbox(w, Vector3(0.04, 0.035, 1.04), Vector3(0, 0.03, 0), WOOD, 0.01, "wood")


func _rug(at: Vector3) -> void:
	for ring: Array in [[0.98, FELT], [0.86, GOLD], [0.79, FELT.lightened(0.12)], [0.36, GOLD], [0.3, FELT]]:
		at.y += 0.003
		Shapes.cylinder(self, ring[0], 0.006, at, ring[1], "fabric")


func _chair(at: Vector3) -> void:
	var c := Shapes.pivot(self, at)
	c.rotation.y = -PI / 2.0
	Shapes.shadow(c, Vector2(0.5, 0.5), Vector3(0, 0.05, 0), 0.25, 0.6)
	for x: float in [-0.2, 0.2]:
		_turned(c, Vector3(x, 0, 0.2), 0.46)
		_turned(c, Vector3(x, 0, -0.2), 1.12)
		Shapes.sphere(c, 0.036, 0.072, Vector3(x, 1.15, -0.2), WOOD)
	Shapes.rbox(c, Vector3(0.5, 0.05, 0.5), Vector3(0, 0.47, 0), WOOD, 0.022, "wood")
	Shapes.rbox(c, Vector3(0.42, 0.06, 0.42), Vector3(0, 0.51, 0), Color(0.62, 0.25, 0.28), 0.03, "fabric")
	for y: float in [0.72, 0.88, 1.04]:
		Shapes.rbox(c, Vector3(0.36, 0.075, 0.025), Vector3(0, y, -0.2), WOOD.lightened(0.06), 0.012, "wood")
	var on_it := Shapes.pivot(c, Vector3(0, 0.47, 0.0))
	on_it.scale = Vector3.ONE * 0.8
	on_it.rotation = Vector3(0, 0.5, 0)
	WitchHat.build(on_it)


func _turned(parent: Node3D, at: Vector3, high: float) -> void:
	var line := PackedVector2Array([Vector2(0, high), Vector2(0.024, high), Vector2(0.024, high * 0.8), Vector2(0.032, high * 0.74), Vector2(0.02, high * 0.66), Vector2(0.027, high * 0.4), Vector2(0.02, high * 0.2), Vector2(0.03, high * 0.12), Vector2(0.022, 0), Vector2(0, 0)])
	Shapes.part(parent, Shapes.lathe(line, 20), at, WOOD, "wood")


func _trunk(at: Vector3) -> void:
	var t := Shapes.pivot(self, at)
	Shapes.shadow(t, Vector2(0.95, 0.5), Vector3(0, 0.05, 0), 0.25, 0.6)
	var skin := Color(0.46, 0.27, 0.22)
	Shapes.rbox(t, Vector3(0.95, 0.36, 0.5), Vector3(0, 0.21, 0), skin, 0.03, "fabric")
	Shapes.rbox(t, Vector3(0.97, 0.18, 0.52), Vector3(0, 0.48, 0), skin.lightened(0.07), 0.07, "fabric")
	for x: float in [-0.3, 0.3]:
		Shapes.rbox(t, Vector3(0.07, 0.6, 0.54), Vector3(x, 0.3, 0), WOOD.darkened(0.2), 0.03, "wood")
		Shapes.rbox(t, Vector3(0.06, 0.09, 0.02), Vector3(x, 0.38, 0.275), GOLD, 0.01)
	Shapes.rbox(t, Vector3(0.12, 0.14, 0.03), Vector3(0, 0.38, 0.262), GOLD, 0.015)
	Shapes.cylinder(t, 0.014, 0.012, Vector3(0, 0.375, 0.28), Palette.DARK).rotation.x = PI / 2.0
	for x: float in [-0.44, 0.44]:
		for y: float in [0.06, 0.54]:
			Shapes.sphere(t, 0.04, 0.08, Vector3(x, y, 0.23), GOLD)


func _broom(at: Vector3) -> void:
	var b := Shapes.pivot(self, at)
	b.rotation.z = -0.2
	Shapes.cylinder(b, 0.018, 1.25, Vector3(0, 0.98, 0), WOOD.lightened(0.15), "wood")
	for i in 60:  # twigs
		var a := i * 2.4
		var r := sqrt(i / 60.0)
		var twig := Shapes.cylinder(b, 0.006, 0.44, Vector3(cos(a) * r * 0.075, 0.24, sin(a) * r * 0.06), Color(0.7, 0.5, 0.28).darkened(0.12 * (i % 3)))
		twig.rotation = Vector3(sin(a) * r * 0.24, 0, -cos(a) * r * 0.24)
	for y: float in [0.38, 0.43]:
		Shapes.ring(b, 0.03, 0.062, Vector3(0, y, 0), GOLD)


## An owl, asleep.
func _perch(at: Vector3) -> void:
	var p := Shapes.pivot(self, at)
	p.rotation.y = 0.75
	Shapes.shadow(p, Vector2(0.36, 0.36), Vector3(0, 0.05, 0), 0.2, 0.5, true)
	Shapes.part(p, Shapes.lathe(PackedVector2Array([Vector2(0, 0.08), Vector2(0.05, 0.075), Vector2(0.15, 0.05), Vector2(0.18, 0.03), Vector2(0.18, 0), Vector2(0, 0)]), 32), Vector3.ZERO, WOOD, "wood")
	Shapes.cylinder(p, 0.022, 1.0, Vector3(0, 0.55, 0), WOOD, "wood")
	Shapes.cylinder(p, 0.022, 0.5, Vector3(0, 1.05, 0), WOOD, "wood").rotation.z = PI / 2.0
	var owl := Shapes.pivot(p, Vector3(0, 1.07, 0))
	var brown := Color(0.68, 0.5, 0.36)
	var light := Color(0.95, 0.87, 0.74)
	var body := PackedVector2Array([Vector2(0, 0.44), Vector2(0.09, 0.43), Vector2(0.15, 0.38), Vector2(0.168, 0.3), Vector2(0.17, 0.2), Vector2(0.155, 0.1), Vector2(0.11, 0.03), Vector2(0.05, 0.0), Vector2(0, 0)])
	Shapes.part(owl, Shapes.lathe(body, 40), Vector3.ZERO, brown, "fabric").scale.z = 0.88
	Shapes.sphere(owl, 0.5, 1.0, Vector3(0, 0.14, -0.07), light, "fabric").scale = Vector3(0.23, 0.25, 0.19)
	for x: float in [-1.0, 1.0]:
		Shapes.sphere(owl, 0.5, 1.0, Vector3(x * 0.068, 0.31, -0.115), light).scale = Vector3(0.145, 0.15, 0.08)
		var lid := Shapes.ring(owl, 0.026, 0.034, Vector3(x * 0.066, 0.312, -0.152), Palette.INK)  # a closed eye
		lid.rotation = Vector3(PI / 2.0, 0, 0)
		lid.scale = Vector3(1, 1, 0.45)
		var wing := Shapes.sphere(owl, 0.5, 1.0, Vector3(x * 0.155, 0.18, 0.015), brown.darkened(0.16), "fabric")
		wing.scale = Vector3(0.07, 0.27, 0.2)
		wing.rotation.z = x * 0.12
		var ear := Shapes.part(owl, Shapes.lathe(PackedVector2Array([Vector2(0, 0.1), Vector2(0.018, 0.075), Vector2(0.04, 0)]), 16), Vector3(x * 0.1, 0.4, -0.02), brown.darkened(0.1), "fabric")
		ear.rotation.z = -x * 0.35
		Shapes.sphere(owl, 0.03, 0.05, Vector3(x * 0.05, 0.0, -0.05), GOLD)
	var beak := Shapes.part(owl, Shapes.lathe(PackedVector2Array([Vector2(0, 0.05), Vector2(0.014, 0.03), Vector2(0.022, 0)]), 16), Vector3(0, 0.29, -0.14), GOLD)
	beak.rotation.x = PI + 0.5


func _books(at: Vector3) -> void:
	for i in 3:
		var book := Shapes.pivot(self, at + Vector3(0.02 * i, i * 0.065, 0))
		book.rotation.y = [0.2, -0.25, 0.4][i]
		var size := Vector3(0.34 - 0.03 * i, 0.06, 0.25 - 0.02 * i)
		Shapes.rbox(book, size - Vector3(0.02, 0.018, 0.012), Vector3(0.0, 0, 0.004), Palette.PAPER, 0.006)
		var cover: Color = [Color(0.3, 0.45, 0.42), Color(0.62, 0.25, 0.28), FELT.lightened(0.1)][i]
		for y: float in [-1.0, 1.0]:
			Shapes.rbox(book, Vector3(size.x, 0.01, size.z), Vector3(0, y * size.y / 2.0, 0), cover, 0.004, "fabric")
		Shapes.rbox(book, Vector3(size.x, size.y + 0.01, 0.018), Vector3(0, 0, -size.z / 2.0), cover, 0.008, "fabric")


## They float.
func _candle(at: Vector3) -> void:
	var c := Shapes.pivot(self, at)
	c.set_meta("y", at.y)
	_floating.append(c)
	var wax := Color(0.98, 0.93, 0.8)
	Shapes.part(c, Shapes.lathe(PackedVector2Array([Vector2(0, 0.1), Vector2(0.022, 0.1), Vector2(0.034, 0.112), Vector2(0.04, 0.1), Vector2(0.04, -0.1), Vector2(0.034, -0.108), Vector2(0, -0.108)]), 24), Vector3.ZERO, wax)
	for i in 3:
		Shapes.sphere(c, 0.011, 0.06 + 0.02 * i, Vector3(cos(i * 2.3) * 0.038, 0.075 - 0.01 * i, sin(i * 2.3) * 0.038), wax)
	Shapes.cylinder(c, 0.004, 0.03, Vector3(0, 0.115, 0), Palette.DARK)
	var flame := Shapes.part(c, Shapes.lathe(PackedVector2Array([Vector2(0, 0.09), Vector2(0.008, 0.066), Vector2(0.02, 0.035), Vector2(0.022, 0.02), Vector2(0.014, 0.004), Vector2(0, 0)]), 20), Vector3(0, 0.122, 0), Color.WHITE)
	flame.material_override = Materials.glowing(Color(1.0, 0.8, 0.35), Color(1.0, 0.62, 0.2), 1.5)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
