extends RefCounted
## Makes the baked shapes lighter to draw. Shadows come from simpler shapes, too close to the real ones
## for anyone to see; and what is seen gets versions for when it is far, which Godot picks by itself.

const SHADOW_ERROR := 0.002  # metres a shadow's shape can be off
const WORTH_IT := 200  # triangles: less is not worth simplifying
const SAME_COLOR := 0.12  # points painted with colours further apart than this can't be merged
const MERGE_ANGLE := 60.0
const SPLIT_ANGLE := 25.0


## `it`: [what is seen, its shadow or null, …], see settle.gd.
static func lighten(it: Array) -> void:
	it[0] = _with_far_versions(it[0])
	if it[1] != null:
		it[1] = _simpler(it[1], SHADOW_ERROR)


static func _with_far_versions(mesh: ArrayMesh) -> ArrayMesh:
	var out := ImporterMesh.new()
	var all := range(mesh.get_surface_count()).map(func(i): return mesh.surface_get_arrays(i))
	if not all.any(_can_be_simpler):
		return mesh
	for arrays: Array in all:
		out.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], _far_versions(arrays) if _can_be_simpler(arrays) else {})
	return out.get_mesh()


static func _far_versions(arrays: Array) -> Dictionary:
	var one := _importer(arrays)
	var out := {}
	for i in one.get_surface_lod_count(0):
		out[one.get_surface_lod_size(0, i)] = one.get_surface_lod_indices(0, i)
	return out


static func _simpler(mesh: ArrayMesh, error: float) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	if not _can_be_simpler(arrays):
		return mesh
	var one := _importer(arrays)
	for i in range(one.get_surface_lod_count(0) - 1, -1, -1):
		if one.get_surface_lod_size(0, i) <= error:
			arrays = _only_used(arrays[Mesh.ARRAY_VERTEX], one.get_surface_lod_indices(0, i))
			break
	var out := ImporterMesh.new()
	out.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], _far_versions(arrays))
	return out.get_mesh()


static func _importer(arrays: Array) -> ImporterMesh:
	var one := ImporterMesh.new()
	one.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	one.generate_lods(MERGE_ANGLE, SPLIT_ANGLE, [])
	return one


## Without the points no triangle has any more.
static func _only_used(points: PackedVector3Array, indices: PackedInt32Array) -> Array:
	var places := {}
	var kept := PackedVector3Array()
	var to := PackedInt32Array()
	for i in indices:
		if not places.has(i):
			places[i] = kept.size()
			kept.append(points[i])
		to.append(places[i])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = kept
	out[Mesh.ARRAY_INDEX] = to
	return out


static func _can_be_simpler(arrays: Array) -> bool:
	if arrays[Mesh.ARRAY_INDEX] == null or arrays[Mesh.ARRAY_INDEX].size() < WORTH_IT * 3:
		return false
	if arrays[Mesh.ARRAY_COLOR] == null:
		return true
	var low := Vector3.ONE
	var high := Vector3.ZERO
	for color: Color in arrays[Mesh.ARRAY_COLOR]:
		var c := Vector3(color.r, color.g, color.b)
		low = low.min(c)
		high = high.max(c)
	return (high - low).length() <= SAME_COLOR
