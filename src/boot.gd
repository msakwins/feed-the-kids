extends Node
## The very first thing on screen: shows the loading screen at once, and reads
## the game from the disk behind it, so that the animation never stops.

const LoadingScreen = preload("res://src/ui/loading_screen.gd")
const OnlyOnce = preload("res://src/game/only_once.gd")
const Shapes = preload("res://src/art/shapes.gd")
const Settle = preload("res://src/art/settle.gd")

const GAME := "res://main.tscn"
const SHARE := 0.45  # of the loading bar


func _ready() -> void:
	var loading := LoadingScreen.new()
	add_child(loading)
	for i in 2:
		await get_tree().process_frame  # so that it shows before the work starts
	var only_once := OnlyOnce.new()
	get_tree().root.add_child(only_once)
	if await only_once.is_second():
		get_tree().quit()
		return
	var files := [GAME]
	if ResourceLoader.exists(Shapes.BAKED):
		files.append(Shapes.BAKED)
	if OS.has_feature("threads"):  # not in a browser
		for file: String in files:
			ResourceLoader.load_threaded_request(file, "", true)
		loading.show_progress(SHARE)
		while files.any(func(file): return ResourceLoader.load_threaded_get_status(file) == ResourceLoader.THREAD_LOAD_IN_PROGRESS):
			await get_tree().process_frame
	if files.size() > 1:
		_use_meshes(_read(Shapes.BAKED))
	var game: Node = (_read(GAME) as PackedScene).instantiate()
	game.loading = loading
	loading.reparent(get_tree().root)
	get_tree().root.add_child(game)
	get_tree().current_scene = game
	queue_free()


func _use_meshes(baked: Resource) -> void:
	Shapes.use_meshes(baked)
	Settle.baked.merge(baked.get_meta("together", {}))


func _read(file: String) -> Resource:
	return ResourceLoader.load_threaded_get(file) if OS.has_feature("threads") else load(file)
