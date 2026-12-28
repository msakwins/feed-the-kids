extends Node
## How two games find each other over the internet without a server between them.
## Each asks a public STUN server how it is seen from outside, and turns that into
## a long code. The games swap these through mailbox.gd, or the friends do it themselves:
## once both games write to each other at the same time, their routers let the answers in.

const SERVERS := [["stun.cloudflare.com", 3478], ["stun.l.google.com", 19302]]
const PATIENCE := 2.5  # seconds for one server to answer
const LETTERS := "ABCDEFGHJKMNPQRSTVWXYZ0123456789"  # 32, without I, L, O and U
const LENGTH := 20
const COOKIE := 0x2112A442
const OUTSIDE := 0x20  # the part of the answer that says how we are seen


## How this game is seen at `port`: {"ip", "port", "home", "home_port"}. `ip` is "" without internet,
## "strict" is true when the router gives every friend another door, which codes can't open.
func look_up(port: int) -> Dictionary:
	var me := {"ip": "", "port": 0, "home": _home_address(), "home_port": port, "strict": false}
	var socket := PacketPeerUDP.new()
	if socket.bind(port, "0.0.0.0") != OK:
		return me
	for server: Array in SERVERS:
		var seen := await _ask(socket, server)
		if seen.is_empty():
			continue
		if me.ip == "":
			me.ip = seen.ip
			me.port = seen.port
		elif me.port != seen.port or me.ip != seen.ip:
			me.strict = true
	socket.close()
	return me


func _ask(socket: PacketPeerUDP, server: Array) -> Dictionary:
	var until := Time.get_ticks_msec() + int(PATIENCE * 1000.0)
	var ip := await resolve(server[0], until)
	if ip == "":
		return {}
	var question := PackedByteArray([0, 1, 0, 0, 0x21, 0x12, 0xA4, 0x42])
	question.append_array(Crypto.new().generate_random_bytes(12))
	socket.set_dest_address(ip, server[1])
	var again := 0
	while Time.get_ticks_msec() < until:
		if Time.get_ticks_msec() >= again:  # a packet can get lost
			socket.put_packet(question)
			again = Time.get_ticks_msec() + 500
		await get_tree().process_frame
		while socket.get_available_packet_count() > 0:
			var answer := socket.get_packet()
			if answer.slice(8, 20) == question.slice(8, 20):
				var seen := _read(answer)
				if not seen.is_empty():
					return seen
	return {}


func resolve(name_of_server: String, until: int) -> String:
	var asked := IP.resolve_hostname_queue_item(name_of_server, IP.TYPE_IPV4)
	if asked == IP.RESOLVER_INVALID_ID:
		return ""
	while IP.get_resolve_item_status(asked) == IP.RESOLVER_STATUS_WAITING and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	var ip := IP.get_resolve_item_address(asked) if IP.get_resolve_item_status(asked) == IP.RESOLVER_STATUS_DONE else ""
	IP.erase_resolve_item(asked)
	return ip


static func _read(answer: PackedByteArray) -> Dictionary:
	var at := 20
	while at + 4 <= answer.size():
		var kind := (answer[at] << 8) | answer[at + 1]
		var length := (answer[at + 2] << 8) | answer[at + 3]
		if kind == OUTSIDE and length >= 8 and at + 12 <= answer.size():
			var ip: PackedStringArray = []
			for i in 4:
				ip.append(str(answer[at + 8 + i] ^ ((COOKIE >> (24 - 8 * i)) & 0xFF)))
			return {"ip": ".".join(ip), "port": ((answer[at + 6] << 8) | answer[at + 7]) ^ (COOKIE >> 16)}
		at += 4 + length + (4 - length % 4) % 4
	return {}


## The address on the home network, for friends under the same roof.
static func _home_address() -> String:
	var best := ""
	var best_score := 0
	for ip in IP.get_local_addresses():
		var score := 0
		if ip.count(".") == 3:
			score = 4 if ip.begins_with("192.168.") else 3 if ip.begins_with("10.") else 2 if ip.begins_with("172.") else 0
			if ip.ends_with(".1"):  # more likely a virtual network of this very computer
				score = mini(score, 1)
		if score > best_score:
			best_score = score
			best = ip
	return best


# --- Codes ---

static func code_of(me: Dictionary) -> String:
	var bytes := PackedByteArray()
	for part: Array in [[me.ip, me.port], [me.home, me.home_port]]:
		for n in ("0.0.0.0" if part[0] == "" else part[0]).split("."):
			bytes.append(int(n))
		bytes.append(part[1] >> 8)
		bytes.append(part[1] & 0xFF)
	bytes.append(_check(bytes) << 4)
	var code := ""
	for i in LENGTH:
		var value := 0
		for bit in 5:
			var b := i * 5 + bit
			value = value << 1 | (bytes[b >> 3] >> (7 - b % 8) & 1)
		code += LETTERS[value]
		if i % 5 == 4 and i < LENGTH - 1:
			code += "-"
	return code


## The opposite; {} when it is not a code.
static func read_code(text: String) -> Dictionary:
	var letters := ""
	for c in text.to_upper().replace("O", "0").replace("I", "1").replace("L", "1"):
		if LETTERS.contains(c):
			letters += c
		elif not c in " -\t\r\n":
			return {}
	if letters.length() != LENGTH:
		return {}
	var bytes := PackedByteArray()
	bytes.resize(13)
	for i in LENGTH:
		var value := LETTERS.find(letters[i])
		for bit in 5:
			var b := i * 5 + bit
			bytes[b >> 3] |= (value >> (4 - bit) & 1) << (7 - b % 8)
	if bytes[12] >> 4 != _check(bytes.slice(0, 12)):
		return {}
	var parts := []
	for at: int in [0, 6]:
		var ip := "%d.%d.%d.%d" % [bytes[at], bytes[at + 1], bytes[at + 2], bytes[at + 3]]
		parts.append(["" if ip == "0.0.0.0" else ip, bytes[at + 4] << 8 | bytes[at + 5]])
	return {"ip": parts[0][0], "port": parts[0][1], "home": parts[1][0], "home_port": parts[1][1]}


## A mistyped letter shows.
static func _check(bytes: PackedByteArray) -> int:
	var sum := 7
	for b in bytes:
		sum = (sum * 31 + b) % 65521
	return sum % 16


## Where `me` can write to `friend`: at home when both are behind the same router. ["", 0] = nowhere.
static func way_to(friend: Dictionary, me: Dictionary) -> Array:
	if friend.ip == me.ip or friend.ip == "" or me.ip == "":
		return [friend.home, friend.home_port]
	return [friend.ip, friend.port]
