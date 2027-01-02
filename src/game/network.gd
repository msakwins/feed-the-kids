extends Node
## Who is in the kitchen: hosting, joining, the cooks, and messages between games.
## The host runs the kitchen; every game sends its own cook's position to the others.

signal entered  # this game is now in a kitchen
signal status_changed(text: String)  # shown on the start menu
signal code_ready(code: String)  # what to give to friends; "" = not known yet

const START := Vector3(-4.6, 0.1, -1.3)  # where the first cook comes in, the others beside them
const Config = preload("res://src/game/config.gd")
const CookLook = preload("res://src/game/cook_look.gd")
const Settings = preload("res://src/game/settings.gd")
const Meeting = preload("res://src/game/meeting.gd")
const Mailbox = preload("res://src/game/mailbox.gd")
const Player = preload("res://src/actors/player.gd")

const KNOCK_EVERY := 8.0  # seconds: a friend tries again until the host has their code
const WRITE_EVERY := 0.4
const WRITE_FOR := 60.0  # how long the host writes to a friend to be let in
const BOARD_PATIENCE := 9.0  # seconds to reach the notice board, before long codes
const ASK_EVERY := 5.0  # a friend writes to the host again
const ASK_TIMES := 3
const FULL := "full"  # what the host answers when there is no room
const KEEP_OPEN_EVERY := 12.0  # or the router forgets the host's door

static var last_words := ""  # why a kitchen was left, for the start menu

var game: Node
var code := ""  # of this game, for friends far away
var online := false
var players := {}  # peer id -> cook
var local_player: CharacterBody3D
var _looks := {}  # peer id -> how their cook looks

var _meeting := Meeting.new()
var _mailbox := Mailbox.new()
var _answer := ""  # what the host wrote back
var _me := {}  # how this game is seen from outside
var _knocking := 0  # grows with each try to enter a kitchen; 0 = none
var _tries := 0
var _guests := []  # [address, port, seconds left], for the host
var _write_in := 0.0
var _keep_open_in := 0.0
var _outside := ""  # a server to write to, for the door to stay open


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS  # friends can come during a pause
	add_child(_meeting)
	add_child(_mailbox)
	_mailbox.heard.connect(_on_note)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_enter)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_turn_back.bind("Hôte déconnecté"))


func play_solo() -> void:
	_enter()


func host() -> void:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(Config.PORT, Config.MAX_PLAYERS - 1) != OK:
		status_changed.emit("Impossible d'ouvrir la partie (port %d déjà pris ?)." % Config.PORT)
		return
	multiplayer.multiplayer_peer = peer
	online = true
	_enter()


## The same, with a short code for friends who are not on the home network.
func host_online() -> void:
	if OS.has_feature("web"):
		status_changed.emit("Jeu en ligne : version Windows")
		return
	if _knocking > 0:
		return
	status_changed.emit("…")
	_me = await _meeting.look_up(Config.PORT)
	host()
	if not online:
		return
	status_changed.emit("")
	code = ""
	game.friends_screen.open()
	_put_up_code()
	if _me.ip == "":
		status_changed.emit("Pas d'accès à internet")
	elif _me.strict:
		status_changed.emit("Box trop stricte pour jouer à distance")
	_outside = await _meeting.resolve(Meeting.SERVERS[0][0], Time.get_ticks_msec() + 3000)


## The short code works as long as the notice board can be reached; else the long one is shown.
func _put_up_code() -> void:
	var short := Mailbox.new_code()
	_mailbox.open(short, true)
	if not await _is_board_open():
		_mailbox.close()
		short = Meeting.code_of(_me)
	if online and is_host():
		code = short
		code_ready.emit(code)


func _is_board_open() -> bool:
	var until := Time.get_ticks_msec() + int(BOARD_PATIENCE * 1000.0)
	while (online or _knocking > 0) and not _mailbox.is_open() and _mailbox.failures() < 3 and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	return _mailbox.is_open()


## A note from someone who has the same short code: a friend's long code, or the host's.
func _on_note(note: String) -> void:
	if _knocking > 0:
		_answer = note
	elif online and is_host() and not Meeting.read_code(note).is_empty():
		if players.size() >= Config.MAX_PLAYERS:
			_mailbox.write(FULL)
		elif let_in(note):
			_mailbox.write(Meeting.code_of(_me))


