class_name Hud extends CanvasLayer
const INK := Color("20281f")
const PALE := Color("f4f1e8")
signal play_course(i: int, fresh: bool)
signal shot_picked(shot: String)
signal club_picked(i: int)
signal pressed(what: String)
signal course(i: int)
signal dropped(i: int)
signal moved(id: String) ## to the other team
signal sensed(what: String, to: float) ## a mouse sensitivity: which one of SENS, and what it is now
signal join_game(code: String, host: bool)

var pin: Label
var sub: Label
var wind: Label
var big: Label
var small: Label
var gauge: Label
var track: ColorRect
var _aim_at: ColorRect
var fill: ColorRect
var row: HBoxContainer ## the club names
var clubs: Array[Button] = []
var play: Control
var start: Control
var menu: Control
var board: Board ## the leaderboards
var career: CareerPage ## your statistics
var round_end: RoundEnd ## the scorecard after the last hole
var sliders := {} ## kind of sound: its slider
var _percent := {}
var _try := "" ## the slider that moved last
var _trying: Timer
var map: CourseMap ## the small one, in the corner
var chart: Control ## the large one
var big_map: CourseMap
var scope: Scope
var goal := Vector2.INF ## where the marker for your ball or the next tee goes on screen, off the edge if need be
var goal_text := ""
var fade: ColorRect
var arrow: Control
var arrow_angle := 0.0
var _wind_box: StyleBoxFlat
var mark := Vector2(-1, -1)
var feedback: Feedback
var spin: SpinPick
var lie: LiePick
var wheel: ShotWheel ## the kinds of shot, while its key is held
var wardrobe: Wardrobe ## the character screen
var meter: Meter ## frames a second
var spot: Spot ## where you would land, from above
var _dot: Control
var _msg: VBoxContainer
var _msg_t := 0.0
var _menu_b := {}
var _start_b := {}
var _paused: Label
var news: Label ## about updates
var fetch: Button
var nick: LineEdit
var _code: LineEdit
var _friends: Control ## the form to host or join
var _lobby: Control ## the players, once you are in a game
var _lobby_text: Label
var _lobby_code: Label
var _copy: Button
var _lobby_go: Button
var _lobby_who: VBoxContainer
var _lobby_who2: VBoxContainer ## the second team
var _why: Label
var _solo_row: Control
var course_list: CourseList ## for the host of a group beside the lobby, and for a round of your own
var _course_box: PanelContainer
var _group: VBoxContainer
var _group_box: PanelContainer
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

const PLAIN := 0 ## on a dark card
const DARK := 1 ## straight over the course
const MAIN := 2 ## the one you most likely want
const GOLD := Color("e8c069")

func _button(text: String, kind := PLAIN) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", font(600))
	b.add_theme_font_size_override("font_size", 18)
	paint(b, kind)
	return b

func paint(b: Button, kind: int) -> void:
	for s: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var x := StyleBoxFlat.new()
		x.set_corner_radius_all(9)
		x.content_margin_left = 20; x.content_margin_right = 20; x.content_margin_top = 11; x.content_margin_bottom = 11
		x.bg_color = [Color(PALE, .10), Color(INK, .88), PALE][kind]
		if s in ["hover", "pressed"]: x.bg_color = [Color(PALE, .24), Color("414f42"), GOLD][kind]
		if s == "pressed": x.bg_color = x.bg_color.darkened(.12)
		if s == "disabled": x.bg_color.a *= .5
		if s == "focus": x.draw_center = false; x.border_color = GOLD; x.set_border_width_all(2)
		b.add_theme_stylebox_override(s, x)
	for s: String in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]: b.add_theme_color_override(s, INK if kind == MAIN else PALE)
	b.add_theme_color_override("font_disabled_color", Color(PALE, .5))

## A dark card with a column in it.
func card(to: Container, wide: float) -> VBoxContainer:
	var box := PanelContainer.new()
	var st := StyleBoxFlat.new(); st.bg_color = Color(INK, .95); st.set_corner_radius_all(16); st.set_content_margin_all(28)
	box.add_theme_stylebox_override("panel", st)
	var v := VBoxContainer.new(); v.custom_minimum_size.x = wide
	box.add_child(v); to.add_child(box)
	return v

## Buttons side by side of which one is chosen. They are put in list, for lit().
func choice(names: Array, list: Array, then: Callable) -> HBoxContainer:
	var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 6)
	for i in names.size():
		var b := _button(names[i])
		for s: String in ["normal", "hover", "pressed", "focus"]: b.get_theme_stylebox(s).content_margin_top = 7; b.get_theme_stylebox(s).content_margin_bottom = 7
		b.custom_minimum_size.x = 92
		b.pressed.connect(func() -> void: then.call(i))
		r.add_child(b); list.append(b)
	return r

func lit(list: Array, i: int) -> void:
	for k in list.size(): glow(list[k], k == i)

func glow(b: Button, on: bool) -> void:
	(b.get_theme_stylebox("normal") as StyleBoxFlat).bg_color = PALE if on else Color(PALE, .10)
	(b.get_theme_stylebox("hover") as StyleBoxFlat).bg_color = PALE if on else Color(PALE, .24)
	for s: String in ["font_color", "font_focus_color", "font_hover_color"]: b.add_theme_color_override(s, INK if on else PALE)

