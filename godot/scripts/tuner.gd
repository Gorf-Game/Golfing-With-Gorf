class_name Tuner extends RefCounted
## Fetches one live MP3 stream and turns it into sound, on a thread of its own. Radio takes the sound out with take().
## The stream is cut into pieces of about half a second between two MP3 frames, and each piece is decoded by the engine's own MP3 player.
## A frame borrows data from those before it, so a piece also gets a few that were played already. What they give is thrown away, and the seams cannot be heard: every sample is the same as in one go.
const MOST := 30.0 ## seconds kept ahead. Beyond that it reads no further until some has been played
const PIECE := .5
const BORROWS := 1100 ## bytes before a piece that go in with it: a frame borrows up to 511, and the first ones cannot be decoded themselves
const KBPS := [[0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320], [0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160]]
const QUIET := 12.0 ## seconds without a sign of life before it calls again
var state := "tuning" ## tuning, on, or lost when it cannot be reached: it goes on trying
var rate := 0 ## samples a second
var _url := ""
var _thread := Thread.new()
var _lock := Mutex.new()
var _ready: Array[PackedVector2Array] = []
var _ahead := 0 ## samples in _ready
var _stop := false
var _buf := PackedByteArray()
var _frames: PackedInt32Array = [] ## where the frames in _buf begin
var _lead := 0 ## how many of them were played already
var _at := 0 ## how far _buf has been looked through
var _each := 1152 ## samples in a frame

func _init(url: String) -> void:
	_url = url
	_thread.start(_run)

## Lets go of the station. It takes the thread a moment to notice, so ask gone() until it says yes before dropping this.
func stop() -> void: _stop = true

func gone(wait := false) -> bool:
	if _thread.is_started() and (wait or not _thread.is_alive()): _thread.wait_to_finish()
	return not _thread.is_started()

func ahead() -> float:
	return _ahead / float(rate) if rate else 0.0

## The next piece, or nothing.
func take() -> PackedVector2Array:
	_lock.lock()
	var p: PackedVector2Array = _ready.pop_front() if _ready else PackedVector2Array()
	_ahead -= p.size()
	_lock.unlock()
	return p

func _run() -> void:
	var failed := 0
	while not _stop:
		var from := Time.get_ticks_msec()
		_buf.clear(); _frames.clear(); _lead = 0; _at = 0
		_listen(_url, 5)
		failed = 1 if Time.get_ticks_msec() - from > 60_000 else failed + 1
		if failed > 1 or state != "on": state = "lost" if failed > 1 else "tuning"
		var until := Time.get_ticks_msec() + mini(1000 << mini(failed, 6), 30_000)
		while not _stop and Time.get_ticks_msec() < until: OS.delay_msec(20)

func _listen(url: String, hops: int) -> void:
	var tls := url.begins_with("https://")
	if not tls and not url.begins_with("http://"): return
	var rest := url.get_slice("://", 1)
	var host := rest.get_slice("/", 0)
	var path := rest.substr(host.length()) if rest.length() > host.length() else "/"
	var port := 443 if tls else 80
	if ":" in host: port = host.get_slice(":", 1).to_int(); host = host.get_slice(":", 0)
	var c := HTTPClient.new()
	if c.connect_to_host(host, port, TLSOptions.client() if tls else null) != OK: return
	if not _until(c, [HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING]) or c.get_status() != HTTPClient.STATUS_CONNECTED: return
	if c.request(HTTPClient.METHOD_GET, path, ["User-Agent: GolfingWithGorf", "Accept: audio/mpeg", "Icy-MetaData: 0"]) != OK: return
	if not _until(c, [HTTPClient.STATUS_REQUESTING]) or not c.has_response(): return
	if c.get_response_code() in [301, 302, 303, 307, 308]:
		var to := ""
		for h in c.get_response_headers(): if h.to_lower().begins_with("location:"): to = h.substr(9).strip_edges()
		c.close()
		if to.begins_with("/"): to = url.left(url.find("/", 8) if url.find("/", 8) > 0 else url.length()) + to
		if hops > 0: _listen(to, hops - 1)
		return
	if c.get_response_code() != 200: return
	var heard := Time.get_ticks_msec()
	while not _stop and c.get_status() == HTTPClient.STATUS_BODY:
		if ahead() > MOST: OS.delay_msec(100); heard = Time.get_ticks_msec(); continue
		c.poll()
		var b := c.read_response_body_chunk()
		if b: heard = Time.get_ticks_msec(); _eat(b)
		elif Time.get_ticks_msec() - heard > QUIET * 1000: return
		else: OS.delay_msec(10)

