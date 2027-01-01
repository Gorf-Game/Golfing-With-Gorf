class_name Radio extends Node3D
## The radio on the dashboard of every buggy. It plays live stations from the internet, straight from the station to each player.
## A buggy's radio is the same for everybody: whoever sits in it can change it, and all who are near hear it from where the buggy is.
## Only one station is ever fetched, that of the buggy you sit in or else the nearest one that plays.
## Before adding a station, read what it says about being played in other apps. SomaFM and laut.fm do not allow it. It has to be an MP3 stream.
const STATIONS := [
	["Classic Country", "Heartland Public Radio, hpr.org", "https://us2.maindigitalstream.com/ssl/7735"],
	["Old-Time Country", "Heartland Public Radio, hpr.org", "https://us2.maindigitalstream.com/ssl/7713"],
	["Bluegrass Country", "WAMU 88.5 HD2, bluegrasscountry.org", "https://ice24.securenetsystems.net/WAMU2"]]
static var stations: Array = STATIONS ## others for the tests
const ALONE := "me" ## what your buggy goes by when you play alone
const LOUD := .3 ## to whoever sits in the buggy, next to 1 for a full strike
const REACH := 45.0 ## metres at which it can still be heard
const FIRST := 2.0 ## seconds that must have come in before it plays, so that a hitch on the line is not heard
const LINGER := 10.0 ## seconds it stays tuned in with nobody near: you may be back soon, or only the camera went after the ball
var set_to := {} ## buggy: [how often it was changed, which station, 0 for off]. A buggy goes by the id of its owner, or by its number if it is shared
var party: Party
var playing := 0 ## the station that is tuned in
var _net: Net
var _tuner: Tuner
var _old: Array[Tuner] = [] ## those that are still letting go
var _out := AudioStreamPlayer3D.new()
var _gain := 0.0
var _rest := PackedVector2Array()
var _filling := true
var _away := 0.0

func _init(p: Party) -> void:
	party = p
	_out.bus = "Radio"
	_out.unit_size = 1.5 # it gets quieter from 1.5 / LOUD metres on
	_out.max_distance = REACH
	_out.panning_strength = .5
	add_child(_out)

func station(buggy: String) -> int: return set_to[buggy][1] if set_to.has(buggy) else 0

static func title(i: int) -> String: return stations[i - 1][0] if i else "Off"

## On to the next station, and off after the last. Returns the one it is at now.
func press(buggy: String) -> int:
	var i := (station(buggy) + 1) % (stations.size() + 1)
	set_to[buggy] = [set_to[buggy][0] + 1 if set_to.has(buggy) else 1, i]
	if party.net: party.net.tell({"j": set_to})
	return i

## What somebody sent. Nothing in it is trusted.
static func check(x: Variant) -> Dictionary:
	var out := {}
	if not x is Dictionary or x.size() > 24: return out
	for k: Variant in x:
		var q: Variant = x[k]
		if not (Net.ok_id(k) or k is String and k.length() == 1 and k in "0123") or not q is Array or q.size() != 2: continue
		if not q.all(func(n: Variant) -> bool: return (n is float or n is int) and is_finite(n)): continue
		out[k] = [clampi(int(q[0]), 0, 1_000_000), clampi(int(q[1]), 0, stations.size())]
	return out

func _hear() -> void:
	if party.net != _net: # another group, or none: everything starts switched off
		_net = party.net
		set_to.clear()
	if not _net: return
	var news := false
	for id: String in _net.known:
		var all := check(_net.known[id].pres.get("j"))
		for k: String in all:
			if k.length() > 1 and k != _net.me and not _net.known.has(k): continue
			if set_to.has(k) and (all[k][0] < set_to[k][0] or all[k][0] == set_to[k][0] and all[k][1] <= set_to[k][1]): continue # of two who pressed at once, the higher number has it
			set_to[k] = all[k]
			news = true
	if news: _net.tell({"j": set_to}) # so that those who come later hear of it from everyone

## Called every frame. carts: {buggy: the Buggy}. ear: where you listen from. inside: the one you sit in, or "".
func follow(dt: float, carts: Dictionary, ear: Vector3, inside: String) -> void:
	_hear()
	var best := ""
	var d := REACH
	for k: String in carts:
		carts[k].tune_face(station(k))
		if not station(k): continue
		var q := 0.0 if k == inside else ear.distance_to(carts[k].position)
		if q < d: best = k; d = q
	if inside and station(inside) == 0 and carts.has(inside): _away = LINGER # you switched it off
	if best:
		_away = 0
		_out.position = carts[best].position + carts[best].basis * Vector3(0, .95, -.65)
		_tune(station(best))
	elif playing:
		_away += dt
		if _away >= LINGER or Sfx.silent("Radio"): _tune(0)
	if playing and Sfx.silent("Radio"): _tune(0) # nobody would hear it, so the station is not bothered
	_feed(dt, best != "")

func _tune(i: int) -> void:
	if i == playing or i and Sfx.silent("Radio"): return
	playing = i
	if _tuner: _tuner.stop(); _old.append(_tuner)
	_tuner = Tuner.new(stations[i - 1][2]) if i else null
	_out.stop()
	_rest.clear(); _filling = true; _gain = 0

## What to say about it: whether it is still looking, or cannot find the station.
func state() -> String:
	return "" if not _tuner else "lost" if _tuner.state == "lost" and _filling else "tuning" if _filling else "on"

func _feed(dt: float, near: bool) -> void:
	_old = _old.filter(func(t: Tuner) -> bool: return not t.gone())
	if not _tuner: return
	if _filling:
		if _tuner.ahead() < FIRST: return
		_filling = false; _gain = 0
		var g := AudioStreamGenerator.new()
		g.mix_rate = _tuner.rate; g.buffer_length = 1.0 # a long frame must not make a gap
		_out.stream = g
		_out.play()
	_gain = move_toward(_gain, 1.0 if near else 0.0, dt / .5)
	_out.volume_linear = _gain
	_out.max_db = linear_to_db(maxf(_gain * LOUD, .0001)) # near by it is this that counts
	if int((_out.stream as AudioStreamGenerator).mix_rate) != _tuner.rate: _filling = true; _out.stop(); return
	var to := _out.get_stream_playback() as AudioStreamGeneratorPlayback
	if not to: return
	var room := to.get_frames_available()
	while room > 0:
		if not _rest: _rest = _tuner.take()
		if not _rest: break
		var n := mini(room, _rest.size())
		to.push_buffer(_rest.slice(0, n))
		_rest = _rest.slice(n)
		room -= n
	if not _rest and room >= (_out.stream as AudioStreamGenerator).mix_rate * .9: _filling = true; _out.stop() # it has run dry

func _exit_tree() -> void:
	if _tuner: _tuner.stop(); _old.append(_tuner); _tuner = null
	for t in _old: t.gone(true)
	_old.clear()
