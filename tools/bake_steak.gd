extends SceneTree
## Makes the steaks: rough minced beef, raw and grilled. Saves their shapes and
## their pictures in res://assets/steaks.res, shown by src/art/steak.gd.
## godot --headless --path . -s res://tools/bake_steak.gd

const OUT := "res://assets/steaks.res"
const SEEDS := [3, 6]  # one steak for each
const SIZE := Vector2i(512, 256)  # of the pictures: around the steak, and from its bottom to its top
const ROUND := 72  # the same for the points of the shape
const RINGS := 40
const THICK := 0.3  # half of it, for a radius of 1
const SQUARE := 3.2  # how upright the edge is
const LINES := [-0.56, -0.19, 0.19, 0.56]  # grill marks

const RAW_DEEP := Color(0.66, 0.31, 0.31)
const RAW := Color(0.76, 0.43, 0.41)
const FAT := Color(0.93, 0.74, 0.68)
const DONE_DEEP := Color(0.33, 0.20, 0.14)
const DONE := Color(0.47, 0.30, 0.20)
const CRISP := Color(0.60, 0.41, 0.28)
const CHARRED := Color(0.17, 0.10, 0.08)

var _seed := 0
var _lumps: FastNoiseLite
var _grain: FastNoiseLite


func _init() -> void:
	var steaks := []
	for each: int in SEEDS:
		_seed = each
		_lumps = _noise(6.0, each)
		_grain = _noise(17.0, each + 5)
		var raw := _pictures(false)
		var done := _pictures(true)
		steaks.append({"mesh": _mesh(), "raw": raw[0], "raw_facing": raw[1], "done": done[0], "done_facing": done[1]})
	var baked := Resource.new()
	baked.set_meta("steaks", steaks)
	ResourceSaver.save(baked, OUT, ResourceSaver.FLAG_COMPRESS)
	print("BAKED %d steaks" % steaks.size())
	quit()


func _noise(frequency: float, noise_seed: int) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.frequency = frequency
	noise.seed = noise_seed
	noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	return noise


## Half of the steak cut through its middle, in even steps from bottom to top.
func _profile(steps: int) -> PackedVector2Array:
	const FINE := 4000
	var all := PackedVector2Array()
	for i in FINE + 1:
		var a := PI * i / FINE - PI / 2.0
		var x := pow(maxf(cos(a), 0.0), 2.0 / SQUARE)
		var dome := 1.0 if a < 0.0 else 1.0 + 0.1 * (1.0 - x * x)
		all.append(Vector2(x, signf(sin(a)) * pow(absf(sin(a)), 2.0 / SQUARE) * THICK * dome))
	all[0].x = 0.0
	all[FINE].x = 0.0
	var length := 0.0
	for i in FINE:
		length += all[i].distance_to(all[i + 1])
	var out := PackedVector2Array([all[0]])
	var gone := 0.0
	for i in FINE:
		gone += all[i].distance_to(all[i + 1])
		if gone >= length * out.size() / steps and out.size() < steps:
			out.append(all[i + 1])
	out.append(all[FINE])
	return out


## A point of the surface: [place, how lumpy, grain, how much of a grill mark].
func _point(a: float, half: Vector2, grilled: bool) -> Array:
	var outline := 1.0 + 0.055 * sin(a * 3.0 + _seed) + 0.035 * sin(a * 5.0 + _seed * 2.0) + 0.02 * sin(a * 8.0 + _seed)
	var flat := Vector2(cos(a), sin(a)) * half.x * outline
	var at := Vector3(flat.x, half.y, flat.y)
	var lump := _lumps.get_noise_3dv(at * 0.55)
	var grain := _grain.get_noise_3dv(at * 0.55)
	var mark := 0.0
	if grilled and half.y > 0.0:
		for line: float in LINES:
			mark = maxf(mark, 1.0 - smoothstep(0.055, 0.095, absf(flat.rotated(0.6).y - line)))
		mark *= 1.0 - smoothstep(0.80, 0.97, half.x)
	var bump := lump * 0.03 + (1.0 - absf(grain)) * 0.022 - 0.011 - mark * 0.022
	return [Vector3(flat.x * (1.0 + bump), half.y + bump * (0.9 if half.y > 0.0 else 0.3), flat.y * (1.0 + bump)), lump, grain, mark]


func _mesh() -> ArrayMesh:
	var profile := _profile(RINGS)
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in RINGS + 1:
		for i in ROUND + 1:
			made.set_uv(Vector2(i / float(ROUND), v / float(RINGS)))
			made.add_vertex(_point(TAU * (i % ROUND) / ROUND, profile[v], false)[0])
	for v in RINGS:
		for i in ROUND:
			var at := v * (ROUND + 1) + i
			for corner: int in [0, 1, ROUND + 1, 1, ROUND + 2, ROUND + 1]:
				made.add_index(at + corner)
	made.generate_normals()
	return made.commit()


## [its colours, which way each point faces]
func _pictures(grilled: bool) -> Array:
	var profile := _profile(SIZE.y - 1)
	var colors := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGB8)
	var facing := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGB8)
	var points := []
	for v in SIZE.y:
		var ring := PackedVector3Array()
		for i in SIZE.x:
			var it := _point(TAU * i / SIZE.x, profile[v], grilled)
			ring.append(it[0])
			colors.set_pixel(i, v, _grilled(it[1], it[2], it[3]) if grilled else _raw(it[1], it[2]))
		points.append(ring)
	for v in SIZE.y:
		for i in SIZE.x:
			var around: Vector3 = points[v][(i + 1) % SIZE.x] - points[v][posmod(i - 1, SIZE.x)]
			var up: Vector3 = points[mini(v + 1, SIZE.y - 1)][i] - points[maxi(v - 1, 0)][i]
			var out := up.cross(around).normalized()
			if v < 2 or v > SIZE.y - 3:
				out = Vector3.DOWN if v < 2 else Vector3.UP
			facing.set_pixel(i, v, Color(out.x * 0.5 + 0.5, out.y * 0.5 + 0.5, out.z * 0.5 + 0.5))
	var out := []
	for picture: Image in [colors, facing]:
		picture.generate_mipmaps()
		out.append(ImageTexture.create_from_image(picture))
	return out


func _raw(lump: float, grain: float) -> Color:
	return RAW_DEEP.lerp(RAW, smoothstep(-0.3, 0.4, lump)).lerp(FAT, smoothstep(0.42, 0.62, grain) * 0.6)


func _grilled(lump: float, grain: float, mark: float) -> Color:
	return DONE_DEEP.lerp(DONE, smoothstep(-0.35, 0.35, lump)).lerp(CRISP, smoothstep(0.35, 0.6, grain) * 0.6).lerp(CHARRED, mark * 0.9)