## Waits for the connection to get past these. False if that takes too long.
func _until(c: HTTPClient, past: Array) -> bool:
	var end := Time.get_ticks_msec() + 10_000
	while not _stop and Time.get_ticks_msec() < end:
		c.poll()
		if not c.get_status() in past: return true
		OS.delay_msec(10)
	return false

## [bytes, samples a second, samples] of the MP3 frame that begins here, or nothing if none does.
static func frame(b: PackedByteArray, i: int) -> PackedInt32Array:
	if b[i] != 0xff or b[i + 1] & 0xe6 != 0xe2: return [] # layer III only
	var v := (b[i + 1] >> 3) & 3 # 3: MPEG 1, 2: MPEG 2, 0: MPEG 2.5
	var k := b[i + 2] >> 4
	var s := (b[i + 2] >> 2) & 3
	if v == 1 or k == 0 or k == 15 or s == 3: return []
	var hz: int = [44100, 48000, 32000][s] >> (0 if v == 3 else 1 if v == 2 else 2)
	return [(144_000 if v == 3 else 72_000) * int(KBPS[0 if v == 3 else 1][k]) / hz + ((b[i + 2] >> 1) & 1), hz, 1152 if v == 3 else 576]

func _eat(b: PackedByteArray) -> void:
	_buf.append_array(b)
	while _at + 4 <= _buf.size():
		var f := frame(_buf, _at)
		if f and _at + f[0] + 4 > _buf.size(): break # the rest of it, and the start of the next, are still to come
		if not f or not frame(_buf, _at + f[0]) or frame(_buf, _at + f[0])[1] != f[1]: # not a frame, so what came before is of no use either
			if _frames.size() > _lead: _decode()
			_buf = _buf.slice(_at + 1); _at = 0; _frames.clear(); _lead = 0
			continue
		if f[1] != rate:
			_lock.lock(); _ready.clear(); _ahead = 0; rate = f[1]; _lock.unlock()
		_each = f[2]
		_frames.append(_at)
		_at += f[0]
		if (_frames.size() - _lead) * _each >= rate * PIECE: _decode()

func _decode() -> void:
	var all := _frames.size()
	var s := AudioStreamMP3.new()
	s.data = _buf.slice(0, _at)
	var good := roundi(s.get_length() * rate / _each) # the first ones may lack what they borrow, and are left out
	if good > 1:
		var p := s.instantiate_playback()
		p.start(0)
		var out := p.mix_audio(AudioServer.get_mix_rate() / rate, good * _each) # at the stream's own rate
		out = out.slice(maxi(good - (all - _lead), 0) * _each, (good - 1) * _each) # the last one waits for the next piece, as its end can be missing a few samples
		_lock.lock(); _ready.append(out); _ahead += out.size(); _lock.unlock()
		state = "on"
	var keep := all
	while keep > 1 and _at - _frames[keep - 1] < BORROWS: keep -= 1
	keep = maxi(keep - 2, 0)
	var cut := _frames[keep]
	_buf = _buf.slice(cut); _at -= cut
	var left: PackedInt32Array = []
	for i in range(keep, all): left.append(_frames[i] - cut)
	_frames = left; _lead = left.size() - 1
