class_name Swing extends RefCounted
## The weighted swing. The mouse moves the hands; the club head is dragged after them with limited force.
## Angles are in radians: positive is taken back, zero is at the ball, negative is through it.

## How fast the mouse must travel, in pixels a second, for 100% power.
const PACE := [["gentle", 1300.0], ["normal", 2000.0], ["fast", 3000.0]]

const MOST := 1.5 ## the fastest a swing counts as, however fast the mouse goes
const HARD := 1.2 ## from 5% over up to here a swing goes further and wilder. Past it lies only the gamble
const PURE := .1 ## how often the hardest swing of all is struck pure: straight and further than anything else
const TOP := .33 ## and how often it is topped. Otherwise the face is thrown further open or shut
const CLEAN := .05 ## this close to 100% is a perfect speed: exactly full power, and a little more forgiving
const LEARN := 5 ## how many swings it takes to know how fast you swing
const PUTT := .0024 ## how far a pixel of mouse turns the putter; it needs a longer, calmer stroke than the other clubs
const CURL := .14 ## how hard the worst slice or hook with a driver pulls sideways, see Ball.curl
const CURL_START := 1.5 ## and how many degrees the other way it sets out, before it curls
const FULL := .0098 ## and any other club

const WILD := .65 ## how far the hardest swing can throw the face, as a share of the worst miss
const EASY := Vector2(.008, .055) ## how far off line the club may be before it bends the shot, and how much further the worst hook or slice is, in metres
const PERFECT := .006 ## how much further off line the club may be at a perfect speed
const DECK := Vector2(.004, .036) ## the same for a driver off the ground, which forgives much less
const MISS := .018 ## a small miss, for showing what one costs
const STEEPEST := 70.0 ## the highest a ball leaves, in degrees: close under the face of a bunker a flop would otherwise go straight up, or backwards
const TOPPED := .8 ## how thin a strike hardly gets off the ground

signal impact

var club: Dictionary
var way := 1.0 ## 1 for a right-hander, -1 for a left-hander, whose swing is the mirror image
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
var pk := 0.0 ## fastest hand speed of the downswing. What it is worth depends on the head, see speed()
var quick := 0.0 ## the same for the mouse, which can go on when the hands are as far through as they reach
var learns := false ## full power is your own usual swing, instead of the same for everyone
var usual: Array[Array] = [[], []] ## how fast your first swings were, as shares of PACE: short backswings, and long ones
var drag := 1.0 ## how much of its speed the club keeps through the ground
var _mouse := 0.0
var _slow := 0.0
var _mv := 0.0
var rate := 0.0 ## that speed as a share of full power
var spin := Vector2.ZERO ## what you chose, within the limits: x bends the shot (-1 left, 1 right), y runs from -1 for the most backspin to 1 for the most run

## How much of each kind of spin a club can give from a lie: x for bend, y for backspin, and a third number for run.
static func limits(c: Dictionary, lie: String) -> Vector3:
	if c.putt: return Vector3.ZERO
	var clean: float = {"rough": .4, "deep": .12, "sand": .3, "desert": .5, "path": .7}.get(lie, 1.0) # grass or sand between the face and the ball
	var k := clampf((float(c.l) - 12.5) / 18.5, 0, 1) # 0 for a driver, 1 from a gap wedge up
	return Vector3(1 - .35 * k, .35 + .65 * k, 1) * clean

## What a choice does: x multiplies the backspin, y tilts it, z is added to the launch, both in degrees, and w multiplies the speed. Backspin costs a little distance.
static func effect(s: Vector2) -> Vector4:
	return Vector4(1 - s.y * (.9 if s.y < 0 else .55), s.x * 20, maxf(s.y, 0) * 2.2, 1 + minf(s.y, 0) * .09)

static func slack(c: Dictionary, speed := 0.0) -> Vector2:
	if c.get("shot") == "deck": return DECK
	return EASY + Vector2(PERFECT, -PERFECT) if perfect(speed) else EASY

