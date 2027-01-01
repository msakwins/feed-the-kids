extends Node3D
## Feed the French Kids: a village-school kitchen, for one to four cooks.
## The menu changes every day of the week. Cooks order food, cook in
## batches and fill the big dishes on the counter; then they take a plate,
## put on it what the next kid asks for, and hand it over.
##
## This script only puts the parts together and moves between screens.
## See README.md for what lives where.

const Config = preload("res://src/game/config.gd")
const Controls = preload("res://src/game/controls.gd")
const Settings = preload("res://src/game/settings.gd")
const Gifts = preload("res://src/game/gifts.gd")
const LaunchOptions = preload("res://src/game/launch_options.gd")
const Progress = preload("res://src/game/progress.gd")
const Network = preload("res://src/game/network.gd")
const Everyone = preload("res://src/game/everyone.gd")
const Service = preload("res://src/game/service.gd")
const Kids = preload("res://src/game/kids.gd")
const Hands = preload("res://src/game/hands.gd")
const Messes = preload("res://src/game/messes.gd")
const Pointer = preload("res://src/game/pointer.gd")
const Throws = preload("res://src/game/throws.gd")
const Items = preload("res://src/game/items.gd")
const Menu = preload("res://src/game/menu.gd")
const Layout = preload("res://src/game/layout.gd")
const Decor = preload("res://src/game/decor.gd")
const Worktop = preload("res://src/game/worktop.gd")
const Calendar = preload("res://src/game/calendar.gd")
const Seasons = preload("res://src/art/seasons.gd")
const Canteen = preload("res://src/world/canteen.gd")
const SeasonDecor = preload("res://src/world/season_decor.gd")
const Hud = preload("res://src/ui/hud.gd")
const SavesScreen = preload("res://src/ui/saves_screen.gd")
const MainMenu = preload("res://src/ui/main_menu.gd")
const LevelScreen = preload("res://src/ui/level_screen.gd")
const UnlockScreen = preload("res://src/ui/unlock_screen.gd")
const Robots = preload("res://src/game/robots.gd")
const Inspector = preload("res://src/game/inspector.gd")
const DayIntro = preload("res://src/ui/day_intro.gd")
const HallChoice = preload("res://src/ui/hall_choice.gd")
const ShopScreen = preload("res://src/ui/shop_screen.gd")
const LoadingScreen = preload("res://src/ui/loading_screen.gd")
const WarmUp = preload("res://src/game/warm_up.gd")
const Shapes = preload("res://src/art/shapes.gd")
const Settle = preload("res://src/art/settle.gd")
const OrderScreen = preload("res://src/ui/order_screen.gd")
const Handbook = preload("res://src/ui/handbook.gd")
const RobotScreen = preload("res://src/ui/robot_screen.gd")
const Guide = preload("res://src/world/guide.gd")
const Sounds = preload("res://src/audio/sounds.gd")
const OptionsScreen = preload("res://src/ui/options_screen.gd")
const FriendsScreen = preload("res://src/ui/friends_screen.gd")
const JoinScreen = preload("res://src/ui/join_screen.gd")
const CookScreen = preload("res://src/ui/cook_screen.gd")
const PauseMenu = preload("res://src/ui/pause_menu.gd")

signal loaded

const STATION_REFRESH := 0.1
const BOX_GOES := 1.5  # seconds an unpacked box stays there (art/big_box.gd)

var is_loaded := false
var in_game := false
var _next_level := 0  # the day that follows, while the tables are being chosen
var options := LaunchOptions.new()
var progress := Progress.new()
var stations := {}  # kind -> station

var network: Node
var everyone: Node
var service: Node
var kids: Node3D
var hands: Node3D
var messes: Node3D
var throws: Node3D
var robots: Node3D
var inspector: Node3D
var layout: Node3D
var decor: Node3D
var worktop: Node3D
var canteen: Node3D
var season_decor: Node3D
var hud: CanvasLayer
var main_menu: CanvasLayer
var saves_screen: CanvasLayer
var level_screen: CanvasLayer
var unlock_screen: CanvasLayer
var hall_choice: CanvasLayer
var day_intro: CanvasLayer
var shop_screen: CanvasLayer
var pause_menu: CanvasLayer
var options_screen: CanvasLayer
var friends_screen: CanvasLayer
var join_screen: CanvasLayer
var cook_screen: CanvasLayer
var order_screen: CanvasLayer
var handbook: CanvasLayer
var robot_screen: CanvasLayer
var _from_shop := false  # this cook is placing what they just bought
var sounds: Node

