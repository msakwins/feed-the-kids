extends Node
## What goes on once every cook is ready: a day starts, the canteen opens, the day ends.
## Each game says whether its cook is; the host counts. Alone, one press is enough.

signal agreed  # host only

var game: Node
var count := Vector2i(0, 1)  # how many are ready, of how many
var am_ready := false
var _who := []  # those who are ready
var _ready_cooks := {}  # for the host
var _asked := 0  # which question this is: an answer to the one before does not count


## Host: a new question, nobody is ready yet.
func ask() -> void:
	_asked += 1
	_ready_cooks.clear()
	am_ready = false
	_tell([], game.network.players.size())


func say(on: bool) -> void:
	if am_ready != on:
		am_ready = on
		_answer.rpc_id(1, on, _asked)


@rpc("any_peer", "call_local", "reliable")
func _answer(on: bool, asked: int) -> void:
	if asked != _asked:
		return
	var peer := multiplayer.get_remote_sender_id()
	_ready_cooks[peer if peer != 0 else multiplayer.get_unique_id()] = on


## Cooks may come or leave meanwhile.
func _process(_delta: float) -> void:
	if not game.in_game or not game.network.is_host():
		return
	var cooks: Array = game.network.players.keys()
	var who := cooks.filter(func(id): return _ready_cooks.get(id, false))
	if who != _who or cooks.size() != count.y:
		_tell(who, cooks.size())
	if who.size() == cooks.size() and not cooks.is_empty():
		ask()
		agreed.emit()


func _tell(who: Array, of: int) -> void:
	_keep(who, of)
	if game.network.online:
		_receive.rpc(who, of, _asked)


func _keep(who: Array, of: int) -> void:
	_who = who
	count = Vector2i(who.size(), of)


@rpc("authority", "reliable")
func _receive(who: Array, of: int, asked: int) -> void:
	_keep(who, of)
	if asked != _asked:
		_asked = asked
		am_ready = false


## [colour, are they ready, is it the cook of this game] for each one, this one last.
func cooks() -> Array:
	var players: Dictionary = game.network.players
	var mine: int = game.network.my_id()
	var others := players.keys().filter(func(id): return id != mine)
	others.sort()
	return (others + [mine]).filter(func(id): return players.has(id)).map(func(id): return [players[id].clothes.color, am_ready if id == mine else id in _who, id == mine])


## Are others ready, and not this cook?
func is_awaited() -> bool:
	return count.y > 1 and not am_ready and not _who.is_empty()
