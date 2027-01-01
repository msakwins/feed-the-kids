extends SceneTree
## Run once after tools/make_hands.gd: the wrist of each hand ends in a ball around the joint, so a hand that turns never comes out of its sleeve.
## The rest of the wrist is on the forearm (cook_arm.gd).

const JOINT := 0.05  # of the wrist, in these meshes
const ROUND := 0.044


func _initialize() -> void:
	for what in ["hand", "fist", "under", "around", "pan"]:
		for side in ["left", "right"]:
			var path := "res://assets/%s_%s.res" % [what, side]
			var from: ArrayMesh = load(path)
			if from.get_aabb().end.y < 0.1:
				continue  # done already
			var all := from.surface_get_arrays(0)
			var places: PackedVector3Array = all[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = all[Mesh.ARRAY_NORMAL]
			for i in places.size():
				var p := places[i]
				var up := (p.y - JOINT) / (0.115 - JOINT)
				if up <= 0.0:
					continue
				var turn := minf(up, 1.0) * PI / 2.0
				var flat := Vector3(p.x, 0, p.z)
				var ball := flat.normalized() * minf(flat.length(), lerpf(flat.length(), ROUND, smoothstep(0.0, 0.3, up))) * cos(turn)
				places[i] = Vector3(ball.x, JOINT + ROUND * sin(turn), ball.z)
				normals[i] = normals[i].lerp((places[i] - Vector3(0, JOINT, 0)).normalized(), smoothstep(0.0, 0.3, up)).normalized()
			all[Mesh.ARRAY_VERTEX] = places
			all[Mesh.ARRAY_NORMAL] = normals
			var to := ArrayMesh.new()
			to.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
			print(path, " ", to.get_aabb(), " ", ResourceSaver.save(to, path, ResourceSaver.FLAG_COMPRESS))
	quit()
