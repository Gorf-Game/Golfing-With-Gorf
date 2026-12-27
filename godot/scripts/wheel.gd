class_name ShotWheel extends Control
## The half circle of shots you can play, open while its key is held. Move the mouse towards one and let go. The lowest is on the left, the highest on the right.
const INK := Color("20281f")
const PALE := Color("f4f1e8")
const OUT := 250.0
const IN := 82.0
const REACH := 90.0 ## how far the mouse can pull, and how far it must to choose
const FIRST := 26.0
## From low to high. name: what it does, and how the ball flies: how high, how far of the way through the air
const WAYS := {
	bump = ["Low, then rolls", 12.0, .34], punch = ["Low, under the wind", 17.0, .74], texas = ["Rolls all the way", 0.0, 0.0], normal = ["Full flight", 32.0, .80],
	splash = ["Over the lip, runs a little", 38.0, .86], flop = ["High, stops quickly", 48.0, .94]}
var all: Array = []
var now := "" ## the shot you have
var on := "" ## the one you point at
var pull := Vector2.ZERO
var _bold := Hud.font(600)
var _text := Hud.font(500)

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func open(list: Array, have: String) -> void:
	all = WAYS.keys().filter(func(k: String) -> bool: return k in list)
	now = have
	on = have
	pull = Vector2.ZERO
	move_to_front()
	visible = true
	queue_redraw()

## The middle of the i-th shot's part of the half circle.
func _way(i: int) -> float:
	return -PI + PI * (i + .5) / all.size()

func move(by: Vector2) -> void:
	pull = (pull + by).limit_length(REACH)
	if pull.length() > FIRST:
		var best := -2.0
		for i in all.size():
			var d := pull.normalized().dot(Vector2.from_angle(_way(i)))
			if d > best:
				best = d
				on = all[i]
	queue_redraw()

func _word(text: String, at: Vector2, px: int, f: Font, colour: Color) -> void:
	draw_string(f, at - Vector2(f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, colour)

func _draw() -> void:
	var c := size / 2 + Vector2(0, 70)
	var half := PI / 2 / all.size()
	for n in all.size():
		var k: String = all[n]
		var a := _way(n)
		var lit := k == on
		var pts: PackedVector2Array = []
		var gap := .012
		for i in 25: pts.append(c + Vector2.from_angle(lerpf(a - half + gap, a + half - gap, i / 24.0)) * (OUT + (8 if lit else 0)))
		for i in 25: pts.append(c + Vector2.from_angle(lerpf(a + half - gap * 3, a - half + gap * 3, i / 24.0)) * IN)
		draw_colored_polygon(pts, Color(PALE, .96) if lit else Color(INK, .84))
		pts.append(pts[0])
		draw_polyline(pts, Hud.GOLD if k == now else Color(PALE, .25), 2.5 if k == now else 1.0, true)
		var ink := INK if lit else PALE
		var m := c + Vector2.from_angle(a) * 166 + Vector2(0, 4)
		# how it flies
		var high: float = WAYS[k][1]
		var air: float = WAYS[k][2]
		var foot := m + Vector2(-36, 0)
		var line: PackedVector2Array = []
		for i in 21:
			var t := i / 20.0
			line.append(foot + Vector2(72 * air * t, -high * 4 * t * (1 - t)))
		line.append(foot + Vector2(72, 0))
		draw_line(foot + Vector2(-4, 4), foot + Vector2(78, 4), Color(ink, .35), 1.5, true)
		draw_polyline(line, ink, 2.5, true)
		draw_circle(foot + Vector2(72, 0), 4, ink, true, -1, true)
		_word(Ball.SHOTS[k].n, m + Vector2(0, 26), 18, _bold, ink)
		_word(WAYS[k][0], m + Vector2(0, 44), 13, _text, Color(ink, .85))
	var hub: PackedVector2Array = []
	for i in 33: hub.append(c + Vector2.from_angle(-PI * i / 32.0) * (IN - 8))
	draw_colored_polygon(hub, Color(INK, .84))
	# the hand, which stays in the half circle
	var to := Vector2(pull.x, minf(pull.y, 0))
	draw_line(c, c + to * .72, Color(PALE, .8), 3, true)
	draw_circle(c + to * .72, 7, PALE, true, -1, true)
