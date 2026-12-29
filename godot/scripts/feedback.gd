class_name Feedback extends Control
## The swing panel in the bottom right: how fast you swing, where the club head travels, and how the ball will curve.
## It follows the swing live, then keeps the last shot until you step up again.

const SIZE := Vector2(272, 290)
const INK := Color("20281f")
const PALE := Color("f4f1e8")
const GOOD := Color("a9d67c")
const WARN := Color("ff9d5c")
const TOP_SPEED := Swing.MOST ## the dial's end, as a share of full speed

var lane := .0146 ## metres off line before a shot starts to curve
var bend := .038 ## metres off line where a draw becomes a hook
const HARD := 1 + Swing.CLEAN ## the fastest swing that does no harm
var putt := false
var full := 3.5 ## how far back this club can go. That is the end of the strip, as it is of the bar at the bottom of the screen
var way := 1.0 ## -1 for a left-hander
var speed := 0.0
var at := Vector2.ZERO ## the club head: angle from the ball, and metres off line
var trace: PackedVector2Array = []
var struck := false
var curve := 0.0 ## -1 hook to 1 slice
var start := 0.0 ## degrees right of the aim
var hit_off := 0.0
var launch := 0.0 ## degrees up that it left at
var high := 0.0 ## the highest it has been, in metres
var back := 0.0 ## how far the club was taken back, as a share of the furthest
var title := ""
var reason := ""
var _bold := Hud.font(600)
var _text := Hud.font(500)

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = SIZE
	size = SIZE
	visible = false

func clear() -> void:
	speed = 0; at = Vector2.ZERO; trace.clear(); struck = false; curve = 0; start = 0; hit_off = 0; high = 0; title = ""; reason = ""

## How much this club forgives: much less for a driver off the ground.
func _know(sw: Swing) -> void:
	putt = sw.club.putt
	full = sw.max_back()
	way = sw.way
	var give := Swing.slack(sw.club, sw.rate)
	lane = give.x + .12 * give.y
	bend = give.x + .55 * give.y

## Called every frame while the club is in hand.
func follow(sw: Swing) -> void:
	_know(sw)
	at = Vector2(sw.a, sw.off)
	if not struck:
		speed = sw.speed() if sw.top > .03 else 0.0
	if sw.w < -.25:
		if trace.size() < 400: trace.append(at)
	elif not struck: trace.clear()
	queue_redraw()

## Called when the ball is struck, with what Swing.strike returned.
func result(sw: Swing, r: Dictionary) -> void:
	_know(sw)
	struck = true
	speed = sw.rate
	hit_off = sw.off
	start = r.start
	launch = r.launch
	back = minf(sw.top / sw.max_back(), 1)
	high = 0
	curve = 0.0 if putt else clampf(r.tilt / (48.0 if sw.club.h == "wood" else 40.0), -1, 1)
	if putt:
		title = "On line" if absf(start) < .5 else ("Pushed " if start * way > 0 else "Pulled ") + ("right" if start > 0 else "left")
		reason = "Club too far out" if start * way >= .5 else "Club pulled in" if start * way <= -.5 else "Straight through the ball"
	else:
		title = "Straight" if absf(curve) < .12 else ["Draw", "Hook", "Fade", "Slice"][(2 if curve * way > 0 else 0) + (0 if absf(curve) < .55 else 1)]
		reason = "Perfect speed, right through it" if Swing.perfect(speed) else "Straight through the ball"
		# name whatever bent it most, as long as it bent it the way the ball goes
		var most := 0.0
		for q: Array in [[r.path_tilt, "Club too far out" if r.path_tilt * way > 0 else "Club pulled in"], [r.hard_tilt, "Swung too hard, face " + ("open" if r.hard_tilt * way > 0 else "shut")], [r.slope_tilt, "Curved by the slope"], [r.lie_tilt, "The grass turned the club"], [r.spin_tilt, "Bent by the spin you chose"]]:
			var push: float = q[0] * signf(curve)
			if absf(curve) >= .12 and push > most: most = push; reason = q[1]
		if absf(curve) < .12 and absf(r.pushed) >= 1 and absf(hit_off) <= lane: reason = "The slope sent it " + ("right" if r.pushed > 0 else "left")
		elif absf(curve) < .12 and speed > HARD and absf(hit_off) <= lane: reason = "Too hard, but you got away with it"
		elif absf(curve) < .12 and absf(hit_off) > lane: reason = "Off line, but your spin evened it out" if absf(r.spin_tilt) > absf(r.slope_tilt) else "Off line, but the slope evened it out"
		if r.pure and absf(curve) < .12: title = "Pure"; reason = "Flat out, and right out of the middle"
		if r.thin >= Swing.TOPPED: title = "Topped"
		elif r.thin >= .6 and absf(curve) < .55: title = "Thin" # it is down again before it can curve
		if r.thin >= .3: reason = "Hit thin: " + ("swung far too hard" if sw.rate > Swing.HARD else "swung too hard" if sw.rate > 1.1 and absf(hit_off) <= bend else "too far out" if hit_off > lane else "pulled in" if hit_off < -lane else "swung too hard" if sw.rate > HARD else "a poor lie for a driver")
	queue_redraw()