func _full(c: Control, to: Node) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	to.add_child(c)
	return c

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
	_group = VBoxContainer.new(); _group.add_theme_constant_override("separation", 2); 
	_group_box = PanelContainer.new(); _group_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; _group_box.visible = false
	var gs := StyleBoxFlat.new(); gs.bg_color = Color(INK, .72); gs.set_content_margin_all(8); gs.content_margin_right = 12; _group_box.add_theme_stylebox_override("panel", gs)
	var air := Control.new(); air.custom_minimum_size.y = 8; info.add_child(air)
	info.add_child(_group_box); _group_box.add_child(_group)
	_give = PanelContainer.new(); _give.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; _give.visible = false; _give.add_theme_stylebox_override("panel", gs); info.add_child(_give)
	var give := VBoxContainer.new(); give.add_theme_constant_override("separation", 5); _give.add_child(give)
	_give_l = _label(17, 600, PALE); give.add_child(_give_l)
	var rail := ColorRect.new(); rail.color = Color(PALE, .3); rail.custom_minimum_size = Vector2(230, 6); give.add_child(rail)
	_give_bar = ColorRect.new(); _give_bar.color = GOLD; _give_bar.size = Vector2(0, 6); rail.add_child(_give_bar)
	var wr := HBoxContainer.new()
	var wb := PanelContainer.new()
	var ws := StyleBoxFlat.new(); _wind_box = ws; ws.bg_color = Color(INK, .72); ws.set_content_margin_all(4); ws.content_margin_left = 12; wb.add_theme_stylebox_override("panel", ws)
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
	_shots = HBoxContainer.new(); _shots.alignment = BoxContainer.ALIGNMENT_CENTER; _shots.add_theme_constant_override("separation", 8); low.add_child(_shots)
	for k: String in Ball.SHOTS:
		var b := _word_button(Ball.SHOTS[k].n, "")
		b.pressed.connect(func() -> void: shot_picked.emit(k))
		_shots.add_child(b); _shot_b[k] = b
	_shot_key = _label(16, 500, PALE); _shots.add_child(_shot_key)
	_practice = _label(17, 600, PALE); _practice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _practice.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; low.add_child(_practice)
	var ps := StyleBoxFlat.new(); ps.bg_color = Color(INK, .72); ps.content_margin_left = 10; ps.content_margin_right = 10; ps.content_margin_top = 2; ps.content_margin_bottom = 3; _practice.add_theme_stylebox_override("normal", ps)
	gauge = _label(21, 500, PALE); gauge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; low.add_child(gauge)
	track = ColorRect.new(); track.color = Color(PALE, .33); track.custom_minimum_size = Vector2(320, 3); track.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; low.add_child(track)
	fill = ColorRect.new(); fill.color = PALE; fill.size = Vector2(0, 3); track.add_child(fill)
	_aim_at = ColorRect.new(); _aim_at.color = AIM; _aim_at.visible = false; track.add_child(_aim_at)
	var gap := Control.new(); gap.custom_minimum_size.y = 14; low.add_child(gap)
	row = HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 8); low.add_child(row)
	for i in Ball.CLUBS.size():
		var b := _word_button(Ball.CLUBS[i].b, Ball.CLUBS[i].n)
		b.pressed.connect(func() -> void: club_picked.emit(i))
		row.add_child(b); clubs.append(b)
	feedback = Feedback.new(); play.add_child(feedback)
	spin = SpinPick.new(); play.add_child(spin)
	lie = LiePick.new(); play.add_child(lie)
	wheel = _full(ShotWheel.new(), play)
	spot = Spot.new(); play.add_child(spot)
	_dot = _full(Control.new(), play)
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dot.draw.connect(func() -> void:
		if mark.x >= 0: _dot.draw_arc(mark, 9, 0, TAU, 32, Color.WHITE, 2, true)
		if goal != Vector2.INF: _draw_goal())
	map = CourseMap.new()
	map.size = Vector2(190, 190)
	play.add_child(map)
	_choice_box()
	scope = _full(Scope.new(), self)
	fade = _full(ColorRect.new(), self)
	fade.color = Color("dcd8cc"); fade.modulate.a = 0; fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drop_box()
	_how = _label(17, 500, PALE); _how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _how.custom_minimum_size.x = 780; _how.label_settings.line_spacing = 8
	_cheat = _label(15, 500, PALE)
	_start()
	round_end = RoundEnd.new(self); _full(round_end, self)
	_menu(); _chart()
	options = Options.new(self); _full(options, self)
	options.closed.connect(func() -> void:
		(menu.get_child(0) as Control).visible = true
		if menu.visible: _menu_b.options.grab_focus()
		elif start.visible: _start_b.options.grab_focus())
	wardrobe = Wardrobe.new(self); _full(wardrobe, self)
	controls = Controls.new(self); _full(controls, self)
	board = Board.new(self); _full(board, self)
	board.closed.connect(func() -> void:
		if round_end.visible: round_end.lists.grab_focus()
		elif picker.visible: _pick_board.grab_focus()
		elif start.visible: _start_b.board.grab_focus())
	career = CareerPage.new(self); _full(career, self)
	career.closed.connect(func() -> void:
		if round_end.visible: round_end.career.grab_focus()
		elif start.visible: _start_b.career.grab_focus())
	tune = Tune.new(self); tune.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); tune.grow_horizontal = Control.GROW_DIRECTION_BOTH; tune.offset_top = 18; play.add_child(tune)
	controls.closed.connect(func() -> void:
		if options.visible: options.keys.grab_focus()
		elif start.visible: _start_b.options.grab_focus())
	show_keys()
	meter = Meter.new(); add_child(meter)
	_let_through(play)
	_let_through(chart)

## Only the club buttons take clicks: everything else on screen lets them reach the game.
func _let_through(c: Node) -> void:
	if c is Control and not c is Button: c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in c.get_children(): _let_through(k)

