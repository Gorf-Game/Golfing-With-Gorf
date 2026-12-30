class_name CourseMap extends Control
## The course from above. Small, it turns with you in the corner; large, it shows all eighteen holes.
var big := false
var me := Vector2.ZERO
var facing := 0.0
var buggy := Vector2.INF
var carts: Array = [] ## those that everyone shares
var hole := 0
var target := Vector2.ZERO ## the next tee, or the pin
var ball := Vector2.INF
var others: Array = [] ## [position, colour, name]
const BAR := 34.0 ## the strips above and below the large one, for the name of the hole and what the marks mean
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

var _centre := Vector2.ZERO ## what is in the middle, how many pixels a metre is, and how far it is turned
var _zoom := 1.0
var _turn := 0.0
var _land := Rect2()
var _of := -1 ## the course that is the land of

## What the large one shows: all the holes with some land about them, or on the range the first greens.
static func land() -> Rect2:
	if Course.mats: return Rect2(-230, -100, 460, 460)
	var low := Vector2.INF; var high := -Vector2.INF
	for h: Dictionary in Course.holes:
		for p: Vector2 in [Vector2(h.tx, h.tz), Vector2(h.gx, h.gz)] + h.line.map(func(q: Array) -> Vector2: return Vector2(q[0], q[1])):
			low = low.min(p); high = high.max(p)
	return Rect2(low, high - low).grow(70).intersection(Rect2(Course.X0, Course.Z0, Course.NX * Course.CELL, Course.NZ * Course.CELL))

## A course much longer than it is wide lies on its side.
static func lies(of: Rect2) -> bool: return of.size.y > of.size.x * 1.3

## How big the large one is on a screen with this much room.
static func sheet(room: Vector2) -> Vector2:
	var of := land(); var s := Vector2(of.size.y, of.size.x) if lies(of) else of.size
	return s * minf(room.x / s.x, (room.y - BAR * 2) / s.y) + Vector2(0, BAR * 2)

## Small, you are in the middle. Large, the course is, as big as it goes between the strips.
func _fit() -> void:
	_centre = me
	_zoom = .7 if Course.mats else .5
	_turn = -facing
	if not big: return
	if _of != Course.id: _of = Course.id; _land = land()
	_centre = _land.get_center()
	_turn = PI / 2 if lies(_land) else 0.0
	var s := Vector2(_land.size.y, _land.size.x) if _turn else _land.size
	_zoom = minf(size.x / s.x, (size.y - BAR * 2) / s.y)

## Where a place on the course is on the sheet.
func place(p: Vector2) -> Vector2: return size / 2 + ((p - _centre) * _zoom).rotated(_turn)