var loading: CanvasLayer  # already on screen when the game starts from boot.gd
var _refresh_in := 0.0


func _ready() -> void:
	Settings.read()
	for slot: int in Progress.SLOTS:
		Settings.remember(Progress.new(slot))
	if loading == null:
		loading = LoadingScreen.new()
		add_child(loading)
	get_viewport().disable_3d = true  # no need to draw a half-built canteen
	get_viewport().gui_disable_input = true  # Enter would press a button of a page behind the loading screen
	await get_tree().process_frame  # so that it shows before the work starts
	await get_tree().process_frame
	sounds = _part(Sounds, "Sounds")
	network = _part(Network, "Network")
	everyone = _part(Everyone, "Everyone")
	service = _part(Service, "Service")
	kids = _part(Kids, "Kids")
	hands = _part(Hands, "Hands")
	messes = _part(Messes, "Messes")
	throws = _part(Throws, "Throws")
	robots = _part(Robots, "Robots")
	inspector = _part(Inspector, "Inspector")
	decor = _part(Decor, "Decor")
	worktop = _part(Worktop, "Worktop")
	layout = _part(Layout, "Layout")
	Seasons.now = Calendar.season()
	canteen = _part(Canteen, "Canteen")
	await canteen.build(func(share: float): loading.show_progress(lerpf(0.45, 0.7, share)))
	loading.expect(0.98, 3.5)
	service.owned = progress.owned.duplicate()
	layout.restore()
	await get_tree().process_frame
	season_decor = _part(SeasonDecor, "SeasonDecor")
	await get_tree().process_frame
	hud = _part(Hud, "Hud")
	level_screen = _part(LevelScreen, "LevelScreen")
	unlock_screen = _part(UnlockScreen, "UnlockScreen")
	hall_choice = _part(HallChoice, "HallChoice")
	day_intro = _part(DayIntro, "DayIntro")
	shop_screen = _part(ShopScreen, "ShopScreen")
	await get_tree().process_frame
	main_menu = _part(MainMenu, "MainMenu")
	saves_screen = _part(SavesScreen, "SavesScreen")
	pause_menu = _part(PauseMenu, "PauseMenu")
	options_screen = _part(OptionsScreen, "OptionsScreen")
	friends_screen = _part(FriendsScreen, "FriendsScreen")
	join_screen = _part(JoinScreen, "JoinScreen")
	cook_screen = _part(CookScreen, "CookScreen")
	order_screen = _part(OrderScreen, "OrderScreen")
	handbook = _part(Handbook, "Handbook")
	robot_screen = _part(RobotScreen, "RobotScreen")
	var guide: Guide = _part(Guide, "Guide")
	guide.pointer = _part(Pointer, "Pointer")

	service.fast = options.fast
	service.surprises = not options.calm
	service.all_machines = options.autostart
	service.began.connect(_on_service_began)
	level_screen.chosen.connect(_introduce_day)
	unlock_screen.closed.connect(level_screen.refresh)
	hall_choice.chosen.connect(func(): _introduce_day(_next_level))
	hall_choice.back.connect(show_level_screen)
	everyone.agreed.connect(_go_on)
	day_intro.back.connect(show_level_screen)
	level_screen.levels_requested.connect(show_level_screen)
	level_screen.menu_requested.connect(back_to_menu)
	network.entered.connect(_on_entered)
	await _warm_up()
	loading.stamp.landed.connect(sounds.play.bind("stamp"))
	await loading.finish()
	Controls.free_mouse()
	get_viewport().gui_disable_input = false
	is_loaded = true
	loaded.emit()
	_apply_options()


func _warm_up() -> void:
	get_viewport().disable_3d = false
	Shapes.forget_unused()  # the warm-up makes what a day needs
	Settle.forget_unused()
	var warm_up := WarmUp.new()
	add_child(warm_up)
	await warm_up.run()


