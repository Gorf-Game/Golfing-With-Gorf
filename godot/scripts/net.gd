class_name Net extends Node
## Direct links between up to eight players. Everyone links straight to everyone else over WebRTC and tells the others about themselves:
## n is a name, p is where they are and what they are doing, g is the group (kept by the host). Public servers are only
## used to find each other: the host also listens on an id made from the game code, the door, which tells newcomers who is playing.
## Every note goes by the matchmaking server (PeerJS) and by a few public message boards (Relay) at once, and whichever is first counts, as any
## of them may be slow or down. What is needed to reach a player is locked with a key that only the group has, which newcomers get at the door.
## If two players cannot link directly, whoever is linked to both passes their news on.

signal changed ## somebody came, went, or has a new name or group
signal failed(why: String) ## no_game, silent, full, version, offline, blocked, addon
signal joined

const PRE := "gorf18-"
const MAX := 8
const BEAT := 1.0
const GONE := 9.0
const ICE := {"iceServers": [{"urls": ["stun:stun.l.google.com:19302"]}, {"urls": ["turn:eu-0.turn.peerjs.com:3478", "turn:us-0.turn.peerjs.com:3478"], "username": "peerjs", "credential": "peerjsp"}]}
const SERVER := "wss://0.peerjs.com/peerjs?key=peerjs"
const BOARDS := ["wss://broker.emqx.io:8084/mqtt", "wss://broker.hivemq.com:8884/mqtt", "wss://test.mosquitto.org:8081/mqtt"]
static var server := SERVER
static var boards: Array = BOARDS ## not used with another server, unless they are other boards too
static var ice := ICE
static var _addon := false

var me := ""
var code := ""
var mine := {}
var known := {} ## player: {pres, seq, seen, links}
var _leaving: Array = [] ## links that get a moment to say goodbye
var links := {} ## player: Link
var up := false ## in the game
var room := MAX ## how many the game that is being played has room for: the host turns away more
var dead := false

var _post: Post
var _door: Post
var _relays: Array[Relay] = []
var _had := {} ## notes that have already come by another way
var _key := PackedByteArray() ## the group's
var _own: CryptoKey ## what the door locks the group's key with, for us
var _hosting := false
var _q := 0
var _beat := 0.0
var _now := 0.0
var _tried := {}
var _due := false
var _knocked := INF ## when we asked at the door, or started linking
var _linking := INF
var _asked := 0.0
var _nobody := 0 ## how often the server has said that nobody has this code
var _heard := 0.0 ## when a message to our own door last got through
var _checked := 0.0
var _door_again := 0.0
var theirs := 0 ## the host's build, if it differs from ours

## One id on the matchmaking server. It stays registered so people can still join later.
class Post:
	signal opened
	signal refused(why: String)
	signal mail(m: Dictionary)
	var id := ""
	var open := false
	var _ws: WebSocketPeer
	var _token := ""
	var _age := 0.0
	var _ping := 0.0
	var _again := INF
	var _wait := 1.0
	var _ever := false
	var _shut := false
	var _up := 0.0 ## how long the line itself has been open

	func _init(name: String) -> void:
		id = name
		_token = Crypto.new().generate_random_bytes(8).hex_encode()
		_dial()

	func _dial() -> void:
		_ws = WebSocketPeer.new()
		_ws.inbound_buffer_size = 1 << 18
		_ws.outbound_buffer_size = 1 << 18
		_age = 0
		_up = 0
		_again = INF
		if _ws.connect_to_url(Net.server + "&id=%s&token=%s&version=1.5.5" % [id, _token]) != OK: _lost()

	func _lost() -> void:
		open = false
		if not _ever:
			if _shut: return
			_shut = true
			refused.emit("offline")
		elif _again == INF:
			_again = _wait
			_wait = minf(_wait * 2, 30)

	func send(type: String, to: String, payload: Dictionary) -> void:
		if open: _ws.send_text(JSON.stringify({"type": type, "dst": to, "payload": payload}))

	## Lets go of a line that has gone quiet and calls again. The server knows us by our token.
	func redial() -> void:
		if _shut or _again != INF: return
		_ws.close()
		open = false
		_dial()

	func close() -> void:
		_shut = true
		open = false
		_ws.close()

	func poll(dt: float) -> void:
		if _again != INF and not _shut:
			_again -= dt
			if _again <= 0: _dial()
			return
		_ws.poll()
		var s := _ws.get_ready_state()
		while s != WebSocketPeer.STATE_CLOSED and _ws.get_available_packet_count() > 0:
			var m: Variant = JSON.parse_string(_ws.get_packet().get_string_from_utf8())
			if not m is Dictionary: continue
			match m.get("type"):
				"OPEN":
					open = true
					_ever = true
					_wait = 1
					opened.emit()
				"ID-TAKEN":
					_shut = true
					refused.emit("taken")
				"ERROR": _lost()
				_: mail.emit(m)
		if _shut: return
		_age += dt
		if s == WebSocketPeer.STATE_OPEN: _up += dt
		if _ever and not open and _up > 1.5: # the server does not greet someone it still knows from before their line dropped
			open = true
			_wait = 1
			opened.emit()
		if s == WebSocketPeer.STATE_CLOSED or not open and _age > 15: _lost()
		_ping += dt
		if open and _ping > 5:
			_ping = 0
			_ws.send_text('{"type":"HEARTBEAT"}')

