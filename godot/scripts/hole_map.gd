class_name HoleMap extends Control
## The screen under the roof of the buggy: the hole you are on, played upwards, and how far it is from where you sit.
const WIDE := 226.0 ## what is written on the left takes this much
const INK := Color("10181a")
const PALE := Color("f4f1e8")
const DIM := Color("a9b4a6")
var hole := 0
var cart := Vector2.ZERO
var facing := 0.0
var ball := Vector2.INF ## nowhere if it is in your pocket
var pin := Vector2.ZERO
var others: Array = [] ## [position, colour, name]
var _b := Hud.font(700)
var _t := Hud.font(500)
var _pic: Texture2D
var _pic_of := -1
var _mid := Vector2.ZERO ## the place on the course in the middle, pixels to a metre, and how far it is turned
var _zoom := 1.0
var _turn := 0.0

func _init() -> void: size = Vector2(640, 400)

## All that can be seen on it, as coarse as it can be seen.
func says() -> Array:
	var r := func(p: Vector2) -> Vector2: return p if p == Vector2.INF else p.snappedf(.8)
	return [Course.id, hole, r.call(cart), snappedf(facing, .06), r.call(ball), pin, others.map(func(o: Array) -> Array: return [r.call(o[0]), o[1]])]

func _fit() -> void:
	var room := Vector2(size.x - WIDE, size.y)
	var pts: PackedVector2Array = []
	var grow := 22.0
	if Course.mats:
		_turn = 0.0; grow = 30.0
		pts.append_array(Course.mats)
		for h: Dictionary in Course.holes: pts.append(Vector2(h.gx, h.gz))
		var up := Vector2(Course.holes[0].gx, Course.holes[0].gz) - Course.mats[0]
		if up.y > 0: _turn = PI
	else:
		var h: Dictionary = Course.holes[hole]
		for p: Array in h.line: pts.append(Vector2(p[0], p[1]))
		pts.append(Vector2(h.tx, h.tz)); pts.append(Vector2(h.gx, h.gz))
		_turn = -(Vector2(h.gx - h.tx, h.gz - h.tz).angle() + PI / 2) # the green at the top
	var box := Rect2(pts[0].rotated(_turn), Vector2.ZERO)
	for p in pts: box = box.expand(p.rotated(_turn))
	box = box.grow(grow)
	if not Course.mats: box = box.grow_side(SIDE_TOP, box.size.y * .06) # for the flag
	_zoom = minf(room.x / box.size.x, room.y / box.size.y)
	_mid = box.get_center().rotated(-_turn)

func place(p: Vector2) -> Vector2:
	return Vector2(WIDE + (size.x - WIDE) / 2, size.y / 2) + ((p - _mid) * _zoom).rotated(_turn)

## Somewhere off the edge of the picture is shown at its edge.
func _held(p: Vector2) -> Vector2:
	return place(p).clamp(Vector2(WIDE + 14, 14), size - Vector2(14, 14))

func _draw() -> void:
	if _pic_of != Course.id: _pic = load(Course.file("textures/map", "png")); _pic_of = Course.id
	_fit()
	draw_rect(Rect2(Vector2.ZERO, size), Color("4a5638") if Course.mats else Color("252b1c"))
	draw_set_transform(place(Vector2(Course.X0, Course.Z0)), _turn, Vector2.ONE * _zoom * Course.CELL)
	draw_texture(_pic, Vector2.ZERO, Color.WHITE if Course.mats else Color(.62, .62, .62))
	draw_set_transform(Vector2.ZERO)
	if not Course.mats: _own()
	if Course.mats:
		for h: Dictionary in Course.holes: _tag(place(Vector2(h.gx, h.gz)) + Vector2(0, -6), str(Course.yards(h.n - 1)), 20)
	else:
		var h: Dictionary = Course.holes[hole]
		var line: PackedVector2Array = []
		for p: Array in h.line: line.append(place(Vector2(p[0], p[1])))
		draw_polyline(line, Color(PALE, .55), 2, true)
		draw_circle(place(Vector2(h.tx, h.tz)), 6, PALE, true, -1, true)
		var at := place(pin) # a little flag
		draw_line(at, at - Vector2(0, 30), INK, 5, true); draw_line(at, at - Vector2(0, 30), PALE, 2.5, true)
		draw_colored_polygon([at - Vector2(0, 31), at + Vector2(19, -24), at - Vector2(0, 16)], Color("e2412f"))
	for o: Array in others:
		draw_circle(_held(o[0]), 9, INK, true, -1, true); draw_circle(_held(o[0]), 7, o[1], true, -1, true)
	if ball != Vector2.INF:
		draw_circle(_held(ball), 8, INK, true, -1, true); draw_circle(_held(ball), 5.5, Color.WHITE, true, -1, true)
	var me := _held(cart)
	var d := Vector2.UP.rotated(facing + _turn)
	for q: Array in [[18.0, INK], [13.5, Color("ffd166")]]:
		draw_colored_polygon([me + d * q[0], me + d.rotated(2.5) * q[0], me - d * q[0] * .35, me + d.rotated(-2.5) * q[0]], q[1])
	_words()

## The hole itself, brighter than the holes beside it.
func _own() -> void:
	var line: PackedVector2Array = []
	for p: Array in Course.holes[hole].line:
		if line.is_empty() or line[-1].distance_to(Vector2(p[0], p[1])) > .5: line.append(Vector2(p[0], p[1]))
	for shape in Geometry2D.offset_polyline(line, 38, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND):
		if Geometry2D.is_polygon_clockwise(shape) or Geometry2D.triangulate_polygon(shape).is_empty(): continue
		var on: PackedVector2Array = []; var from: PackedVector2Array = []
		for p in shape:
			on.append(place(p))
			from.append((p - Vector2(Course.X0, Course.Z0)) / Course.CELL / _pic.get_size())
		draw_colored_polygon(on, Color.WHITE, from, _pic)

func _words() -> void:
	draw_rect(Rect2(0, 0, WIDE, size.y), INK)
	if Course.mats:
		_line("Driving", 56, 46, _b, PALE); _line("range", 102, 46, _b, PALE)
		_line("Yards to each", 160, 25, _t, DIM); _line("green on the map", 190, 25, _t, DIM)
		return
	var h: Dictionary = Course.holes[hole]
	_line("Hole %d" % h.n, 58, 52, _b, PALE)
	_line("Par %d, %d yd" % [h.par, Course.yards(hole)], 96, 27, _t, DIM)
	draw_rect(Rect2(20, 120, WIDE - 40, 2), Color(DIM, .4))
	_line("To the pin", 160, 25, _t, DIM)
	_line(Course.dist_text(cart.distance_to(pin)), 214, 52, _b, Color("ffd166"))
	if ball == Vector2.INF:
		_line("To the tee", 276, 25, _t, DIM)
		_line(Course.dist_text(cart.distance_to(Vector2(h.tx, h.tz))), 320, 40, _b, PALE)
	else:
		_line("To your ball", 276, 25, _t, DIM)
		_line(Course.dist_text(cart.distance_to(ball)), 320, 40, _b, PALE)

func _line(t: String, y: float, px: int, f: Font, c: Color) -> void:
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if w > WIDE - 30: px = int(px * (WIDE - 30) / w)
	draw_string(f, Vector2(20, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)

func _tag(p: Vector2, t: String, px: int) -> void:
	p.x -= _b.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / 2
	draw_string_outline(_b, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 7, INK)
	draw_string(_b, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, PALE)
