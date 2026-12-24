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
var clubs: Array[Button] = []
var play: Control
var start: Control
var menu: Control
var card: Control
var fade: ColorRect
var arrow: Control
var arrow_angle := 0.0
var mark := Vector2(-1, -1)
var feedback: Feedback
var _dot: Control
var _msg: VBoxContainer
var _msg_t := 0.0
var _menu_b := {}
var _card_text: Label
var _card_rows: GridContainer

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
	wr.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	wr.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	wr.offset_right = -26; wr.offset_left = -26; wr.offset_top = 22
	play.add_child(wr)
	wind = _label(17); wr.add_child(wind)
	arrow = Control.new(); arrow.custom_minimum_size = Vector2(28, 28); wr.add_child(arrow)
	arrow.draw.connect(func() -> void:
		var d := Vector2(sin(arrow_angle), -cos(arrow_angle)) * 9
		var c := Vector2(14, 13)
		arrow.draw_line(c - d, c + d, INK, 2, true)
		for s: float in [-2.5, 2.5]: arrow.draw_line(c + d, c + d + d.rotated(s) * .7, INK, 2, true))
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
	var row := HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 8); low.add_child(row)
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
		if mark.x >= 0: _dot.draw_arc(mark, 9, 0, TAU, 32, Color.WHITE, 2, true))
	fade = _full(ColorRect.new(), self)
	fade.color = Color("dcd8cc"); fade.modulate.a = 0; fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_start(); _menu(); _card()
	_let_through(play)
	_let_through(card)

## Only the club buttons take clicks: everything else on screen lets them reach the game.
func _let_through(c: Node) -> void:
	if c is Control and not c is Button: c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in c.get_children(): _let_through(k)

func _start() -> void:
	start = _full(MarginContainer.new(), self)
	for s: String in ["left", "right", "top", "bottom"]: start.add_theme_constant_override("margin_" + s, 60)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; start.add_child(v)
	v.add_child(_label(60, 600)); (v.get_child(0) as Label).text = "Golfing With Gorf"
	v.add_child(_label(18)); (v.get_child(1) as Label).text = "Godot test, one hole. Compare the swing with the other version."
	var s := Control.new(); s.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(s)
	var box := PanelContainer.new()
	var st := StyleBoxFlat.new(); st.bg_color = Color(INK, .78); st.set_content_margin_all(18); box.add_theme_stylebox_override("panel", st)
	var how := _label(17, 500, PALE); how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; how.custom_minimum_size.x = 600
	how.text = "Aim with the mouse and scroll to change club. Hold the left button or Space to step up to the ball, sweep right to take the club back, then left to swing. How far back you go and how fast you swipe through set the power. Stay level to hit it straight: drift down and it draws, drift up and it fades. The panel in the bottom right shows your speed, path and shot shape. Walk with WASD, and press F to go straight to your ball."
	box.add_child(how); v.add_child(box)
	var g := Control.new(); g.custom_minimum_size.y = 10; v.add_child(g)
	var go := _button("Tee off", true); go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; go.pressed.connect(func() -> void: pressed.emit("go")); v.add_child(go)

func _menu() -> void:
	var p := _panel(.72)
	menu = p[0]
	var v: VBoxContainer = p[1]
	v.add_theme_constant_override("separation", 2)
	v.add_child(_label(36, 600, PALE)); (v.get_child(0) as Label).text = "Paused"
	for q: Array in [["resume", "Resume"], ["restart", "Restart hole"], ["card", "Scorecard"], ["pace", ""], ["sens", ""], ["quality", ""], ["full", "Full screen (F11)"], ["sound", ""], ["quit", "Quit to desktop"]]:
		var b := _button(q[1]); b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func() -> void: pressed.emit(q[0]))
		v.add_child(b); _menu_b[q[0]] = b
	var keys := _label(15, 500, PALE)
	keys.text = "\nHold click: step up and swing      Scroll, Q, E: change club\n1, 3 to 9: that club (5 again: 5 wood)      0: wedges      P: putter\nWASD, Shift: walk, run      F: go to your ball\nTab: scorecard      R: restart      M: sound"
	v.add_child(keys)

func set_option(name: String, text: String) -> void:
	_menu_b[name].text = text

func open_menu(on: bool) -> void:
	menu.visible = on
	if on: _menu_b.resume.grab_focus()

func _card() -> void:
	var p := _panel(.6)
	card = p[0]
	var box := PanelContainer.new()
	var st := StyleBoxFlat.new(); st.bg_color = Color("f6f3ea"); st.set_content_margin_all(24); box.add_theme_stylebox_override("panel", st)
	p[1].add_child(box)
	var v := VBoxContainer.new(); box.add_child(v)
	v.add_child(_label(30, 600)); (v.get_child(0) as Label).text = "Scorecard"
	_card_text = _label(16); v.add_child(_card_text)
	_card_rows = GridContainer.new(); _card_rows.columns = 4; _card_rows.add_theme_constant_override("h_separation", 34); v.add_child(_card_rows)

func show_card(text: String, rows: Array) -> void:
	_card_text.text = text + "\n"
	for c in _card_rows.get_children(): c.queue_free()
	for r: Array in rows:
		for t: String in r:
			var l := _label(16); l.text = t; _card_rows.add_child(l)
	card.visible = true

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
	# bottom right, lifted above the club names when the window is narrow
	feedback.position = play.size - Feedback.SIZE - Vector2(22, 22 if play.size.x > 1300 else 100)
	_dot.queue_redraw()