## A direct link to one other player.
class Link:
	var id := ""
	var tag := "" ## tells two attempts at the same link apart
	var pc: WebRTCPeerConnection
	var ch: WebRTCDataChannel
	var open := false
	var age := 0.0
	var ready := false ## the other side's description is in, so routes can be added
	var _early: Array = []

	func _init(net: Net, to: String, name: String, offer: String) -> void:
		id = to
		tag = name
		pc = WebRTCPeerConnection.new()
		pc.initialize(Net.ice)
		ch = pc.create_data_channel("golf", {"negotiated": true, "id": 1, "ordered": false, "maxRetransmits": 0})
		pc.session_description_created.connect(func(type: String, sdp: String) -> void:
			pc.set_local_description(type, sdp)
			net._send(type.to_upper(), id, {"tag": tag, "sdp": sdp}))
		pc.ice_candidate_created.connect(func(media: String, i: int, c: String) -> void: net._send("CANDIDATE", id, {"tag": tag, "m": media, "i": i, "c": c}))
		if offer: describe("offer", offer)
		else: pc.create_offer()

	func describe(type: String, sdp: String) -> void:
		if ready: return
		pc.set_remote_description(type, sdp)
		ready = true
		for c: Array in _early: pc.add_ice_candidate(c[0], c[1], c[2])
		_early.clear()

	func route(m: String, i: int, c: String) -> void:
		if ready: pc.add_ice_candidate(m, i, c)
		elif _early.size() < 60: _early.append([m, i, c])

	func send(text: String) -> void:
		if open: ch.put_packet(text.to_utf8_buffer())

	func close() -> void:
		open = false
		ch.close()
		pc.close()
		# what listens to the connection also keeps it alive, and the game cannot finish closing until every connection is gone
		for sig: Signal in [pc.session_description_created, pc.ice_candidate_created]:
			for c: Dictionary in sig.get_connections(): sig.disconnect(c.callable)

## The WebRTC add-on. In the download with separate files (tools/folder.sh) it lies beside the exe. The single exe carries it inside the
## game's own files, and as it has to be a real file on the disk to be used, it is written out first. Antivirus programs dislike that.
static func addon() -> bool:
	if _addon: return true
	var beside := OS.get_executable_path().get_base_dir() + "/webrtc/webrtc.gdextension"
	if FileAccess.file_exists(beside):
		_addon = GDExtensionManager.load_extension(beside) == GDExtensionManager.LOAD_STATUS_OK
		if _addon: return true
	var os := "windows" if OS.has_feature("windows") else "linux"
	var packed := "res://net/webrtc.%s.bin" % os
	if not FileAccess.file_exists(packed): return false
	var lib := FileAccess.get_file_as_bytes(packed)
	var name := "webrtc-%s.%s" % [FileAccess.get_md5(packed).left(8), "dll" if os == "windows" else "so"] # a new version gets a new name, as the old one may be in use
	var dir := "user://net"
	DirAccess.make_dir_recursive_absolute(dir)
	lib = lib.decompress_dynamic(80_000_000, FileAccess.COMPRESSION_GZIP)
	if FileAccess.get_file_as_bytes(dir + "/" + name) != lib:
		var f := FileAccess.open(dir + "/" + name, FileAccess.WRITE)
		if not f: return false
		f.store_buffer(lib)
		f.close()
	var c := FileAccess.open(dir + "/webrtc.gdextension", FileAccess.WRITE)
	if not c: return false
	c.store_string('[configuration]\nentry_symbol = "webrtc_extension_init"\ncompatibility_minimum = "4.3"\n[libraries]\n%s.x86_64 = "%s"\n' % [os, name])
	c.close()
	_addon = GDExtensionManager.load_extension(dir + "/webrtc.gdextension") == GDExtensionManager.LOAD_STATUS_OK
	return _addon