static func perfect(speed: float) -> bool:
	return absf(speed - 1) <= CLEAN + .0001

## How far past a perfect speed: 0 up to there, 1 for a hard swing.
static func over(speed: float) -> float:
	return clampf((speed - 1 - CLEAN) / (HARD - 1 - CLEAN), 0, 1)

## What that risks. A little over costs next to nothing, and it grows from there.
static func risk(speed: float) -> float:
	return pow(over(speed), 1.7)

## How far past a hard swing: 0 up to there, 1 for the hardest there is.
static func thrash(speed: float) -> float:
	return clampf((speed - HARD) / (MOST - HARD), 0, 1)

## Nobody swipes equally fast twice, so near 100% a difference in the hands counts for half. 1 is your usual speed.
static func eased(hands: float) -> float:
	return hands * .95 / .9 if hands < .9 else 1 + (hands - 1) * .5

## How badly a driver off the ground is hit: 0 is clean, 1 is topped. Off line, too fast and a poor lie all add up. q: how far off line, -1 to 1.
static func thin(q: float, speed: float, bad: float, mess: float) -> float:
	return clampf((.95 * pow(absf(q), 1.2) + .8 * risk(speed) + .12 * bad) * (1 + .4 * mess), 0, 1)

func reset() -> void:
	raw = 0; hand = 0; hv = 0; a = 0; w = 0; top = 0; done = false; reach = 0; off = 0; ov = 0; pk = 0; rate = 0
	quick = 0; _ease = 0; _mouse = 0; _slow = 0; _mv = 0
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

## How fast the club goes, as a share of full power. The hands say how hard you swing, for a heavy head lags behind them, but the head has to be moving that fast too:
## if you stop short of the ball and then nudge it, only the nudge counts. A head that comes down as fast as it can go has followed the hands all the way.
func speed() -> float:
	if ref_speed() < .01: return 0.0
	if club.putt: return minf(minf(pk / ref_speed(), _head()), HARD)
	var usually := tempo(quick / ref_speed())
	return minf(_worth(usually), 1.0 if learning() else MOST)

## What the hands and the head make of a swing, for someone who usually swings at this share of PACE.
func _worth(usually: float) -> float:
	return minf(eased(quick / ref_speed() / usually), _head() / minf(usually, 1))

## The most that the head's own speed can count for.
func _head() -> float:
	return -w / ref_speed() * (1.08 + 1.5 * smoothstep(.75, .92, -w / maxf(pred(top), .01)))

func _long() -> float:
	return smoothstep(.35, .65, top / max_back())

## Which of your usual speeds this swing belongs to: a short backswing is naturally a slower one.
func _kind() -> int:
	return int(_long() >= .5)

## Whether the game is still finding out how fast you swing. Until it knows, no swing is too hard.
func learning() -> bool:
	return learns and not club.putt and usual[_kind()].size() < LEARN

## Your usual speed, as a share of PACE. While it is being learnt, the swing you are making counts too.
func tempo(hands: float) -> float:
	if not learns: return 1.0
	return maxf(lerpf(_middle(usual[0], hands), _middle(usual[1], hands), _long()), .05)

## The same swings, had the mouse gone this much further.
func rescale(k: float) -> void:
	for list in usual:
		for i in list.size(): list[i] *= k

func forget() -> void:
	usual = [[], []]

## The usual speed that some known swings come to.
static func usually(known: Array) -> float:
	return maxf(_median(known.duplicate()), .05)

static func _middle(known: Array, hands: float) -> float:
	var all := known.duplicate()
	if all.size() < LEARN: all.append(hands)
	return _median(all)

static func _median(all: Array) -> float:
	all.sort()
	var n := all.size()
	return (all[(n - 1) / 2] + all[n / 2]) / 2

