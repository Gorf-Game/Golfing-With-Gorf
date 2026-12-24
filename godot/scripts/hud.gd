class_name Hud extends CanvasLayer
const INK := Color("20281f")
const PALE := Color("f4f1e8")
signal club_picked(i: int)
signal pressed(what: String)

var pin: Label
var sub: Label
var wind: Label
var big: Label
var small: Label
var gauge: Label
var track: ColorRect
var fill: ColorRect
var row: HBoxContainer ## the club names
var clubs: Array[Button] = []
var play: Control
var start: Control
var menu: Control
var map: CourseMap ## the small one, in the corner
var chart: Control ## the large one
var big_map: CourseMap
var scope: Scope
var goal := Vector2.INF ## where the marker for your ball or the next tee goes on screen, off the edge if need be
var goal_text := ""
var fade: ColorRect
var arrow: Control
var arrow_angle := 0.0
var mark := Vector2(-1, -1)
var feedback: Feedback
var _dot: Control
var _msg: VBoxContainer
var _msg_t := 0.0
var _menu_b := {}
var _start_b := {}
var news: Label ## about updates
var fetch: Button
var _bold := font(600)

static func font(weight: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = load("res://assets/InstrumentSans.woff2")
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return f

func _label(size: int, weight := 500, color := INK) -> Label:
	var l := Label.new()
	var s := LabelSettings.new()
	s.font = font(weight); s.font_size = size; s.font_color = color
	if color == PALE: s.shadow_color = Color(INK, .7); s.shadow_size = 6; s.shadow_offset = Vector2(0, 1)
	else: s.outline_color = Color("ece7da", .35); s.outline_size = 6
	l.label_settings = s
	return l

func _button(text: String, dark := false) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", font(600))
	b.add_theme_font_size_override("font_size", 18)
	for s: String in ["normal", "hover", "pressed", "focus"]:
		var x := StyleBoxFlat.new()
		var on := s in ["hover", "pressed"]
		x.bg_color = (Color("39463a") if on else INK) if dark else (PALE if on else Color(INK, 0))
		if s == "focus": x.draw_center = false; x.border_color = PALE; x.set_border_width_all(2)
		x.content_margin_left = 18; x.content_margin_right = 18; x.content_margin_top = 11; x.content_margin_bottom = 11
		b.add_theme_stylebox_override(s, x)
	b.add_theme_color_override("font_color", PALE)
	b.add_theme_color_override("font_focus_color", PALE)
	for s: String in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]: b.add_theme_color_override(s, PALE if dark else INK)
	return b

func _full(c: Control, to: Node) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	to.add_child(c)
	return c

func _panel(alpha: float) -> Array: # dimmed screen with a centred column
	var back := ColorRect.new()
	back.color = Color(INK, alpha)
	_full(back, self)
	back.visible = false
	var mid := _full(CenterContainer.new(), back)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 380
	mid.add_child(v)
	return [back, v]