## Parts talk to each other through `game`. Their names must match in every
## game: that is how network calls find their way.
func _part(script: GDScript, part_name: String) -> Node:
	var node: Node = script.new()
	node.name = part_name
	node.game = self
	add_child(node)
	return node


func _process(delta: float) -> void:
	if not is_loaded or layout.is_building():
		return
	if in_game:
		_keys()
	if network.is_host() and in_game:
		service.tick(delta)
	hands.show_all()
	_refresh_in -= delta
	if _refresh_in <= 0.0:
		_refresh_in = STATION_REFRESH
		for station in stations.values():
			station.refresh()
	if service.over and not level_screen.visible and not day_intro.visible and not layout.editing and not level_screen.summary_seen:
		level_screen.show_summary(service, network.is_host())
		if not service.gift.is_empty() and service.gift[0] in Gifts.TO_WEAR:
			Settings.win(service.gift[0], service.gift[1])
	hud.update(delta)
	if on_a_screen() and Controls.has_mouse():
		Controls.free_mouse()  # whatever took it: nobody can get stuck on these screens


## Something to click is in front of the kitchen: the mouse stays free.
func on_a_screen() -> bool:
	return not _screens_open().is_empty()


func _screens_open() -> Array:
	return [main_menu, level_screen, unlock_screen, hall_choice, day_intro, shop_screen, pause_menu, options_screen, friends_screen, join_screen, cook_screen, order_screen, handbook, robot_screen].filter(func(screen): return screen.visible)


## Enter opens the canteen and ends the day, once every cook pressed it. Between services, the host has Enter (choose) and R (replay).
func _keys() -> void:
	if layout.editing:
		if on_a_screen():
			return
		if layout.keys(network.local_player.target()) or _from_shop and not layout.is_carrying() and not hud.inventory.is_open:  # what was bought is in its place
			layout.end()
		return
	if service.started:
		if service.preparing and shop_screen.visible and Input.is_action_just_pressed("shop"):
			shop_screen.close()
			return
		if on_a_screen():
			return
		if is_waiting_for_all() and Input.is_action_just_pressed("start"):
			everyone.say(not everyone.am_ready)
		elif service.preparing and Input.is_action_just_pressed("shop"):
			_open_shop()
		elif service.preparing and Input.is_action_just_pressed("arrange"):
			_arrange_kitchen()
		elif Input.is_action_just_pressed("arrange") and not layout.new_ones().is_empty():
			arrange_with(func(): layout.take_out(layout.new_ones()[0]))
		return
	if not network.is_host() or level_screen.visible or day_intro.visible:
		return
	if options.autostart and network.online and not service.over:
		if network.players.size() > 1:
			service.start(options.level)
	elif Input.is_action_just_pressed("start"):
		show_level_screen()
	elif service.over and Input.is_action_just_pressed("restart"):
		service.start(service.level)


## Does the day wait for the cooks: to open the canteen, or to end?
func is_waiting_for_all() -> bool:
	return service.started and (service.preparing or service.closing)


## Host: every cook is ready.
func _go_on() -> void:
	if day_intro.visible:
		service.start(day_intro.chosen_day())
	elif service.started and service.preparing:
		service.open_doors()
	elif service.started and service.closing:
		service.finish()


func _on_entered() -> void:
	in_game = true
	main_menu.visible = false
	Controls.capture_mouse()
	if not network.is_host():
		return
	if not options.autostart:
		show_level_screen()
	elif not network.online:
		service.start(options.level)  # a host with --autostart waits for a friend


func _on_service_began() -> void:
	if layout.editing:
		layout.end()
	if network.is_host():
		everyone.ask()
	order_screen.visible = false
	handbook.visible = false
	robot_screen.visible = false
	level_screen.close()
	unlock_screen.close()
	hall_choice.close()
	day_intro.close()
	shop_screen.close()
	Controls.capture_mouse()
	_refresh_machines()


## Between the choice of a day and its start: how to make its dishes.
func _introduce_day(level: int) -> void:
	level_screen.visible = false
	_next_level = level
	if layout.must_choose_tables():
		hall_choice.open()
	else:
		day_intro.open(level)


