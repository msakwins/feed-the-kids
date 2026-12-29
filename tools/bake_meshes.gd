extends SceneTree
## Makes the shapes of the canteen, of the food and of the kids, and saves them in
## res://assets/meshes.res. Run after changing how something is shaped:
## godot --headless --path . -s res://tools/bake_meshes.gd

const Shapes = preload("res://src/art/shapes.gd")
const Settle = preload("res://src/art/settle.gd")
const Food = preload("res://src/art/food.gd")
const CookLook = preload("res://src/game/cook_look.gd")
const CookBody = preload("res://src/actors/cook_body.gd")
const Crate = preload("res://src/art/crate.gd")
const Packs = preload("res://src/art/packs.gd")
const GameSettings = preload("res://src/game/settings.gd")
const Seasons = preload("res://src/art/seasons.gd")
const Menu = preload("res://src/game/menu.gd")
const Items = preload("res://src/game/items.gd")

const Characters = preload("res://src/game/characters.gd")
const Tableware = preload("res://src/art/tableware.gd")
const Lighter = preload("res://tools/lighter.gd")
const WaitBubble = preload("res://src/actors/wait_bubble.gd")
const HandView = preload("res://src/actors/hand_view.gd")

const KIDS := 120  # everyone who can come
const OUTFITS := 12


func _init() -> void:
	Shapes.baking = true
	_bake.call_deferred()


func _bake() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await main.loaded
	GameSettings.christmas = true
	main.network.play_solo()
	main.service.surprises = false
	for day in 40:  # through the four seasons
		main.service.start(day)
		await process_frame
		await process_frame
	for trait_name: String in ["", Characters.CLUMSY, Characters.HURRIED, Characters.HUNGRY, Characters.POLITE]:
		for i in KIDS if trait_name in ["", Characters.CLUMSY] else OUTFITS:
			main.kids.spawn(100.0, ["steak"], {"trait": trait_name})
		for kid: Node in main.kids.get_children():
			main.kids.queue.erase(kid)
			kid.free()
	for food: String in Menu.FOODS:  # on a plate, alone or beside another, and in the bubbles
		var plate := Node3D.new()
		root.add_child(plate)
		Tableware.put_food(plate, [food])
		Tableware.put_food(plate, [food, "fries"])
		Tableware.put_food(plate, ["fries", food])
		var bubble := WaitBubble.new()
		root.add_child(bubble)
		bubble.ask([food])
	for hat: int in CookLook.CHOICES.hat:
		for hair: int in CookLook.CHOICES.hair:
			var cook := CookBody.new()
			root.add_child(cook)
			cook.build(CookLook.checked({"hat": hat, "hair": hair, "apron": hair % 2, "face": (hat + hair) % CookLook.CHOICES.face, "outfit": (hat * CookLook.CHOICES.hair + hair) % CookLook.CHOICES.outfit}))
	for good: String in Menu.GOODS:
		Crate.build(root, Vector3.ZERO, good)
	for good: String in Packs.KINDS:
		Packs.build(root, good)
	for food: String in Menu.FOODS.keys().slice(0, Menu.FOODS.keys().find("bread") + 1):  # in the trays of the counter
		main.stations.dish_0._make(food)
	for food: String in Menu.FOODS:  # and in the hands of a cook
		var held := HandView.new()
		root.add_child(held)
		held.show_hand({"t": Menu.FOODS[food].ready, "n": 8})
	for thing: String in Items.CARDS:
		var held := HandView.new()
		root.add_child(held)
		held.show_hand({"t": thing, "n": 8})
	for piece: String in ["hall_0", "pantry", "shelf"]:
		for style in main.layout.dots_of(piece).size():
			main.layout._styled[piece].set_style(style)
	main.decor.show_all(main.Config.DECOR.keys().map(func(kind): return {"kind": kind, "place": [0.0, 1.0, 0.0, 0]}))
	for school in 3:
		main.layout.school = school
	for season in 4:  # in the biggest school too
		Seasons.change(self, season)
		for size in main.Config.KITCHENS.size():  # and each playground
			main.layout.kitchen = size
	for it: Array in Settle.baked.values():
		Lighter.lighten(it)
	for key in Shapes._meshes:  # some are shown by themselves
		if Shapes._meshes[key] is ArrayMesh and Shapes._meshes[key].get_blend_shape_count() == 0:
			Shapes._meshes[key] = Lighter.with_far_versions(Shapes._meshes[key])
	Shapes.keep_meshes(Settle.baked)
	print("BAKED %d meshes, %d put together" % [Shapes._meshes.size(), Settle.baked.size()])
	quit()
