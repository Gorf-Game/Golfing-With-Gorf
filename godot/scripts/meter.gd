class_name Meter extends Label
## Frames a second, and how long the graphics card and the processor work on each. Those two show what a new texture costs, even when the frame rate is held to the screen's.
const EVERY := .5
var watched: Array[Viewport] = [] ## the pictures drawn each frame: the main one and the one in the lakes
var game := 0.0 ## time spent on the game itself, added up by the main script
var _t := 0.0
var _n := 0
var _worst := 0.0
var _card := 0.0
var _cards := 0
var _own := 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var s := LabelSettings.new()
	s.font = Hud.font(600); s.font_size = 15; s.font_color = Hud.PALE
	label_settings = s
	var b := StyleBoxFlat.new()
	b.bg_color = Color(Hud.INK, .78)
	b.content_margin_left = 10; b.content_margin_right = 10; b.content_margin_top = 4; b.content_margin_bottom = 4
	add_theme_stylebox_override("normal", b)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_top = 6

func watch(on: bool) -> void:
	visible = on
	for v in watched: RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), on)
	_t = 0; _n = 0; _worst = 0; _card = 0; _cards = 0; _own = 0
	text = "Counting frames"

func _process(dt: float) -> void:
	if not visible: return
	_t += dt
	_n += 1
	_worst = maxf(_worst, dt)
	_own += RenderingServer.get_frame_setup_time_cpu() + game
	game = 0
	var card := 0.0
	for v in watched:
		if v is SubViewport and v.render_target_update_mode == SubViewport.UPDATE_DISABLED: continue # it still tells its last time
		card += RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid())
		_own += RenderingServer.viewport_get_measured_render_time_cpu(v.get_viewport_rid())
	if card > 0: # the first few frames have no answer yet
		_card += card
		_cards += 1
	if _t < EVERY: return
	text = say(_n / _t, _card / maxi(_cards, 1), _own / _n, _worst * 1000)
	_t = 0; _n = 0; _worst = 0; _card = 0; _cards = 0; _own = 0

static func say(fps: float, card: float, own: float, worst: float) -> String:
	return "%d fps    graphics card %.1f ms    processor %.1f ms    slowest frame %.0f ms" % [roundi(fps), card, own, worst]
