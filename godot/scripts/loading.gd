class_name Loading extends CanvasLayer
## The loading screen, while a course is put up: on the way into a game, and back to the title screen, which puts the course up anew as well.
## It hangs beside the game and not in it, so that it stays while the game starts over. Putting up a course holds everything else up, so nothing here
## leaves its drawing to the engine: Loading.of() paints the screen and shows it at once. It goes away by itself, see _process.

const LEAST := 1.0 ## seconds it stays at least, so that it never just flashes past
const REST := 8 ## frames since the last piece of work. By then it is over, and the course has been drawn behind the screen: the first frames of one are slow
const MOST := 4.0 ## seconds it waits for those frames to come quickly
const GROUP := 12.0 ## seconds it waits for the others in a group
const FADE := .35
const TIPS := [
	"The landing marker ignores wind and side slopes. Read how the ball lies and allow for them.",
	"Hold {crouch} behind a putt to read the green from low down.",
	"Press {practice} for practice swings, over the ball or while others play. They do not count.",
	"Hold right click for the rangefinder. It allows for the slope.",
	"Hold {shot} for a flop, splash, punch or bump and run.",
	"Hold {spin} and move the mouse to choose your spin.",
	"Near 100% power is the sweet spot. Harder goes further, but not always straight.",
	"Drift down as you swing and the ball draws. Drift up and it fades.",
	"Press {map} for the full map, and {card} for your scorecard.",
	"A driver off the ground runs on past a 3 wood, if you hit it clean.",
	"Press {call} to call your buggy over.",
	"Press {radio} in the buggy for the radio, and again for the next station.",
	"Hold {horn} in the buggy to sound the horn. Friends near by hear it too.",
	"In a bunker, play a splash, or a flop if the face is steep.",
]

static var on := DisplayServer.get_name() != "headless" ## nobody looks at a game without a window, and most tests do not wait
static var now: Loading
static var _from := 0.0
static var _to := 1.0

var title := ""
var line := ""
var tip := ""
var hold := Callable() ## says who you are still waiting for, or nothing when you may start
var covering := false ## until it starts to fade. What you press meanwhile does not reach the game
var _course := 0
var _done := 0.0 ## how much of the work is done, from 0 to 1
var _bar := 0.0 ## how much of it the bar shows
var _t := 0.0 ## how long it has been up
var _from_when := 0.0
var _worked := 0 ## when the last piece of work was done, in ms
var _frames := 0 ## since the last piece of work
var _quick := 0 ## how many of the last ones came quickly
var _rested := -1.0 ## when the work was over
var _fade := 1.0
var _item: RID
var _shown := 0 ## when the screen was last sent out, in ms
var _soft := {} ## course: its picture, blurred, to fill the screen with
var _bold := Hud.font(600)
var _thin := Hud.font(500)

## Shows it, on top of everything.
static func cover(tree: SceneTree, course: int, name_: String, words: String) -> void:
	if not on: return
	if not is_instance_valid(now):
		now = Loading.new()
		tree.root.add_child(now)
	now._begin(course, name_, words)

## The next part of the work begins. The whole of it goes from 0 to 1, and this part from one share of that to another.
static func part(from: float, to: float) -> void:
	_from = from; _to = to
	of(0, 1)

## So many out of all the steps of this part are done.
static func of(i: int, all: int) -> void:
	if up(): now._work(lerpf(_from, _to, float(i) / all))

static func up() -> bool:
	return is_instance_valid(now) and now.covering

func _init() -> void:
	layer = 100
	process_mode = PROCESS_MODE_ALWAYS

func _enter_tree() -> void:
	_item = RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(_item, get_canvas())
	RenderingServer.canvas_item_set_default_texture_filter(_item, RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)

func _exit_tree() -> void:
	RenderingServer.free_rid(_item)

func _begin(course: int, name_: String, words: String) -> void:
	_course = course; title = name_; line = words; hold = Callable()
	var was := tip
	while tip == was: tip = Keys.fill(TIPS.pick_random())
	covering = true; visible = true
	_t = 0; _from_when = Time.get_ticks_msec() / 1000.0; _done = 0; _bar = 0; _fade = 1
	_work(0)

