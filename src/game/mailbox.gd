extends Node
## Where two games that only share a short code leave each other a note: a free public
## notice board, ntfy.sh. Nobody can read the notes without the code: they are locked with it,
## and so is the name of the board. Nothing is kept there.

signal opened  # notes come in from now on
signal heard(note: String)

const LETTERS := "ABCDEFGHJKMNPQRSTVWXYZ0123456789"  # 32, without I, L, O and U
const LENGTH := 6
const ROUNDS := 20000  # makes trying every code slow
const BLOCK := 16
const SIGNED := 32  # bytes of a signature
const IN_A_NOTE := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/="
const LONGEST := 400  # a note: anything longer is not ours
const SILENCE := 100.0  # the board says something every 45 seconds, or the line is dead
const AGAIN_AFTER := [1.0, 3.0, 10.0, 30.0]  # seconds before calling again

static var place := {"name": "ntfy.sh", "port": 443, "secure": true}

var _line: HTTPClient
var _ear := ""  # the board we read
var _mouth := ""  # the one we write on
var _key: PackedByteArray
var _has_asked := false
var _is_open := false
var _rest := PackedByteArray()  # of a line that is not complete yet
var _quiet := 0.0
var _failures := 0
var _again_in := 0.0


static func new_code() -> String:
	var code := ""
	for b in Crypto.new().generate_random_bytes(LENGTH):
		code += LETTERS[b % LETTERS.length()]
	return code


## What was typed, without spaces and with the letters that look alike put right. "" = can't be a code.
static func clean(text: String) -> String:
	var code := ""
	for c in text.to_upper().replace("O", "0").replace("I", "1").replace("L", "1"):
		if LETTERS.contains(c):
			code += c
		elif not c in " -\t\r\n":
			return ""
	return code


## The host reads what friends write, and the other way round.
func open(code: String, as_host: bool) -> void:
	close()
	var crypto := Crypto.new()
	var secret := ("feed the kids " + code).sha256_buffer()
	for i in ROUNDS:
		secret = crypto.hmac_digest(HashingContext.HASH_SHA256, secret, secret)
	var boards := ["host", "friend"].map(func(who: String): return "ftk" + crypto.hmac_digest(HashingContext.HASH_SHA256, secret, who.to_utf8_buffer()).hex_encode().left(40))
	_key = crypto.hmac_digest(HashingContext.HASH_SHA256, secret, "key".to_utf8_buffer())
	_ear = boards[0 if as_host else 1]
	_mouth = boards[1 if as_host else 0]
	_failures = 0
	_call()


func close() -> void:
	_ear = ""
	_is_open = false
	if _line != null:
		_line.close()
		_line = null


func is_open() -> bool:
	return _is_open


## How many times in a row the board could not be reached.
func failures() -> int:
	return _failures


func write(note: String) -> void:
	if _ear == "":
		return
	var post := HTTPRequest.new()
	post.timeout = 8.0
	add_child(post)
	post.request_completed.connect(func(_result, _code, _headers, _body): post.queue_free())
	var headers := ["Content-Type: text/plain", "Cache: no", "Firebase: no"]
	if post.request("%s://%s:%d/%s" % ["https" if place.secure else "http", place.name, place.port, _mouth], headers, HTTPClient.METHOD_POST, _lock(note)) != OK:
		post.queue_free()


func _process(delta: float) -> void:
	if _ear == "":
		return
	if _line == null:
		_again_in -= delta
		if _again_in <= 0.0:
			_call()
		return
	_line.poll()
	_quiet += delta
	match _line.get_status():
		HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_REQUESTING:
			if _quiet > 10.0:
				_hang_up()
		HTTPClient.STATUS_CONNECTED:
			if _has_asked or _line.request(HTTPClient.METHOD_GET, "/%s/json" % _ear, []) != OK:
				_hang_up()  # it stopped talking
			_has_asked = true
		HTTPClient.STATUS_BODY:
			if _line.get_response_code() != 200 or _quiet > SILENCE:
				_hang_up()
			else:
				_listen()
		_:
			_hang_up()


func _call() -> void:
	_line = HTTPClient.new()
	_has_asked = false
	_is_open = false
	_quiet = 0.0
	_rest.clear()
	if _line.connect_to_host(place.name, place.port, TLSOptions.client() if place.secure else null) != OK:
		_hang_up()


func _hang_up() -> void:
	_line.close()
	_line = null
	_is_open = false
	_again_in = AGAIN_AFTER[mini(_failures, AGAIN_AFTER.size() - 1)]
	_failures += 1


## One line for each thing that happens on the board.
func _listen() -> void:
	var some := _line.read_response_body_chunk()
	while not some.is_empty():
		_quiet = 0.0
		_rest.append_array(some)
		some = _line.read_response_body_chunk()
	var end := _rest.find(10)
	while end >= 0:
		var said = JSON.parse_string(_rest.slice(0, end).get_string_from_utf8())
		_rest = _rest.slice(end + 1)
		if said is Dictionary and said.get("event") == "open":
			_is_open = true
			_failures = 0
			opened.emit()
		elif said is Dictionary and said.get("event") == "message" and said.get("message") is String:
			var note := _unlock(said.message)
			if note != "":
				heard.emit(note)
		if _ear == "":
			return  # whoever heard it closed the board
		end = _rest.find(10)


# --- Locks ---

func _lock(note: String) -> String:
	var bytes := note.to_utf8_buffer()
	bytes.resize(ceili((bytes.size() + 1) / float(BLOCK)) * BLOCK)  # zeros at the end
	var crypto := Crypto.new()
	var start := crypto.generate_random_bytes(BLOCK)
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_ENCRYPT, _key, start)
	var out := start + aes.update(bytes)
	aes.finish()
	return Marshalls.raw_to_base64(out + crypto.hmac_digest(HashingContext.HASH_SHA256, _key, out))


## "" when it was not written with this code.
func _unlock(text: String) -> String:
	if text.length() > LONGEST or text.length() % 4 != 0:
		return ""
	for c in text:
		if not IN_A_NOTE.contains(c):
			return ""
	var bytes := Marshalls.base64_to_raw(text)
	var size := bytes.size() - SIGNED
	if size < BLOCK * 2 or size % BLOCK != 0:
		return ""
	var crypto := Crypto.new()
	if not crypto.constant_time_compare(crypto.hmac_digest(HashingContext.HASH_SHA256, _key, bytes.slice(0, size)), bytes.slice(size)):
		return ""
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_DECRYPT, _key, bytes.slice(0, BLOCK))
	var plain := aes.update(bytes.slice(BLOCK, size))
	aes.finish()
	return plain.get_string_from_utf8()