## Some machines may just have come.
func _refresh_machines() -> void:
	for station in stations.values():
		station.refresh()
	if network.local_player != null:
		network.local_player.step_out()


## While the kitchen is being prepared: the others go on, and the canteen opens once this cook is back.
func _open_shop() -> void:
	everyone.say(false)
	shop_screen.open()
	Controls.free_mouse()


## Before the canteen opens: this cook moves the machines and the counters. The others do too, or get ready.
func _arrange_kitchen() -> void:
	_from_shop = false
	everyone.say(false)
	_free_hands()
	shop_screen.close()
	Controls.capture_mouse()
	layout.begin()
	_refresh_machines()


## Trolleys stay here.
func _free_hands() -> void:
	var me: int = network.my_id()
	hands.request_get_off()
	if network.local_player.rides():
		hands.request_ride(false)
	elif hands.pushes_cart(me):
		hands.request_let_go()


## From the shop, or a new machine during the day: the cook carries what `take` puts in their hands to its place.
func arrange_with(take: Callable) -> void:
	_arrange_kitchen()
	_from_shop = true
	take.call()


## The inventory opens on a machine that was just unpacked, once its box is gone: the cook can put it down at once.
func show_in_inventory(machine: String) -> void:
	await get_tree().create_timer(BOX_GOES).timeout
	if not service.started or layout.editing or on_a_screen() or network.local_player == null or not machine in layout.new_ones():
		return
	arrange_with(func(): hud.inventory.open_on(machine))


## The canteen of that save: its days, its money, its kitchen.
func load_save(slot: int) -> void:
	progress = Progress.new(slot)
	service.owned = progress.owned.duplicate()
	layout.restore()


## Everything is built anew: nothing stays from the kitchen that is left, a friend's one maybe.
func back_to_menu() -> void:
	if layout.editing:
		layout.end()
	is_loaded = false
	network.leave()
	get_tree().paused = false
	Controls.free_mouse()
	get_tree().reload_current_scene()


func show_level_screen() -> void:
	if layout.editing:
		layout.end()
	if service.started:
		service.stop()
	day_intro.close()
	level_screen.show_levels(progress)
	unlock_screen.offer()


func _apply_options() -> void:
	match options.mode:
		"solo":
			network.play_solo()
		"host":
			network.host()
		"join":
			network.join(options.join_ip)
	if network.local_player != null:
		network.local_player.rotation_degrees.y = options.yaw
		if options.at != Vector3.INF:
			network.local_player.position = options.at
	if options.demo:
		_show_sample_food()
	if options.summary and service.started:
		service.served = 16
		service.missed = 4
		service.finish()


## Everything of today's menu cooking at once, and a full plate in the hands.
func _show_sample_food() -> void:
	var wants := Menu.pick(service.rules())
	for start: Array in [["steak", "grill", "raw_steak"], ["fish", "fryer", "raw_fish"], ["fries", "fryer", "raw_fries"],
			["pizza", "oven", "raw_pizza"], ["carrots", "pot", "peeled_carrots"], ["beans", "pot", "raw_beans"],
			["chicken", "oven", "raw_chicken"], ["lasagna", "oven", "raw_lasagna"], ["hachis", "oven", "raw_hachis"], ["pasta", "pot", "raw_pasta"],
			["mash", "pot", "peeled"], ["broccoli", "pot", "raw_broccoli"], ["peas", "pot", "raw_peas"],
			["omelette", "grill", "beaten_eggs"], ["dauphinois", "oven", "raw_dauphinois"], ["lentils", "pot", "raw_lentils"], ["couscous", "pot", "semolina"],
			["chili", "pot", "red_beans"], ["curry", "pot", "raw_rice"], ["paella", "pot", "raw_rice"],
			["croque", "oven", "raw_croque"], ["quiche", "oven", "raw_quiche"], ["tartiflette", "oven", "raw_tartiflette"], ["cordon", "fryer", "raw_cordon"]]:
		if start[0] in service.foods():
			stations[start[1]].start_batch(start[2], Config.BATCH)
	var plate := Items.new_plate(wants)
	hands.give(1, plate)