const HOW := "Aim with the mouse and scroll to change club. Hold the left button or {jump} to step up to the ball, sweep right to take the club back, then left to swing (left-handers the other way round).\nHow far back you go and how fast you swipe set the power. Your first five swings teach the game your 100%, which you can tune again in Options. A bit harder goes further, far harder is a gamble.\nStay level to hit it straight: drift down and it draws, drift up and it fades.\nOff the ground, without a tee, a cleanly hit driver runs on past a 3 wood, but a small miss comes out thin or topped. The orange outline shows what a small miss costs.\nThe landing marker ignores wind, side slopes and what grass or sand takes: allow for them yourself.\nThe panel bottom right shows speed, path, shape, launch and height. Full power needs a full backswing: the dark green on the bar. Press {practice} for practice swings, also while you wait.\nWalk with {walk}, jump with {jump}, or press {ride} by the buggy to drive, or by a friend's to ride with them. Hold {crouch} to crouch, also behind a putt to read it. Crouch at a run, or down a hill, and you slide.\nHold {spin} to add spin, and {shot} for a flop, splash, punch or bump and run. In sand, splash, or flop if it is steep.\nHold right click for the rangefinder: it shows the distance, the slope, and how far the shot plays with the slope allowed for. Press {card} for your scorecard, and {map} for the full map.\nPlay the holes in order: the arrow leads you to the next tee."
const CHEAT := "\nHold click: step up and swing      Scroll, {prev}, {next}: change club\n1, 3 to 9: that club (5 again: 5 wood)      0: wedges      {putter}: putter\n{walk}, {run}: walk, run      {jump}: jump      {crouch}: crouch, slide at a run      {go}: go to your ball or the next tee\nKeep {jump} down, hold {left} or {right} and turn the same way: every hop gets faster\n{ride}: get in or out of a buggy, even a moving one      {call}: call yours over      {jump} in a turn: drift      {horn}: horn      {radio}: radio\nHold {spin} or the wheel and move the mouse: spin      Tap {spin}: normal spin      Hold {shot} and move the mouse: shot type      {practice}: practice swings on or off\nRight click or {range}: rangefinder      {card}: scorecard      {map}: full map\nHold {concede} on the green in match play: concede the hole\n{restart}: restart hole      {mute}: sound on or off      {fps}: frame rate"
var _how: Label
var _cheat: Label
var controls: Controls
var options: Options
var tune: Tune
var hosting := func() -> bool: return false ## whether you host a group
var grouped := func() -> bool: return false ## whether you are in one

func _start() -> void:
	start = _full(MarginContainer.new(), self)
	for s: String in ["left", "right", "top", "bottom"]: start.add_theme_constant_override("margin_" + s, 60)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; start.add_child(v)
	v.add_child(_label(60, 600)); (v.get_child(0) as Label).text = "Golfing With Gorf"
	v.add_child(_label(18)); (v.get_child(1) as Label).text = "Eighteen holes, par 72."
	var s := Control.new(); s.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(s)
	var air := Control.new(); air.custom_minimum_size.y = 6; v.add_child(air)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 12); v.add_child(row)
	for q: Array in [["go", "Tee off", MAIN], ["fresh", "New round", DARK], ["range", "Driving range", DARK], ["board", "Leaderboards", DARK], ["look", "Your golfer", DARK], ["options", "Options", DARK], ["how", "How to play", DARK], ["quit", "Quit", DARK]]:
		var b := _button(q[1], q[2]); b.pressed.connect(func() -> void: pressed.emit("courses" if q[0] == "fresh" else q[0])); row.add_child(b); _start_b[q[0]] = b
	_start_b.go.custom_minimum_size.x = 170
	_start_b.board.visible = Online.on()
	var stats := _button("Career", DARK); stats.pressed.connect(func() -> void: pressed.emit("career")); row.add_child(stats); row.move_child(stats, _start_b.look.get_index()); _start_b.career = stats

	news = _label(17, 600, PALE); news.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_corner = HBoxContainer.new(); _corner.add_theme_constant_override("separation", 14); _corner.size_flags_horizontal = Control.SIZE_SHRINK_END; _corner.size_flags_vertical = Control.SIZE_SHRINK_END; start.add_child(_corner)
	_corner.add_child(news)
	_check = _button("Check for updates", DARK); _check.pressed.connect(func() -> void: pressed.emit("check")); _corner.add_child(_check)
	fetch = _button("Restart to update", DARK); fetch.pressed.connect(Update.restart); _corner.add_child(fetch); fetch.visible = false
	Update.changed.connect(_news); _news()

	_solo_row = row
	_play_together(v)
	_picker(v)
	_course_side()

## The courses to choose from while you host or start a round of your own, to the right of the panel for that and as high as the window.
func _course_side() -> void:
	_course_box = PanelContainer.new(); _course_box.size_flags_horizontal = Control.SIZE_SHRINK_END; _course_box.visible = false; start.add_child(_course_box)
	var st := StyleBoxFlat.new(); st.bg_color = Color(INK, .84); st.set_corner_radius_all(14); st.set_content_margin_all(18); st.content_margin_right = 10; _course_box.add_theme_stylebox_override("panel", st)
	var c := VBoxContainer.new(); c.add_theme_constant_override("separation", 12); _course_box.add_child(c)
	var head := _label(24, 600, PALE); head.text = "Choose the course"; c.add_child(head)
	course_list = CourseList.new(self); course_list.size_flags_vertical = Control.SIZE_EXPAND_FILL; c.add_child(course_list)
	course_list.chosen.connect(func(i: int) -> void:
		if i == Course.id and picker.visible and _coming < 0: (pick_on if pick_on.visible else pick_fresh).grab_focus() # so Enter chooses, and then starts
		course.emit(i))
	for x: Control in [start, _lobby, picker]: x.resized.connect(_fit_courses)

func _fit_courses() -> void:
	_course_box.custom_minimum_size.x = clampf(start.size.x - 120 - (picker if picker.visible else _lobby).size.x - 20, 360, 880)

func _entry(hint: String, width: float, most: int) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = hint
	e.max_length = most
	e.custom_minimum_size.x = width
	e.add_theme_font_override("font", font(600))
	e.add_theme_font_size_override("font_size", 18)
	for q: String in ["normal", "focus"]:
		var x := StyleBoxFlat.new()
		x.bg_color = PALE
		x.set_corner_radius_all(9); x.set_content_margin_all(10); x.content_margin_left = 14
		if q == "focus": x.border_color = Color("c2903f"); x.set_border_width_all(2)
		e.add_theme_stylebox_override(q, x)
	e.add_theme_color_override("font_color", INK)
	e.add_theme_color_override("caret_color", INK)
	e.add_theme_color_override("font_placeholder_color", Color(INK, .55))
	return e