func _ready() -> void:
	play = _full(Control.new(), self)
	play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play.visible = false
	var info := VBoxContainer.new()
	info.position = Vector2(26, 18)
	info.add_theme_constant_override("separation", 0)
	play.add_child(info)
	pin = _label(36, 600); sub = _label(17)
	info.add_child(pin); info.add_child(sub)
	var wr := HBoxContainer.new()
	var wb := PanelContainer.new()
	var ws := StyleBoxFlat.new(); ws.bg_color = Color(INK, .72); ws.set_content_margin_all(4); ws.content_margin_left = 12; wb.add_theme_stylebox_override("panel", ws)
	wb.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); wb.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	wb.offset_right = -22; wb.offset_left = -22; wb.offset_top = 18
	play.add_child(wb); wb.add_child(wr)
	wind = _label(17, 500, PALE); wr.add_child(wind)
	arrow = Control.new(); arrow.custom_minimum_size = Vector2(28, 28); wr.add_child(arrow)
	arrow.draw.connect(func() -> void:
		var d := Vector2(sin(arrow_angle), -cos(arrow_angle)) * 9
		var c := Vector2(14, 13)
		arrow.draw_line(c - d, c + d, PALE, 2, true)
		for s: float in [-2.5, 2.5]: arrow.draw_line(c + d, c + d + d.rotated(s) * .7, PALE, 2, true))
	_msg = VBoxContainer.new()
	_msg.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_msg.anchor_top = .2; _msg.anchor_bottom = .2
	_msg.modulate.a = 0
	play.add_child(_msg)
	big = _label(40, 600); small = _label(18)
	for l: Label in [big, small]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _msg.add_child(l)
	var low := VBoxContainer.new()
	low.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	low.grow_vertical = Control.GROW_DIRECTION_BEGIN
	low.offset_bottom = -14
	play.add_child(low)
	gauge = _label(21, 500, PALE); gauge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; low.add_child(gauge)
	track = ColorRect.new(); track.color = Color(PALE, .33); track.custom_minimum_size = Vector2(320, 3); track.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; low.add_child(track)
	fill = ColorRect.new(); fill.color = PALE; fill.size = Vector2(0, 3); track.add_child(fill)
	var gap := Control.new(); gap.custom_minimum_size.y = 14; low.add_child(gap)
	row = HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 8); low.add_child(row)
	for i in Ball.CLUBS.size():
		var b := Button.new()
		b.text = Ball.CLUBS[i].b; b.tooltip_text = Ball.CLUBS[i].n; b.flat = true; b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 16)
		for s: String in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(s, PALE)
		b.add_theme_color_override("font_outline_color", Color(INK, .45)); b.add_theme_constant_override("outline_size", 5)
		b.pressed.connect(func() -> void: club_picked.emit(i))
		row.add_child(b); clubs.append(b)
	feedback = Feedback.new(); play.add_child(feedback)
	_dot = _full(Control.new(), play)
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dot.draw.connect(func() -> void:
		if mark.x >= 0: _dot.draw_arc(mark, 9, 0, TAU, 32, Color.WHITE, 2, true)
		if goal != Vector2.INF: _draw_goal())
	map = CourseMap.new()
	map.size = Vector2(190, 190)
	play.add_child(map)
	scope = _full(Scope.new(), self)
	fade = _full(ColorRect.new(), self)
	fade.color = Color("dcd8cc"); fade.modulate.a = 0; fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_start(); _menu(); _chart()
	_let_through(play)
	_let_through(chart)

## Only the club buttons take clicks: everything else on screen lets them reach the game.
func _let_through(c: Node) -> void:
	if c is Control and not c is Button: c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in c.get_children(): _let_through(k)

func _start() -> void:
	start = _full(MarginContainer.new(), self)
	for s: String in ["left", "right", "top", "bottom"]: start.add_theme_constant_override("margin_" + s, 60)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; start.add_child(v)
	v.add_child(_label(60, 600)); (v.get_child(0) as Label).text = "Golfing With Gorf"
	v.add_child(_label(18)); (v.get_child(1) as Label).text = "Eighteen holes, par 72."
	var s := Control.new(); s.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(s)
	var box := PanelContainer.new()
	var st := StyleBoxFlat.new(); st.bg_color = Color(INK, .78); st.set_content_margin_all(18); box.add_theme_stylebox_override("panel", st)
	var how := _label(17, 500, PALE); how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; how.custom_minimum_size.x = 600
	how.text = "Aim with the mouse and scroll to change club. Hold the left button or Space to step up to the ball, sweep right to take the club back, then left to swing. How far back you go and how fast you swipe through set the power. Stay level to hit it straight: drift down and it draws, drift up and it fades. The panel in the bottom right shows your speed, path and shot shape. Walk with WASD, or press E by the buggy to drive. Hold right click for the rangefinder, Tab for your scorecard, and N for the map. Play the holes in order: the arrow leads you to the next tee."
	box.add_child(how); v.add_child(box)
	var g := Control.new(); g.custom_minimum_size.y = 10; v.add_child(g)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 12); v.add_child(row)
	for q: Array in [["go", "Tee off"], ["fresh", "New round"]]:
		var b := _button(q[1], true); b.pressed.connect(func() -> void: pressed.emit(q[0])); row.add_child(b); _start_b[q[0]] = b

	news = _label(17, 600, PALE); news.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; row.add_child(news)
	fetch = _button("Restart to update", true); fetch.pressed.connect(Update.restart); row.add_child(fetch); fetch.visible = false
	Update.changed.connect(_news); _news()

## What the updater is doing, next to the buttons on the title screen.
func _news() -> void:
	fetch.visible = Update.state == "ready"
	match Update.state:
		"getting": news.text = "Getting an update, %d%%" % roundi(Update.share * 100)
		"ready": news.text = "An update is ready."
		"exe": news.text = "There is a new version to download."
		_: news.text = "Build %d" % Update.build

