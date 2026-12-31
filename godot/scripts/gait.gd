class_name Gait
## How a golfer moves on foot: walks, runs, sprints, creeps, slides, jumps, lands, and turns on the spot. For friends and for your own shadow; it works
## everything out from where they are from moment to moment, so nothing about it is sent. Lengths are for a golfer of standard size, on level ground; Hero fits
## them to the body and to the slope. A foot that is down stays where it is while the body goes over it: tests/gait.tscn measures that.

## What each speed looks like, in metres a second. cycle: how far two steps take you. down: for how much of that a foot is on the ground. ahead: how much of its way under you is in front.
## hip: how far below standing the hips are, rise: how far they go up and down, low: when they are lowest. strike, push: how far the toes are up as the foot comes down, and the heel as it leaves. kick: how much further
## the heel then comes up, high: how high the foot swings. arm: how far the arms swing, bend: the elbows, lean: forwards, turn: how far hips and chest turn, wide: from the middle to each foot.
const KEYS := ["at", "cycle", "down", "ahead", "hip", "rise", "low", "strike", "push", "kick", "high", "arm", "bend", "lean", "turn", "wide"]
const PACES := [
	[.3, .55, .66, .50, .012, .004, .03, -.10, .30, 0.0, .03, .10, .22, .01, .03, .105],
	[1.0, 1.10, .62, .50, .022, .012, .03, -.26, .62, 0.0, .035, .30, .28, .03, .08, .09],
	[2.0, 1.62, .55, .49, .034, .020, .04, -.32, .80, .05, .05, .40, .42, .06, .12, .08],
	[3.9, 2.60, .355, .43, .068, .032, .16, -.14, .95, .35, .15, .60, 1.35, .13, .16, .065],
	[7.2, 3.90, .245, .40, .080, .038, .12, .04, 1.10, .75, .27, .95, 1.60, .31, .22, .05]]
const STILL := .35 ## slower than this, the feet stay where they are and step after you
const RISE := 6.0 ## how fast a jump begins, as in Main.HOP

var phase := 0.0 ## in cycles: the left foot comes down at whole numbers, the right one half way between
var led := false ## somebody else counts the steps (see Shade)
var speed := 0.0
var carries := -1 ## the hand with a club in it
var steps: Array[Dictionary] = [{}, {}] ## for Hero.steps: each foot, from the middle of the golfer: at, up, pitch, toes, knee, flat (how far the toes stay on the ground), down
var arms: Array[Dictionary] = [{}, {}] ## for Hero.arms: swing (forwards), bend, out, across
var hip := Vector3.ZERO ## from the ground below them
var lean := Vector3.UP
var chest := 0.0 ## how far it turns to the left
var pelvis := Vector2.ZERO ## the same for the hips, and how far their right side drops
var legs := Vector3.FORWARD ## the way they point, which is not quite where you look when you go sideways
var _was := Vector3.INF
var _vel := Vector3.ZERO
var _pull := Vector3.ZERO ## which way they speed up
var _t := 0.0
var _go := 0.0 ## 0 standing, 1 on the move
var _back := false
var _turn := 0.0 ## from where they look to where the legs point
var _air := 0.0 ## 0 on the ground, 1 off it
var _up := 0.0
var _flew := 0.0
var _climb := 0.0 ## metres a second
var _lead := 0 ## the leg in front in a jump
var _give := 0.0 ## how far the knees give after landing
var _giving := 0.0
var _sliding := 0.0
var _feet: Array = [null, null] ## while standing: {from, to, t, up, pitch}: where each foot is in the world, or is stepping to
var _face := 0.0

static func pace(v: float) -> Dictionary:
	var k := 0
	while k < PACES.size() - 2 and v > PACES[k + 1][0]: k += 1
	var a: Array = PACES[k]; var b: Array = PACES[k + 1]; var t := clampf((v - a[0]) / (b[0] - a[0]), 0, 1); var o := {}
	for i in KEYS.size(): o[KEYS[i]] = lerpf(a[i], b[i], t)
	return o

## How far one step goes at this speed.
static func step_of(v: float) -> float: return pace(v).cycle / 2

func forget() -> void: _was = Vector3.INF