## Host or join a game, and the list of players once you are in one.
func _play_together(v: VBoxContainer) -> void:
	var gap := Control.new(); gap.custom_minimum_size.y = 6; v.add_child(gap)
	_friends = PanelContainer.new(); _friends.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; v.add_child(_friends)
	var back := StyleBoxFlat.new(); back.bg_color = Color(INK, .78); back.set_corner_radius_all(14); back.set_content_margin_all(14); back.content_margin_left = 18; _friends.add_theme_stylebox_override("panel", back)
	var f := HBoxContainer.new(); f.add_theme_constant_override("separation", 10); _friends.add_child(f)
	var with := _label(18, 600, PALE); with.text = "Play with friends"; f.add_child(with)
	nick = _entry("Your name", 170, 14); f.add_child(nick)
	var h := _button("Host a game"); f.add_child(h)
	h.pressed.connect(func() -> void: join_game.emit("", true))
	_code = _entry("Code", 90, 200); f.add_child(_code)
	var j := _button("Join with code"); f.add_child(j)
	_code.text_changed.connect(func(t: String) -> void:
		var c := Party.tidy_code(t)
		if c != t:
			_code.text = c
			_code.caret_column = c.length())
	var go := func(_t := "") -> void:
		if _code.text.length() == 4: join_game.emit(_code.text, false)
		else: why("Type the four letters the host gives you.")
	j.pressed.connect(go)
	_code.text_submitted.connect(go)
	_why = _label(17, 600, PALE); v.add_child(_why); _why.visible = false
	var box := PanelContainer.new()
	var st := StyleBoxFlat.new(); st.bg_color = Color(INK, .84); st.set_corner_radius_all(14); st.set_content_margin_all(22); box.add_theme_stylebox_override("panel", st)
	box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.custom_minimum_size.x = 600
	v.add_child(box)
	_lobby = box
	var l := VBoxContainer.new(); l.add_theme_constant_override("separation", 8); box.add_child(l)
	var top := HBoxContainer.new(); top.add_theme_constant_override("separation", 24); l.add_child(top)
	_lobby_code = _label(44, 700, PALE); top.add_child(_lobby_code)
	_copy = _button("Copy code"); _copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER; top.add_child(_copy)
	_copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(_lobby_code.text.right(4))
		_copy.text = "Copied"
		get_tree().create_timer(1.5).timeout.connect(func() -> void: _copy.text = "Copy code"))
	var who := HBoxContainer.new(); who.add_theme_constant_override("separation", 40); l.add_child(who)
	_lobby_who = VBoxContainer.new(); who.add_child(_lobby_who)
	_lobby_who2 = VBoxContainer.new(); who.add_child(_lobby_who2)
	_lobby_text = _label(17, 500, PALE); _lobby_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _lobby_text.custom_minimum_size.x = 556; l.add_child(_lobby_text)
	_lobby_jump = HBoxContainer.new(); _lobby_jump.add_theme_constant_override("separation", 16); l.add_child(_lobby_jump)
	var jump := _label(18, 600, PALE); jump.text = "Teleport to your ball"; _lobby_jump.add_child(jump)
	_lobby_jump.add_child(choice(["Off", "On"], _jump_b, func(i: int) -> void: options.chosen.emit("jumps", i)))
	_lobby_game = HBoxContainer.new(); _lobby_game.add_theme_constant_override("separation", 16); l.add_child(_lobby_game)
	var game := _label(18, 600, PALE); game.text = "Game"; _lobby_game.add_child(game)
	var games := choice(Options.PICKS.format[1], _game_b, func(i: int) -> void: options.chosen.emit("format", i))
	var two := GridContainer.new(); two.columns = 2; two.add_theme_constant_override("h_separation", 6); two.add_theme_constant_override("v_separation", 6); _lobby_game.add_child(two) # in one row they would make the panel wider
	for b: Button in _game_b: b.reparent(two); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	games.free()
	_lobby_match = HBoxContainer.new(); _lobby_match.add_theme_constant_override("separation", 16); l.add_child(_lobby_match)
	var scoring := _label(18, 600, PALE); scoring.text = "Scoring"; _lobby_match.add_child(scoring)
	_lobby_match.add_child(choice(["Stroke play", "Match play"], _match_b, func(i: int) -> void: options.chosen.emit("scoring", i)))
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 12); l.add_child(row)
	_lobby_go = _button("Start the round", MAIN); row.add_child(_lobby_go)
	_lobby_go.pressed.connect(func() -> void: pressed.emit("start_game"))
	var x := _button("Leave"); row.add_child(x)
	x.pressed.connect(func() -> void: pressed.emit("leave_game"))
	box.visible = false

var _coming := -1 ## the course that is being put up
## Says which course this is. coming: one that is being put up.
func show_course(coming := -1) -> void:
	_coming = coming
	var yards := 0
	for i in Course.holes.size(): yards += Course.yards(i)
	var q: Dictionary = Courses.ALL[Course.id if coming < 0 else coming]
	(start.get_child(0).get_child(1) as Label).text = "Driving range. Endless balls, and greens from 50 to 250 yards." if coming < 0 and q.has("mats") else "%s, %s. Eighteen holes, par %d, %s yards." % [q.name, q.time.to_lower(), Course.holes.reduce(func(n: int, h: Dictionary) -> int: return n + h.par, 0), "%d,%03d" % [yards / 1000, yards % 1000]] if coming < 0 else "Going to %s..." % q.name
	course_list.show_chosen(Course.id if coming < 0 else coming, coming >= 0)
	_show_pick()

func why(text: String) -> void:
	_why.text = text
	_why.visible = text != ""

func _dot_line(col: Color, text: String, px: int) -> Control:
	var r := HBoxContainer.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var d := Control.new()
	d.custom_minimum_size = Vector2(18, 0)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.draw.connect(func() -> void: d.draw_circle(Vector2(7, d.size.y / 2), 6, col, true, -1, true))
	r.add_child(d)
	var l := _label(px, 600, PALE)
	l.text = text
	r.add_child(l)
	return r

