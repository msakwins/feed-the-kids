extends RefCounted
## The witch hat of the secret room, made for the head of a cook (cook_head.gd): its middle is
## the middle of the head.

const Shapes = preload("res://src/art/shapes.gd")

const FELT := Color(0.3, 0.2, 0.36)
const GOLD := Color(0.93, 0.72, 0.32)


static func build(parent: Node3D) -> void:
	var line := PackedVector2Array([Vector2(0, 1.12), Vector2(0.02, 1.11), Vector2(0.045, 1.05), Vector2(0.085, 0.92), Vector2(0.115, 0.84), Vector2(0.125, 0.79), Vector2(0.165, 0.68), Vector2(0.2, 0.6),
		Vector2(0.215, 0.55), Vector2(0.27, 0.42), Vector2(0.315, 0.31), Vector2(0.35, 0.2), Vector2(0.375, 0.13), Vector2(0.42, 0.105), Vector2(0.52, 0.095), Vector2(0.62, 0.11), Vector2(0.66, 0.13),
		Vector2(0.668, 0.12), Vector2(0.66, 0.105), Vector2(0.6, 0.085), Vector2(0.48, 0.072), Vector2(0.36, 0.08), Vector2(0.3, 0.09)])
	Shapes.part(parent, _bent(Shapes.lathe(line, 56)), Vector3.ZERO, FELT, "fabric")
	var band := PackedVector2Array([Vector2(0.348, 0.225), Vector2(0.362, 0.222), Vector2(0.388, 0.14), Vector2(0.392, 0.115), Vector2(0.37, 0.112)])
	Shapes.part(parent, Shapes.lathe(band, 56), Vector3.ZERO, GOLD.darkened(0.12), "fabric")
	var buckle := Shapes.pivot(parent, Vector3(0, 0.168, 0.378))
	buckle.rotation.x = -0.22
	for part: Array in [[Vector3(0.13, 0.02, 0.02), Vector3(0, 0.05, 0)], [Vector3(0.13, 0.02, 0.02), Vector3(0, -0.05, 0)], [Vector3(0.02, 0.12, 0.02), Vector3(-0.055, 0, 0)], [Vector3(0.02, 0.12, 0.02), Vector3(0.055, 0, 0)]]:
		Shapes.rbox(buckle, part[0], part[1], GOLD.lightened(0.2), 0.008)


## The tip falls to one side, and the brim waves.
static func _bent(mesh: ArrayMesh) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		var p := points[i]
		var up := maxf(0.0, p.y - 0.45)
		var out := smoothstep(0.42, 0.66, Vector2(p.x, p.z).length())
		p.x += up * up * 0.75
		p.z -= up * up * 0.35
		p.y -= up * up * 0.42
		p.y += out * 0.035 * sin(3.0 * atan2(p.z, p.x) + 0.6)
		points[i] = p
	arrays[Mesh.ARRAY_VERTEX] = points
	var rough := ArrayMesh.new()
	rough.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var st := SurfaceTool.new()
	st.create_from(rough, 0)
	st.generate_normals()
	return st.commit()
