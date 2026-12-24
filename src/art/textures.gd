extends RefCounted
## Every texture in the game, painted by code: greyscale, or nearly, so that
## the material's colour tints it. They are painted once by
## tools/bake_textures.gd and shipped in assets/textures, to start quickly;
## a missing one is painted on the spot.

const FOLDER := "res://assets/textures/"
const FLAT := ["steel", "wood", "plaster", "ceiling", "lino", "enamel", "grain", "cardboard", "jute", "bread",
	"fabric", "fleece", "denim", "knit", "gingham", "hair", "breaded", "cheese"]
const FOOD := ["potato", "peeled"]
## These also get a relief, so that light catches the stitches.
const RELIEFS := {"knit": 9.0, "denim": 5.0, "fabric": 4.0, "fleece": 4.0, "breaded": 6.0, "cheese": 3.0}
const HEADS := ["face", "face_freckles"]

static var _loaded := {}


static func surface(name: String) -> Texture2D:
	return _cached(name, func() -> Image:
		if name in FOOD:
			return _paint_food(name)
		return _paint_head(name) if name in HEADS else _paint_flat(name))


## The normal map of a surface in RELIEFS.
static func relief(name: String) -> Texture2D:
	return _cached(name + "_relief", func() -> Image:
		var img: Image = surface(name).get_image().duplicate()  # not the colour texture itself
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		img.bump_map_to_normal_map(RELIEFS[name])
		return img)


static func tiles(colors: Array) -> Texture2D:
	var name := "tiles_%s_%s" % [colors[0].to_html(false), colors[1].to_html(false)]
	return _cached(name, func() -> Image: return _paint_tiles(colors[0], colors[1]))


## Paints everything again and saves it. `tile_sets`: the pairs of tile colours in use.
static func bake(tile_sets: Array) -> void:
	for file in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER + file)
	_loaded.clear()
	for name in FLAT + FOOD + HEADS:
		surface(name)
	for name in RELIEFS:
		relief(name)
	for colors in tile_sets:
		tiles(colors)
	for name in _loaded:
		ResourceSaver.save(_loaded[name], FOLDER + name + ".res", ResourceSaver.FLAG_COMPRESS)


static func _cached(name: String, paint: Callable) -> Texture2D:
	if not _loaded.has(name):
		var path := FOLDER + name + ".res"
		if ResourceLoader.exists(path):
			_loaded[name] = load(path)
		else:
			var img: Image = paint.call()
			img.generate_mipmaps()
			_loaded[name] = ImageTexture.create_from_image(img)
	return _loaded[name]