func _list(to: Control, lines: Array, px: int) -> void:
	if to.get_meta("lines", []) == lines: return
	to.set_meta("lines", lines)
	for c in to.get_children(): c.free()
	for q: Array in lines:
		var r := _dot_line(q[0], q[1], px)
		if q.size() > 3:
			var b := _button(q[3])
			b.add_theme_font_size_override("font_size", 15)
			for s: String in ["normal", "hover", "pressed", "focus"]: b.get_theme_stylebox(s).content_margin_top = 3; b.get_theme_stylebox(s).content_margin_bottom = 3
			(r.get_child(1) as Control).custom_minimum_size.x = 140
			b.pressed.connect(func() -> void: moved.emit.call_deferred(q[2])) # the button goes with the list
			r.add_child(b)
		to.add_child(r)

## Who is where, under the distance to the pin.
func show_group(lines: Array, team := false) -> void:
	_group_box.visible = lines.size() > 1 or team
	_list(_group, lines, 15)
	_group_box.reset_size()

const GAMES := ["", "Alternate shot: partners share a ball and take turns to hit it. The first in each team tees off on the odd holes. Each team has one buggy, which either of you can drive.\n", "Scramble: everyone hits, the team picks the best ball, and all play on from there.\n", "Scramble: you are all one team against par. Everyone hits, you pick the best ball, and all play on from there.\n", "Free play for up to eight: everyone plays their own ball and hits whenever they like. Four buggies are there for anyone to drive, and the next tee opens once everybody has finished the hole.\n"]
func lobby(p: Party) -> void:
	var inside := p.net != null
	_page(inside, inside and p.host)
	if not inside: return
	why("")
	var ready := p.net.up and not p.g.is_empty()
	_lobby_code.text = "Code: " + p.code if ready else "Connecting to " + p.code if not p.host and not p.net._hosting else "Setting up the game"
	var range_: bool = ready and Courses.ALL[p.g.c].has("mats")
	var form: int = p.g.get("f", 0) if ready and not range_ else 0
	var teams := form in [Sides.ALTERNATE, Sides.SCRAMBLE]
	for t in 2:
		var lines := []
		if teams: lines.append([Color.TRANSPARENT, "Team %d" % (t + 1)])
		for i in p.g.pl.size() if ready else 0:
			var id: String = p.g.pl[i]
			if teams and p.g.get("tm", {}).get(id, 0) != t or not teams and i / 4 != t: continue # more than four in two columns
			var q := [Other.COL[i], p.named(id) + (" (you)" if id == p.net.me else "")]
			if teams and p.host and p.g.st != "play": q.append_array([id, "To team %d" % (2 - t)])
			lines.append(q)
		_list([_lobby_who, _lobby_who2][t], lines, 20)
	var bar := p.not_yet() if ready and p.host else ""
	_lobby_go.disabled = bar != ""
	_lobby_game.visible = ready and p.host and not range_
	var where: String = "" if not ready else "Driving range. Everyone hits as many balls as they like.\n" if Courses.ALL[p.g.c].has("mats") else "Course: %s, %s.\n" % [Courses.ALL[p.g.c].name, Courses.ALL[p.g.c].time.to_lower()]
	if ready and _coming >= 0: where = "Going to %s...\n" % Courses.ALL[_coming].name
	_lobby_go.visible = ready and p.host
	_lobby_go.text = "Start" if ready and Courses.ALL[p.g.c].has("mats") else "Start the round"
	_lobby_jump.visible = ready and p.host
	_lobby_match.visible = ready and p.host and not range_ and form != Sides.TOGETHER
	if ready and not p.host and p.g.st != "play": where += "Teleport to your ball: %s.\n" % ("on" if p.g.tp else "off")
	if ready and form: where += GAMES[form]
	if bar: where = bar + "\n"
	if ready and not p.host and p.g.st != "play" and not range_ and form != Sides.TOGETHER: where += "%s.\n" % ("Match play, the most holes won wins" if p.g.mp else "Stroke play, the fewest strokes wins")
	_copy.visible = ready
	_lobby_text.text = "New players cannot reach you right now. Trying again, so keep this open." if ready and not p.net.reachable() else where + ("This can take a few seconds." if not ready else ("Give this code to your friends. They type it in and press Join with code." if p.g.pl.size() < 2 else "Start when everyone is here. People can still join later.") if p.host else "Joining the round" if p.g.st == "play" else "Waiting for the host to start")

var _lobby_jump: HBoxContainer
var _jump_b := []
var _lobby_match: HBoxContainer
var _match_b := []
var _lobby_game: HBoxContainer
var _game_b := []
var _check: Button
var _corner: HBoxContainer ## bottom right on the title screen
var checking := false
var asked := "" ## how the last check you asked for went

## What the updater is doing, next to the buttons on the title screen.
func _news() -> void:
	fetch.visible = Update.state == "ready"
	_check.visible = Update.state == "" and Update.on
	_check.disabled = checking
	if _menu_b: _menu_b.update.visible = fetch.visible
	match Update.state:
		"getting": news.text = "Getting an update, %d%%" % roundi(Update.share * 100)
		"ready": news.text = "An update is ready."
		"exe": news.text = "There is a new version to download."
		_: news.text = "Build %d%s" % [Update.build, ", checking..." if checking else asked]

## Offers to carry on with a round you left.
func offer(hole: int, strokes := 0) -> void:
	_start_b.go.text = "Tee off" if hole == 0 and strokes == 0 else "Carry on at hole %d" % (hole + 1)
	_start_b.go.visible = hole > 0 or strokes > 0
	paint(_start_b.fresh, DARK if _start_b.go.visible else MAIN)