## One foot of a stride. p: where it is in its cycle, 0 as it comes down. Returns how far ahead it is, how high, its pitch, and how flat the toes are.
static func _foot(p: float, g: Dictionary) -> Array:
	var far: float = g.cycle * g.down
	if p < g.down:
		var q: float = p / g.down; var off := clampf((q - .45) / .55, 0, 1)
		return [far * (g.ahead - q), 0.0, g.strike * (1 - smoothstep(0, .22, q)) + g.push * off * off * (1.6 - .6 * off), 1.0]
	var s: float = (p - g.down) / (1 - g.down)
	var from: float = far * (g.ahead - 1); var to: float = far * g.ahead; var fast: float = -g.cycle * (1 - g.down)
	var a := maxf(fast, -1.1) * .55; var b := maxf(fast, -1.1) * .35 # it goes on back a little, and comes back a little before it lands
	var s2 := s * s; var s3 := s2 * s
	var x := (2 * s3 - 3 * s2 + 1) * from + (s3 - 2 * s2 + s) * a + (3 * s2 - 2 * s3) * to + (s3 - s2) * b
	var peak := sin(PI * pow(s, .8))
	return [x, g.high * peak * peak, lerpf(g.push, g.strike, smoothstep(.05, .85, s)) + g.kick * sin(PI * pow(s, .65)) * (1 - s), 1 - smoothstep(0, .25, s)]

