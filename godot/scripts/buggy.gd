class_name Buggy extends Node3D
## The buggy. It faces -z in its own space, and the driver sits on the left.
## yaw is where the nose points. mv is where it is actually going, which lags behind in a drift.

signal keep_off ## you tried to drive on a green
signal bumped(v: float)

const TOP := {"path": 16.5, "fairway": 14.8, "rough": 13.0, "deep": 10.5, "desert": 11.5, "sand": 6.5} ## metres a second. Running is 7.2.
const BOOST := [.6, 1.5] ## seconds of drift for a small and a big boost
var x := 999.0
var y := 0.0
var z := 999.0
var yaw := 0.0
var mv := 0.0
var v := 0.0
var vy := 0.0
var air := false
var steer := 0.0
var roll := 0.0
var idle := 0.0
var drift := 0.0
var charge := 0.0
var boost := 0.0
const ALONE := 2.8 ## how much harder it brakes by itself, metres a second each second: from full speed it stops within about 20 m
var loose := false ## rolling on with nobody at the wheel, after its driver jumped out
var heard := 1.0 ## how loud its knocks are, less when it runs away from you
var snap := true
var lean := Vector3.UP
var others: Array = [] ## other people's buggies, as positions
var wheel: Node3D
var _wheels: Array[Array] = []
const TOOT := .22 ## seconds a horn sounds at least, however short the press
var _horn: AudioStreamPlayer3D
var _blow := 0.0 ## seconds for which it still sounds

func _ready() -> void:
	set_process(false) # only while the horn sounds
	var m: Node3D = load("res://assets/meshes/buggy.scn").instantiate()
	add_child(m)
	var bag: Node3D = load("res://assets/meshes/bag.scn").instantiate()
	bag.transform = Transform3D(Basis(Vector3.RIGHT, .06), Vector3(.22, .69, 1.04)) # leaning back a little
	add_child(bag)
	_face = Dash.fit(self)
	wheel = m.find_child("sw", true, false)
	for i in 4: _wheels.append([m.find_child("h%d" % i, true, false), m.find_child("w%d" % i, true, false)])

## Sounds the horn for this long. Asked again before that is over, it runs on.
func honk(secs := TOOT) -> void:
	if not _horn:
		_horn = Sfx.horn()
		_horn.position = Vector3(0, .6, -1.1)
		add_child(_horn)
	_blow = maxf(_blow, secs)
	if not _horn.playing or not is_processing():
		_loud(1)
		_horn.pitch_scale = .93
		_horn.play()
	set_process(true)

func _loud(k: float) -> void: # from 0 to 1. Near by it is the limit that counts, not the volume
	_horn.volume_linear = maxf(k, 0)
	_horn.max_db = linear_to_db(maxf(k, .001) * Sfx.HORN)

var _face: Label3D ## the display of its radio
var _tuned := 0
func tune_face(station: int) -> void:
	if station == _tuned: return
	_tuned = station
	_face.text = Radio.title(station) if station else "Radio"
	_face.modulate = Dash.LIT if station else Dash.UNLIT

func honking() -> bool: return is_processing()

func _process(dt: float) -> void:
	_blow -= dt
	if _blow <= 0: # it dies away in a moment
		_blow = 0
		_loud(_horn.volume_linear - dt / .05)
		if _horn.volume_linear <= .001: _horn.stop(); set_process(false)
	else:
		_loud(1)
		_horn.pitch_scale = lerpf(_horn.pitch_scale, 1.0, 1 - exp(-dt * 40)) # the discs take a moment to get going

func paint(c: Color) -> void:
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var a := m.get_active_material(i) as BaseMaterial3D
			if a and a.resource_name == "paint":
				var n := a.duplicate()
				n.albedo_color = c
				m.set_surface_override_material(i, n)

static func turned(a: float) -> float:
	return atan2(sin(a), cos(a))

