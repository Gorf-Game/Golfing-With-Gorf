extends Node
## The list of courses, beside the lobby and for a new round, in windows of several sizes, with real clicks, wheel and keys. godot --headless tests/course_list.tscn, or with "-- <folder> [names]" in a window for pictures.
var g: Node3D
var bad := 0
var to := ""
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what); bad += int(not ok)
func ev(e: InputEvent) -> void:
	Input.parse_input_event(e); Input.flush_buffered_events(); await frames(2)
func frames(n: int) -> void: for i in n: await get_tree().process_frame
func mouse(o: Control, button: MouseButton) -> void:
	var at := o.get_global_rect().get_center() * get_window().content_scale_factor
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = button; e.pressed = down; e.position = at; e.global_position = at; await ev(e)
func key(k: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; await ev(e)
func settled() -> void:
	await frames(4)
	while g._moving: await frames(1)
	await frames(4)
func snap(name: String) -> void:
	var names := OS.get_cmdline_user_args().slice(1)
	if not to or names and not name in names: return
	RenderingServer.render_loop_enabled = true
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [to, name]); RenderingServer.render_loop_enabled = false
func seen(list: CourseList, i: int) -> bool: return list.get_global_rect().grow(1).encloses(list.cards[i].get_global_rect())
func focus() -> Control: return get_viewport().gui_get_focus_owner()

## Everything is inside the window, nothing lies over anything else, and there are three columns.
func fits(size: Vector2i, all: Array, list: CourseList) -> void:
	var win := Rect2(Vector2.ZERO, Vector2(size) / get_window().content_scale_factor).grow(1)
	var rects := all.map(func(c: Control) -> Rect2: return c.get_global_rect())
	var apart := true
	for i in rects.size(): for k in i: apart = apart and not rects[i].intersects(rects[k])
	fail(apart and rects.all(func(r: Rect2) -> bool: return win.encloses(r)), "%s: all in the window and apart%s" % [size, "" if apart and rects.all(func(r: Rect2) -> bool: return win.encloses(r)) else " " + str(win) + str(rects)])
	var first := list.cards.filter(func(b: Button) -> bool: return b.visible).slice(0, 4).map(func(b: Button) -> Vector2: return b.global_position)
	fail(first[0].y == first[2].y and first[3].y > first[0].y and first[3].x == first[0].x, "%s: three columns, cards %d wide" % [size, list.cards[0].size.x])
	var tight := list.cards.filter(func(b: Button) -> bool: return b.visible and (b.get_child(0) as Control).get_global_rect().end.y > b.get_global_rect().end.y - CourseList.EDGE + 1)
	fail(tight.is_empty(), "%s: the words are inside the cards%s" % [size, "" if tight.is_empty() else str(tight.map(func(b: Button) -> Array: return [list.cards.find(b), b.size, b.custom_minimum_size, b.get_child(0).size]))])
	var short := list.cards.filter(func(b: Button) -> bool: return b.visible and [2, 3].any(func(k: int) -> bool: var l: Label = b.get_child(0).get_child(k); return l.label_settings.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.label_settings.font_size).x > l.size.x + 1))
	fail(short.is_empty(), "%s: every name and setting fits" % size)