func _work(share: float) -> void:
	_done = maxf(_done, share)
	_frames = 0; _quick = 0; _rested = -1; _worked = Time.get_ticks_msec()
	if share > 0 and Time.get_ticks_msec() - _shown < 40: return
	_shown = Time.get_ticks_msec()
	_bar = maxf(_bar, _done)
	_paint()
	get_tree().root.disable_3d = true # half a course is not worth drawing
	RenderingServer.force_draw()
	DisplayServer.force_process_and_drop_events() # or Windows says that the game does not respond

func _input(_e: InputEvent) -> void:
	if covering: get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	if not visible: return
	get_tree().root.disable_3d = false
	if covering:
		_frames += 1
		_t = Time.get_ticks_msec() / 1000.0 - _from_when
		if _frames > REST or _frames > 3 and Time.get_ticks_msec() - _worked > 1500:
			_quick = _quick + 1 if dt < .1 else 0
			if _rested < 0: _rested = _t
			_done = 1
			var ready_ := _t >= LEAST and (_quick >= 3 or _t - _rested > MOST)
			if ready_ and not (_waiting() and _t - _rested < GROUP): covering = false
		_bar = move_toward(_bar, _done, dt * 3)
	else:
		_fade = move_toward(_fade, 0, minf(dt, .05) / FADE)
		if _fade <= 0: visible = false
	_paint()

func _waiting() -> String:
	return hold.call() if hold.is_valid() else ""

func _blurred() -> Texture2D:
	if not _soft.has(_course):
		var im: Image = CourseList.picture(_course).get_image()
		im.clear_mipmaps()
		im.resize(40, 20, Image.INTERPOLATE_LANCZOS)
		im.resize(640, 320, Image.INTERPOLATE_CUBIC)
		_soft[_course] = ImageTexture.create_from_image(im)
	return _soft[_course]

func _paint() -> void:
	var all := get_viewport().get_visible_rect().size
	RenderingServer.canvas_item_clear(_item)
	RenderingServer.canvas_item_set_modulate(_item, Color(1, 1, 1, _fade))
	var k := maxf(all.x / 640, all.y / 320)
	_blurred().draw_rect(_item, Rect2((all - Vector2(640, 320) * k) / 2, Vector2(640, 320) * k), false)
	_box(Rect2(Vector2.ZERO, all), Color(Hud.INK, .62))
	# the picture, like a print, with the words under it
	var w := minf(minf(all.x - 80, (all.y - 270) * 2), 680)
	var from := Vector2((all.x - w) / 2, (all.y - w / 2 - 190) / 2)
	_box(Rect2(from - Vector2(6, 6), Vector2(w + 12, w / 2 + 12)), Hud.PALE)
	CourseList.picture(_course).draw_rect(_item, Rect2(from, Vector2(w, w / 2)), false)
	var y := from.y + w / 2 + 62
	_text(_bold, title, y, 40, Hud.PALE)
	_text(_thin, line, y + 32, 19, Hud.PALE)
	_box(Rect2(from.x, y + 58, w, 6), Color(Hud.PALE, .25))
	_box(Rect2(from.x, y + 58, w * _bar, 6), Hud.GOLD)
	var who := _waiting() if _rested >= 0 else ""
	_text(_thin, who if who else "Loading...", y + 90, 17, Hud.PALE)
	_text(_thin, tip, all.y - 34, 17, Color(Hud.PALE, .8))

func _box(r: Rect2, c: Color) -> void:
	RenderingServer.canvas_item_add_rect(_item, r, c)

func _text(f: Font, s: String, y: float, size: int, c: Color) -> void:
	var wide := get_viewport().get_visible_rect().size.x
	while size > 11 and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > wide - 40: size -= 1
	f.draw_string(_item, Vector2(0, y), s, HORIZONTAL_ALIGNMENT_CENTER, wide, size, c, TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, get_window().content_scale_factor)
