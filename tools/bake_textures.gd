extends SceneTree
## Repaints every texture into res://assets/textures. Run after changing one:
## godot --headless -s res://tools/bake_textures.gd

const Textures = preload("res://src/art/textures.gd")
const Themes = preload("res://src/art/themes.gd")


func _init() -> void:
	var tiles := []
	for colors: Dictionary in Themes.ALL:
		tiles += [colors.floor, colors.wall]
	Textures.bake(tiles)
	print("BAKED")
	quit()
