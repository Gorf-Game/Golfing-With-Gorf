class_name Swing extends RefCounted
## The weighted swing. The mouse moves the hands; the club head is dragged after them with limited force.
## Angles are in radians: positive is taken back, zero is at the ball, negative is through it.

## How fast the mouse must travel, in pixels a second, for 100% power.
const PACE := [["gentle", 1300.0], ["normal", 2000.0], ["fast", 3000.0]]

signal impact

var club: Dictionary
var pace := 1
var held := false
var committed := false
var raw := 0.0 ## where the mouse asks the hands to be
var hand := 0.0
var hv := 0.0
var a := 0.0 ## the club head
var w := 0.0
var top := 0.0
var done := false ## the ball has been struck
var reach := 0.0 ## how far out from the ball line the mouse asks the head to be, in metres
var off := 0.0 ## where the heavy head really is
var ov := 0.0
var pk := 0.0 ## fastest hand speed of the downswing
var rate := 0.0 ## that speed as a share of full power

func reset() -> void:
	raw = 0; hand = 0; hv = 0; a = 0; w = 0; top = 0; done = false; reach = 0; off = 0; ov = 0; pk = 0; rate = 0
	held = false
	committed = false

func max_back() -> float:
	return 1.3 if club.putt else 3.5

func pull() -> float:
	return 14.0 if club.putt else 40.0

func pred(back: float) -> float:
	return sqrt(2 * pull() * maxf(back, 0))

## Hand speed that counts as 100%. A shorter backswing asks for a slower swipe.
func ref_speed() -> float:
	var k: float = PACE[pace][1]
	return .7 * pred(top) * k / 2000 if club.putt else k * .0098 * (.4 + .6 * sqrt(clampf(top / max_back(), 0, 1)))

## Sideways swings the club, up and down moves the head out or in.
func move(dx: float, dy: float) -> void:
	if not done:
		reach = clampf(reach - dy * (.00035 if club.putt else .0006), -.065, .065)
	raw = clampf(raw + dx * (.0036 if club.putt else .0098), -3.3, max_back())

func release() -> void:
	held = false
	if w < -1.5 and a < top - .1:
		committed = true

## Putting the club back down without a shot. Returns true once it is there.
func relax(dt: float) -> bool:
	raw = 0; reach = 0; ov = 0; w = 0
	off *= exp(-dt * 7)
	hand -= hand * (1 - exp(-dt * 7))
	a += (hand - a) * (1 - exp(-dt * 9))
	return a < .02

func step(dt: float) -> void:
	var h0 := hand
	if committed:
		raw = maxf(raw - dt * 14, -3.3)
	hand += (raw - hand) * (1 - exp(-dt / .03))
	hv = lerpf(hv, (hand - h0) / dt, 1 - exp(-dt / .02))
	if not done and held:
		pk = 0.0 if hv > .4 else maxf(pk, -hv)
	var limit: float
	if hand < a:
		limit = pull() * (1.0 if club.putt else clampf(.65 + .55 * pk / ref_speed(), .8, 1.5))
	else:
		limit = 12.0 if club.putt else 19.0 # slower to lift than to swing down
	ov += (130 * (reach - off) - 15 * ov) * dt
	off = clampf(off + ov * dt, -.075, .075) # loose on purpose: a late correction overshoots
	w += clampf(150 * (hand - a) + 20 * (hv - w), -limit, limit) * dt
	var a0 := a
	a += w * dt
	if a > max_back() + .08:
		a = max_back() + .08
		w = minf(w, 0)
	if a < -3.5:
		a = -3.5
		w = 0
	if done:
		return
	top = maxf(top, a)
	if a0 > 0 and a <= 0 and top > (.03 if club.putt else .12) and w < -.25:
		rate = pk / ref_speed()
		done = true
		impact.emit()
	elif a < 0:
		a = 0
		w = 0
		if top < .12:
			raw = maxf(raw, 0)

## Sends the ball off. Returns what happened: power, a note, and in degrees where it starts and what tilts its spin (positive curves right). mess is the random part of a bad lie, -0.5 to 0.5.
func strike(ball: Ball, aim: float, uphill: float, across: float, lie: String, mess: float) -> Dictionary:
	# low (pulled in) draws then hooks, high (pushed out) fades then slices
	var q := signf(off) * clampf((absf(off) - .008) / .055, 0, 1)
	var u := q * q
	var putt: bool = club.putt
	var eff := pred(top) / pred(max_back()) * clampf(pow(rate, .8), .22, 1.3 if putt else 1.08)
	var late := 0.0 if putt else clampf((rate - 1.3) * 10, 0, 6) # past 130% the hands outrun the club and the face stays open
	var wild := mess * 3 if lie in ["deep", "rough"] else 0.0
	const D := PI / 180
	var dir := aim + (late * .8 + wild + (off * 60 if putt else q * 1.5)) * D
	var hard_tilt := late * 2.6
	var path_tilt := 0.0 if putt else q * (48 if club.h == "wood" else 40)
	var slope_tilt := 0.0 if putt else -across * .9
	var lean := clampf(hard_tilt + (path_tilt + slope_tilt), -55, 55)
	var tilt := lean * D
	var sp: float = club.v * (eff if putt else pow(eff, .82)) * (1.0 if putt else Course.LIE[lie]) * (1 - (.12 if putt else .16) * u)
	var la := 0.0 if putt else maxf(club.l * (1 - .14 * u) + uphill * .75, 3) * D
	ball.vx = sin(dir) * cos(la) * sp
	ball.vy = sin(la) * sp
	ball.vz = -cos(dir) * cos(la) * sp
	var s: float = club.s * PI / 30 * (.65 if lie == "rough" else .45 if lie == "deep" else 1.0) * sqrt(eff)
	ball.wx = cos(dir) * cos(tilt) * s
	ball.wy = -sin(tilt) * s
	ball.wz = sin(dir) * cos(tilt) * s
	ball.rolling = putt
	ball.moving = true
	ball.time = 0
	ball.still = 0
	var note := ""
	if not putt:
		var shape := ""
		if absf(q) >= .12:
			var ways := ["Fade", "Slice"] if q > 0 else ["Draw", "Hook"]
			shape = ways[0 if absf(q) < .55 else 1]
		if shape:
			note = shape + (", swung too hard" if late > 1.5 else ", the club was too far out" if q > 0 else ", you pulled the club in")
		else:
			note = "Swung too hard, so the face was left open" if late > 1.5 else "Square face"
		note = "Swing speed %d%%. %s" % [roundi(rate * 100), note]
	return {eff = eff, u = u, note = note, start = rad_to_deg(dir - aim), tilt = lean, path_tilt = path_tilt, hard_tilt = hard_tilt, slope_tilt = slope_tilt}