func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args(); if args: to = args[0]
	get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(2560, 1377); await frames(3) # before the game starts: the first look has to be right without another change
	g = load("res://main.tscn").instantiate(); add_child(g); Sfx.muted = true; g.party.set_process(false)
	g.quality = 0; g._options(); await untouched()
	var h: Hud = g.hud
	var n := Net.new(); n.me = Net.PRE + "p" + "5".repeat(24); n.up = true; n._hosting = false; g.party.net = n; g.party.name_ = "Andy"; g.party.code = "MWCH"; g.party.host = true
	var ids: Array[String] = [n.me]
	for i in 3: ids.append(Net.PRE + "p" + str(6 + i).repeat(24)); n.known[ids[i + 1]] = {pres = {"n": ["Ann", "Bob", "Cat"][i]}}; g.party._names[ids[i + 1]] = ["Ann", "Bob", "Cat"][i]
	g.party.g = {e = 1, r = 0, st = "lobby", h = 0, c = Course.id, w = 0, tp = true, mp = false, pl = ids}
	h.lobby(g.party); await frames(5)
	var list := h.course_list
	fail(h._course_box.visible and list.cards.size() == Courses.ALL.size() and list.cards.all(func(b: Button) -> bool: return b.visible), "the host sees every course and the range")
	fail(focus() == list.cards[Course.id], "the keyboard starts on the chosen course")
	for size: Vector2i in [Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(1920, 1009), Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(1024, 768), Vector2i(3440, 1440)]:
		get_window().size = size; g._scale(); await frames(5)
		fits(size, [h._lobby, h._course_box], list)
		if size.x in [1920, 2560, 1024]: await snap("lobby-%dx%d" % [size.x, size.y])
	get_window().size = Vector2i(1920, 640); g._scale(); await frames(4) # wide and low, so that they never all fit
	var last := Courses.ALL.size() - 1
	list.scroll_vertical = 0; await frames(2)
	fail(not seen(list, last), "the last course is further down")
	for i in 12: await mouse(list.cards[1], MOUSE_BUTTON_WHEEL_DOWN) if seen(list, 1) else await mouse(list, MOUSE_BUTTON_WHEEL_DOWN)
	fail(seen(list, last), "the wheel brings it up")
	await snap("lobby-scrolled")
	var was: int = Course.id
	var then := [] # what there is to see while it is being put up
	h.course.connect(func(_i: int) -> void: then.append_array([list.now, h._lobby_text.text]); g._menu("start_game"); then.append(g.party.g.st), CONNECT_ONE_SHOT)
	await mouse(list.cards[last], MOUSE_BUTTON_LEFT)
	fail(then.size() == 3 and then[0] == last and then[1].begins_with("Going to " + Courses.ALL[last].name), "a click marks it at once, and the lobby says so: " + str(then))
	fail(then[-1] == "lobby", "no start on the old course meanwhile")
	await settled(); n._hosting = false; h.lobby(g.party)
	fail(Course.id == last and was != last and g.party.g.c == last and list.now == last and h._lobby_text.text.begins_with("Course: " + Courses.ALL[last].name), "then it is there, for the group too: " + h._lobby_text.text.get_slice("\n", 0))
	fail(list.cards.filter(func(b: Button) -> bool: return b.button_pressed) == [list.cards[last]], "just that one is marked")
	list.cards[last].grab_focus(); await frames(2)
	for i in (list.cards.size() - 1) / 3: await key(KEY_UP)
	fail(focus() in list.cards.slice(0, 3) and seen(list, list.cards.find(focus())), "the arrow keys go up and the list follows")
	var i: int = list.cards.find(focus()); await key(KEY_ENTER); await settled(); fail(Course.id == i, "Enter chooses " + Courses.ALL[i].name)
	for k in 4: await key(KEY_LEFT)
	fail(focus() != null and h._lobby.is_ancestor_of(focus()), "left goes on to the lobby")
	g.party.host = false; h.lobby(g.party); fail(not h._course_box.visible, "a guest has no list"); g.party.net = null; g.party.g = {}; h.lobby(g.party); await frames(2)
	# on your own
	var left: Array = g._left_at(); left.fill(-1); left[7] = 4; h.open_courses(left); await frames(6)
	fail(h.picker.visible and not h._lobby.visible and not h._solo_row.visible and focus() == list.cards[Course.id] and list.cards.all(func(b: Button) -> bool: return b.visible), "a new round of your own has the same page")
	for size: Vector2i in [Vector2i(1920, 1080), Vector2i(2560, 1377), Vector2i(1280, 720), Vector2i(1024, 768)]:
		get_window().size = size; g._scale(); await frames(5)
		fits(size, [h.picker, h._course_box], list)
	get_window().size = Vector2i(1920, 1080); g._scale(); await frames(4)
	list.cards[7].grab_focus(); await frames(2); await mouse(list.cards[7], MOUSE_BUTTON_LEFT); await settled()
	fail(list.now == 7 and Course.id == 7 and h.pick_on.visible and h.pick_on.text == "Carry on at hole 5", "a course you left offers to carry on")
	await snap("alone-chosen")
	list.cards[Courses.practice()].grab_focus(); await key(KEY_ENTER); await settled(); fail(Course.mats and not h.pick_on.visible and h.pick_fresh.text == "Start", "the range is there too")
	list.cards[1].grab_focus(); await key(KEY_ENTER); await settled(); await key(KEY_ENTER); fail(list.now == 1 and not h.pick_on.visible and focus() == h.pick_fresh, "one you have not started only a new round")
	await key(KEY_ENTER); await settled(); fail(Course.id == 1 and g.phase == "aim" and not h.picker.visible, "and Enter again starts it")
	print("problems: ", bad); get_tree().quit()

## New round, as you find it when you start the game and never touch the window's size.
func untouched() -> void:
	var h: Hud = g.hud
	await frames(3); await mouse(h._start_b.fresh, MOUSE_BUTTON_LEFT); await frames(5)
	fits(get_window().size, [h.picker, h._course_box], h.course_list)
	fail(h.course_list.size.y > 300 and seen(h.course_list, Course.id), "the cards are there without any change of the window: %s" % h.course_list.size)
	await snap("alone"); await key(KEY_ESCAPE)
	fail(not h.picker.visible and not h._course_box.visible and h._solo_row.visible and h._friends.visible, "Esc goes back to the title screen")
