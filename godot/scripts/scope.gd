class_name Scope extends Control
## What you see through the rangefinder's eyepiece: a round view, a red aiming mark and the reading.
var distance := ""
var what := ""
var shade := 0.0 ## 0 clear, 1 at your eye
var _b := Hud.font(700)
var _t := Hud.font(500)

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func _draw() -> void:
	var c := size / 2
	var r := size.y * .46
	var far := size.length()
	draw_arc(c, r + far / 2, 0, TAU, 128, Color(.012, .014, .015), far, true)
	for i in 14: draw_arc(c, r - i * 2.2, 0, TAU, 128, Color(.01, .012, .013, .5 * pow(1 - i / 14.0, 2)), 2.6, true)
	var red := Color("ff5a3c")
	for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: draw_line(c + d * 9, c + d * 24, red, 2, true)
	draw_arc(c, 17, 0, TAU, 40, red, 1.6, true)
	for q: Array in [[distance, 40, r * .36, _b], [what, 19, r * .36 + 30, _t]]:
		var w: float = q[3].get_string_size(q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, q[1]).x
		draw_string_outline(q[3], c + Vector2(-w / 2, q[2]), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, q[1], 7, Color(.05, .03, .02, .75))
		draw_string(q[3], c + Vector2(-w / 2, q[2]), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, q[1], red)