func halt() -> void:
	v = 0; steer = 0; drift = 0; charge = 0; boost = 0; air = false; vy = 0; loose = false; idle = 0; mv = yaw

## Its driver jumps out, and it rolls on for a little.
func let_go() -> void:
	drift = 0; charge = 0; boost = 0; loose = true

func gap(px: float, pz: float) -> float:
	return Course.hyp(px - x, pz - z)

## Leave it somewhere sensible near a point: behind and left of the shot, off the green, sand, tee and water.
## The fifth player of a group and those after them leave theirs on the other side.
func park(px: float, pz: float, dir: float, slot := 0) -> void:
	var far := slot > 3
	var q := 4.6 + slot % 4 * 3.6 + (1.8 if far else 0.0)
	while q < 44:
		for i in 14:
			var a := dir + PI + ((1.05 + (1 if i % 2 else -1) * ceilf(i / 2.0) * .42) * (-1 if far else 1))
			var X := px + sin(a) * q
			var Z := pz - cos(a) * q
			if Course.is_out(X, Z) or Course.d_green(X, Z) < 3.4 or Course.d_bunker(X, Z) < 1.6 or Course.d_tee(X, Z) < 1 or Course.d_lake(X, Z) < 5 or Course.d_house(X, Z) < 2: continue
			if Course.trees_near(X, Z).any(func(t: Dictionary) -> bool: return Course.hyp(t.x - X, t.z - Z) < 2.4): continue
			if others.any(func(o: Vector3) -> bool: return Course.hyp(o.x - X, o.z - Z) < 2.6): continue
			x = X
			z = Z
			yaw = dir
			halt()
			snap = true
			return
		q += 1.5

func drive(dt: float, th: float, st: float, space: bool) -> void:
	var sf := Course.surface(x, z)
	var n := sin(yaw)
	var k := cos(yaw)
	var sl := Course.slope(x, z)
	if loose and not air:
		v -= signf(v) * minf(absf(v), ALONE * dt)
		if absf(v) < .3: halt(); return
	# hold Space in a turn to drift
	if space and drift == 0 and absf(st) > .3 and v > 6: drift = signf(st)
	if drift:
		if v < 4.5:
			drift = 0
			charge = 0
		elif not space:
			var lv := 2 if charge > BOOST[1] else 1 if charge > BOOST[0] else 0
			if lv:
				boost = 1.5 if lv == 2 else .75
			drift = 0
			charge = 0
		elif not air:
			charge += dt * (.75 + .45 * maxf(0, st * drift))
	boost = maxf(0, boost - dt)
	var top: float = TOP.get(sf, 9.0) + (6.5 if boost else 0.0)
	if not air:
		if boost:
			if v < top: v = minf(v + 24 * dt, top)
		elif absf(th) > .08: v += th * (20.0 if th * v < 0 else 9.5 * (1 - .55 * clampf(v / top, 0, 1)) if th > 0 else 5.0) * dt
		else: v -= signf(v) * minf(absf(v), 3.2 * dt)
		if absf(th) > .08 or boost: v -= 9.8 * (sl.x * n - sl.y * k) * .3 * dt
		if v > top: v -= (v - top) * (4.0 if sf == "sand" else 1.8) * dt
		v = maxf(v, -5)
	steer += ((-drift * .18 + st * .2 if drift else st * lerpf(.6, .15, clampf(absf(v) / 15, 0, 1))) - steer) * (1 - exp(-dt * 9))
	var rate := (drift * (1.0 + .6 * st * drift) if drift else v * tan(steer) / 1.65) * (.55 if air else 1.0)
	var to := yaw + rate * dt
	# tyres pull the travel back in line with the nose: hard with grip, slowly in a drift
	var going := to if v < 0 else mv + turned(to - mv) * (1 - exp(-dt * (.5 if air else 2.3 if drift else 11.0)))
	var nx := x + sin(going) * v * dt
	var nz := z - cos(going) * v * dt
	if Course.decks: # a bridge's walls turn it along
		var on := Course.railed(Vector2(x, z), Vector2(nx, nz), .62)
		nx = on.x; nz = on.y
	var stop := Course.is_out(nx, nz)
	for e: float in [-.85, .85]:
		var X := nx + sin(to) * e
		var Z := nz - cos(to) * e
		var ox := x + n * e
		var oz := z - k * e
		var g := Course.d_green(X, Z)
		if g < 1.6 and g < Course.d_green(ox, oz):
			keep_off.emit()
			stop = true
		if Course.pots and Course.d_pot(X, Z) < .5 and Course.d_pot(X, Z) < Course.d_pot(ox, oz): stop = true # a pot is too deep to drive into
		if Course.is_wet(X, Z) and Course.d_lake(X, Z) < Course.d_lake(ox, oz): stop = true
		var w := Course.d_house(X, Z)
		if w < .8 and w < Course.d_house(ox, oz): stop = true
		for t: Dictionary in Course.trees_near(X, Z):
			var d := Course.hyp(X - t.x, Z - t.z)
			if d < .62 + t.tr and d < Course.hyp(ox - t.x, oz - t.z): stop = true
	for o: Vector3 in others:
		var d := Course.hyp(nx - o.x, nz - o.z)
		if d < 1.95 and d < Course.hyp(x - o.x, z - o.z): stop = true
	if stop:
		if absf(v) > 1.2:
			Sfx.play("bump", clampf(absf(v) * .07, .1, .8) * heard)
			bumped.emit(clampf(absf(v) * .08, 0, 1))
		v *= -.35
		drift = 0
		charge = 0
		boost = 0
		mv = yaw
	else:
		x = nx
		z = nz
		yaw = to
		mv = going
		roll += v * dt / .235

