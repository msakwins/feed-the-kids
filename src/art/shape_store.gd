extends RefCounted
## Packs many meshes into a small file. What is alike in them (the points, their colours, the triangles, the far versions)
## is put side by side before it is compressed: that takes four times less room than one mesh after the other.

const STREAMS := ["vertex_data", "attribute_data", "index_data", "lods"]
const BLOCK := 2 * 1024 * 1024  # bytes unpacked at once: more makes a smaller file, but opening one takes longer
const OPEN := 16  # blocks that stay unpacked: what is used together was saved together

var _blocks: Array
var _first: Array[int] = []  # the first mesh of each block
var _open := {}  # block -> its streams, the last used at the end


## `blocks`: see `pack`.
func _init(blocks: Array) -> void:
	_blocks = blocks
	var n := 0
	for block: Dictionary in blocks:
		_first.append(n)
		n += block.meshes.size()


## Only those made of points, without a material.
static func can_pack(mesh: Mesh) -> bool:
	if not mesh is ArrayMesh or mesh.get_blend_shape_count() > 0:
		return false
	return range(mesh.get_surface_count()).all(func(i): return mesh.surface_get_material(i) == null)


## Returns blocks: {"meshes": the surfaces of each, without their data, "starts": where its data starts, "streams": the data}.
static func pack(meshes: Array) -> Array:
	var blocks := []
	var about := []
	var starts := []
	var streams := _no_streams()
	for mesh: ArrayMesh in meshes:
		starts.append(streams.map(func(stream): return stream.size()))
		var surfaces := []
		for whole: Dictionary in mesh.get("_surfaces"):
			var surface := whole.duplicate()
			var parts := {}
			for i in 3:
				if surface.has(STREAMS[i]):
					streams[i].append_array(surface[STREAMS[i]])
					parts[STREAMS[i]] = surface[STREAMS[i]].size()
					surface.erase(STREAMS[i])
			if surface.has("lods"):  # how far, its triangles, how far…
				parts.lods = surface.lods.map(func(lod): return lod.size() if lod is PackedByteArray else lod)
				for lod in surface.lods:
					if lod is PackedByteArray:
						streams[3].append_array(lod)
				surface.erase("lods")
			surfaces.append([surface, parts])
		about.append(surfaces)
		if _sum(streams.map(func(stream): return stream.size())) > BLOCK:
			blocks.append(_block(about, starts, streams))
			about = []
			starts = []
			streams = _no_streams()
	if not about.is_empty():
		blocks.append(_block(about, starts, streams))
	return blocks


## The mesh number `n` of those that were packed. Made anew each time: the graphics card only gets what is asked for.
func mesh(n: int) -> ArrayMesh:
	var b := _first.bsearch(n, false) - 1
	var block: Dictionary = _blocks[b]
	var streams := _streams_of(b)
	var at: Array = block.starts[n - _first[b]].duplicate()
	var whole := []
	for it: Array in block.meshes[n - _first[b]]:
		var surface: Dictionary = it[0].duplicate()
		for i in 3:
			if it[1].has(STREAMS[i]):
				surface[STREAMS[i]] = _next(streams, at, i, it[1][STREAMS[i]])
		if it[1].has("lods"):
			surface.lods = it[1].lods.map(func(lod): return _next(streams, at, 3, lod) if lod is int else lod)
		whole.append(surface)
	var out := ArrayMesh.new()
	out.set("_surfaces", whole)
	return out


func _streams_of(b: int) -> Array:
	var streams: Array = _open[b] if _open.has(b) else _unpacked(_blocks[b])
	_open.erase(b)
	_open[b] = streams
	if _open.size() > OPEN:
		_open.erase(_open.keys()[0])
	return streams


static func _unpacked(block: Dictionary) -> Array:
	return block.streams.map(func(stream): return stream[1].decompress(stream[0], FileAccess.COMPRESSION_ZSTD) if stream[0] > 0 else PackedByteArray())


static func _sum(sizes: Array) -> int:
	return sizes.reduce(func(sum, size): return sum + size, 0)


static func _no_streams() -> Array:
	return STREAMS.map(func(_name): return PackedByteArray())


static func _block(about: Array, starts: Array, streams: Array) -> Dictionary:
	return {"meshes": about, "starts": starts, "streams": streams.map(func(stream): return [stream.size(), stream.compress(FileAccess.COMPRESSION_ZSTD) if not stream.is_empty() else stream])}


static func _next(streams: Array, at: Array, i: int, size: int) -> PackedByteArray:
	at[i] += size
	return streams[i].slice(at[i] - size, at[i])