static func new_id() -> String:
	return PRE + "p" + Crypto.new().generate_random_bytes(12).hex_encode()

static func ok_id(s: Variant) -> bool:
	if not s is String or s.length() != PRE.length() + 25 or not s.begins_with(PRE + "p"): return false
	return s.substr(PRE.length() + 1).is_valid_hex_number()

func start(game: String, host: bool) -> void:
	code = game.to_lower()
	_hosting = host
	if not addon():
		_fail.call_deferred("addon")
		return
	me = new_id()
	_post = Post.new(me)
	_post.refused.connect(func(why: String) -> void:
		if not _relays or why != "offline": _fail(why)) # with boards there is more time, see _process
	_post.mail.connect(_mail)
	_post.opened.connect(_ready_to_go)
	if host: _key = Crypto.new().generate_random_bytes(32)
	else: _own = Crypto.new().generate_rsa(2048)
	if server == SERVER or boards != BOARDS:
		for url: String in boards:
			var r := Relay.new(url)
			_relays.append(r)
			r.listen(me)
			r.mail.connect(_note)
			r.opened.connect(_ready_to_go)

## The first of the servers has answered.
func _ready_to_go() -> void:
	if dead or up: return
	if _hosting: _open_door()
	else:
		if _knocked == INF: _knocked = _now
		_knock()

func _knock() -> void:
	_asked = _now
	_send("OFFER", PRE + code, {"knock": Update.build, "pub": _own.save_to_string(true)})

## Sends a note by every way there is.
func _send(type: String, to: String, p: Dictionary) -> void:
	p["k"] = Crypto.new().generate_random_bytes(6).hex_encode()
	_post.send(type, to, p)
	if _relays: _by_board(type, me, to, p)

func _by_board(type: String, from: String, to: String, p: Dictionary) -> void:
	var m := {"type": type, "src": from, "dst": to, "payload": p}
	if from == me and not p.has("knock"):
		if not _key: return
		m.payload = {"x": lock(JSON.stringify(p), _key)}
	for r in _relays: r.send(to, m)

## A note from a board.
func _note(m: Dictionary) -> void:
	if dead or not m.get("payload") is Dictionary: return
	if m.payload.has("x"):
		var p: Variant = JSON.parse_string(unlock(m.payload.x, _key))
		if not p is Dictionary: return
		m.payload = p
	if m.get("dst") == me: _mail(m)
	elif m.get("dst") == PRE + code and _hosting: _at_door(m)

## Has this note come before, by another way?
func _twice(p: Dictionary) -> bool:
	if not p.get("k") is String: return false
	if _had.has(p.k): return true
	if _had.size() > 500: _had.clear()
	_had[p.k] = true
	return false

static func lock(text: String, key: PackedByteArray) -> String:
	var b := text.to_utf8_buffer()
	var pad := 16 - b.size() % 16
	for i in pad: b.append(pad)
	var iv := Crypto.new().generate_random_bytes(16)
	var a := AESContext.new()
	a.start(AESContext.MODE_CBC_ENCRYPT, key, iv)
	return Marshalls.raw_to_base64(iv + a.update(b))

static func unlock(text: Variant, key: PackedByteArray) -> String:
	if not text is String or key.size() != 32 or text.length() > 60000: return ""
	var b := Marshalls.base64_to_raw(text)
	if b.size() < 32 or b.size() % 16: return ""
	var a := AESContext.new()
	a.start(AESContext.MODE_CBC_DECRYPT, key, b.slice(0, 16))
	var out := a.update(b.slice(16))
	var pad := out[-1]
	return out.slice(0, out.size() - pad).get_string_from_utf8() if pad >= 1 and pad <= 16 else ""

## Can new players reach us? The server can lose track of a host without the host noticing.
func reachable() -> bool:
	return not _hosting or _relays.any(func(r: Relay) -> bool: return r.open) or _door != null and _door.open and _now - _heard < 20

