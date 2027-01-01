extends RefCounted
## Boxes for rooms and furniture: what is seen, what stops a cook, and the
## soft shadow where it stands.

const Shapes = preload("res://src/art/shapes.gd")
const Palette = preload("res://src/art/palette.gd")

const KITCHEN_FLOOR := 0.024  # the tiles lie a little above the hall's floor
const HALL_FLOOR := 0.004
const COUNTER := 0.762


## Something solid: cooks bump into it.
static func solid(parent: Node, size: Vector3, pos: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	fill(body, size, pos, color)
	parent.add_child(body)
	return body


## Gives an existing body the shape and the look of a box (a see-through colour = no look).
static func fill(body: StaticBody3D, size: Vector3, pos: Vector3, color: Color, round := false) -> void:
	body.position = pos
	if color.a > 0.0:
		look(body, size, Vector3.ZERO, color)
	shape(body, size)
	if _is_furniture(size):
		_ground_shadow(body, size, pos, round)


## A floor or a ceiling, whatever its size: flat, and without a shadow under it.
static func slab(parent: Node, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	barrier(parent, size, pos)
	var flat := BoxMesh.new()
	flat.size = size
	return Shapes.part(parent, flat, pos, color)


## Only the look of a box. Furniture gets rounded edges; floors and walls stay flat, even the piece over a door.
static func look(parent: Node, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	if _is_furniture(size) and color != Palette.HALL_WALL:
		return Shapes.rbox(parent, size, pos, color)
	var flat := BoxMesh.new()
	flat.size = size
	return Shapes.part(parent, flat, pos, color)


## Only the body of a box, around things built from many pieces.
static func barrier(parent: Node, size: Vector3, pos: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	shape(body, size)
	parent.add_child(body)
	return body


static func _is_furniture(size: Vector3) -> bool:
	return size.x < 9.0 and size.z < 9.0 and size.y < 2.5


## Makes a body as solid as a box.
static func shape(body: StaticBody3D, size: Vector3) -> void:
	var solid_part := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	solid_part.shape = box
	body.add_child(solid_part)


## Furniture on the floor, and dishes on the counter, get a soft shadow underneath.
static func _ground_shadow(body: Node3D, size: Vector3, pos: Vector3, round := false) -> void:
	var bottom := pos.y - size.y / 2.0
	if bottom < 0.06:
		var ground := KITCHEN_FLOOR if pos.z > -3.5 else HALL_FLOOR
		Shapes.shadow(body, Vector2(size.x, size.z), Vector3(0, ground - pos.y, 0), minf(0.3, 0.06 + size.y * 0.3), 0.55, round)
	elif absf(bottom - COUNTER) < 0.012:
		Shapes.shadow(body, Vector2(size.x, size.z), Vector3(0, COUNTER - pos.y, 0), 0.08, 0.5)
