extends Node
## The very first thing on screen: shows the loading screen at once, and reads
## the game from the disk behind it, so that the animation never stops.

const LoadingScreen = preload("res://src/ui/loading_screen.gd")
const OnlyOnce = preload("res://src/game/only_once.gd")
const Shapes = preload("res://src/art/shapes.gd")
const Settle = preload("res://src/art/settle.gd")

const GAME := "res://main.tscn"
const SHARE := 0.45  # of the loading bar

var _shapes := []  # see Shapes.read_meshes()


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
	var read_shapes := func(): _shapes = Shapes.read_meshes()
	var has_shapes := ResourceLoader.exists(Shapes.BAKED)
	if OS.has_feature("threads"):  # not in a browser
		var task := WorkerThreadPool.add_task(read_shapes) if has_shapes else -1
		ResourceLoader.load_threaded_request(GAME, "", true)
		loading.show_progress(SHARE)
		while ResourceLoader.load_threaded_get_status(GAME) == ResourceLoader.THREAD_LOAD_IN_PROGRESS or has_shapes and not WorkerThreadPool.is_task_completed(task):
			await get_tree().process_frame
		if has_shapes:
			WorkerThreadPool.wait_for_task_completion(task)
	elif has_shapes:
		read_shapes.call()
	if has_shapes:
		Shapes.use_meshes(_shapes)
		Settle.saved = _shapes[2]
		_shapes = []
	var game: Node = (_read(GAME) as PackedScene).instantiate()
	game.loading = loading
	loading.reparent(get_tree().root)
	get_tree().root.add_child(game)
	get_tree().current_scene = game
	queue_free()


func _read(file: String) -> Resource:
	return ResourceLoader.load_threaded_get(file) if OS.has_feature("threads") else load(file)
