extends Node
## Plays the sounds in assets/sounds, which tools/sounds.py makes or, for the clubs, the crack of a perfect shot, the birds and the ball's splash, cuts from recordings. Most have a few versions, and no two plays are at quite the same pitch.
const LONG := ["wind", "trees", "brook", "motor", "tyres"]
## Each kind of sound has a volume of its own. Anything not named here counts as a shot.
const KINDS := ["Master", "Nature", "Shots", "Buggy", "Radio", "Steps"]
const KIND := {"wind": "Nature", "trees": "Nature", "brook": "Nature", "bird": "Nature", "flutter": "Nature", "motor": "Buggy", "tyres": "Buggy", "bump": "Buggy", "horn": "Buggy", "step": "Steps", "stepsand": "Steps", "paper": "Steps", "click": "Steps", "chime": "Steps"}
const FIRST := {"Master": .2, "Nature": 1.0, "Shots": 1.0, "Buggy": 1.0, "Radio": 1.0, "Steps": 1.0} ## where the sliders start, 0 to 1. A new player gets it soft: George found .4 still too loud.
const ONCE := .4 ## where it started up to Build 91, which is the build in the first alpha download
var level := FIRST.duplicate()
## The clubs bring the sound of their own swing: how many seconds of it come before the hit.
const LEAD := {"driver": .098, "wood": .121, "iron": .079}
const QUIET := .53 ## the sounds of grass, sand and a mishit are fuller than the recordings, so they are held back to match
const SOFTER := .66 ## what a perfect shot adds is made to match the driver, and the other clubs are quieter
const PLUNGE := .4 ## the ball going into water is kept quiet, as George asked: about half as loud as the splash it replaced
const LOUD := 1.8 ## how far a full strike may go over the level it was made at: a real crack is so short that it needs it to carry
var _all := {} ## name: the versions of it
var _last := {}
var _run := {} ## the ones that run all the time
var _bird := 4.0
var _blow := 2.0
var _near := 0.0 ## how close the trees are, 0 to 1
var _near_now := 0.0
var muted := false:
	set(v):
		muted = v
		AudioServer.set_bus_mute(0, v)

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	# loud hits are held just under the limit instead of crackling
	var lid := AudioEffectHardLimiter.new()
	lid.ceiling_db = -.5
	AudioServer.add_bus_effect(0, lid)
	for k: String in KINDS:
		if AudioServer.get_bus_index(k) >= 0: continue
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, k)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	for k: String in KINDS: set_level(k, FIRST[k]) # until the settings are read
	for f in ResourceLoader.list_directory("res://assets/sounds"):
		if not f.ends_with(".ogg"): continue
		_all.get_or_add(f.get_slice("_", 0), []).append(load("res://assets/sounds/" + f))
	for n: String in LONG:
		var p := AudioStreamPlayer.new()
		(_all[n][0] as AudioStreamOggVorbis).loop = true
		p.stream = _all[n][0]
		p.volume_linear = 0
		p.bus = KIND.get(n, "Shots")
		add_child(p)
		p.play(randf() * p.stream.get_length() * .9)
		_run[n] = p

## Loudness goes with the square of the slider, so that halfway sounds about half as loud.
func set_level(kind: String, v: float) -> void:
	level[kind] = clampf(v, 0, 1)
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(kind), level[kind] * level[kind])

## Whether nothing of this kind can be heard at all.
func silent(kind: String) -> bool: return muted or level[kind] == 0 or level.Master == 0

## Lets you hear what a slider does.
func sample(kind: String) -> void:
	match kind:
		"Nature": play("bird", .3)
		"Buggy":
			var p := AudioStreamPlayer.new()
			p.stream = _all.motor[0]
			p.bus = "Buggy"
			p.volume_linear = .09
			add_child(p)
			p.play()
			var t := p.create_tween()
			t.tween_interval(.7)
			t.tween_property(p, "volume_linear", 0.0, .3)
			t.tween_callback(p.queue_free)
		"Radio": pass # you hear it if it is on
		"Steps":
			play("step", .15)
			get_tree().create_timer(.45).timeout.connect(play.bind("step", .15))
		_: play("hitiron", .8)

## Plays one of the versions of a sound, never the same one twice running.
func play(name: String, vol := 1.0, pitch := 1.0) -> void:
	if muted or vol < .004: return
	var l: Array = _all[name]
	var i := randi() % l.size()
	if l.size() > 1 and i == _last.get(name, -1): i = (i + 1) % l.size()
	_last[name] = i
	var p := AudioStreamPlayer.new()
	p.stream = l[i]
	p.bus = KIND.get(name, "Shots")
	p.volume_linear = minf(vol, LOUD)
	p.pitch_scale = pitch * randf_range(.97, 1.03)
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()

