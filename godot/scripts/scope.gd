class_name Scope extends Control
## What you see through the rangefinder's eyepiece: a round view, the aiming mark, and the red figures a real one shows:
## the straight distance, the angle up or down to it, and how far it plays once that is allowed for.
var distance := "" ## empty when the beam finds nothing
var unit := "YD"
var angle := 0.0 ## degrees, up is more than 0
var plays := ""
var what := "" ## what the beam is on
var locked := false ## it has found the flag
var beat := 0.0 ## 1 the moment it locks on, then fades
var goal := Vector2.INF ## your ball or the next tee, as in Hud.goal
var goal_text := ""
var _b := Hud.font(700)
var _t := Hud.font(600)
const RED := Color("ff4a30")

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func _say(text: String, at: Vector2, big: int, f: Font) -> void:
	at.x -= f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x / 2
	draw_string_outline(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 3 if big < 30 else 6, Color(.05, .02, .01, .55))
	draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, RED)

func _flag(at: Vector2) -> void:
	draw_line(at + Vector2(0, 11), at + Vector2(0, -11), RED, 2, true)
	draw_colored_polygon([at + Vector2(0, -11), at + Vector2(14, -6), at + Vector2(0, -1)], RED)

## The marker of the plain view, over your ball or the next tee. When that is outside the glass, only an arrow at the rim points to it.
func _draw_goal(c: Vector2, r: float) -> void:
	var d := goal - c
	if d.length() > r - 60:
		var a := d.normalized()
		var p := c + a * (r - 34)
		draw_colored_polygon([p + a * 17, p + a.rotated(2.3) * 12, p + a.rotated(-2.3) * 12], Hud.PALE)
		return
	draw_colored_polygon([goal + Vector2(0, -8), goal + Vector2(-8, -21), goal + Vector2(8, -21)], Hud.PALE)
	var w := _b.get_string_size(goal_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var at := goal + Vector2(-w / 2, -42) # above the hairs of the mark, when that is on it
	draw_rect(Rect2(at + Vector2(-9, -19), Vector2(w + 18, 27)), Color(Hud.INK, .72))
	draw_string(_b, at, goal_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Hud.PALE)

func _draw() -> void:
	var c := size / 2
	var r := size.y * .46
	if goal != Vector2.INF: _draw_goal(c, r)
	var far := size.length()
	draw_arc(c, r + far / 2, 0, TAU, 128, Color(.012, .014, .015), far, true)
	for i in 22: draw_arc(c, r - i * 2.4, 0, TAU, 128, Color(.01, .012, .013, .42 * pow(1 - i / 22.0, 2)), 2.8, true)
	draw_arc(c, r + 1, 0, TAU, 128, Color(.20, .26, .30, .5), 1.5, true) # the glass catches a little light at its rim
	# the mark: a ring with four hairs. Locked on, brackets close round it
	for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: draw_line(c + d * 11, c + d * 30, RED, 1.8, true)
	draw_arc(c, 11, 0, TAU, 40, RED, 1.6, true)
	if locked:
		var w := 42 + beat * 16
		for x: float in [-1, 1]:
			for y: float in [-1, 1]:
				var p := c + Vector2(x, y) * w
				draw_line(p, p - Vector2(x * 14, 0), RED, 2.4, true)
				draw_line(p, p - Vector2(0, y * 14), RED, 2.4, true)
	# along the bottom the figures, along the top the small signs
	var top := c - Vector2(0, r * .72)
	draw_rect(Rect2(top + Vector2(-46, -7), Vector2(24, 13)), RED, false, 1.6)
	draw_rect(Rect2(top + Vector2(-22, -3), Vector2(2.5, 5)), RED)
	for i in 3: draw_rect(Rect2(top + Vector2(-43 + i * 6.6, -4), Vector2(5, 7)), RED)
	_say("SLOPE", top + Vector2(26, 6), 15, _t)
	if locked: _flag(top + Vector2(76, 0))
	var y := r * .42
	if not distance:
		_say("- - -", c + Vector2(0, y), 46, _b)
		return
	var wide := _b.get_string_size(distance, HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x
	_say(distance, c + Vector2(0, y), 54, _b)
	_say(unit, c + Vector2(wide / 2 + 20, y), 18, _t)
	var up := signf(roundf(angle * 10))
	var row := c + Vector2(0, y + 40)
	if up: draw_colored_polygon([row + Vector2(-104, -7 - 7 * up), row + Vector2(-112, -7 + 6 * up), row + Vector2(-96, -7 + 6 * up)], RED)
	_say("%.1f°" % absf(angle), row + Vector2(-62, 0), 24, _t)
	draw_line(row + Vector2(-20, -17), row + Vector2(-20, 2), Color(RED, .6), 1.4, true)
	_say("PLAYS", row + Vector2(16, -1), 14, _t)
	_say(plays, row + Vector2(70, 0), 28, _b)