## at: where they are, on the ground. yaw: where they look. lift: how high their feet are, or below 0 how far they crouch, to -1.
func move(at: Vector3, yaw: float, lift: float, tall: float, dt: float) -> void:
	_t += dt
	var f := Vector3(sin(yaw), 0, -cos(yaw))
	var gone := Vector3(at.x - _was.x, 0, at.z - _was.z) if _was != Vector3.INF else Vector3.ZERO
	if _was == Vector3.INF or gone.length() > 4: # just put here
		gone = Vector3.ZERO; _vel = Vector3.ZERO; _pull = Vector3.ZERO; _go = 0; _feet = [null, null]; _face = yaw; _up = maxf(lift, 0); _climb = 0; _air = 1.0 if lift > .05 else 0.0
	_was = at
	var before := _vel
	_vel = _vel.lerp(gone / maxf(dt, .001), 1 - exp(-dt * 12))
	_pull = _pull.lerp((_vel - before) / maxf(dt, .001), 1 - exp(-dt * 6))
	speed = _vel.length()
	var way := _vel / speed if speed > .05 else f
	var x := Vector3(-f.z, 0, f.x)
	var low := clampf(-lift, 0, 1)
	_sliding = move_toward(_sliding, 1.0 if low > .4 and speed > 3 else 0.0, dt / .26)

	# where the legs point: sideways they turn part of the way there, and backwards the other part
	var off := f.signed_angle_to(way, Vector3.UP) if speed > STILL else 0.0
	_back = absf(off) > (1.60 if _back else 1.90)
	_turn = lerpf(_turn, clampf(wrapf(off - PI if _back else off, -PI, PI) * .6, -.95, .95) * (1 - _sliding), 1 - exp(-dt * 11))
	legs = f.rotated(Vector3.UP, _turn)

	# in the air
	var high := maxf(lift, 0)
	var flies := high > .03
	if flies:
		if _flew == 0: _lead = 0 if fposmod(phase, 1) >= .5 else 1; _climb = RISE * .9 if high < .5 else 0.0
		_flew += dt
		_climb = lerpf(_climb, clampf((high - _up) / maxf(dt, .001), -9, 9), 1 - exp(-dt * 13))
	elif _flew > 0:
		_giving = minf(clampf(-_climb / RISE, .2, 1.2) * minf(_flew / .3, 1) * lerpf(4.6, 2.4, clampf(speed / 5, 0, 1)), 5)
		if not led: phase = .5 * _lead # that foot is the first down
		_flew = 0
	_up = high
	_air = move_toward(_air, 1.0 if flies else 0.0, dt / (.12 if flies else .15))
	for i in 2: # a spring that does not swing back
		_giving += (-190 * _give - 25 * _giving) * dt / 2; _give += _giving * dt / 2
	_give = clampf(_give, 0, .3)

	# the stride
	var moving := speed > STILL and not _sliding == 1
	if moving and _go == 0 and not led: phase = PACES[0][2] if x.dot(_pull) < 0 else PACES[0][2] + .5 # off on the foot nearer to where they go
	if not moving and _go > 0 and _air < 1: _settle(at, tall, yaw)
	_go = move_toward(_go, 1.0, dt / .10) if moving else 0.0
	var short := lerpf(1, .82, low) * lerpf(1, .76, maxf(1.0 if _back else 0.0, absf(way.dot(f.cross(Vector3.UP)))) * clampf(speed - 1, 0, 1)) # no long steps sideways or backwards
	if not flies and not led: phase = fposmod(phase + gone.length() / tall / maxf(pace(speed / tall).cycle * short, .1), 1)
	var g := pace(speed / tall)
	g.cycle *= short
	var fw := 1.0 if way.dot(legs) >= 0 else -1.0
	var along := absf(way.dot(legs))
	var side := Vector3(-way.z, 0, way.x) * fw # to the right of the way they go, so that the feet never cross
	if speed < STILL: side = x
	var swing := cos(phase * TAU) * _go * fw # the left leg in front, or behind
	var over := sin(phase * TAU) * _go # the weight on the left foot, or on the right
	var stand := _stand(at, tall, yaw, dt) if _go < 1 and _air < 1 else []
	for i in 2:
		var e := -1.0 if i == 0 else 1.0
		var q := _foot(fposmod(phase + i * .5, 1), g)
		var pitch: float = q[2] * along if fw > 0 else -clampf(q[2], -.3, .5) * .7 # backwards the toes come down first
		var o := {at = way * q[0] + side * e * g.wide, up = q[1], pitch = pitch, flat = q[3], down = q[3] == 1}
		if stand: o = _between(stand[i], o, _go)
		if _air > 0: o = _between(o, _leap(i, f if speed < 1 else way * fw, legs.cross(Vector3.UP)), smoothstep(0, 1, _air))
		if _sliding > 0:
			var front := i == 0
			o = _between(o, {at = way * (.74 if front else .34) + x * e * (.07 if front else .13), up = .035 if front else .0, pitch = -.75 if front else -.10, flat = 0.0, down = false}, smoothstep(0, 1, _sliding))
		o.toes = o.get("toes", legs) if stand and _go < .5 else legs
		o.out = lerpf(.20, .07, _go * clampf(speed / 4, 0, 1)); o.knee = legs
		steps[i] = o

	# the body over them
	var s := smoothstep(0, 1, _sliding)
	var breath := sin(_t * 1.6); var idle := sin(_t * .55) * (1 - _go) * (1 - _air)
	var bounce: float = -cos((phase - g.low) * TAU * 2) * g.rise * _go * (1 - _air) * (1 - .6 * low)
	hip = Vector3.UP * (.932 - lerpf(.006, g.hip, _go) * (1 - _air) + bounce - _give - .44 * low - .25 * s + breath * .002 * (1 - _go))
	hip += -f * (.16 * low + .15 * s) - x * (over * .022 + idle * .018)
	var into := (_pull * .011).limit_length(.17) * (1 - _air) * (1 - s) # into the start, the stop or the bend
	lean = Vector3.UP + way * g.lean * _go * (1 - s) * (1 - .5 * _air) * (1.0 if fw > 0 else .35) + into + f * (.45 * low * (1 - s) + _give * 1.3 + breath * .004)
	lean += -way * .85 * s + x * (over * .012 + idle * -.014)
	lean = lean.normalized()
	chest = swing * g.turn * (1 - _air) * (1 - s)
	pelvis = Vector2(-swing * g.turn * .75, over * lerpf(.03, .09, clampf(speed / 5, 0, 1))) * (1 - _air) * (1 - s)
	for i in 2:
		var e := -1.0 if i == 0 else 1.0
		var fore := -swing * (1.0 if i == 0 else -1.0) # this arm goes with the other leg
		var a := {swing = .02 + g.arm * (fore * .85 - .12 * clampf(speed / 6, 0, 1)) * _go + breath * .010, bend = lerpf(.16, g.bend, _go) + fore * g.arm * .38 * _go, out = lerpf(.13, .17, _go), across = clampf(speed - 2, 0, 4) * .10 * _go}
		a.swing += low * .35 + _give * 1.2; a.bend += low * .5 + _give * 2.5; a.out += _give * 1.4
		if _air > 0:
			var u := clampf(_climb / RISE, -1, 1); var run := clampf(speed / 4, 0, 1)
			var stood := {swing = _key(u, 1.25, .75, .25), bend = _key(u, .75, .55, .75), out = _key(u, .25, .55, .50), across = 0.0}
			var ahead := 1.0 if i != _lead else -1.0
			var ran := {swing = ahead * _key(u, .95, .75, .35) + .05, bend = _key(u, 1.3, 1.0, .9), out = _key(u, .25, .50, .45), across = .15}
			a = _mix(a, _mix(stood, ran, run), smoothstep(0, 1, _air))
		if s > 0: a = _mix(a, {swing = -.62 if i == 0 else .75, bend = .30 if i == 0 else .6, out = .55, across = 0.0}, s)
		arms[i] = a
	if carries >= 0: # that arm swings less, and the wrist keeps the club from waving about
		var a := arms[carries]; var fair := lerpf(1, .55, _go * (1 - s))
		var mean: float = .02 - g.arm * .12 * clampf(speed / 6, 0, 1) * _go; var bent: float = lerpf(.16, g.bend, _go)
		a.swing = mean + (a.swing - mean) * fair; a.bend = bent + (a.bend - bent) * fair
		var line := lerpf(1.0, 1.55, maxf(clampf((speed - 2) / 2.5, 0, 1) * _go, _air))
		a.club = clampf(line - a.swing - a.bend, -.25, 1.15)

