class_name CourseList extends ScrollContainer
## The courses as cards in three columns, to choose one from. It scrolls down when there are more than fit. A new course in Courses.ALL turns up here by itself, with assets/textures/course_<number>.png as its picture.
signal chosen(i: int)

const COLUMNS := 3
const GAP := 12
const EDGE := 8 ## between a card's rim and what is in it

var cards: Array[Button] = [] ## one for each course in Courses.ALL. Those that are not offered are hidden.
var now := -1 ## the chosen one
var _hud: Hud
var _grid: GridContainer
var _marks: Array[PanelContainer] = [] ## the word in the corner of each picture
var _notes := {} ## course: what the word says while nothing more pressing does
var _coming := false
static var _pictures := {}

func _init(hud: Hud, ranges := true) -> void:
	_hud = hud
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	vertical_scroll_mode = SCROLL_MODE_RESERVE
	follow_focus = true
	var bar := get_v_scroll_bar()
	bar.custom_minimum_size.x = 10
	for q: Array in [["scroll", .10], ["scroll_focus", .10], ["grabber", .45], ["grabber_highlight", .7], ["grabber_pressed", .9]]:
		var s := StyleBoxFlat.new(); s.bg_color = Color(Hud.PALE, q[1]); s.set_corner_radius_all(5); s.content_margin_left = 5; s.content_margin_right = 5
		bar.add_theme_stylebox_override(q[0], s)
	var side := MarginContainer.new(); side.add_theme_constant_override("margin_right", GAP); side.size_flags_horizontal = Control.SIZE_EXPAND_FILL; add_child(side)
	_grid = GridContainer.new(); _grid.columns = COLUMNS; side.add_child(_grid)
	for s: String in ["h_separation", "v_separation"]: _grid.add_theme_constant_override(s, GAP)
	for i in Courses.ALL.size():
		cards.append(_card(i))
		cards[i].visible = ranges or not Courses.ALL[i].has("mats")
	_grid.resized.connect(_fit)

func _card(i: int) -> Button:
	var b := _hud._button("")
	b.toggle_mode = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var on: StyleBoxFlat = b.get_theme_stylebox("pressed"); on.bg_color = Hud.PALE
	b.add_theme_stylebox_override("hover_pressed", on)
	(b.get_theme_stylebox("focus") as StyleBoxFlat).set_border_width_all(3)
	b.pressed.connect(func() -> void:
		b.set_pressed_no_signal(i == now) # the game says which one it is
		chosen.emit(i))
	_grid.add_child(b)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, EDGE)
	var pic := TextureRect.new(); pic.texture = picture(i); pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; v.add_child(pic)
	var air := Control.new(); air.custom_minimum_size.y = 5; v.add_child(air)
	for q: Array in [[20, 600, Courses.ALL[i].name], [15, 500, Courses.setting(i)]]:
		var l := _hud._label(q[0], q[1], Hud.PALE); l.text = q[2]; l.label_settings.shadow_size = 0; l.label_settings.shadow_color.a = 0
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; v.add_child(l)
	var mark := PanelContainer.new(); mark.visible = false; pic.add_child(mark)
	var s := StyleBoxFlat.new(); s.set_corner_radius_all(6); s.set_content_margin_all(3); s.content_margin_left = 9; s.content_margin_right = 9; mark.add_theme_stylebox_override("panel", s)
	mark.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 6); mark.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var word := _hud._label(14, 600, Hud.PALE); word.label_settings.shadow_size = 0; word.label_settings.shadow_color.a = 0; mark.add_child(word)
	_marks.append(mark)
	_hud._let_through(v)
	v.minimum_size_changed.connect(func() -> void: b.custom_minimum_size.y = v.get_combined_minimum_size().y + EDGE * 2) # a button does not grow with what is in it
	return b

## Its picture, with smaller copies to draw from so that it does not flicker or look jagged at the size of a card.
static func picture(i: int) -> Texture2D:
	if not _pictures.has(i):
		var im: Image = (load("res://assets/textures/course_%d.png" % i) as Texture2D).get_image()
		im.generate_mipmaps()
		_pictures[i] = ImageTexture.create_from_image(im)
	return _pictures[i]

## The pictures are twice as wide as high, however wide the list is, and the words get smaller in a narrow window.
func _fit() -> void:
	var w := (_grid.size.x - GAP * (COLUMNS - 1)) / COLUMNS
	for b in cards:
		var v: VBoxContainer = b.get_child(0)
		for k in 2: (v.get_child(2 + k) as Label).label_settings.font_size = ([20, 15] if w > 180 else [17, 13] if w > 135 else [14, 11])[k]
		(v.get_child(0) as Control).custom_minimum_size.y = roundf((w - EDGE * 2) / 2)

## Marks the chosen course. coming: it is still being put up.
func show_chosen(i: int, coming := false) -> void:
	now = i
	_coming = coming
	_paint()

## Words for the corners of the pictures, by course.
func note(words: Dictionary) -> void:
	_notes = words
	_paint()

func _paint() -> void:
	for i in cards.size():
		var on := i == now
		cards[i].set_pressed_no_signal(on)
		var v := cards[i].get_child(0)
		for k in [2, 3]: (v.get_child(k) as Label).label_settings.font_color = Hud.INK if on else Hud.PALE
		var word: String = "Loading..." if on and _coming else _notes.get(i, "Chosen" if on else "")
		_marks[i].visible = word != ""
		(_marks[i].get_child(0) as Label).text = word
		(_marks[i].get_child(0) as Label).label_settings.font_color = Hud.INK if on else Hud.PALE
		(_marks[i].get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Hud.GOLD if on else Color(Hud.INK, .88)
		_marks[i].reset_size()

## Brings the chosen course into view, for the keyboard as well.
func go_to_chosen() -> void:
	for n in 2: await get_tree().process_frame # until the cards have their places
	if not is_visible_in_tree() or now < 0: return
	cards[now].grab_focus()
	ensure_control_visible(cards[now])