func _menu() -> void:
	var back := ColorRect.new(); back.color = Color(INK, .5)
	menu = _full(back, self); menu.visible = false
	var v := card(_full(CenterContainer.new(), menu), 380)
	v.add_theme_constant_override("separation", 10)
	_paused = _label(34, 600, PALE); v.add_child(_paused)
	for q: Array in [["resume", "Resume", MAIN], ["play_on", "Play on", PLAIN], ["restart", "Restart hole", PLAIN], ["fresh", "Start a new round", PLAIN], ["look", "Your golfer", PLAIN], ["options", "Options", PLAIN], ["update", "Restart to update", PLAIN], ["title", "Quit to main menu", PLAIN], ["quit", "Quit to desktop", PLAIN]]:
		if q[0] == "title": var gap := Control.new(); gap.custom_minimum_size.y = 6; v.add_child(gap)
		var b := _button(q[1], q[2])
		b.pressed.connect(func() -> void: pressed.emit(q[0]))
		v.add_child(b); _menu_b[q[0]] = b
	_news()

const SENS := {camera = "Camera sensitivity", swing = "Swing sensitivity", putting = "Putting sensitivity"}
var _sens := {camera = [], swing = [], putting = []} ## every slider for the mouse, with its percentage
## The mouse sensitivities as sliders, for Options and the list of keys.
func sens_rows(to: Container, wide: int, explained := true) -> void:
	for k: String in SENS: _sens_row(k, to, wide)
	if not explained: return
	var said := _label(15, 500, PALE); said.modulate.a = .8; to.add_child(said)
	said.text = "Camera: looking around on foot and in the buggy, the rangefinder, aiming, and choosing spin or a shot type.\nSwing: every club but the putter. Tuning in your swing sets it. If your swings then read a little slow, put it up by 1 or 2."

func _sens_row(k: String, to: Container, wide: int) -> void:
	var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 16); to.add_child(r)
	var l := _label(18, 600, PALE); l.text = SENS[k]; l.custom_minimum_size.x = 170; r.add_child(l)
	var s := _slider(400, 1); s.min_value = 1; s.exp_edit = true # as many steps at the slow end as at the fast one
	s.custom_minimum_size.x = wide - 90
	var n := _label(18, 600, PALE); n.custom_minimum_size.x = 60; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var less := _button("-"); less.pressed.connect(func() -> void: s.value -= s.step)
	var more := _button("+"); more.pressed.connect(func() -> void: s.value += s.step)
	for b: Button in [less, more]:
		b.custom_minimum_size.x = 34
		for look: String in ["normal", "hover", "pressed", "focus"]:
			var x: StyleBoxFlat = b.get_theme_stylebox(look); x.content_margin_top = 0; x.content_margin_bottom = 0
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for c: Control in [less, s, more, n]: r.add_child(c)
	s.focus_entered.connect(func() -> void: l.modulate = Color("e8c069"))
	s.focus_exited.connect(func() -> void: l.modulate = Color.WHITE)
	var saver := Timer.new(); saver.one_shot = true; saver.wait_time = .2; r.add_child(saver)
	saver.timeout.connect(func() -> void: pressed.emit("levels"))
	s.value_changed.connect(func(v: float) -> void:
		sensed.emit(k, v / 100)
		show_sens(k, v / 100)
		saver.start())
	_sens[k].append([s, n])

func show_sens(k: String, to: float) -> void:
	for q: Array in _sens[k]:
		q[0].step = _sens_step(to)
		q[0].set_value_no_signal(snappedf(to * 100, _sens_step(to)))
		q[1].text = percent(to)

## A step of 1 is a lot for a very fast mouse, which has a low number.
static func _sens_step(to: float) -> float:
	return .5 if to < .2 else 1.0

static func percent(to: float) -> String:
	return String.num(snappedf(to * 100, _sens_step(to)), 1).trim_suffix(".0") + "%"

## What is set now: see Options.PICKS.
func show_options(all: Dictionary) -> void:
	for k: String in all: options.mark(k, all[k])
	lit(_jump_b, all.jumps)
	lit(_match_b, all.scoring)
	lit(_game_b, all.format)

func open_menu(on: bool, p: Party) -> void:
	menu.visible = on
	_menu_b.restart.visible = not p.on and not Course.mats
	_menu_b.fresh.visible = (not p.on or p.host) and not Course.mats
	_menu_b.play_on.visible = p.slow() != ""
	_menu_b.play_on.text = "Play on without %s" % p.slow()
	_menu_b.title.text = "Leave the group" if p.on else "Quit to main menu"
	_paused.text = "Game %s" % p.code if p.on else "Paused"
	if on: _menu_b.resume.grab_focus()

## The sound sliders, for Options.
func sound_rows(v: Container) -> void:
	_trying = Timer.new(); _trying.one_shot = true; _trying.wait_time = .2; add_child(_trying)
	_trying.timeout.connect(func() -> void:
		pressed.emit("levels")
		Sfx.sample(_try))
	for q: Array in [["Master", "Everything"], ["Nature", "Wind and birds"], ["Shots", "Golf shots"], ["Buggy", "Buggy"], ["Radio", "Buggy radio"], ["Steps", "Footsteps and clicks"]]:
		var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 16); v.add_child(r)
		var l := _label(18, 600, PALE); l.text = q[1]; l.custom_minimum_size.x = 200; r.add_child(l)
		var s := _slider(100, 5)
		r.add_child(s); sliders[q[0]] = s
		var n := _label(18, 600, PALE); n.custom_minimum_size.x = 56; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; r.add_child(n); _percent[q[0]] = n
		s.focus_entered.connect(func() -> void: l.modulate = Color("e8c069"))
		s.focus_exited.connect(func() -> void: l.modulate = Color.WHITE)
		s.value_changed.connect(func(to: float) -> void:
			Sfx.set_level(q[0], to / 100)
			Sfx.muted = false
			options.mark("sound", 1)
			show_sound()
			_try = q[0]
			_trying.start())