## Remembers how fast this swing was, if that is still wanted. Returns how many of its kind are known now, or 0 if it was not one to learn from.
func learn() -> int:
	var hands := quick / ref_speed()
	if not learning() or hands < .1 or _worth(tempo(hands)) < minf(eased(hands / tempo(hands)), 1): return 0 # stopped short of the ball
	usual[_kind()].append(hands)
	return usual[_kind()].size()

## Seconds until the club reaches the ball if it keeps speeding up as it can, or INF if it is not on its way down.
func due() -> float:
	if done or w > -1.5 or a <= 0: return INF
	return (w + sqrt(w * w + 2 * pull() * a)) / pull()

## Sideways swings the club (away from the target takes it back), up and down moves the head out or in.
func move(dx: float, dy: float) -> void:
	dx *= way
	if not done:
		reach = clampf(reach - dy * (.00024 if club.putt else .0006), -.065, .065)
	var was := raw
	raw = clampf(raw + dx * (PUTT if club.putt else FULL), -3.3, max_back())
	_mouse += dx * (PUTT if club.putt else FULL) if dx < 0 else raw - was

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
	return absf(a) < .02 # a practice swing comes back from the other side

## Once a putt is struck the putter eases to a stop, low and close to where the ball was, however far the mouse goes on.
const THROUGH := Vector2(.12, .50) ## the least it goes through, and how much more for each radian of backswing
const FURTHEST := .65
func finish() -> float: return -minf(THROUGH.x + THROUGH.y * top, FURTHEST)
var _ease := 0.0 ## how quickly, so that it leaves the ball at the speed it came with
func _follow_through(dt: float) -> void:
	if _ease == 0: _ease = clampf(w / minf(finish() - a, -.02), 1.5, 14)
	var a0 := a
	a = finish() + (a - finish()) * exp(-dt * _ease)
	w = (a - a0) / dt
	hand += (a - hand) * (1 - exp(-dt * 14)); raw = hand; hv = w
	ov += (130 * -off - 15 * ov) * dt; off += ov * dt

func step(dt: float) -> void:
	if done and club.putt: _follow_through(dt); return
	var h0 := hand
	if committed:
		raw = maxf(raw - dt * 14, -3.3)
		_mouse -= dt * 14
	var s0 := _slow
	_slow += (_mouse - _slow) * (1 - exp(-dt / .03))
	_mv = lerpf(_mv, (_slow - s0) / dt, 1 - exp(-dt / .02))
	hand += (raw - hand) * (1 - exp(-dt / .03))
	hv = lerpf(hv, (hand - h0) / dt, 1 - exp(-dt / .02))
	if not done and held:
		pk = 0.0 if hv > .4 else maxf(pk, -hv)
		quick = 0.0 if _mv > .4 else maxf(quick, -_mv)
	var limit: float
	if done and drag < 1: # digging through sand or long grass
		w *= exp(-dt * 9 * (1 - drag))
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
		rate = speed()
		done = true
		impact.emit()
		w *= drag
		hv *= drag
	elif a < 0:
		a = 0
		w = 0
		if top < .12:
			raw = maxf(raw, 0)

static var _bends := {}
## What it takes for a shot with side spin to come down where the same shot without it would: x is how far to turn it, in radians, y multiplies the speed.
static func allow(c: Dictionary, sp: float, s: Vector2) -> Vector2:
	if c.putt or absf(s.x) < .001 or sp < 1: return Vector2(0, 1)
	var key := "%s %.1f %.3f %.3f" % [c.n, sp, s.x, s.y]
	if _bends.has(key): return _bends[key]
	if _bends.size() > 200: _bends.clear()
	var e := effect(s)
	var goal := Ball.flight(c, sp, effect(Vector2(0, s.y))).y
	var k := 1.0
	var at := Ball.flight(c, sp, e)
	for i in 2:
		k *= pow(goal / maxf(at.length(), .1), .6)
		at = Ball.flight(c, sp * k, e)
	_bends[key] = Vector2(-atan2(at.x, at.y), k)
	return _bends[key]

