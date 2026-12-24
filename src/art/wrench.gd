extends RefCounted
## The wrench: one piece of steel, open at one end, a ring at the other, with a red strip.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")

const STEEL := Color(0.5, 0.57, 0.66)
const HEAD := Vector2(0, 0.15)
const LEAN := 0.26  # radians: how the jaw is turned


## Upright, held by its middle.
static func build(parent: Node3D) -> void:
	var jaw := _round(HEAD, 0.075)
	var gap: PackedVector2Array = Geometry2D.merge_polygons(_box(HEAD + Vector2(0, 0.06).rotated(LEAN), Vector2(0.06, 0.1275), LEAN), _round(HEAD, 0.03))[0]
	jaw = Geometry2D.clip_polygons(jaw, gap)[0]
	var body: PackedVector2Array = Geometry2D.merge_polygons(jaw, _box(Vector2(0, -0.02), Vector2(0.05, 0.26)))[0]
	Shapes.part(parent, Shapes.slab("wrench", body, 0.036, 0.011), Vector3.ZERO, STEEL, "smooth")
	var ring := PackedVector2Array([Vector2(0.03, 0.008), Vector2(0.036, 0.02), Vector2(0.05, 0.022), Vector2(0.058, 0.014), Vector2(0.06, 0), Vector2(0.058, -0.014), Vector2(0.05, -0.022), Vector2(0.036, -0.02), Vector2(0.03, -0.008), Vector2(0.03, 0.008)])
	Shapes.part(parent, Shapes.lathe(ring), Vector3(0, -0.195, 0), STEEL, "smooth").rotation.x = PI / 2.0
	Shapes.part(parent, Shapes.slab("wrench_strip", _box(Vector2(0, -0.03), Vector2(0.026, 0.16)), 0.042, 0.004), Vector3.ZERO, Palette.RED, "smooth")


static func _round(middle: Vector2, radius: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 48:
		out.append(middle + Vector2.from_angle(i * TAU / 48.0) * radius)
	return out


static func _box(middle: Vector2, size: Vector2, turn := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		out.append(middle + (corner * size).rotated(turn))
	return out