func _slider(most: float, by: float) -> HSlider:
	var s := HSlider.new()
	s.max_value = most; s.step = by
	s.custom_minimum_size = Vector2(270, 32)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for n: String in ["slider", "grabber_area", "grabber_area_highlight"]:
		var x := StyleBoxFlat.new()
		x.bg_color = Color(PALE, .25) if n == "slider" else PALE
		x.set_corner_radius_all(3)
		x.content_margin_top = 3; x.content_margin_bottom = 3
		s.add_theme_stylebox_override(n, x)
	return s

func show_sound() -> void:
	for k: String in sliders:
		sliders[k].set_value_no_signal(roundf(Sfx.level[k] * 100))
		_percent[k].text = "%d%%" % roundi(Sfx.level[k] * 100)
	options.mark("sound", int(not Sfx.muted))

func back_from_wardrobe() -> void:
	if menu.visible: _menu_b.look.grab_focus()
	elif start.visible: _start_b.look.grab_focus()

## Conceding the hole: what to hold, and how far along you are, 0 to 1.
var _give: PanelContainer
var _give_l: Label
var _give_bar: ColorRect
func show_concede(yes: bool, k: float) -> void:
	_give.visible = yes
	if not yes: return
	_give_l.text = "Keep holding to concede" if k > 0 else Keys.fill("Hold {concede} to concede the hole")
	_give_bar.size = Vector2(230 * k, 6)

## In a scramble: which ball your team plays on from. The keys choose, so that you can walk round and look first.
var _choice: PanelContainer
var _choice_l: Label
var _choice_now := []
func show_choice(all: Array) -> void:
	if all == _choice_now: return
	_choice_now = all
	_choice.visible = not all.is_empty()
	_choice_l.text = "\n".join(all)
	_choice.reset_size()

func _choice_box() -> void:
	_choice = PanelContainer.new(); play.add_child(_choice)
	var st := StyleBoxFlat.new(); st.bg_color = Color(INK, .88); st.set_corner_radius_all(14); st.set_content_margin_all(18); _choice.add_theme_stylebox_override("panel", st)
	_choice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); _choice.grow_horizontal = Control.GROW_DIRECTION_BOTH; _choice.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_choice.offset_top = -120; _choice.offset_bottom = -120
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); _choice.add_child(v)
	var top := _label(22, 600, PALE); top.text = "Which ball do you play from?"; v.add_child(top)
	_choice_l = _label(18, 500, PALE); _choice_l.label_settings.line_spacing = 6; v.add_child(_choice_l)
	var low := _label(15, 500, PALE); low.text = "Press its number. Whoever presses first decides for the team."; low.modulate.a = .8; v.add_child(low)
	_choice.visible = false

## After water or out of bounds: where do you want to play from?
var _drop: Control
var _drop_b: Array[Button] = []
func _drop_box() -> void:
	_drop = _full(CenterContainer.new(), self)
	_drop.visible = false
	var box := PanelContainer.new(); _drop.add_child(box)
	var st := StyleBoxFlat.new(); st.bg_color = Color(INK, .95); st.set_corner_radius_all(16); st.set_content_margin_all(28); box.add_theme_stylebox_override("panel", st)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); box.add_child(v)
	v.add_child(_label(32, 600, PALE))
	for i in 2:
		var b := _button(""); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size.x = 560
		b.pressed.connect(func() -> void: dropped.emit(i))
		v.add_child(b); _drop_b.append(b)
	var l := _label(15, 500, PALE); l.text = "Click one, or press 1 or 2."; v.add_child(l)

func offer_drop(title: String, list: Array) -> void:
	_drop.visible = not list.is_empty()
	if not list: return
	hush()
	(_drop.get_child(0).get_child(0).get_child(0) as Label).text = title
	for i in 2: _drop_b[i].text = "%d.  %s\n     %s" % [i + 1, list[i][0], list[i][1]]

func hide_drop(yes: bool) -> void:
	_drop.visible = not yes

## Every text that names a key.
func show_keys() -> void:
	_how.text = Keys.fill(HOW)
	_cheat.text = Keys.fill(CHEAT)

## Playing on your own: the same page as the host of a group sees, with this in place of the lobby.
var picker: PanelContainer
var pick_fresh: Button ## a new round on the chosen course
var pick_on: Button ## or the one you left there
var _pick_text: Label
var _left: Array = [] ## for each course the hole you left it at, from 0, or -1
var _pick_board: Button
func _picker(v: VBoxContainer) -> void:
	picker = PanelContainer.new(); picker.visible = false; picker.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; picker.custom_minimum_size.x = 600; v.add_child(picker)
	picker.add_theme_stylebox_override("panel", _lobby.get_theme_stylebox("panel"))
	var l := VBoxContainer.new(); l.add_theme_constant_override("separation", 12); picker.add_child(l)
	var head := _label(44, 700, PALE); head.text = "New round"; l.add_child(head)
	_pick_text = _label(17, 500, PALE); l.add_child(_pick_text)
	var low := HBoxContainer.new(); low.add_theme_constant_override("separation", 12); l.add_child(low)
	pick_on = _button("", MAIN); pick_on.pressed.connect(func() -> void: play_course.emit(course_list.now, false)); low.add_child(pick_on)
	pick_fresh = _button("", MAIN); pick_fresh.pressed.connect(func() -> void: play_course.emit(course_list.now, true)); low.add_child(pick_fresh)
	_pick_board = _button("Leaderboard"); _pick_board.pressed.connect(func() -> void: pressed.emit("board")); low.add_child(_pick_board)
	var back := _button("Back"); back.pressed.connect(close_courses); low.add_child(back)

