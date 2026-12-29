class_name CareerPage extends ColorRect
## Your career statistics, a page for each part of the game. It opens from the title screen and from the page after a round.
signal closed
const SPANS := [["All time", 0], ["Last 20 rounds", 20], ["Last 5 rounds", 5]]
var tab := 0
var span := 0
var _hud: Hud
var _lines: Array[Dictionary] = []
var _pages: Array[Dictionary] = []
var _tabs: Array[Button] = []
var _spans: Array[Button] = []
var _side: VBoxContainer
var _rows: VBoxContainer
var _scroll: ScrollContainer
var _foot: Label
var _plain: StyleBoxFlat
var _tint: StyleBoxFlat

func _init(hud: Hud) -> void:
	_hud = hud
	color = Color(Hud.INK, .55)
	visible = false
	var v: VBoxContainer = hud.card(hud._full(CenterContainer.new(), self), 1010)
	v.add_theme_constant_override("separation", 14)
	var head := HBoxContainer.new(); v.add_child(head)
	var title := hud._label(34, 600, Hud.PALE); title.text = "Career"; title.size_flags_horizontal = Control.SIZE_EXPAND_FILL; head.add_child(title)
	var when := hud.choice(SPANS.map(func(q: Array) -> String: return q[0]), _spans, func(i: int) -> void: look(tab, i)); when.size_flags_vertical = Control.SIZE_SHRINK_CENTER; head.add_child(when)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 24); h.custom_minimum_size.y = 560; v.add_child(h)
	_side = VBoxContainer.new(); _side.add_theme_constant_override("separation", 5); _side.custom_minimum_size.x = 150; h.add_child(_side)
	_scroll = ScrollContainer.new(); _scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; _scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE; h.add_child(_scroll)
	_rows = VBoxContainer.new(); _rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _rows.add_theme_constant_override("separation", 3); _scroll.add_child(_rows)
	_plain = StyleBoxFlat.new(); _plain.bg_color = Color(Hud.PALE, .03)
	_tint = StyleBoxFlat.new(); _tint.bg_color = Color(Hud.PALE, .09)
	for s: StyleBoxFlat in [_plain, _tint]: s.set_corner_radius_all(6); s.content_margin_left = 12; s.content_margin_right = 12; s.content_margin_top = 4; s.content_margin_bottom = 5
	var low := HBoxContainer.new(); low.add_theme_constant_override("separation", 12); v.add_child(low)
	_foot = hud._label(15, 500, Hud.PALE); _foot.modulate.a = .8; _foot.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _foot.size_flags_vertical = Control.SIZE_SHRINK_CENTER; _foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; low.add_child(_foot)
	var done := hud._button("Done", Hud.MAIN); done.custom_minimum_size.x = 150; done.pressed.connect(close); low.add_child(done)

func open() -> void:
	_lines = Career.read()
	visible = true
	look(tab, span, true)
	_tabs[tab].grab_focus()

func close() -> void:
	visible = false
	_lines.clear()
	closed.emit()

## Shows a page, over all time or only your last rounds.
func look(which: int, over: int, fresh := false) -> void:
	if fresh or over != span:
		span = over
		var many: int = SPANS[span][1]
		_pages = CareerStats.pages(CareerStats.lately(_lines, many) if many else _lines)
	tab = clampi(which, 0, _pages.size() - 1)
	if not _tabs:
		for i in _pages.size():
			var b := _hud._button(_pages[i].name); b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			for s: String in ["normal", "hover", "pressed", "focus"]: b.get_theme_stylebox(s).content_margin_top = 6; b.get_theme_stylebox(s).content_margin_bottom = 6
			b.pressed.connect(func() -> void: look(i, span)); _side.add_child(b); _tabs.append(b)
	_hud.lit(_tabs, tab)
	_hud.lit(_spans, span)
	_fill()

func _fill() -> void:
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	_scroll.scroll_vertical = 0
	var none := not _lines.any(func(l: Dictionary) -> bool: return l.get("k") in ["hole", "old", "round"])
	_foot.text = "Finish a hole and your statistics start here." if none else "Kept on this computer only. Rounds from before statistics were kept count for rounds, best and average score."
	for b: Dictionary in _pages[tab].blocks:
		if _rows.get_child_count():
			var air := Control.new(); air.custom_minimum_size.y = 12; _rows.add_child(air)
		var head := _hud._label(18, 600, Hud.GOLD); head.label_settings.shadow_size = 0; head.label_settings.shadow_color.a = 0; head.text = b.head; _rows.add_child(head)
		if b.cols: _row(b.cols, 0, true, b.cols.size())
		if b.rows.is_empty(): _row(["Nothing yet", ""], 0, false, 0)
		for i in b.rows.size(): _row(b.rows[i], i, false, b.cols.size())

## cols: how many columns the table has, or 0 for a name with its value at the right.
func _row(words: Array, i: int, head: bool, cols: int) -> void:
	var box := PanelContainer.new(); box.add_theme_stylebox_override("panel", _plain if head or i % 2 else _tint); _rows.add_child(box)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); box.add_child(h)
	for k in words.size():
		var l := _hud._label(15 if head else 17, 500 if head or k == 0 else 600, Hud.PALE); l.label_settings.shadow_size = 0; l.label_settings.shadow_color.a = 0; h.add_child(l)
		l.text = words[k]
		if head: l.modulate.a = .7
		if cols:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.size_flags_stretch_ratio = 1.4 if k == 0 else 1.0
			l.custom_minimum_size.x = 10
			l.clip_text = true
		elif k == 0: l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if k: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