## Offers to carry on with a round you left.
func offer(hole: int) -> void:
	_start_b.go.text = "Tee off" if hole == 0 else "Carry on at hole %d" % (hole + 1)
	_start_b.fresh.visible = hole > 0

func _menu() -> void:
	var p := _panel(.72)
	menu = p[0]
	var v: VBoxContainer = p[1]
	v.add_theme_constant_override("separation", 2)
	v.add_child(_label(36, 600, PALE)); (v.get_child(0) as Label).text = "Paused"
	for q: Array in [["resume", "Resume"], ["restart", "Restart hole"], ["fresh", "Start a new round"], ["pace", ""], ["sens", ""], ["quality", ""], ["full", "Full screen (F11)"], ["sound", ""], ["quit", "Quit to desktop"]]:
		var b := _button(q[1]); b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func() -> void: pressed.emit(q[0]))
		v.add_child(b); _menu_b[q[0]] = b
	var keys := _label(15, 500, PALE)
	keys.text = "\nHold click: step up and swing      Scroll, Q, E: change club\n1, 3 to 9: that club (5 again: 5 wood)      0: wedges      P: putter\nWASD, Shift: walk, run      F: go to your ball or the next tee\nE: get in or out of the buggy      B: call it over\nSpace in the buggy: hop, or hold in a turn to drift\nRight click or G: rangefinder      Tab: scorecard      N: map\nR: restart hole      M: sound"
	v.add_child(keys)

func set_option(name: String, text: String) -> void:
	_menu_b[name].text = text

func open_menu(on: bool) -> void:
	menu.visible = on
	if on: _menu_b.resume.grab_focus()

## The whole course, on a sheet over the screen.
func _chart() -> void:
	chart = _full(ColorRect.new(), self)
	(chart as ColorRect).color = Color(INK, .72)
	chart.visible = false
	big_map = CourseMap.new()
	big_map.big = true
	chart.add_child(big_map)

## An arrow and a few words that lead you to your ball or the next tee.
func _draw_goal() -> void:
	var r := Rect2(Vector2(70, 110), (play.size - Vector2(140, 250)).max(Vector2(50, 50)))
	var p := goal
	if not r.has_point(p):
		var c := r.get_center()
		var d := p - c
		p = c + d * minf(r.size.x / 2 / maxf(absf(d.x), .01), r.size.y / 2 / maxf(absf(d.y), .01))
		var a := d.normalized()
		_dot.draw_colored_polygon([p + a * 17, p + a.rotated(2.3) * 12, p + a.rotated(-2.3) * 12], PALE)
	else:
		_dot.draw_colored_polygon([p + Vector2(0, -8), p + Vector2(-8, -21), p + Vector2(8, -21)], PALE)
		p.y -= 14
	var w := _bold.get_string_size(goal_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var at := Vector2(clampf(p.x - w / 2, 14, play.size.x - w - 14), p.y - 20)
	_dot.draw_rect(Rect2(at + Vector2(-9, -19), Vector2(w + 18, 27)), Color(INK, .72))
	_dot.draw_string(_bold, at, goal_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, PALE)

func say(a: String, b := "", secs := 3.2) -> void:
	big.text = a; big.visible = a != ""
	small.text = b
	_msg_t = secs if secs > 0 else INF
	_msg.modulate.a = 1

func hush() -> void:
	_msg_t = 0

func set_club(i: int) -> void:
	for k in clubs.size():
		clubs[k].text = Ball.CLUBS[k].n if k == i else Ball.CLUBS[k].b
		clubs[k].modulate.a = 1.0 if k == i else .82
		clubs[k].add_theme_font_override("font", font(700 if k == i else 500))

func set_fill(v: float) -> void:
	fill.size = Vector2(320 * clampf(v, 0, 1), 3)

func _process(dt: float) -> void:
	_msg_t -= dt
	if _msg_t <= 0: _msg.modulate.a = move_toward(_msg.modulate.a, 0, dt * 3)
	arrow.queue_redraw()
	map.position = Vector2(play.size.x - 212, 62)
	var k := minf((play.size.x - 80) / Course.NX, (play.size.y - 80) / Course.NZ)
	big_map.size = Vector2(Course.NX, Course.NZ) * k
	big_map.position = (play.size - big_map.size) / 2
	if scope.visible: scope.queue_redraw()
	# bottom right, lifted above the club names when the window is narrow
	feedback.position = play.size - Feedback.SIZE - Vector2(22, 22 if play.size.x > 1300 else 100)
	_dot.queue_redraw()
