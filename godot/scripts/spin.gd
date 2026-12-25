class_name SpinPick extends Control
## The ball in the bottom left, seen from behind, where you choose your spin. The dashed line is as far as the club and the lie let you go.
const SIZE := Vector2(190, 226)
const INK := Color("20281f")
const PALE := Color("f4f1e8")
const GOOD := Color("a9d67c")
const R := 58.0
var spin := Vector2.ZERO ## what the ball will get, as in Swing.spin
var limits := Vector3.ONE
var bend := 0.0 ## yards right of the line on a full shot
var busy := false ## being changed right now
var _bold := Hud.font(600)
var _text := Hud.font(500)

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = SIZE
	size = SIZE
	visible = false

func show_spin(s: Vector2, l: Vector3, side: float, changing: bool) -> void:
	if s == spin and l == limits and side == bend and changing == busy: return
	spin = s; limits = l; bend = side; busy = changing
	queue_redraw()

func _word(text: String, y: float, px: int, f: Font, colour := PALE) -> void:
	draw_string(f, Vector2(SIZE.x / 2 - f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / 2, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, colour)

func _lines() -> Array[String]:
	var out: Array[String] = []
	if spin.y < -.06: out.append("Strong backspin" if spin.y < -.6 else "Backspin" if spin.y < -.25 else "A little backspin")
	elif spin.y > .06: out.append("Runs a long way" if spin.y > .6 else "Runs on" if spin.y > .25 else "Runs on a little")
	if absf(bend) >= 1: out.append("Curves %d yd %s" % [roundi(absf(bend)), "right" if bend > 0 else "left"])
	return out

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(INK, .72))
	if busy: draw_rect(Rect2(Vector2.ONE, SIZE - Vector2(2, 2)), GOOD, false, 2)
	var c := Vector2(SIZE.x / 2, 74)
	draw_circle(c, R, Color("cfcfc6"), true, -1, true)
	draw_circle(c + Vector2(-3, -4), R - 5, Color("e9e8e1"), true, -1, true)
	for i in 90: # dimples, evenly spread and flattened towards the edge
		var r := sqrt((i + .5) / 90)
		var at := Vector2.from_angle(i * 2.399963) * sin(r * PI / 2) * (R - 4)
		draw_circle(c + at, 2.6 * sqrt(1.02 - minf(1, at.length_squared() / (R * R))) + .5, Color(INK, .10), true, -1, true)
	# as far as it goes
	var ring: PackedVector2Array = []
	for i in 49:
		var a := i * TAU / 48
		ring.append(c + Vector2(cos(a) * limits.x, -sin(a) * (limits.z if sin(a) > 0 else limits.y)) * (R - 8))
	for i in range(0, 48, 2): draw_line(ring[i], ring[i + 1], Color(INK, .55), 1.5, true)
	draw_line(c - Vector2(5, 0), c + Vector2(5, 0), Color(INK, .5), 1.5, true)
	draw_line(c - Vector2(0, 5), c + Vector2(0, 5), Color(INK, .5), 1.5, true)
	var dot := c + Vector2(spin.x, -spin.y) * (R - 8)
	draw_circle(dot, 8, Color("a3201a"), true, -1, true)
	draw_arc(dot, 8, 0, TAU, 24, PALE, 2, true)
	var said := _lines()
	if said.is_empty(): said.append("Normal spin")
	for i in said.size(): _word(said[i], 157 + i * 20, 16, _bold)
	_word(Keys.fill("Tap {spin}: back to normal") if spin != Vector2.ZERO and not busy else Keys.fill("Hold {spin}, move the mouse"), SIZE.y - 14, 14, _text, Color(PALE, .85))