## The host now and then knocks at its own door, by way of the server.
func _check_door() -> void:
	if not _door or not _door.open or not _post.open: return
	if _now - _heard > 20:
		_heard = _now - 12 # gives the new lines 8 seconds
		_door.redial()
		_post.redial()
	elif _now - _checked >= 5:
		_checked = _now
		_post.send("OFFER", PRE + code, {"self": true})

func _fail(why: String) -> void:
	if dead or up: return
	quit()
	failed.emit(why)

func _in() -> void:
	if up: return
	up = true
	joined.emit()

# ---------- the door ----------
func _open_door() -> void:
	if dead: return
	for r in _relays:
		r.listen(PRE + code)
		if r.open: _in()
	if _door or _now < _door_again: return
	_door_again = _now + 5
	var d := Post.new(PRE + code)
	_door = d
	d.opened.connect(func() -> void:
		if not up: _heard = _now
		_in())
	d.refused.connect(func(why: String) -> void:
		if _door != d: return
		_door = null # a host that crashed keeps the id for a while: the next beat tries again
		if not up and (why != "offline" or not _relays): _fail(why))
	d.mail.connect(func(m: Dictionary) -> void:
		var p: Variant = m.get("payload")
		if m.get("src") == me and p is Dictionary and p.has("self"): _heard = _now
		_at_door(m))

func _at_door(m: Dictionary) -> void:
	var p: Variant = m.get("payload")
	if m.get("type") != "OFFER" or not p is Dictionary or not p.has("knock") or not ok_id(m.get("src")) or _twice(p): return
	var ids := [me] + known.keys()
	if m.src in ids: ids.erase(m.src)
	var say := {"build": Update.build, "full": ids.size() >= room, "players": ids, "k": Crypto.new().generate_random_bytes(6).hex_encode()}
	if p.get("pub") is String and p.pub.length() < 1000:
		var pub := CryptoKey.new()
		if pub.load_from_string(p.pub, true) == OK: say["key"] = Marshalls.raw_to_base64(Crypto.new().encrypt(pub, _key))
	if _door: _door.send("ANSWER", m.src, say)
	if _relays: _by_board("ANSWER", PRE + code, m.src, say)

func _shut_door() -> void:
	for r in _relays: r.forget(PRE + code)
	if _door: _door.close()
	_door = null

# ---------- post ----------
func _mail(m: Dictionary) -> void:
	if dead: return
	var src: Variant = m.get("src")
	var p: Variant = m.get("payload")
	if p is Dictionary and _twice(p): return
	if src is String and src == PRE + code: # the door
		if _knocked == INF or _linking != INF: return
		if m.type == "EXPIRE": # they may be back in a moment
			_nobody += 1
			if _nobody >= 2 and _now - _knocked > 9: _fail("no_game")
		elif m.type == "ANSWER" and p is Dictionary:
			if p.get("build") != Update.build:
				theirs = int(p.build) if p.get("build") is float else 0
				_fail("version")
			elif p.get("full"): _fail("full")
			elif p.get("players") is Array:
				if p.get("key") is String and p.key.length() < 1000: _key = Crypto.new().decrypt(_own, Marshalls.base64_to_raw(p.key))
				_linking = _now
				for id: Variant in p.players.slice(0, MAX - 1):
					if ok_id(id): _link(id)
		return
	if not ok_id(src) or not p is Dictionary or not p.get("tag") is String: return
	var l: Link = links.get(src)
	match m.type:
		"OFFER":
			if not p.get("sdp") is String or not l and links.size() >= MAX + 2: return
			if l and not l.open and l.tag != p.tag and not l.ready and me > src: return # both rang at once: one of the two calls is kept
			if l and l.tag == p.tag: return
			if l: l.close()
			links[src] = Link.new(self, src, p.tag, p.sdp)
		"ANSWER":
			if l and l.tag == p.tag and p.get("sdp") is String: l.describe("answer", p.sdp)
		"CANDIDATE":
			if l and l.tag == p.tag and p.get("m") is String and p.get("c") is String: l.route(p.m, int(p.get("i", 0)), p.c)

func _link(id: String) -> void:
	if id == me or links.has(id): return
	_tried[id] = _now
	links[id] = Link.new(self, id, Crypto.new().generate_random_bytes(4).hex_encode(), "")