## The host lets in the friend who gave this code. False = not a code.
func let_in(text: String) -> bool:
	var friend := Meeting.read_code(text)
	if friend.is_empty():
		status_changed.emit("Code inconnu")
		return false
	var way := Meeting.way_to(friend, _me)
	if way[0] == "":
		status_changed.emit("Ami sans accès à internet")
		return false
	for id in multiplayer.get_peers():
		if _is_at(id, way):
			return true  # on the home network, they get in without being written to
	_guests = _guests.filter(func(guest): return guest[0] != way[0] or guest[1] != way[1])
	_guests.append([way[0], way[1], WRITE_FOR])
	status_changed.emit("Connexion…")
	return true


func _process(delta: float) -> void:
	if not online or not is_host() or not multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		return
	var door: ENetConnection = multiplayer.multiplayer_peer.host
	_write_in -= delta
	if _write_in <= 0.0:
		_write_in = WRITE_EVERY
		for guest: Array in _guests:
			door.socket_send(guest[0], guest[1], PackedByteArray([0]))
			guest[2] -= WRITE_EVERY
			if guest[2] <= 0.0:
				status_changed.emit("Ami introuvable")
		_guests = _guests.filter(func(guest): return guest[2] > 0.0)
	_keep_open_in -= delta
	if _keep_open_in <= 0.0 and _outside != "":
		_keep_open_in = KEEP_OPEN_EVERY
		door.socket_send(_outside, Meeting.SERVERS[0][1], PackedByteArray([0]))


func is_knocking() -> bool:
	return _knocking > 0


## A friend enters with the host's short code: the two games swap their long ones, then the friend knocks.
func _join_short(short: String) -> void:
	_tries += 1
	var mine := _tries
	_knocking = mine
	status_changed.emit("Connexion…")
	var port := randi_range(20000, 60000)
	_me = await _meeting.look_up(port)
	if _knocking != mine:
		return
	_answer = ""
	_mailbox.open(short, false)
	var is_open := await _is_board_open()
	if _knocking != mine:
		return
	if not is_open:
		_stop("Pas d'accès à internet" if _me.ip == "" else "Connexion impossible pour le moment")
		return
	for n in ASK_TIMES:
		_mailbox.write(Meeting.code_of(_me))
		var until := Time.get_ticks_msec() + int(ASK_EVERY * 1000.0)
		while _knocking == mine and _answer == "" and Time.get_ticks_msec() < until:
			await get_tree().process_frame
		if _knocking != mine:
			return
		if _answer != "":
			break
	_mailbox.close()
	var host_of := Meeting.read_code(_answer)
	if _answer == FULL:
		_stop("Cuisine complète")
	elif host_of.is_empty():
		_stop("Code inconnu")
	elif _me.strict and host_of.ip != _me.ip:
		_stop("Box trop stricte pour jouer à distance")
	else:
		await _knock(Meeting.way_to(host_of, _me), port, mine, WRITE_FOR)
		if _knocking == mine:
			_stop("Connexion impossible")


func _stop(why: String) -> void:
	give_up()
	status_changed.emit(why)


## The same with the host's long code: gives a code back, and knocks until the host has it.
func _join_with(host_of: Dictionary) -> void:
	_tries += 1
	var mine := _tries
	_knocking = mine
	code = ""
	game.join_screen.visible = false
	game.friends_screen.open()
	var port := randi_range(20000, 60000)
	_me = await _meeting.look_up(port)
	if _knocking != mine:
		return
	var way := Meeting.way_to(host_of, _me)
	if way[0] == "":
		status_changed.emit("Pas d'accès à internet")
		return
	code = Meeting.code_of(_me)
	code_ready.emit(code)
	if _me.strict:
		status_changed.emit("Box trop stricte pour jouer à distance")
	_knock(way, port, mine, INF)


## Again and again, for some seconds: the first tries only open the routers.
func _knock(way: Array, port: int, mine: int, seconds: float) -> void:
	var from := Time.get_ticks_msec()
	while _knocking == mine and Time.get_ticks_msec() - from < seconds * 1000.0:
		var peer := ENetMultiplayerPeer.new()
		if peer.create_client(way[0], way[1], 0, 0, 0, port) != OK:
			status_changed.emit("Connexion impossible")
			return
		online = true
		multiplayer.multiplayer_peer = peer
		var until := Time.get_ticks_msec() + int(KNOCK_EVERY * 1000.0)
		while _knocking == mine and Time.get_ticks_msec() < until and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTING:
			await get_tree().process_frame
		if _knocking != mine or peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			return
		_hang_up()
		await get_tree().process_frame


func give_up() -> void:
	_knocking = 0
	_mailbox.close()
	code = ""
	_hang_up()
	status_changed.emit("")


