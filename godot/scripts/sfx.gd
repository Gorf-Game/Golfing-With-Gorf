extends Node
## All sound is made here from noise and tones, so there are no sound files.
const RATE := 32000
var _noise := PackedFloat32Array()
var _cache := {}
var _whoosh: AudioStreamPlayer
var _motor: AudioStreamPlayer
var _tyres: AudioStreamPlayer
var _bird := 3.0
var muted := false:
	set(v):
		muted = v
		AudioServer.set_bus_mute(0, v)

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var r := RandomNumberGenerator.new()
	r.seed = 3
	_noise.resize(RATE * 2)
	for i in _noise.size():
		_noise[i] = r.randf_range(-1, 1)
	_loop(260, .3, true, .16)
	_whoosh = _loop(420, .9, false, 0.0)
	_tyres = _loop(420, .4, true, 0.0)
	var hum := PackedFloat32Array()
	hum.resize(RATE) # whole waves, so it loops without a click
	for i in RATE:
		var t := fposmod(i * 100.0 / RATE, 1)
		hum[i] = absf(t * 4 - 2) - 1
	_motor = AudioStreamPlayer.new()
	_motor.stream = _wav(hum, true)
	_motor.volume_linear = 0
	add_child(_motor)
	_motor.play()
	# the ones used in a swing are made now, so the first shot does not stutter
	for q: Array in [[3200, 1.3, .05], [950, 2.0, .09], [420, 1.0, .09], [260, 1.0, .09]]:
		_burst(q[0], q[1], q[2])

func _band(f: float, q: float, n: int, low := false) -> PackedFloat32Array:
	var w := TAU * f / RATE
	var al := sin(w) / (2 * q)
	var c := cos(w)
	var a0 := 1 + al
	var b0 := (1 - c) / 2 / a0 if low else al / a0
	var b1 := (1 - c) / a0 if low else 0.0
	var b2 := b0 if low else -al / a0
	var a1 := -2 * c / a0
	var a2 := (1 - al) / a0
	var x1 := 0.0; var x2 := 0.0; var y1 := 0.0; var y2 := 0.0
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var x := _noise[i % _noise.size()]
		var y := b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
		x2 = x1; x1 = x; y2 = y1; y1 = y
		out[i] = y
	return out

func _wav(d: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var peak := .001
	for v in d: peak = maxf(peak, absf(v))
	var b := PackedByteArray()
	b.resize(d.size() * 2)
	for i in d.size(): b.encode_s16(i * 2, int(d[i] / peak * 32000))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = b
	s.set_meta("peak", peak)
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = d.size()
	return s

func _loop(f: float, q: float, low: bool, vol: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var d := _band(f, q, RATE * 2, low)
	for i in 3200: # blend the ends together
		d[d.size() - 1 - i] = lerpf(d[3200 - i], d[d.size() - 1 - i], i / 3200.0)
	p.stream = _wav(d, true)
	p.volume_linear = vol
	add_child(p)
	p.play()
	return p

func _play(s: AudioStream, vol: float) -> void:
	if muted or vol < .001: return
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_linear = minf(vol * float(s.get_meta("peak")), 1)
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()

func _burst(f: float, q: float, length: float) -> AudioStreamWAV:
	var key := [f, q, length]
	if not _cache.has(key):
		var n := int(length * RATE)
		var d := _band(f, q, n)
		for i in n: d[i] *= pow(.0006, float(i) / n)
		_cache[key] = _wav(d)
	return _cache[key]

## A burst of filtered noise.
func hit(f: float, q: float, vol: float, length: float) -> void:
	_play(_burst(f, q, length), vol)

## A tone that slides from one pitch to another.
func tone(from: float, to: float, vol: float, length: float) -> void:
	var key := [from, to, length, "t"]
	if not _cache.has(key):
		var n := int(length * RATE)
		var d := PackedFloat32Array()
		d.resize(n)
		var ph := 0.0
		for i in n:
			var t := float(i) / n
			ph += TAU * from * pow(to / from, t) / RATE
			d[i] = sin(ph) * pow(.002, t)
		if from > 2000: return _play(_wav(d), vol)
		_cache[key] = _wav(d)
	_play(_cache[key], vol)

func strike(p: float) -> void:
	hit(3200, 1.3, .9 * p + .1, .05)
	hit(950, 2.0, .8 * p + .08, .09)
	tone(170, 70, .45 * p, .13)

## Leaves the player alone when nothing has changed: every change costs the sound system some work.
func _tune(p: AudioStreamPlayer, what: StringName, v: float) -> void:
	if absf(p.get(what) - v) > .0004: p.set(what, v)

func swing(speed: float) -> void:
	var s := clampf(speed / 17, 0, 1)
	_tune(_whoosh, &"volume_linear", s * s * .55)
	_tune(_whoosh, &"pitch_scale", .55 + s * 1.9)

## The buggy's motor and tyres.
func motor(v: float, boost: bool, air: bool, drift: bool) -> void:
	_tune(_motor, &"pitch_scale", (70 + v * 21 + (90 if boost else 0) + (60 if air else 0)) / 100)
	_tune(_motor, &"volume_linear", .012 + minf(v, 15) * .0022 if v > .1 else 0.0)
	_tune(_tyres, &"volume_linear", 0.0 if air else minf(v, 15) * .016 * (2.2 if drift else 1.0))
	_tune(_tyres, &"pitch_scale", clampf(((900 if drift else 220) + v * 45) / 700, .3, 3))

func _process(dt: float) -> void:
	_bird -= dt
	if _bird < 0:
		_bird = randf_range(3, 11)
		var f := randf_range(2600, 4100)
		for i in randi_range(2, 5):
			tone(f * randf_range(1, 1.15), f * randf_range(.8, 1.2), .02, .09)
			await get_tree().create_timer(.14).timeout
