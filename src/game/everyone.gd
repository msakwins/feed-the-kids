extends Node
## What goes on once every cook is ready: a day starts, the canteen opens, the day ends.
## Each game says whether its cook is; the host counts. Alone, one press is enough.

signal agreed  # host only

var game: Node
var count := Vector2i(0, 1)  # how many are ready, of how many
var am_ready := false
var _ready_cooks := {}  # for the host
var _asked := 0  # which question this is: an answer to the one before does not count


## Host: a new question, nobody is ready yet.
func ask() -> void:
	_asked += 1
	_ready_cooks.clear()
	am_ready = false
	_tell_count(Vector2i(0, game.network.players.size()))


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
	var now := Vector2i(cooks.filter(func(id): return _ready_cooks.get(id, false)).size(), cooks.size())
	if now != count:
		_tell_count(now)
	if now.x == now.y and now.y > 0:
		ask()
		agreed.emit()


func _tell_count(now: Vector2i) -> void:
	count = now
	if game.network.online:
		_receive.rpc(now, _asked)


@rpc("authority", "reliable")
func _receive(now: Vector2i, asked: int) -> void:
	count = now
	if asked != _asked:
		_asked = asked
		am_ready = false


## " · 2 / 3" with friends.
func words() -> String:
	return " · %d / %d" % [count.x, count.y] if count.y > 1 else ""