func _hang_up() -> void:
	var line := multiplayer.multiplayer_peer
	online = false
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	line.close()


## A friend can't stay: back to the start menu, which says why.
func _turn_back(why: String) -> void:
	last_words = why
	game.back_to_menu()


## Out of the kitchen, before going back to the start menu.
func leave() -> void:
	_knocking = 0
	code = ""
	_mailbox.close()
	if online:
		_hang_up()


## With the host's code, short or long, or with an address on the home network.
func join(ip: String) -> void:
	if OS.has_feature("web"):
		status_changed.emit("Jeu en ligne : version Windows")
		return
	if _knocking > 0:
		return
	if Mailbox.clean(ip).length() == Mailbox.LENGTH:
		_join_short(Mailbox.clean(ip))
		return
	var host_of := Meeting.read_code(ip)
	if not host_of.is_empty():
		_join_with(host_of)
		return
	if not ip.is_valid_ip_address():
		status_changed.emit("Code inconnu")
		return
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(ip, Config.PORT) != OK:
		status_changed.emit("Adresse invalide.")
		return
	multiplayer.multiplayer_peer = peer
	online = true
	status_changed.emit("Connexion à %s…" % ip)


## This game's own id (1 = the host, or solo).
func my_id() -> int:
	return multiplayer.get_unique_id()


## Nobody else in this kitchen.
func is_alone() -> bool:
	return is_host() and players.size() <= 1


func is_host() -> bool:
	return multiplayer.is_server()


# --- Cooks ---

func _enter() -> void:
	_knocking = 0
	_spawn_player(my_id())
	entered.emit()


func _on_connection_failed() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	online = false
	if _knocking > 0:
		return  # it knocks again
	status_changed.emit("Connexion impossible. Vérifier l'adresse, et que l'hôte a lancé la partie.")


func _on_peer_connected(id: int) -> void:
	_spawn_player(id)
	_wear.rpc_id(id, Settings.cook)
	if is_host():
		_compare.rpc_id(id, Config.version())
		_welcome(id)
		announce("Nouveau cuisinier")


## Two versions of the game don't understand each other.
@rpc("authority", "reliable")
func _compare(version: String) -> void:
	if version != Config.version():
		_turn_back.call_deferred("L'hôte a une autre version du jeu")


## No need to write to them any more.
func _welcome(id: int) -> void:
	_guests = _guests.filter(func(guest): return not _is_at(id, guest))
	status_changed.emit("")


func _is_at(id: int, way: Array) -> bool:
	var them: ENetPacketPeer = multiplayer.multiplayer_peer.get_peer(id)
	return them != null and them.get_remote_address().trim_prefix("::ffff:") == way[0] and them.get_remote_port() == way[1]


func _on_peer_disconnected(id: int) -> void:
	if players.has(id):
		players[id].queue_free()
		players.erase(id)
	game.hands.on_cook_left(id)


func _spawn_player(id: int) -> void:
	if players.has(id):
		return
	var p: CharacterBody3D = Player.new()
	p.peer_id = id
	p.is_local = id == my_id()
	p.process_mode = PROCESS_MODE_PAUSABLE
	p.game = game
	p.clothes = Settings.cook if p.is_local else _looks.get(id, CookLook.of_number(id))
	p.name = "Cook%d" % id
	# Host on the left, friends spread to the right by their id (same on every game).
	var slot := 0 if id == 1 else 1 + id % 3
	p.position = START + Vector3(slot * 0.8, 0, 0)
	add_child(p)
	players[id] = p
	if p.is_local:
		local_player = p


## This player's cook changed clothes.
func dress() -> void:
	if local_player != null:
		local_player.wear(Settings.cook)
	if online:
		_wear.rpc(Settings.cook)


@rpc("any_peer", "reliable")
func _wear(look: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	_looks[id] = CookLook.checked(look)
	if players.has(id):
		players[id].wear(_looks[id])


## A cook's position, sent by that cook's own game.
@rpc("any_peer", "unreliable_ordered")
func sync_player(pos: Vector3, yaw: float, down: bool, speed: Vector3, low: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	_spawn_player(id)
	players[id].hear(pos, yaw, down, speed, low)


# --- Messages ---

## Message to one cook.
func tell(peer: int, text: String) -> void:
	if peer == my_id():
		game.hud.say(text)
	elif players.has(peer):
		_say.rpc_id(peer, text)


## Message to every cook.
func announce(text: String) -> void:
	game.hud.say(text)
	if online:
		_say.rpc(text)


@rpc("authority", "reliable")
func _say(text: String) -> void:
	game.hud.say(text)
