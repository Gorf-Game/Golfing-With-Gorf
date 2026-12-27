class_name Spot extends Control
## The view from above of where a full shot comes down, so you can see over hills. The picture is only taken again when that place moves.
const SIZE := Vector2(250, 196)
const INK := Color("20281f")
const PALE := Color("f4f1e8")
const WARN := Color("ff9d5c")
var pictures := 0 ## how many have been taken
var _view := SubViewport.new()
var _cam := Camera3D.new()
var _pic := TextureRect.new()
var _over := Control.new()
var _land := Vector3.INF
var _pin := Vector3.ZERO
var _misses: Array[Vector3] = []
var _aim := 0.0
var _text := ""
var _risky := false
var _wait := 0.0
var _stale := false
var _bold := Hud.font(600)

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = SIZE
	size = SIZE
	clip_contents = true
	visible = false
	_view.size = Vector2i(SIZE * 2)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.gui_disable_input = true
	_view.msaa_3d = Viewport.MSAA_2X
	_view.mesh_lod_threshold = 3 # it is small
	add_child(_view)
	_cam.fov = 46
	_cam.near = 1
	_cam.cull_mask &= ~(1 << 19 | 4 | World.GRASS | World.MIRRORED) # without the first, the lakes are plain blue; the second is the ring on the ground, drawn here instead
	_view.add_child(_cam)
	_pic.texture = _view.get_texture()
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.size = SIZE
	add_child(_pic)
	_over.size = SIZE
	_over.draw.connect(_mark)
	add_child(_over)
	for c: Control in [_pic, _over]: c.mouse_filter = Control.MOUSE_FILTER_IGNORE

## misses: where a small miss would come down, if that is worth showing. land: where it comes down. risky: somewhere you do not want to be.
func look(dt: float, land: Vector3, pin: Vector3, aim: float, text: String, risky: bool, misses: Array[Vector3] = []) -> void:
	_wait -= dt
	if text != _text or risky != _risky:
		_text = text; _risky = risky
		_over.queue_redraw()
	if land.distance_squared_to(_land) > .02 or absf(aim - _aim) > .002 or pin != _pin or misses != _misses:
		_land = land; _pin = pin; _misses = misses.duplicate(); _aim = aim; _stale = true
	if not _stale or _wait > 0: return
	_stale = false
	_wait = .04
	# the flag comes into the picture when it is near enough
	var off := Vector2(pin.x - land.x, pin.z - land.z)
	var far := off.length() if off.length() < 75 else 0.0
	var mid := land + (Vector3(off.x, pin.y - land.y, off.y) * .4 if far else Vector3.ZERO)
	var f := Vector3(sin(aim), 0, -cos(aim))
	var up := 40 + far * .85
	if misses: # they come down well short, so look at both ends
		var short := (misses[0] + misses[1]) / 2
		up = maxf(up, 45 + short.distance_to(land) * 1.3)
		mid = mid.lerp(short, .5)
	mid -= f * up * .09 # room for the words at the bottom
	_cam.far = up * 3 + 60 # all of the picture, and no more than that
	_cam.look_at_from_position(mid - f * up * .62 + Vector3(0, up, 0), mid)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	pictures += 1
	_over.queue_redraw()

func _place(p: Vector3) -> Vector2:
	return _cam.unproject_position(p) / 2 if _cam.is_inside_tree() and not _cam.is_position_behind(p) else Vector2(-99, -99)

func _mark() -> void:
	if _land == Vector3.INF: return
	var at := _place(_land)
	if _misses:
		var all: PackedVector2Array = []
		var spots := _misses.duplicate()
		spots.append(_land)
		for p: Vector3 in spots:
			for i in 24: all.append(_place(p + Vector3(cos(i * TAU / 24), 0, sin(i * TAU / 24)) * 5.5))
		all = Geometry2D.convex_hull(all)
		_over.draw_colored_polygon(all.slice(0, -1), Color(WARN, .16))
		_over.draw_polyline(all, WARN, 2, true)
	var ring: PackedVector2Array = []
	for i in 33: ring.append(_place(_land + Vector3(cos(i * TAU / 32), 0, sin(i * TAU / 32)) * 4))
	var c := WARN if _risky else Color.WHITE
	_over.draw_polyline(ring, Color(INK, .5), 4, true)
	_over.draw_polyline(ring, c, 2, true)
	_over.draw_circle(at, 3, c, true, -1, true)
	var foot := _place(_pin)
	if Rect2(Vector2.ZERO, SIZE).grow(-4).has_point(foot):
		var top := foot - Vector2(0, 24)
		_over.draw_line(foot, top, PALE, 2, true)
		_over.draw_colored_polygon([top, top + Vector2(13, 4.5), top + Vector2(0, 9)], Color("d8322a"))
	_over.draw_rect(Rect2(0, SIZE.y - 28, SIZE.x, 28), Color(INK, .78))
	_over.draw_string(_bold, Vector2(10, SIZE.y - 9), _text, HORIZONTAL_ALIGNMENT_LEFT, SIZE.x - 20, 15, c)
	_over.draw_rect(Rect2(Vector2.ZERO, SIZE), Color(INK, .8), false, 3)