## Sits it on the ground, or lets it fly over a crest.
func pose(dt: float, driving: bool) -> void:
	var n := sin(yaw)
	var k := cos(yaw)
	var at := func(f: float, r: float) -> float: return Course.ground(x + n * f + k * r, z - k * f + n * r)
	var h1: float = at.call(.82, 0)
	var h2: float = at.call(-.8, 0)
	var h3: float = at.call(0, .52)
	var h4: float = at.call(0, -.52)
	var s := 1.0 if snap else 1 - exp(-dt * 13)
	snap = false
	var gy := (h1 + h2 + h3 + h4) / 4
	if driving and s < 1 and dt > 0: # leaves the ground when it falls away faster than gravity can follow
		var ny := vy - 15 * dt
		var to := y + ny * dt
		if to > gy + .015:
			y = to
			vy = ny
			air = to > gy + .06
		else:
			if air and ny < -2.2:
				Sfx.play("bump", clampf(-ny * .08, .1, .6) * heard, .85)
				bumped.emit(clampf(-ny * .09, 0, .9))
			var up := clampf((gy - y) / dt, -6, 5.5)
			y = gy
			air = false
			vy = up
	else:
		y += (gy - y) * s
		vy = 0
		air = false
	var f := Vector3(n * 1.62, h1 - h2, -k * 1.62).normalized()
	var r := Vector3(k * 1.04, h3 - h4 + drift * clampf(v * .012, 0, .16), n * 1.04).normalized()
	lean = r.cross(f).normalized()
	r = f.cross(lean)
	var q := Quaternion(Basis(r, lean, -f).orthonormalized())
	quaternion = quaternion.slerp(q, s * .25 if air else s).normalized()
	position = Vector3(x, y, z)
	for i in 4:
		_wheels[i][1].rotation.x = -roll
		if i < 2: _wheels[i][0].rotation.y = -steer
	wheel.rotation = Vector3(-.85, 0, 0)
	wheel.basis = Basis(Vector3.RIGHT, -.85) * Basis(Vector3.BACK, -steer * 3.4)
