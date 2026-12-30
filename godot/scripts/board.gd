class_name Board extends ColorRect
## The leaderboards, one course at a time, and the page where you make, bring back or delete your player. It opens from the title screen, the course list and the page after a round.
signal closed
const ABOUT := "Joining is up to you. Everyone who plays can see your player name and your best rounds, so do not use your full name. They are kept by Talo (trytalo.com) on servers in Germany, together with when you last played, until you delete your player. The game does not send your email, age or location. Like any website, Talo sees your internet address.\nQuestions, or a name to report: github.com/Gorf-Game/Golfing-With-Gorf/issues"
var online: Online
var course := 0
var _hud: Hud
var _title: Label
var _under: Label
var _list_page: Control
var _you_page: Control
var _courses: Array[Button] = []
var _of: Array[int] = [] ## which course each of those buttons is
var _rows: VBoxContainer
var _scroll: ScrollContainer
var _names: ScrollContainer ## the courses
var _foot: Label
var _you: Button
var _back: Button
var _none: Control ## without a player
var _have: Control ## with one
var _nick: LineEdit
var _old: LineEdit
var _code: LineEdit
var _make: Button
var _bring: Button
var _who: Label
var _secret: Label
var _show: Button
var _copy: Button
var _delete: Button
var _said: Label
var _asked := 0 ## so that only the answer to the last question is shown
var _sure := false
var inviting := false ## it came up by itself, to ask whether you want to join
var _done: Button
var _busy := false

func _init(hud: Hud) -> void:
	_hud = hud
	color = Color(Hud.INK, .55)
	visible = false
	var v: VBoxContainer = hud.card(hud._full(CenterContainer.new(), self), 860)
	v.add_theme_constant_override("separation", 14)
	_title = hud._label(34, 600, Hud.PALE); v.add_child(_title)
	_under = hud._label(17, 500, Hud.PALE); _under.modulate.a = .85; v.add_child(_under)
	var body := MarginContainer.new(); body.custom_minimum_size.y = 470; v.add_child(body)
	_list_page = _lists(body)
	_you_page = _player(body)
	var low := HBoxContainer.new(); low.add_theme_constant_override("separation", 12); v.add_child(low)
	_foot = hud._label(17, 600, Hud.GOLD); _foot.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _foot.size_flags_vertical = Control.SIZE_SHRINK_CENTER; low.add_child(_foot)
	_you = hud._button(""); _you.pressed.connect(func() -> void: _turn(true)); low.add_child(_you)
	_back = hud._button("Back to the list"); _back.pressed.connect(func() -> void: _turn(false)); low.add_child(_back)
	_done = hud._button("Done", Hud.MAIN); _done.pressed.connect(close); low.add_child(_done)

func _lists(to: Container) -> Control:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 24); to.add_child(h)
	var names := ScrollContainer.new(); names.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; names.follow_focus = true; names.custom_minimum_size.x = 226; h.add_child(names); _names = names
	var side := VBoxContainer.new(); side.add_theme_constant_override("separation", 6); side.custom_minimum_size.x = 210; names.add_child(side)
	for i in Courses.ALL.size():
		if Courses.ALL[i].has("mats"): continue
		var b := _hud._button(Courses.ALL[i].name); b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for s: String in ["normal", "hover", "pressed", "focus"]: b.get_theme_stylebox(s).content_margin_top = 7; b.get_theme_stylebox(s).content_margin_bottom = 7
		b.pressed.connect(look.bind(i)); side.add_child(b); _courses.append(b); _of.append(i)
	_scroll = ScrollContainer.new(); _scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; h.add_child(_scroll)
	_rows = VBoxContainer.new(); _rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _rows.add_theme_constant_override("separation", 4); _scroll.add_child(_rows)
	return h

func _text(to: Container, size: int, words := "") -> Label:
	var l := _hud._label(size, 600 if size > 17 else 500, Hud.PALE); l.text = words; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; to.add_child(l)
	return l

