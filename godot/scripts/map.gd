class_name CourseMap extends Control
## The course from above. Small, it turns with you in the corner; large, it shows all eighteen holes.
var big := false
var me := Vector2.ZERO
var facing := 0.0
var buggy := Vector2.INF
var hole := 0
var target := Vector2.ZERO ## the next tee, or the pin
var ball := Vector2.INF
var others: Array = [] ## [position, colour]
var _pic: Texture2D
var _font := Hud.font(700)
const INK := Color("20281f")
const PALE := Color("f4f1e8")

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	show_course()

func show_course() -> void:
	_pic = load(Course.file("textures/map", "png"))

func _process(_dt: float) -> void:
	if is_visible_in_tree(): queue_redraw()

func _draw() -> void:
	var mid := size / 2
	var zoom := minf(size.x / (Course.NX * Course.CELL), size.y / (Course.NZ * Course.CELL)) if big else .5
	var turn := 0.0 if big else -facing
	var centre := Vector2(1, -48) if big else me
	var to := func(p: Vector2) -> Vector2: return mid + ((p - centre) * zoom).rotated(turn)
	draw_rect(Rect2(Vector2.ZERO, size), {"summer": Color("59613f"), "autumn": Color("7a6438"), "winter": Color("8d9896"), "spring": Color("4f6638"), "south": Color("5a6b3c")}[Course.about.season])
	draw_set_transform(mid, turn, Vector2.ONE * zoom * Course.CELL)
	draw_texture(_pic, (Vector2(Course.X0, Course.Z0) - centre) / Course.CELL)
	draw_set_transform(Vector2.ZERO)
	for h: Dictionary in Course.holes:
		var on: bool = h.n - 1 == hole
		var tee: Vector2 = to.call(Vector2(h.tx, h.tz))
		if big:
			var line: PackedVector2Array = []
			for p: Array in h.line: line.append(to.call(Vector2(p[0], p[1])))
			draw_polyline(line, Color(PALE, .9 if on else .35), 2.5 if on else 1.2, true)
		if not Rect2(Vector2(-12, -12), size + Vector2(24, 24)).has_point(tee): continue
		var r := (11.0 if on else 8.5) if big else (9.0 if on else 7.0)
		draw_circle(tee, r, Color("b5362c") if on else INK, true, -1, true)
		var t := str(h.n)
		var px := 13 if on else 11
		draw_string(_font, tee + Vector2(-_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / 2, px * .36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, PALE)
	var goal: Vector2 = to.call(target)
	if not big: goal = mid + (goal - mid).limit_length(mid.x - 9)
	draw_line(to.call(me), goal, Color(PALE, .55), 1.5, true)
	draw_arc(goal, 6, 0, TAU, 20, Color("ff6a55"), 2.5, true)
	if buggy != Vector2.INF: draw_rect(Rect2(to.call(buggy) - Vector2(4, 4), Vector2(8, 8)), Color("ffd166"))
	if ball != Vector2.INF: draw_circle(to.call(ball), 3.5, Color.WHITE, true, -1, true)
	for o: Array in others: draw_circle(to.call(o[0]), 5, o[1], true, -1, true)
	var at: Vector2 = to.call(me)
	var d := Vector2.UP.rotated(facing + turn)
	draw_colored_polygon([at + d * 10, at + d.rotated(2.5) * 8, at + d.rotated(-2.5) * 8], PALE)
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, .8), false, 3)