static func _mix(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var o := {}
	for k: String in b: o[k] = lerpf(a[k], b[k], t)
	return o

static func _between(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var o := a.duplicate(); o.at = (a.at as Vector3).lerp(b.at, t); o.down = b.down if t > .5 else a.down
	for k: String in ["up", "pitch", "flat"]: o[k] = lerpf(a[k], b[k], t)
	return o

## From leaving the ground (u is 1) over the top (0) to just before landing (-1).
static func _key(u: float, off: float, top: float, down: float) -> float:
	return lerpf(top, off, smoothstep(0, 1, u)) if u > 0 else lerpf(top, down, smoothstep(0, 1, -u))

## Where a foot is in a jump, below the height the jump has reached.
func _leap(i: int, f: Vector3, x: Vector3) -> Dictionary:
	var u := clampf(_climb / RISE, -1, 1); var run := clampf(speed / 4, 0, 1); var e := -1.0 if i == 0 else 1.0
	var stood := {far = _key(u, -.03, -.02, .05), up = _key(u, 0, .24, .0), pitch = _key(u, .80, .55, .10)}
	stood.up += .05 * (1 - absf(u)) * (1 if i == _lead else 0)
	var ran := {far = _key(u, .20, .36, .30), up = _key(u, .24, .34, .02), pitch = _key(u, .25, .05, -.22)} if i == _lead else {far = _key(u, -.44, -.40, -.16), up = _key(u, .0, .22, .20), pitch = _key(u, 1.05, 1.25, .85)}
	var o := _mix(stood, ran, run)
	return {at = f * o.far + x * e * lerpf(.12, .085, run), up = o.up, pitch = o.pitch, flat = 0.0, down = false}

## They have just come to a stop: the feet are where the last step left them.
func _settle(at: Vector3, tall: float, _yaw: float) -> void:
	for i in 2:
		if steps[i]: _feet[i] = {spot = at + steps[i].at * tall, up = steps[i].up, pitch = steps[i].pitch, toes = steps[i].toes, t = -1.0}

## Standing. A foot steps to its place when the body has gone too far from it or turned too far, one after the other.
func _stand(at: Vector3, tall: float, yaw: float, dt: float) -> Array:
	var f := Vector3(sin(yaw), 0, -cos(yaw)); var x := Vector3(-f.z, 0, f.x); var out := []
	for i in 2:
		var e := -1.0 if i == 0 else 1.0
		var best := at + (x * e * .115 + f * (.015 if i == 0 else -.015)) * tall
		if _feet[i] == null or _go > 0 or _air > .5: _feet[i] = {spot = _feet[i].spot if _feet[i] and _go > 0 else best, up = 0.0, pitch = 0.0, toes = _feet[i].toes if _feet[i] and _go > 0 else f, t = -1.0}
		var o: Dictionary = _feet[i]; var other: Variant = _feet[1 - i]
		var wrong := Vector2(o.spot.x - best.x, o.spot.z - best.z).length() / tall
		if o.t < 0 and _go == 0 and (o.up > .02 or absf(o.pitch) > .1 or (wrong > .11 or absf((o.toes as Vector3).signed_angle_to(f, Vector3.UP)) > .55) and (other == null or other.t < 0)):
			o.t = 0.0; o.from = o.spot; o.was = o.toes; o.up0 = o.up; o.pitch0 = o.pitch; o.far = wrong
		if o.t >= 0:
			o.t = minf(o.t + dt / lerpf(.20, .30, clampf(o.far / .4, 0, 1)), 1.0)
			var k := smoothstep(0, 1, o.t)
			o.spot = (o.from as Vector3).lerp(best, k); o.toes = (o.was as Vector3).slerp(f, k).normalized() if (o.was as Vector3).dot(f) > -.98 else f
			o.up = lerpf(o.up0, 0, k) + sin(PI * o.t) * .045; o.pitch = lerpf(o.pitch0, 0, k) + sin(PI * o.t) * .30 * (1 - o.t)
			if o.t >= 1: o.t = -1.0; o.up = 0.0; o.pitch = 0.0
		var from := (o.spot - at) / tall as Vector3; from.y = 0
		out.append({at = from, up = o.up, pitch = o.pitch, toes = o.toes, flat = 1.0, down = o.t < 0})
	return out
