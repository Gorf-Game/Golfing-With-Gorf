class_name LiePick extends Control
## How the ground lies under the ball, while you line up: from behind you, with the ball above or below your feet, and from the side, up or down the slope.
const SIZE := Vector2(190, 128)
const INK := SpinPick.INK
const PALE := SpinPick.PALE
const GOOD := SpinPick.GOOD
const TURF := Color("6f9a52")
const LEVEL := 1.0 ## degrees that make no odds
var along := 0.0 ## degrees uphill
var across := 0.0 ## degrees up to the right of the line
var side := 0.0 ## yards right of the line where a full straight shot comes down
var way := 1.0
var _bold := Hud.font(600)

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = SIZE
	size = SIZE
	visible = false

func show_lie(s: Vector2, off: float, hand: float) -> void:
	if s == Vector2(along, across) and off == side and hand == way: return
	along = s.x; across = s.y; side = off; way = hand
	queue_redraw()

func lines() -> Array[String]:
	var out: Array[String] = []
	if absf(across) >= LEVEL: out.append("Ball %s your feet" % ("above" if across * way > 0 else "below"))
	if absf(along) >= LEVEL: out.append("Uphill, flies higher" if along > 0 else "Downhill, flies lower")
	if out.is_empty(): out.append("Level lie")
	elif absf(across) >= LEVEL and absf(side) >= 1:
		out[0] = "%s feet: %d yd %s" % ["Above" if across * way > 0 else "Below", roundi(absf(side)), "right" if side > 0 else "left"]
	return out

## The ground through the middle of a picture. Drawn steeper than it is, so a gentle slope shows too. Returns the way along it to the right.
func _turf(c: Vector2, degrees: float) -> Vector2:
	var d := Vector2.from_angle(-deg_to_rad(clampf(degrees * 1.6, -32, 32)))
	var n := Vector2(-d.y, d.x)
	draw_colored_polygon([c - d * 38, c + d * 38, c + d * 38 + n * 7, c - d * 38 + n * 7], TURF)
	return d

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(INK, .72))
	# from behind: you on one side of the ball
	var c := Vector2(50, 58)
	var d := _turf(c, across)
	var ball := c + d * 17 * way - Vector2(0, 4)
	var feet := c - d * 17 * way
	var hips := feet + Vector2(-2 * way, -21)
	var neck := hips + Vector2(9 * way, -15)
	var hands := hips + Vector2(12 * way, -1)
	for l: Array in [[feet, hips, 5.0], [hips, neck, 6.0], [neck, hands, 3.0]]: draw_line(l[0], l[1], PALE, l[2], true)
	draw_circle(neck + Vector2(3 * way, -6), 5, PALE, true, -1, true)
	draw_line(hands, ball + Vector2(-3 * way, 2), Color(PALE, .7), 1.5, true)
	draw_circle(ball, 4, Color.WHITE, true, -1, true)
	# from the side: the ball leaves to the right
	c = Vector2(140, 58)
	d = _turf(c, along)
	ball = c - d * 20 - Vector2(0, 4)
	draw_circle(ball, 4, Color.WHITE, true, -1, true)
	var up := Vector2.from_angle(-deg_to_rad(clampf(28 + along * 1.3, 6, 62)))
	for i in 5: draw_line(ball + up * (9 + i * 8), ball + up * (13 + i * 8), GOOD, 2, true)
	var tip := ball + up * 54
	draw_colored_polygon([tip, tip - up * 9 + up.orthogonal() * 5, tip - up * 9 - up.orthogonal() * 5], GOOD)
	var said := lines()
	for i in said.size():
		var w := _bold.get_string_size(said[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(_bold, Vector2(SIZE.x / 2 - w / 2, (109 if said.size() == 1 else 99) + i * 19), said[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, PALE)
