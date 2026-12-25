class_name Relay extends RefCounted
## A second way to pass notes between players who are finding each other, beside the matchmaking server: a public message board (an MQTT server,
## over a secure web socket). Anyone could listen in on such a board, so whatever says how to reach a player is locked by Net before it gets here.
signal opened
signal mail(m: Dictionary)
const TOPIC := "golfing-with-gorf/1/"
const PING := 15.0
var url := ""
var open := false
var _ws: WebSocketPeer
var _ids: Array[String] = [] ## what we listen for
var _in := PackedByteArray()
var _greeted := false
var _age := 0.0
var _quiet := 0.0 ## since we last heard anything
var _ping := 0.0
var _again := INF
var _wait := 2.0
var _shut := false
var _pid := 0

func _init(to: String) -> void:
	url = to
	_dial()

func _dial() -> void:
	_ws = WebSocketPeer.new()
	_ws.supported_protocols = ["mqtt"]
	_ws.inbound_buffer_size = 1 << 18
	_ws.outbound_buffer_size = 1 << 18
	_in.clear()
	_greeted = false
	_age = 0
	_quiet = 0
	_ping = 0
	_again = INF
	if _ws.connect_to_url(url) != OK: _lost()

func _lost() -> void:
	open = false
	if _again != INF: return
	_ws.close()
	_again = _wait
	_wait = minf(_wait * 2, 30)

func listen(id: String) -> void:
	if id in _ids: return
	_ids.append(id)
	if open: _subscribe([id])

func forget(id: String) -> void:
	if not id in _ids: return
	_ids.erase(id)
	if open:
		_pid += 1
		_put(0xA2, _short(_pid) + _text(topic(id)))

static func topic(id: String) -> String:
	return TOPIC + id.sha256_text().left(32)

func _subscribe(ids: Array[String]) -> void:
	_pid += 1
	var b := _short(_pid)
	for id in ids: b += _text(topic(id)) + PackedByteArray([0])
	_put(0x82, b)

func send(to: String, m: Dictionary) -> void:
	if open: _put(0x30, _text(topic(to)) + JSON.stringify(m).to_utf8_buffer())

func close() -> void:
	_shut = true
	if open: _put(0xE0, PackedByteArray())
	open = false
	_ws.close()

func poll(dt: float) -> void:
	if _shut: return
	if _again != INF:
		_again -= dt
		if _again <= 0: _dial()
		return
	_ws.poll()
	_age += dt
	_quiet += dt
	var s := _ws.get_ready_state()
	if s == WebSocketPeer.STATE_CLOSED or not open and _age > 15 or _quiet > PING * 2.5:
		_lost()
		return
	if s != WebSocketPeer.STATE_OPEN: return
	if not _greeted:
		_greeted = true
		_put(0x10, _text("MQTT") + PackedByteArray([4, 2]) + _short(60) + _text("gorf" + Crypto.new().generate_random_bytes(8).hex_encode()))
	while _ws.get_available_packet_count() > 0:
		_in += _ws.get_packet()
		_quiet = 0
	while not _shut and _read(): pass
	_ping += dt
	if open and _ping > PING:
		_ping = 0
		_put(0xC0, PackedByteArray())

## Takes one whole message out of what has come in.
func _read() -> bool:
	var size := 0
	var i := 1
	while true:
		if i >= _in.size(): return false
		size |= (_in[i] & 127) << (7 * (i - 1))
		i += 1
		if _in[i - 1] < 128: break
		if i > 4:
			_lost()
			return false
	if size > 1 << 17:
		_lost()
		return false
	if _in.size() < i + size: return false
	var kind := _in[0]
	var b := _in.slice(i, i + size)
	_in = _in.slice(i + size)
	match kind >> 4:
		2: # welcome, or not
			if size < 2 or b[1] != 0:
				_lost()
				return false
			if _ids: _subscribe(_ids)
			open = true
			_wait = 2
			opened.emit()
		3:
			var n := (b[0] << 8 | b[1]) + 2 if size > 2 else size
			if kind & 6: n += 2
			if n < size:
				var m: Variant = JSON.parse_string(b.slice(n).get_string_from_utf8())
				if m is Dictionary: mail.emit(m)
	return true

func _put(kind: int, body: PackedByteArray) -> void:
	var out := PackedByteArray([kind])
	var n := body.size()
	while true:
		out.append(n & 127 | (128 if n > 127 else 0))
		n >>= 7
		if n == 0: break
	_ws.send(out + body, WebSocketPeer.WRITE_MODE_BINARY)

static func _short(n: int) -> PackedByteArray:
	return PackedByteArray([n >> 8 & 255, n & 255])

static func _text(s: String) -> PackedByteArray:
	var b := s.to_utf8_buffer()
	return _short(b.size()) + b