## How many degrees to the right a side slope sends the ball off. A lofted face turns much further off line on a slope than a straight one.
static func off_slope(c: Dictionary, across: float) -> float:
	return -clampf(across, -14, 14) * .6 * tan(deg_to_rad(minf(c.l * 1.65, 58)))

## Sends the ball off. Returns what happened: power, a note, and in degrees where it starts and what tilts its spin (positive curves right). mess is the random part of a bad lie, -0.5 to 0.5. fate is which way the face is thrown by a swing that is too hard, -1 to 1: such a swing goes further, but nobody knows where. chance, 0 to 1, decides what comes of one that is much too hard: low is topped, high is pure.
func strike(ball: Ball, aim: float, uphill: float, across: float, lie: String, mess: float, fate := 0.0, chance := .5) -> Dictionary:
	# low (pulled in) draws then hooks, high (pushed out) fades then slices. A draw curves left for a right-hander and right for a left-hander
	var give := slack(club, rate)
	var q := signf(off) * clampf((absf(off) - give.x) / give.y, 0, 1)
	var putt: bool = club.putt
	var deck: bool = club.get("shot") == "deck"
	var wide := 0.0 if putt else over(rate)
	var wildly := 0.0 if putt else thrash(rate)
	var topped := chance < TOP * wildly
	var pure := wildly > 0 and chance > 1 - PURE * wildly and not deck
	var eff := pred(top) / pred(max_back()) * (clampf(pow(rate, .8), .04, 1.3) if putt else 1 + .08 * wide + (.12 * wildly if pure else 0.0) if rate >= 1 - CLEAN else maxf(pow(rate, .8), .04))
	var late := wide if deck else 0.0 # a driver off the ground pays for it by being hit thin, see thin()
	var own := q
	if not deck:
		var wilder := risk(rate) if not putt else 0.0
		own = clampf(q * (1 + .6 * wilder), -1, 1)
		q = own if pure else clampf(own + fate * wilder * lerpf(WILD, 1, wildly), -1, 1)
	var u := q * q
	# grass and sand: some power goes, how much is never certain, and long grass grabs the club and turns the face shut
	var bad: float = {"rough": 1.0, "deep": 2.0, "sand": 1.3, "desert": .8}.get(lie, 0.0) if not putt else 0.0
	if club.get("shot") == "splash":
		bad *= .4
		mess *= .5
	var poor := 1.0 if topped else thin(own, rate, bad, mess) if deck else 0.0
	var top_it := smoothstep(.65, .95, poor) # the bottom of the club meets the top of the ball
	var luck := mess + .5
	var wild := mess * 4.5 * bad
	var grab := 0.0 if lie == "sand" else -way * bad * (.4 + luck) * (4.0 + 5.0 * clampf((31 - float(club.l)) / 18.5, 0, 1))
	var lost := 1 - bad * .11 * (1 - luck)
	if lie == "sand": lost *= clampf(.35 + .75 * eff, 0, 1) # a timid swing leaves it in the bunker
	const D := PI / 180
	var dir := aim + (late * .8 * way + wild + (off * 60 if putt else -q * CURL_START) * way) * D
	var bent := 0.0 if putt else way * (48.0 if club.h == "wood" else 40.0)
	var path_tilt := own * bent
	var hard_tilt := late * 2.6 * way + (q - own) * bent
	var slope_tilt := 0.0 if putt else -across * .9
	var pushed := 0.0 if putt else off_slope(club, across) # and on a side slope the face looks down it, so the ball starts out that way too
	var chosen := Vector4(1, 0, 0, 1) if putt else effect(spin)
	var lean := clampf(hard_tilt + (path_tilt + slope_tilt) + grab + chosen.y, -55, 55)
	var lofty := clampf((float(club.l) - 12.5) / 18.5, 0, 1)
	var tilt := clampf(late * 2.6 * way + q * bent * lerpf(.3, .45, lofty) + slope_tilt + grab + chosen.y, -55, 55) * D
	var sp: float = club.v * (eff if putt else pow(eff, .82)) * (1.0 if putt else pow(Ball.share(club, lie) * lost, .6)) * (1 - (.12 if putt else .09) * u)
	var to := allow(club, sp, spin) # side spin bends the shot, but not away from where you aim
	dir += to.x + pushed * D
	sp *= chosen.w * to.y
	var loft: float = club.l * (1 - .14 * u)
	if poor:
		sp *= (1 - .3 * poor) * lerpf(1, .65, top_it)
		loft = lerpf(loft * (1 - .5 * poor), 1, top_it)
	if lie == "deep": loft *= .88 # it comes out low and hot
	elif lie == "sand" and club.l < 30: loft -= 2
	var la := 0.0 if putt else clampf(loft + chosen.z + uphill * .75, 1 if deck or topped else 3, STEEPEST) * D
	ball.vx = sin(dir) * cos(la) * sp
	ball.vy = sin(la) * sp
	ball.vz = -cos(dir) * cos(la) * sp
	var s: float = club.s * PI / 30 * (.65 if lie == "rough" else .4 if lie == "deep" else .8 if lie in ["sand", "desert"] else 1.0) * sqrt(eff) * chosen.x * (1 - .3 * poor)
	ball.wx = cos(dir) * cos(tilt) * s
	ball.wy = -sin(tilt) * s
	ball.curl = 0.0 if putt else way * q * pow(absf(q), .4) * CURL * (1.35 if deck else 1.0) * (1 - .32 * pow(lofty, 1.6))
	ball.wz = sin(dir) * cos(tilt) * s
	ball.rolling = putt
	ball.landed = false
	ball.gripped = true
	ball.moving = true
	ball.time = 0
	ball.rolled = 0
	ball.still = 0
	var note := ""
	var gone := 0 ## percent of its power that the lie took
	if not putt:
		var shape := ""
		if absf(q) >= .12:
			var ways := ["Fade", "Slice"] if q > 0 else ["Draw", "Hook"]
			shape = ways[0 if absf(q) < .55 else 1]
		if shape:
			note = shape + (", swung too hard" if absf(hard_tilt) > absf(path_tilt) else ", the club was too far out" if q > 0 else ", you pulled the club in")
		else:
			note = "Swung flat out, and caught it pure" if pure else "Swung too hard, but it went straight" if wide > 0 else "Perfect speed, square face" if perfect(rate) else "Square face"
		if poor >= TOPPED: note = "Topped it off the deck" if deck else "Topped it, swung far too hard"
		elif poor >= .3: note = "Caught it thin off the deck" + ("" if note.ends_with("quare face") else ". " + note)
		if absf(spin.x) > .12: note += ", with spin to the " + ("right" if spin.x > 0 else "left")
		if absf(spin.y) > .12: note += (" and " if absf(spin.x) > .12 else ", with ") + ("extra run" if spin.y > 0 else "backspin")
		if bad > 0:
			gone = roundi((1 - Ball.share(club, lie) * lost) * 100)
			note = {"rough": "The rough took %d%%", "deep": "The long grass grabbed the club and took %d%%", "desert": "The desert floor took %d%%", "sand": "The sand took %d%%"}[lie] % gone + ("" if note.ends_with("quare face") else ". " + note)
		note = "Swing speed %d%%. %s" % [roundi(rate * 100), note]
	var perfect_hit := not putt and perfect(rate) and absf(own) < .12 and poor < .3
	return {gone = gone, pure = pure, perfect = perfect_hit, eff = eff, launch = rad_to_deg(la), u = maxf(u, poor), thin = poor, note = note, start = rad_to_deg(dir - to.x - aim), tilt = lean, path_tilt = path_tilt, hard_tilt = hard_tilt, slope_tilt = slope_tilt, pushed = pushed, lie_tilt = grab, spin_tilt = chosen.y}