## What you can do on the chosen course.
func _show_pick() -> void:
	if not picker.visible: return
	var i := course_list.now
	var range_: bool = Courses.ALL[i].has("mats")
	var on: bool = _left[i] >= 0 and not range_
	pick_on.visible = on
	pick_on.text = "Carry on at hole %d" % (_left[i] + 1)
	pick_fresh.text = "Start" if range_ else "New round"
	paint(pick_fresh, PLAIN if on else MAIN)
	_pick_board.visible = Online.on() and not range_
	for b: Button in [pick_on, pick_fresh]: b.disabled = _coming >= 0
	_pick_text.text = "Going to %s..." % Courses.ALL[i].name if _coming >= 0 else "Driving range. Hit as many balls as you like." if range_ else "Course: %s, %s.%s" % [Courses.ALL[i].name, Courses.setting(i).to_lower(), "\nYou left it at hole %d. A new round replaces that one." % (_left[i] + 1) if on else ""]

## left: for each course the hole you left it at, from 0, or -1 if there is nothing to carry on.
func open_courses(left: Array) -> void:
	_left = left
	var notes := {}
	for i in left.size(): if left[i] >= 0 and not Courses.ALL[i].has("mats"): notes[i] = "At hole %d" % (left[i] + 1)
	course_list.note(notes)
	why("")
	picker.visible = true
	_page(false, false)
	_show_pick()

func close_courses() -> void:
	picker.visible = false
	_page(false, false)
	if start.visible: _start_b.fresh.grab_focus()

## What there is on the title screen: its buttons, or the courses with the lobby or the new round beside them.
func _page(inside: bool, host: bool) -> void:
	if inside and picker.visible: picker.visible = false
	if inside: course_list.note({})
	_lobby.visible = inside
	for c: Control in [_friends, _solo_row, _corner]: c.visible = not inside and not picker.visible
	var list: bool = host or picker.visible
	if list == _course_box.visible: return
	_course_box.visible = list
	_fit_courses()
	if list: course_list.go_to_chosen()

## The Options screen, at one of its groups. The Esc menu steps aside for it.
func open_options(tab := "") -> void:
	(menu.get_child(0) as Control).visible = false
	options.open(tab, hosting.call(), grouped.call())

## The whole course, on a sheet over the screen.
func _chart() -> void:
	chart = _full(ColorRect.new(), self)
	(chart as ColorRect).color = Color(INK, .85)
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

## A word at the bottom of the screen that you can click.
func _word_button(text: String, tip: String) -> Button:
	var b := Button.new()
	b.text = text; b.tooltip_text = tip; b.flat = true; b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 16)
	for s: String in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(s, PALE)
	b.add_theme_color_override("font_outline_color", Color(INK, .45)); b.add_theme_constant_override("outline_size", 5)
	return b

var _shots: HBoxContainer ## the kinds of shot, above the distance
var _shot_b := {}
var _shot_key: Label
var _shown := []
func show_shots(all: Array, now: String) -> void:
	var want := [all, now, Keys.called("shot")]
	if want == _shown: return
	_shown = want
	_shots.modulate.a = 0.0 if all.is_empty() or all == ["normal"] else 1.0 # it keeps its place, so nothing jumps
	for k: String in _shot_b:
		var b: Button = _shot_b[k]
		b.visible = k in all
		b.disabled = all.size() < 2 and k == "normal"
		b.modulate.a = 1.0 if k == now else .82
		b.add_theme_font_override("font", font(700 if k == now else 500))
		b.text = ("[ %s ]" if k == now and all.size() > 1 else "%s") % Ball.SHOTS[k].n
	_shot_key.visible = all.size() > 1
	_shot_key.text = Keys.fill("Hold {shot} to change")

var _practice: Label
## Says that your swings do not count, or how to have one that does not.
func show_practice(on: bool, may: bool, loose := false) -> void:
	_practice.modulate.a = 1.0 if on or may and Keys.now.practice else 0.0 # it keeps its place, so nothing jumps
	_practice.text = Keys.fill(("PRACTICE SWING ON. {practice} or walk to stop" if loose else "PRACTICE SWING ON: the ball stays put. {practice} to play for real") if on else "{practice}: practice swing")
	_practice.label_settings.font_color = Feedback.WARN if on else PALE

func set_club(i: int) -> void:
	for k in clubs.size():
		clubs[k].text = Ball.CLUBS[k].n if k == i else Ball.CLUBS[k].b
		clubs[k].modulate.a = 1.0 if k == i else .82
		clubs[k].add_theme_font_override("font", font(700 if k == i else 500))

const AIM := Color("1f7a3d")
## The part of the bar to aim for, or nothing.
func set_mark(part: Vector2) -> void:
	_aim_at.visible = part.y > part.x
	_aim_at.position = Vector2(320 * part.x, -3)
	_aim_at.size = Vector2(320 * (part.y - part.x), 9)

func set_fill(v: float) -> void:
	fill.size = Vector2(320 * clampf(v, 0, 1), 3)

func _process(dt: float) -> void:
	_msg_t -= dt
	if _msg_t <= 0: _msg.modulate.a = move_toward(_msg.modulate.a, 0, dt * 3)
	arrow.queue_redraw()
	map.position = Vector2(play.size.x - 212, 62)
	if chart.visible:
		big_map.size = CourseMap.sheet(play.size - Vector2(80, 50))
		big_map.position = (play.size - big_map.size) / 2
	if scope.visible: scope.queue_redraw()
	# bottom right, lifted above the club names when the window is narrow
	feedback.position = play.size - Feedback.SIZE - Vector2(22, 22 if play.size.x > 1300 else 100)
	spin.position = Vector2(22, play.size.y - SpinPick.SIZE.y - (22 if play.size.x > 1300 else 100))
	lie.position = spin.position - Vector2(0, LiePick.SIZE.y + 8)
	spot.position = Vector2(play.size.x - Spot.SIZE.x - 22, 62 + 190 + 10)
	meter.position.x = 22 if menu.visible or options.visible or wardrobe.visible else (play.size.x - meter.size.x) / 2
	_dot.queue_redraw()

## The wind in the corner, with no arrow when there is none.
func show_wind(mph: float) -> void:
	wind.text = "Wind %d mph" % roundi(mph) if mph > 0 else "No wind"
	arrow.visible = mph > 0
	_wind_box.content_margin_right = 4 if mph > 0 else 12
