extends "res://src/stations/station.gd"
## The screen on the wall where cooks shop. It shows today's ingredients, in
## red when there are none left; E opens the order (src/ui/order_screen.gd).

const TILE := 0.4
const GAP := 0.05
const COLUMNS := 3
const TILES := 6
const PICTURE := 0.3  # how wide

var _tiles: Array[MeshInstance3D] = []
var _pictures: Array[Sprite3D] = []
var _trucks: Array[Sprite3D] = []


func prompt(_hand) -> String:
	return "E : commander des ingrédients" if _can_order() else ""


## Called in the game of the cook who presses E, instead of `use`.
func open_screen() -> void:
	if _can_order():
		game.order_screen.open()


## Once the day has started, and not during a power cut: the screen is dark then.
func _can_order() -> bool:
	return game.service.is_serving() and not game.service.preparing and game.service.has_power(kind)


func _build() -> void:
	Shapes.rbox(self, size, Vector3.ZERO, Palette.CORAL, 0.04, "enamel")
	# A round sign with the delivery truck, to find it from across the kitchen.
	var plate := Shapes.pivot(self, Vector3(0, top + 0.24, 0))
	Shapes.cylinder(plate, 0.3, 0.05, Vector3.ZERO, Palette.CORAL, "enamel").rotation.x = PI / 2.0
	Shapes.cylinder(plate, 0.26, 0.02, Vector3(0, 0, -0.026), Palette.PAPER).rotation.x = PI / 2.0
	Fittings.picture(plate, "truck", Vector3(0, 0, -0.045), 0.4)
	Shapes.rbox(self, Vector3(size.x - 0.09, size.y - 0.09, 0.02), Vector3(0, 0, front - 0.002), Palette.DARK, 0.03)
	for i in TILES:
		var at := Vector3((1 - i % COLUMNS) * (TILE + GAP), (0.5 - int(i / float(COLUMNS))) * (TILE + GAP), front - 0.018)
		_tiles.append(Shapes.rbox(self, Vector3(TILE, TILE, 0.02), at, Palette.PAPER, 0.03))
		_pictures.append(_sprite(at + Vector3(0, 0, -0.016)))
		_trucks.append(_sprite(at + Vector3(-0.12, -0.13, -0.02)))
		_show(_trucks[i], "truck", 0.15)


func _show(sprite: Sprite3D, icon: String, wide: float) -> void:
	sprite.texture = load("res://assets/icons/%s.svg" % icon)
	sprite.pixel_size = wide / sprite.texture.get_width()


func _sprite(at: Vector3) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.position = at
	sprite.rotation.y = PI  # stations face -z
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	add_child(sprite)
	return sprite


func _look() -> Array:
	return [] if not game.service.has_power(kind) else game.service.goods().map(func(good): return [good, game.service.stock[good] == 0, game.service.on_the_way(good) > 0])


func _update_look() -> void:
	var goods := _look()
	for i in TILES:
		var used := i < goods.size()
		_tiles[i].visible = used
		_pictures[i].visible = used
		_trucks[i].visible = used and goods[i][2]
		if used:
			_show(_pictures[i], goods[i][0], PICTURE)
			_tiles[i].material_override = Materials.of(Palette.RED.lightened(0.35) if goods[i][1] else Palette.PAPER)
