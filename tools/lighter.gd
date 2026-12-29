extends RefCounted
## Makes the baked shapes lighter to draw. Shadows come from simpler shapes, too close to the real ones
## for anyone to see; and what is seen gets versions for when it is far, which Godot picks by itself.

const SHADOW_ERROR := 0.002  # metres a shadow's shape can be off
const SEEN_ERROR := 0.00035  # the same for what is seen, when it is made of very many triangles…
const MANY := 20000  # …more than this
const WORTH_IT := 200  # triangles: less is not worth simplifying
const RELIEF := 0.05  # metres black and white are apart: what is painted counts as much as what is carved
const MERGE_ANGLE := 60.0
const SPLIT_ANGLE := 25.0


## `it`: [what is seen, its shadow or null, …], see settle.gd.
static func lighten(it: Array) -> void:
	it[0] = with_far_versions(it[0])
	if it[1] != null:
		it[1] = _simpler(it[1], SHADOW_ERROR)


## For a shape shown by itself too.
static func with_far_versions(mesh: ArrayMesh) -> ArrayMesh:
	var out := ImporterMesh.new()
	var all := range(mesh.get_surface_count()).map(func(i): return mesh.surface_get_arrays(i))
	if not all.any(_can_be_simpler):
		return mesh
	for arrays: Array in all.map(_without_excess):
		out.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], _far_versions(arrays) if _can_be_simpler(arrays) else {})
	return out.get_mesh()


## A big dish has hundreds of thousands of triangles, most of them smaller than anyone can see.
static func _without_excess(arrays: Array) -> Array:
	if arrays[Mesh.ARRAY_INDEX] == null or arrays[Mesh.ARRAY_INDEX].size() < MANY * 3:
		return arrays
	var one := _importer(arrays)
	for i in range(one.get_surface_lod_count(0) - 1, -1, -1):
		if one.get_surface_lod_size(0, i) <= SEEN_ERROR:
			return _only_these(arrays, one.get_surface_lod_indices(0, i))
	return arrays


## The same shape with other triangles, without the points none of them has.
static func _only_these(arrays: Array, indices: PackedInt32Array) -> Array:
	var places := {}
	var to := PackedInt32Array()
	for i in indices:
		to.append(places.get_or_add(i, places.size()))
	var many: int = arrays[Mesh.ARRAY_VERTEX].size()
	var out := arrays.duplicate()
	for k in Mesh.ARRAY_INDEX:
		if arrays[k] == null:
			continue
		var each: int = arrays[k].size() / many  # numbers for one point
		var kept = arrays[k].duplicate()
		kept.resize(places.size() * each)
		var n := 0
		for i: int in places:
			for part in each:
				kept[n + part] = arrays[k][i * each + part]
			n += each
		out[k] = kept
	out[Mesh.ARRAY_INDEX] = to
	return out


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
	one.add_surface(Mesh.PRIMITIVE_TRIANGLES, _in_relief(arrays))
	one.generate_lods(MERGE_ANGLE, SPLIT_ANGLE, [])
	return one


## With its light points raised and its dark ones sunk, each piece around its own average: so what is
## painted on something flat is not simplified away. Only used to choose which points stay.
static func _in_relief(arrays: Array) -> Array:
	if arrays[Mesh.ARRAY_COLOR] == null or arrays[Mesh.ARRAY_NORMAL] == null:
		return arrays
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var first := {}  # place -> the first point there
	var same := PackedInt32Array()  # point -> that one
	same.resize(points.size())
	var out := PackedVector3Array()  # which way each place is raised
	out.resize(points.size())
	for i in points.size():
		var at: int = first.get_or_add(points[i], i)
		same[i] = at
		out[at] += normals[i]
	var up := same.duplicate()  # towards the point that stands for the whole piece
	for i in range(0, indices.size(), 3):
		var a := _top(up, indices[i])
		for k in [indices[i + 1], indices[i + 2]]:
			up[_top(up, k)] = a
	var light := PackedFloat32Array()
	light.resize(points.size())
	var how_many := PackedInt32Array()
	how_many.resize(points.size())
	for i in points.size():
		var piece := _top(up, i)
		light[piece] += colors[i].r + colors[i].g + colors[i].b
		how_many[piece] += 1
	var raised := points.duplicate()
	for i in points.size():
		var piece := _top(up, i)
		var c := colors[same[i]]
		raised[i] += out[same[i]].normalized() * (c.r + c.g + c.b - light[piece] / how_many[piece]) / 3.0 * RELIEF
	var all := arrays.duplicate()
	all[Mesh.ARRAY_VERTEX] = raised
	return all


static func _top(up: PackedInt32Array, i: int) -> int:
	while up[i] != i:
		i = up[i]
	return i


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
	return arrays[Mesh.ARRAY_INDEX] != null and arrays[Mesh.ARRAY_INDEX].size() >= WORTH_IT * 3
