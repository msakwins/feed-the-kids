extends Node
## One game at a time on a computer: a second one, from an impatient double click,
## brings the first to the front and closes. They talk on a port that only this computer sees.

const PORT := 24871
const HERE := "127.0.0.1"
const WORD := "feed-the-french-kids"
const WAIT := 4000  # milliseconds for the first game to answer: it may still be loading

var _door := TCPServer.new()
var _callers: Array[StreamPeerTCP] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Is a game already there? When started with options, for tests, several can run.
func is_second() -> bool:
	if not OS.has_feature("windows") or not OS.has_feature("template") or not OS.get_cmdline_user_args().is_empty():
		return false
	if _door.listen(PORT, HERE) == OK:
		return false
	var line := StreamPeerTCP.new()
	if line.connect_to_host(HERE, PORT) != OK:
		return false
	var until := Time.get_ticks_msec() + WAIT
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		line.poll()
		if line.get_status() == StreamPeerTCP.STATUS_CONNECTED:
			if line.get_available_bytes() >= WORD.length():
				return line.get_utf8_string(WORD.length()) == WORD
		elif line.get_status() != StreamPeerTCP.STATUS_CONNECTING:
			return false
	return false  # something else uses this port


func _process(_delta: float) -> void:
	if _door.is_connection_available():
		var caller := _door.take_connection()
		caller.put_data(WORD.to_utf8_buffer())
		_callers.append(caller)  # or the line would close before they read
		DisplayServer.window_move_to_foreground()