func _draw() -> void:
	var mid := size / 2
	_fit()
	var to := place
	var turn := _turn
	draw_rect(Rect2(Vector2.ZERO, size), {"summer": Color("59613f"), "autumn": Color("7a6438"), "winter": Color("8d9896"), "spring": Color("4f6638"), "south": Color("5a6b3c"), "links": Color("8d8250")}.get(Course.about.season, Color(Courses.LOOKS[Course.about.season].get("map", ["667a45"])[0])))
	draw_set_transform(mid, turn, Vector2.ONE * _zoom * Course.CELL)
	draw_texture(_pic, (Vector2(Course.X0, Course.Z0) - _centre) / Course.CELL)
	draw_set_transform(Vector2.ZERO)
	for h: Dictionary in Course.holes if Course.mats else []: # the yards on each green
		var p: Vector2 = to.call(Vector2(h.gx, h.gz))
		if Rect2(Vector2(8, 8), size - Vector2(16, 16)).has_point(p): _tag(p + Vector2(-_wide(str(Course.yards(h.n - 1)), 14) / 2, -8), str(Course.yards(h.n - 1)))
	for p: Vector2 in Course.marks: draw_circle(to.call(p), 2.5, Color("ffd166"), true, -1, true)
	var tags := _apart(Course.holes.map(func(h: Dictionary) -> Vector2: return place(Vector2(h.tx, h.tz)))) if big and not Course.mats else []
	for h: Dictionary in [] if Course.mats else Course.holes:
		var on: bool = h.n - 1 == hole
		var tee: Vector2 = to.call(Vector2(h.tx, h.tz))
		if big:
			var line: PackedVector2Array = []
			for p: Array in h.line: line.append(to.call(Vector2(p[0], p[1])))
			draw_polyline(line, Color(PALE, .9 if on else .35), 2.5 if on else 1.2, true)
		if not Rect2(Vector2(-12, -12), size + Vector2(24, 24)).has_point(tee): continue
		var r := (11.0 if on else 8.5) if big else (9.0 if on else 7.0)
		if tags: tee = tags[h.n - 1]
		draw_circle(tee, r, Color("b5362c") if on else INK, true, -1, true)
		var t := str(h.n)
		var px := 13 if on else 11
		draw_string(_font, tee + Vector2(-_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / 2, px * .36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, PALE)
	var goal: Vector2 = to.call(target)
	if not big: goal = mid + (goal - mid).limit_length(mid.x - 9)
	draw_line(to.call(me), goal, Color(PALE, .55), 1.5, true)
	draw_arc(goal, 6, 0, TAU, 20, Color("ff6a55"), 2.5, true)
	for c: Vector2 in carts + ([buggy] if buggy != Vector2.INF else []): draw_rect(Rect2(to.call(c) - Vector2(4, 4), Vector2(8, 8)), Color("ffd166"))
	if ball != Vector2.INF: draw_circle(to.call(ball), 3.5, Color.WHITE, true, -1, true)
	for o: Array in others:
		var p: Vector2 = to.call(o[0])
		draw_circle(p, 5, o[1], true, -1, true)
		if big: _tag(p + Vector2(10, 5), o[2], o[1])
	var at: Vector2 = to.call(me)
	if big: at = at.clamp(Vector2(10, BAR + 10), size - Vector2(10, BAR + 10)) # far off the holes, at the edge
	var d := Vector2.UP.rotated(facing + turn)
	draw_colored_polygon([at + d * 10, at + d.rotated(2.5) * 8, at + d.rotated(-2.5) * 8], PALE)
	if big: _bars()
	draw_rect(Rect2(Vector2.ZERO, size), Color(INK, .8), false, 3)

## The numbers of tees that lie side by side, moved so that each can be read.
func _apart(p: Array) -> Array:
	for go in 12:
		for i in p.size(): for j in i:
			var d: Vector2 = p[i] - p[j]
			if d.length() < 21: d = (d.normalized() if d else Vector2.RIGHT) * (21.0 - d.length()) / 2; p[i] += d; p[j] -= d
	return p

func _wide(t: String, px: int) -> float: return _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x

func _tag(p: Vector2, t: String, c := PALE) -> void:
	draw_string_outline(_font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, INK)
	draw_string(_font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c)

## Above, the course and the hole you are on. Below, what the marks mean.
func _bars() -> void:
	draw_rect(Rect2(0, 0, size.x, BAR), INK)
	draw_rect(Rect2(0, size.y - BAR, size.x, BAR), INK)
	var h: Dictionary = Course.holes[hole]
	draw_string(_font, Vector2(14, 23), Course.about.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, PALE)
	var on := "%d mats, greens from 50 to 250 yd" % Course.mats.size() if Course.mats else "Hole %d, par %d, %d yd" % [h.n, h.par, Course.yards(hole)]
	draw_string(_font, Vector2(size.x - 14 - _wide(on, 15), 22), on, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, PALE)
	var x := 22.0
	var y := size.y - BAR / 2
	for q: Array in [["You", true], ["Your ball", ball != Vector2.INF], ["Your buggy", buggy != Vector2.INF], ["A buggy", not carts.is_empty()], ["Your mat" if Course.mats and target != Course.pin else "Next tee" if target != Course.pin else "The pin", true]]:
		if not q[1]: continue
		match q[0]:
			"You": draw_colored_polygon([Vector2(x, y - 8), Vector2(x + 6, y + 6), Vector2(x - 6, y + 6)], PALE)
			"Your ball": draw_circle(Vector2(x, y), 4, Color.WHITE, true, -1, true)
			"Your buggy", "A buggy": draw_rect(Rect2(x - 4, y - 4, 8, 8), Color("ffd166"))
			_: draw_arc(Vector2(x, y), 6, 0, TAU, 20, Color("ff6a55"), 2.5, true)
		draw_string(_font, Vector2(x + 12, y + 5), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, PALE)
		x += 12 + _wide(q[0], 14) + 28