func _player(to: Container) -> Control:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14); to.add_child(v)
	var a := VBoxContainer.new(); a.add_theme_constant_override("separation", 10); v.add_child(a); _none = a
	_text(a, 20, "New player")
	var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 10); a.add_child(r)
	_nick = _hud._entry("Player name", 220, 14); r.add_child(_nick)
	_make = _hud._button("Create player", Hud.MAIN); r.add_child(_make)
	_make.pressed.connect(func() -> void: _do(online.join.bind(_nick.text), "Creating your player..."))
	_nick.text_submitted.connect(func(_t: String) -> void: _make.pressed.emit())
	_text(a, 17, "There is no password. The game makes a recovery code, which brings your player back on another computer.")
	var gap := Control.new(); gap.custom_minimum_size.y = 4; a.add_child(gap)
	_text(a, 20, "I have a recovery code")
	r = HBoxContainer.new(); r.add_theme_constant_override("separation", 10); a.add_child(r)
	_old = _hud._entry("Player name", 220, 14); r.add_child(_old)
	_code = _hud._entry("Recovery code", 260, 40); r.add_child(_code)
	_bring = _hud._button("Bring it back"); r.add_child(_bring)
	_bring.pressed.connect(func() -> void: _do(online.come_back.bind(_old.text, _code.text), "Looking for your player..."))
	_code.text_submitted.connect(func(_t: String) -> void: _bring.pressed.emit())
	var b := VBoxContainer.new(); b.add_theme_constant_override("separation", 12); v.add_child(b); _have = b
	_who = _text(b, 26)
	_text(b, 17, "Your recovery code brings this player back on another computer. Keep it somewhere safe, and to yourself: without it, a player cannot be brought back.")
	r = HBoxContainer.new(); r.add_theme_constant_override("separation", 10); b.add_child(r)
	_secret = _hud._label(24, 600, Hud.GOLD); _secret.custom_minimum_size.x = 300; r.add_child(_secret)
	_show = _hud._button("Show"); r.add_child(_show)
	_show.pressed.connect(func() -> void: _hide_code(_show.text != "Show"))
	_copy = _hud._button("Copy"); r.add_child(_copy)
	_copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set("%s  %s" % [online.name_, online.code])
		_say("Copied your name and code."))
	_delete = _hud._button("Delete my player"); _delete.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; b.add_child(_delete)
	_delete.pressed.connect(_remove)
	_said = _text(v, 17); _said.label_settings.font_color = Hud.GOLD
	var fill := Control.new(); fill.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(fill)
	_text(v, 15, ABOUT).modulate.a = .85
	return v

func _hide_code(yes: bool) -> void:
	_secret.text = "••••-••••-••••-••••" if yes else online.code
	_show.text = "Show" if yes else "Hide"

func _say(s: String) -> void: _said.text = s

## Asks for something and shows how it went. Nothing else can be pressed meanwhile.
func _do(what: Callable, meanwhile: String) -> void:
	if _busy: return
	_busy = true
	_say(meanwhile)
	_fill()
	var why: String = await what.call()
	_busy = false
	_say(why)
	_fill()

func _remove() -> void:
	if not _sure:
		_sure = true
		_say("This takes %s and all your rounds off the leaderboards. It cannot be undone." % online.name_)
		_fill()
		return
	_sure = false
	var gone := func() -> String:
		var why := await online.leave()
		return why if why else "Your player is deleted. The lists can take a few minutes to catch up."
	_do(gone, "Deleting...")

func open(i: int, you := false) -> void:
	visible = true
	if not online.changed.is_connected(_news): online.changed.connect(_news)
	if _nick.text == "": _nick.text = Party.tidy(_hud.nick.text)
	course = i if not Courses.ALL[i].has("mats") else 0
	_turn(you)
	if not you: _courses[_of.find(course)].grab_focus()

## Asks once whether you want to join.
func invite() -> void:
	inviting = true
	open(0, true)