## Which recording a shot takes. A flop or a bump and run is a soft touch, like a putt, and any other wedge sounds like an iron.
func kind_of(club: Dictionary) -> String:
	return "putt" if club.putt or club.get("shot") in ["flop", "bump"] else "driver" if club.get("n", "").begins_with("Driver") else "wood" if club.h == "wood" else "iron"

func _hard(power: float) -> float: return pow(clampf(.12 + .88 * power, 0, 1), .9) * LOUD

## Club on ball. power runs from 0 to about 1, miss from 0 for the middle of the face to 1 for its edge. A perfect shot, the right speed and dead straight, has a crack of its own on top: snooker balls with a driver or a wood, a finger snap with the rest.
func strike(club: Dictionary, power: float, lie: String, miss: float, vol := 1.0, perfect := false) -> void:
	if club.putt:
		play("hitputt", (.35 + 1.2 * power) * vol, .97 + power * .06)
		return
	var hard := _hard(power) * vol
	var deadened: float = {"rough": .75, "deep": .45, "sand": .25, "desert": .85}.get(lie, 1.0) # grass or sand gets between the club and the ball
	var kind := kind_of(club)
	play("hit" + kind, hard * deadened * (1 - miss * .55), (.93 + .09 * power) * (1 - miss * .05))
	if perfect:
		if kind in ["driver", "wood"]: play("clack", hard * deadened)
		else: play("snap", hard * deadened * SOFTER)
	hard *= QUIET
	if miss > .3: play("thin", hard * deadened * miss * .7)
	if lie == "sand": play("sand", hard)
	elif lie in ["rough", "deep"]: play("rough", hard * (.6 if lie == "rough" else 1.0), 1.0 if lie == "rough" else .85)

func land(on: String, v: float, vol := 1.0) -> void:
	var k := pow(clampf(v / 24, .004, 1), .65) * .85
	play("plug" if on == "sand" else "land", k * vol * (.6 if on in ["rough", "deep"] else 1.0), 1.12 - k * .17)

## Leaves the player alone when nothing has changed: every change costs the sound system some work.
func _tune(n: String, vol: float, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = _run[n]
	if absf(p.volume_linear - vol) > .002 or vol == 0 and p.volume_linear > 0: p.volume_linear = vol
	if absf(p.pitch_scale - pitch) > .004: p.pitch_scale = pitch

var _led := false ## the recorded swing has been started for this downswing

## Call every frame with the swing under way, or null. Starts the sound of the club coming down so that it ends as the club reaches the ball.
func swing(sw: Swing) -> void:
	if not sw or sw.w > 0 or sw.a > sw.top - .05: _led = false
	elif not sw.done and not _led and sw.due() < LEAD.get(kind_of(sw.club), 0.0):
		_led = true
		play("to" + kind_of(sw.club), _hard(sw.speed()))

const HORN := .3 ## how loud the horn is to whoever sits in the buggy, next to 1 for a full strike
## The horn of one buggy, to hang on it: it sounds from where the buggy is, and fades with the distance. Buggy.honk plays it.
func horn() -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = _all.horn[0]
	(p.stream as AudioStreamOggVorbis).loop = true
	p.bus = KIND.horn
	p.unit_size = 10 # it gets quieter from 10 / HORN metres on
	p.max_distance = 260 # and gone here
	p.panning_strength = .6
	return p

## The buggy's motor and tyres.
func motor(v: float, boost: bool, air: bool, drift: bool) -> void:
	var k := minf(v, 16) / 16
	_tune("motor", 0.0 if v < .1 else .03 + k * .07, .55 + k * 1.05 + (.12 if boost else 0.0))
	_tune("tyres", 0.0 if air else k * (.42 if drift else .22), .7 + k * .55 + (.25 if drift else 0.0))

func breeze(speed: float) -> void:
	_blow = speed

## near: how close you are to trees, 0 to 1.
func woods(near: float) -> void:
	_near = near

## near: how close you are to a stream, 0 to 1.
func stream(near: float) -> void:
	_run_by = near
var _run_by := 0.0

func _process(dt: float) -> void:
	_near_now += (_near - _near_now) * (1 - exp(-dt * .8))
	var w := clampf(_blow / 8, 0, 1)
	_tune("wind", .05 + .30 * w * w)
	_tune("trees", (.03 + .16 * w) * (.35 + .65 * _near_now))
	_tune("brook", lerpf(_run.brook.volume_linear, .09 * _run_by * _run_by, 1 - exp(-dt * 3))) # quiet: right beside it about as loud as the wind
	_bird -= dt
	if _bird < 0:
		_bird = randf_range(5, 17) * (3.0 if Course.bare else 1.0) # few sing in winter
		play("bird", randf_range(.015, .06), randf_range(.95, 1.05))
