extends SceneTree
## Turns what tools/make_hands.mjs wrote into assets/hand_left.res and assets/hand_right.res, or into what [where to] says, as res://assets/fist:
## godot --headless --path . -s res://tools/make_hands.gd -- HANDS.json [where to]


func _init() -> void:
	var given := OS.get_cmdline_user_args()
	var hand: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(given[0]))
	var where: String = given[1] if given.size() > 1 else "res://assets/hand"
	for side: float in [-1.0, 1.0]:
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		for i in range(0, hand.points.size(), 3):
			points.append(Vector3(hand.points[i] * side, hand.points[i + 1], hand.points[i + 2]))
			normals.append(Vector3(hand.normals[i] * side, hand.normals[i + 1], hand.normals[i + 2]))
		var corners := PackedInt32Array(hand.triangles)
		if side < 0.0:
			corners.reverse()  # seen in a mirror, they would face inside
		var parts := []
		parts.resize(Mesh.ARRAY_MAX)
		parts[Mesh.ARRAY_VERTEX] = points
		parts[Mesh.ARRAY_NORMAL] = normals
		parts[Mesh.ARRAY_INDEX] = corners
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
		ResourceSaver.save(mesh, "%s_%s.res" % [where, "left" if side < 0.0 else "right"], ResourceSaver.FLAG_COMPRESS)
	quit()