func close() -> void:
	visible = false
	if inviting:
		inviting = false
		online.asked = true
		online._save()
	_asked += 1
	closed.emit()

## Esc: from your player back to the list, and from there out.
func step_back() -> void:
	if _you_page.visible and not inviting: _turn(false)
	else: close()

func _turn(you: bool) -> void:
	_asked += 1 # a list still on its way comes too late
	_you_page.visible = you
	_list_page.visible = not you
	_sure = false
	_say("Your player was not found with this code. It may have been deleted." if online.lost else "")
	_hide_code(true)
	_fill()
	if not you: look(course)
	elif _none.visible: _nick.grab_focus()

func _news() -> void:
	_fill()
	if visible and _list_page.visible: look(course)

func _fill() -> void:
	var you := _you_page.visible
	_title.text = "Join the leaderboards?" if inviting and not online.known() else "Your player" if you else "Leaderboards"
	_under.text = "Your best round each month on every course goes on a list with everyone else's. You can also join later." if inviting and not online.known() else "Your best round this month on each course counts." if you else "Best rounds of %s. Everyone starts afresh each month." % ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][int(Online.month().right(2)) - 1]
	_none.visible = not online.known()
	_have.visible = online.known()
	_who.text = online.name_
	_you.visible = not you
	_you.text = "Your player" if online.known() else "Join the leaderboards"
	_hud.paint(_you, Hud.PLAIN if online.known() else Hud.MAIN)
	_back.visible = you and not inviting
	_done.text = "Not now" if inviting and not online.known() else "Done"
	_hud.paint(_done, Hud.PLAIN if inviting and not online.known() else Hud.MAIN)
	_delete.text = "Yes, delete it" if _sure else "Forget this player" if online.lost else "Delete my player"
	for b: Button in [_make, _bring, _delete]: b.disabled = _busy
	for i in _courses.size(): _hud.glow(_courses[i], _of[i] == course)
	if you: _foot.text = ""

## Shows the list of a course.
func look(i: int) -> void:
	course = i
	_fill()
	_asked += 1
	var mine := _asked
	_put([], "Loading...")
	_foot.text = ""
	(func() -> void: _names.ensure_control_visible(_courses[_of.find(i)])).call_deferred()
	var r := await online.best(i)
	if mine != _asked: return
	_put(r.rows, r.why if r.why else "" if r.rows else "Nobody has finished a round on %s this month yet." % Courses.ALL[i].name)
	if r.why: return
	var me: Array = r.rows.filter(func(q: Dictionary) -> bool: return q.me)
	_foot.text = "Join to put your rounds here." if not online.known() else "Your player was not found." if online.lost else "Your round is still on its way." if online.waiting.has(Online.board(i)) else "You are %s with %d." % [_nth(me[0].at), me[0].s] if me else "You have no round here this month."

static func _nth(n: int) -> String:
	return "%d%s" % [n, "th" if n % 100 in [11, 12, 13] else {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")]

func _put(rows: Array, words: String) -> void:
	for c in _rows.get_children(): c.queue_free()
	_scroll.scroll_vertical = 0
	if words: _text(_rows, 18, words)
	for q: Dictionary in rows:
		var box := PanelContainer.new(); _rows.add_child(box)
		var st := StyleBoxFlat.new(); st.bg_color = Hud.GOLD if q.me else Color(Hud.PALE, .08); st.set_corner_radius_all(8); st.set_content_margin_all(7); st.content_margin_left = 14; st.content_margin_right = 18; box.add_theme_stylebox_override("panel", st)
		var h := HBoxContainer.new(); box.add_child(h)
		for k in 3:
			var l := _hud._label(19, 600, Hud.INK if q.me else Hud.PALE); l.label_settings.shadow_size = 0; l.label_settings.outline_size = 0; h.add_child(l)
			l.text = [str(q.at), q.n, str(q.s)][k]
			if k == 0: l.custom_minimum_size.x = 52
			if k == 1: l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