## Seamless surfaces, projected on things from the sides.
static func _paint_flat(kind: String) -> Image:
	const N := 512
	var img := Image.create(N, N, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = kind.hash()
	var rows := PackedFloat32Array()
	for y in N:
		rows.append(rng.randf())
	var specks := PackedFloat32Array()
	if kind == "enamel":
		for i in N * N:
			specks.append(rng.randf())
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.01
	var soft := noise.get_seamless_image(N, N)
	noise.frequency = 0.07
	var crumbs := noise.get_seamless_image(N, N)
	noise.frequency = 0.013
	noise.seed = 21
	var blobs := noise.get_seamless_image(N, N)
	for y in N:
		for x in N:
			var v := 1.0
			var color := Color.TRANSPARENT  # set by the few surfaces that are not grey
			var n := soft.get_pixel(x, y).r
			match kind:
				"steel":  # soft brushed streaks
					v = 0.91 + 0.06 * (rows[y] * 0.5 + rows[(y + 1) % N] * 0.3 + rows[(y + 2) % N] * 0.2) + 0.03 * n
				"wood":  # soft long streaks along x
					var streak := soft.get_pixel(int(x / 8.0) * 8 % N, y * 5 % N).r
					var wide := lerpf(soft.get_pixel(int(x / 4.0) % N, y * 3 % N).r, soft.get_pixel((int(x / 4.0) + N / 4) % N, y * 3 % N).r, x / float(N))
					v = 0.9 + 0.07 * wide + 0.03 * lerpf(streak, rows[y], 0.4)
				"plaster":  # brushed-on paint
					v = 0.94 + 0.045 * n + 0.015 * rng.randf()
				"ceiling":  # acoustic panels: fine pinholes and a seam every metre
					v = 0.985 + 0.015 * n
					if x < 5 or y < 5:
						v = 0.84
					elif rng.randf() < 0.03:
						v = 0.88
				"lino":  # speckles on a soft cloud
					v = 0.88 + 0.09 * n
					if rng.randf() < 0.02:
						v = 0.76 if rng.randf() < 0.6 else 1.0
				"enamel":  # smooth, with the fine specks of old enamelware
					v = 0.975 + 0.02 * n
					var speck := specks[int(y / 2.0) * N + int(x / 2.0)]
					if speck < 0.008:
						v -= 0.1 if speck < 0.005 else 0.2
				"grain":  # moulded plastic and painted things
					v = 0.94 + 0.045 * n + 0.015 * rng.randf()
				"fabric":  # woven threads
					var warp := absf(sin(PI * x / 8.0))
					var weft := absf(sin(PI * y / 8.0))
					v = 0.76 + 0.2 * (warp if (int(x / 8.0) + int(y / 8.0)) % 2 == 0 else weft) + 0.04 * n
				"denim":  # diagonal twill with pale flecks
					v = 0.7 + 0.22 * absf(sin(PI * (x + y) / 16.0)) + 0.06 * n
					if rng.randf() < 0.05:
						v += 0.1
				"fleece":  # brushed cotton, with paler fibres
					v = 0.8 + 0.12 * n + 0.05 * absf(sin(PI * x / 16.0)) + 0.05 * rng.randf()
					if rng.randf() < 0.035:
						v = 1.0
				"knit":  # rows of little V stitches
					var side := absf(fposmod(x / 32.0, 1.0) - 0.5) * 2.0
					var row := fposmod(y / 32.0 + side * 0.5, 1.0)
					v = 0.62 + 0.38 * sin(PI * row) * (0.7 + 0.3 * sin(PI * side)) * (1.0 - 0.35 * pow(side, 6.0))
				"gingham":  # "vichy" checks, like a school smock
					var across := 1 if x % 128 < 64 else 0
					var down := 1 if y % 128 < 64 else 0
					v = [1.0, 0.86, 0.7][across + down] - 0.05 * absf(sin(PI * x / 4.0) * sin(PI * y / 4.0))
				"hair":  # barely there: soft, matte
					v = 0.95 + 0.05 * n
				"breaded":  # crumbs: many small grains, some toasted
					var grain := crumbs.get_pixel(x, y).r
					v = 0.7 + 0.3 * smoothstep(0.25, 0.75, grain) - 0.12 * smoothstep(0.62, 0.8, n)
				"cheese":  # melted, with a few golden blisters
					v = 0.96 + 0.04 * n
					var blister := smoothstep(0.66, 0.84, blobs.get_pixel(x, y).r)
					color = Color(v, v * (1.0 - 0.2 * blister), v * (1.0 - 0.45 * blister)) * (1.0 - 0.1 * blister)
				"cardboard":  # fluted
					v = 0.87 + 0.06 * absf(sin(PI * x / 16.0)) + 0.06 * n
				"jute":  # coarse sacking
					var a := absf(sin(PI * x / 16.0))
					var b := absf(sin(PI * y / 16.0))
					v = 0.7 + 0.26 * (a if (int(x / 16.0) + int(y / 16.0)) % 2 == 0 else b) + 0.04 * n
				"bread":  # floury, toasted patches
					v = 0.78 + 0.22 * smoothstep(0.3, 0.7, n)
			img.set_pixel(x, y, Color(v, v, v) if color.a == 0.0 else color)
	return img


## Food, wrapped around it: x goes around, y from top to bottom, the rim half way.
static func _paint_food(kind: String) -> Image:
	const W := 1024
	const H := 512
	var img := Image.create(W, H, false, Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.seed = kind.length() * 13
	noise.frequency = 0.011
	var soft := noise.get_seamless_image(W, H)
	var rng := RandomNumberGenerator.new()
	rng.seed = kind.hash()
	for y in H:
		for x in W:
			var n := soft.get_pixel(x, y).r
			var k := 1.0
			match kind:
				"potato":
					k = 0.88 + 0.12 * n
				"peeled":
					k = 0.94 + 0.06 * n
			img.set_pixel(x, y, Color(k, k, k))
	if kind == "potato":
		# A few little eyes: small dark dots with a lighter ring.
		for i in 14:
			var cx := rng.randi_range(0, W - 1)
			var cy := rng.randi_range(40, H - 40)
			for dy in range(-12, 13):
				for dx in range(-12, 13):
					var d := sqrt(dx * dx + dy * dy)
					if d <= 12.0:
						var px := (cx + dx + W) % W
						var k2 := lerpf(0.6, 0.97, smoothstep(5.0, 7.0, d))
						img.set_pixel(px, cy + dy, Color(k2, k2, k2))
	return img


## Heads, wrapped around a sphere. Painted by direction, so nothing is stretched:
## x = the kid's side, y = up, z = the way the face looks.
static func _paint_head(kind: String) -> Image:
	const W := 1024
	const H := 512
	var img := Image.create(W, H, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var noise := FastNoiseLite.new()
	noise.seed = 3
	noise.frequency = 0.012
	var soft := noise.get_seamless_image(W, H)
	var freckles: Array[Vector3] = []
	for i in 22:
		var side := -1.0 if i % 2 == 0 else 1.0
		freckles.append(Vector3(side * rng.randf_range(0.12, 0.72), rng.randf_range(-0.3, -0.04), 0.8).normalized())
	for y in H:
		var polar := PI * y / H
		for x in W:
			var around := TAU * x / W
			var dir := Vector3(sin(around) * sin(polar), cos(polar), cos(around) * sin(polar))
			var n := soft.get_pixel(x, y).r
			var color := Color.WHITE
			# Rosy cheeks and nose, a warmer chin, a little colour everywhere.
			var cheek := Vector3(absf(dir.x), dir.y, dir.z).distance_to(Vector3(0.6, -0.27, 0.75))
			var rosy := 0.5 * exp(-pow(cheek / 0.17, 2.0))
			rosy += 0.2 * exp(-pow(dir.distance_to(Vector3(0, -0.16, 0.99)) / 0.12, 2.0))
			rosy += 0.12 * smoothstep(-0.55, -1.0, dir.y) + 0.05 * n
			color = Color.WHITE.lerp(Color(0.98, 0.6, 0.55), clampf(rosy, 0.0, 1.0))
			# Soft shade under the hair and the chin, light on the forehead and the nose.
			var shade := 0.13 * smoothstep(0.26, 0.6, dir.y) + 0.14 * smoothstep(-0.45, -0.95, dir.y)
			shade += 0.07 * smoothstep(0.35, -0.4, dir.z) + 0.03 * n
			color = color * Color(1.0 - shade, 1.0 - shade * 1.35, 1.0 - shade * 1.5)
			if kind == "face_freckles":
				for f in freckles:
					if dir.distance_squared_to(f) < 0.00035:
						color = color.lerp(Color(0.72, 0.5, 0.38), 0.5)
			img.set_pixel(x, y, color)
	return img


static func _paint_tiles(a: Color, c: Color) -> Image:
	var img := Image.create(1024, 1024, false, Image.FORMAT_RGB8)
	var grout := a.darkened(0.22)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.008
	var cloud := noise.get_seamless_image(1024, 1024)
	for y in 1024:
		for x in 1024:
			var col := a if (int(x / 512.0) + int(y / 512.0)) % 2 == 0 else c
			var ex := mini(x % 512, 511 - x % 512)
			var ey := mini(y % 512, 511 - y % 512)
			if ex < 7 or ey < 7:
				col = grout
			elif ex < 22 or ey < 22:
				col = col.lightened(0.05)  # a soft glazed edge on each tile
			else:
				col = col.darkened(0.07 * cloud.get_pixel(x, y).r)  # a hint of glaze
			img.set_pixel(x, y, col)
	return img