# ---------- news ----------
func _news(d: Dictionary) -> String:
	_q += 1
	return JSON.stringify({"t": "s", "f": me, "q": _q, "d": d, "l": links.keys().filter(func(k: String) -> bool: return links[k].open)})

func _cast(text: String) -> void:
	for l: Link in links.values(): l.send(text)

func tell(d: Dictionary) -> void:
	if d.has("g"): # whoever keeps the group also answers the door
		_hosting = d.g != null
		if not _hosting: _shut_door()
	mine.merge(d, true)
	_cast(_news(d))

func _soon() -> void:
	if _due or dead: return
	_due = true
	(func() -> void:
		_due = false
		if not dead: changed.emit()).call_deferred()

func _drop(id: String) -> void:
	if known.erase(id): _soon()
	var l: Link = links.get(id)
	links.erase(id)
	if l: l.close()

func _take(from: String, text: String) -> void:
	var m: Variant = JSON.parse_string(text)
	if not m is Dictionary or not ok_id(m.get("f")) or m.f == me: return
	var id: String = m.f
	var direct := id == from
	if not direct and links.has(id) and links[id].open: return
	if m.get("t") == "bye":
		if known.has(id): _drop(id)
	elif m.get("t") == "s" and m.get("q") is float and m.get("d") is Dictionary:
		if not known.has(id):
			if known.size() >= MAX + 2: return
			known[id] = {pres = {}, seq = {}, links = [], seen = _now}
			_soon()
		var k: Dictionary = known[id]
		k.seen = _now
		for key: String in ["n", "p", "g", "l", "b", "a", "c", "j"]:
			if not m.d.has(key) or k.seq.get(key, -1.0) > m.q: continue
			k.seq[key] = m.q
			if key != "p" and k.pres.get(key) != m.d[key]: _soon()
			k.pres[key] = m.d[key]
		if m.get("l") is Array: k.links = m.l.filter(ok_id).slice(0, MAX + 2)
	else: return
	if direct: # pass it on to anyone who has no direct link to this player
		for l: Link in links.values():
			if l.id != from and not from in known.get(l.id, {links = []}).links: l.send(text)

# ---------- every frame ----------
func _process(dt: float) -> void:
	if dead or not _post: return
	dt = minf(dt, 1)
	_now += dt
	_post.poll(dt)
	if _door: _door.poll(dt)
	for r in _relays: r.poll(dt)
	for l: Link in links.values():
		l.age += dt
		l.pc.poll()
		if links.get(l.id) != l: continue
		var s := l.ch.get_ready_state()
		if s == WebRTCDataChannel.STATE_OPEN:
			if not l.open:
				l.open = true
				l.send(_news(mine))
			while l.ch.get_available_packet_count() > 0: _take(l.id, l.ch.get_packet().get_string_from_utf8())
		elif l.open or l.age > 25 or l.pc.get_connection_state() in [WebRTCPeerConnection.STATE_FAILED, WebRTCPeerConnection.STATE_CLOSED]:
			l.close()
			links.erase(l.id)
	if not up:
		if known: _in()
		elif _linking != INF and _now - _linking > 25: _fail("blocked")
		elif _knocked != INF and _linking == INF:
			if _now - _knocked > 25: _fail("no_game" if _nobody else "silent")
			elif _now - _asked > 3: _knock()
		elif _knocked == INF and _now > 20: _fail("offline")
	_beat += dt
	if _beat < BEAT: return
	_beat = 0
	if not up: return
	var d := mine.duplicate()
	d.erase("p")
	_cast(_news(d))
	if _hosting:
		_open_door()
		_check_door()
	for id: String in known.keys():
		if _now - known[id].seen > GONE:
			_drop(id)
			continue
		# two people who joined at the same moment may have missed each other
		for x: String in known[id].links:
			if x > me and not links.has(x) and _now - _tried.get(x, -INF) > 15: _link(x)

func quit() -> void:
	if dead: return
	_cast(JSON.stringify({"t": "bye", "f": me}))
	dead = true
	_shut_door()
	if _post: _post.close()
	for r in _relays: r.close()
	_leaving = links.values()
	links.clear()
	get_tree().create_timer(.3).timeout.connect(_let_go)

func _let_go() -> void:
	for l: Link in _leaving: l.close()
	_leaving.clear()

func _exit_tree() -> void:
	_leaving.append_array(links.values())
	links.clear()
	_let_go()