## The ball is this far above where it lay.
func rise(to: float) -> void:
	high = maxf(high, to)

func _speed_colour() -> Color:
	if putt: return GOOD if speed >= .9 and speed <= 1.1 else PALE if speed < .9 else WARN
	return PALE if speed < .95 else GOOD if speed <= HARD + .0001 else WARN

func _word(text: String, mid: Vector2, px: int, bold := false, colour := PALE) -> void:
	var f := _bold if bold else _text
	while px > 9 and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > SIZE.x - 16: px -= 1 # it has to stay on the panel
	draw_string(f, mid - Vector2(f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, colour)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(INK, .72))
	_dial(Vector2(74, 72))
	_shape(Vector2(200, 72))
	_strip(Rect2(14, 134, SIZE.x - 28, 78))
	if struck and not putt: _word("Launch %d°   %sBack %d%%" % [roundi(launch), "Height %s   " % Course.dist_text(high) if high > .5 else "", roundi(back * 100)], Vector2(SIZE.x / 2, SIZE.y - 35), 15, true)
	_word(reason if struck else "Target on the " + ("left" if way > 0 else "right"), Vector2(SIZE.x / 2, SIZE.y - 13), 15)

func _dial(c: Vector2) -> void:
	const R := 48.0
	var turn := func(v: float) -> float: return PI + PI * clampf(v / TOP_SPEED, 0, 1)
	var lo := .9 if putt else .95
	var hi := 1.1 if putt else HARD
	draw_arc(c, R, PI, TAU, 48, Color(PALE, .25), 7, true)
	draw_arc(c, R + 7, turn.call(lo), turn.call(hi), 24, GOOD, 3, true)
	if speed > .01: draw_arc(c, R, PI, turn.call(speed), 48, _speed_colour(), 7, true)
	_word("%d%%" % roundi(speed * 100) if speed > .01 else "0%", c + Vector2(0, -2), 25, true)
	_word("Perfect" if struck and not putt and Swing.perfect(speed) else "Swing speed", c + Vector2(0, 24), 15)

## The ball's curve seen from above, flying up the panel.
func _shape(c: Vector2) -> void:
	var foot := c + Vector2(0, 2)
	for i in 6: draw_line(foot - Vector2(0, i * 10), foot - Vector2(0, i * 10 + 5), Color(PALE, .35), 1.5, true)
	draw_circle(foot, 3.5, PALE, true, -1, true)
	if struck:
		var p: PackedVector2Array = []
		for i in 21:
			var t := i / 20.0
			var side := t * clampf(start / 4, -1, 1) * 34 if putt else t * clampf(start / 6, -1, 1) * 12 + t * t * curve * 34
			p.append(foot + Vector2(side, -t * 54))
		var colour := GOOD if title in ["Straight", "Pure", "On line"] else WARN if title in ["Hook", "Slice", "Topped", "Thin"] else PALE
		draw_polyline(p, colour, 3, true)
		var d := (p[20] - p[18]).normalized() * 9
		for s: float in [-2.5, 2.5]: draw_line(p[20], p[20] + d.rotated(s), colour, 3, true)
	_word(title if struck else "Putt line" if putt else "Shot shape", c + Vector2(0, 24), 15, struck)

## The club head seen from above, the same way round as your mouse: it comes in from the right and goes through to the left, or the other way for a left-hander.
func _strip(r: Rect2) -> void:
	var c := r.get_center()
	var tall := r.size.y / 2 / .075
	var spot := func(q: Vector2) -> Vector2:
		return c + Vector2(way * clampf(q.x / full, -1, 1) * (r.size.x / 2 - 8), clampf(-q.y * tall, -r.size.y / 2 + 6, r.size.y / 2 - 6))
	draw_rect(r, Color(PALE, .07))
	draw_rect(Rect2(r.position.x, c.y - lane * tall, r.size.x, lane * tall * 2), Color(GOOD, .22))
	if not putt:
		for s: float in [-1, 1]: draw_dashed_line(Vector2(r.position.x, c.y + s * bend * tall), Vector2(r.end.x, c.y + s * bend * tall), Color(PALE, .3), 1, 5)
	draw_string(_text, r.position + Vector2(0, -5), ("Out: goes " + ("right" if way > 0 else "left")) if putt else "Out: fade", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(PALE, .85))
	draw_string(_text, Vector2(r.position.x, r.end.y + 16), ("In: goes " + ("left" if way > 0 else "right")) if putt else "In: draw", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(PALE, .85))
	draw_circle(c, 5, PALE, true, -1, true)
	var p: PackedVector2Array = []
	for q in trace:
		if absf(q.x) <= full: p.append(spot.call(q))
	if p.size() > 1: draw_polyline(p, PALE, 2.5, true)
	if struck:
		draw_arc(spot.call(Vector2(0, hit_off)), 9, 0, TAU, 32, GOOD if absf(hit_off) <= lane else WARN, 2.5, true)
	else:
		var h: Vector2 = spot.call(at)
		draw_rect(Rect2(h - Vector2(3, 8), Vector2(6, 16)), GOOD if absf(at.y) <= lane else WARN)
