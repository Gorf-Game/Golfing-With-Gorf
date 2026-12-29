extends Node
## Sends real mouse and key events through the window, to check the screens let them through. godot --headless tests/clicks.tscn
var g: Node3D
func ev(e: InputEvent) -> void:
	Input.parse_input_event(e); Input.flush_buffered_events(); await get_tree().process_frame; await get_tree().process_frame
func click(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = at; e.global_position = at; await ev(e)
func key(k: Key, down := true) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; await ev(e)
func check(n: String, ok: bool) -> void: print("ok   " if ok else "FAIL ", n)
func _ready() -> void:
	RenderingServer.render_loop_enabled = false # nothing here looks at the picture
	g = load("res://main.tscn").instantiate(); add_child(g)
	if OS.get_cmdline_user_args(): g.quality = 0; g._options(); g.world.visible = false
	for i in 5: await get_tree().process_frame
	g.introduced = true; g.scores.clear(); g.hole = 0; g.new_hole(); g.hud.offer(0); await get_tree().process_frame; var b: Button = g.hud._start_b.go; var k := get_window().content_scale_factor
	var at: Vector2
	var press := func(o: Button) -> void: await get_tree().process_frame; await get_tree().process_frame; var c0 := (o.global_position + o.size / 2) * k; await click(c0, true); await click(c0, false)
	check("New round is the only way in at first", g.hud._start_b.fresh.visible and not b.visible)
	for i in [1, 0]: # New round, then a course
		await press.call(g.hud._start_b.fresh); check("New round asks for the course", g.hud.picker.visible and g.phase == "menu")
		if i == 1: await key(KEY_ESCAPE); await key(KEY_ESCAPE, false); check("Esc goes back", not g.hud.picker.visible); await press.call(g.hud._start_b.fresh)
		await press.call(g.hud.course_list.cards[i])
		for w in 200: if g._moving or Course.id != i: await get_tree().process_frame
		await press.call(g.hud.pick_fresh)
		for w in 200: if g._moving or g.phase == "menu": await get_tree().process_frame
		check("a new round on " + Courses.ALL[i].name, Course.id == i and g.phase == "aim" and not g.hud.picker.visible and g.hole == 0)
		if i == 1: g.phase = "menu"; g.hud.start.visible = true; g.hud.play.visible = false; g._capture(false); g.scores.assign([4, 5]); g.hole = 2; g.new_hole()
	check("the one left on Amberwood can be carried on", g._left_at()[1] == 2)
	g.phase = "menu"; g.hud.start.visible = true; g.hud.play.visible = false; g._capture(false)
	g.scores.clear(); g.hole = 0; g.new_hole(); g.hud.offer(2); await get_tree().process_frame; await get_tree().process_frame
	at = (b.global_position + b.size / 2) * k
	print(get_window().size, " ", k, " button at ", at, " under it: ", get_viewport().gui_get_hovered_control())
	await click(at, true); await click(at, false); check("carry on button", g.phase == "aim")
	var mid := Vector2(get_window().size) / 2
	await click(mid, true); check("hold to step up", g.phase == "swing"); await click(mid, false); check("let go cancels", g.phase in ["back", "aim"])
	g.setup(); await key(KEY_Q); check("Q changes club", g.club == Ball.PUTTER); await key(KEY_Q, false)
	for q: Array in [[KEY_1, 0], [KEY_3, 1], [KEY_5, 4], [KEY_5, 2], [KEY_4, 3], [KEY_6, 5], [KEY_7, 6], [KEY_8, 7], [KEY_9, 8], [KEY_0, 9], [KEY_0, 10], [KEY_0, 11], [KEY_0, 12], [KEY_0, 9], [KEY_P, 13]]:
		await key(q[0]); check("key gives " + Ball.CLUBS[q[1]].n, g.club == q[1]); await key(q[0], false)
	g.ball.x = g.here().tx + g.here().dx * 60; g.ball.z = g.here().tz + g.here().dz * 60; g.in_hand = false; g.setup(); await key(KEY_0); await key(KEY_0, false); g.set_club(12); g.tick(.016); await get_tree().process_frame; await get_tree().process_frame
	var f: Button = g.hud._shot_b.flop; at = (f.global_position + f.size / 2) * k; await click(at, true); await click(at, false); check("clicking Flop picks it and does not swing", g.shot_now() == "flop" and g.phase == "aim")
	await key(KEY_X); check("holding X opens the wheel", g.hud.wheel.visible and g.shot_now() == "flop")
	var mm := InputEventMouseMotion.new(); mm.screen_relative = Vector2(-120, 5); mm.relative = mm.screen_relative; await ev(mm); await key(KEY_X, false); check("letting go to the left picks Bump and run, and the aim stays", g.shot_now() == "bump" and not g.hud.wheel.visible); g.new_hole(); g.setup()
	await key(KEY_TAB); check("Tab opens card", g.held.card_up); await key(KEY_TAB, false)
	await key(KEY_ESCAPE); check("Esc closes card", not g.held.card_up and not g.paused); await key(KEY_ESCAPE, false)
	await key(KEY_ESCAPE); check("Esc opens menu", g.paused); await key(KEY_ESCAPE, false); await key(KEY_ESCAPE); check("Esc closes menu", not g.paused); await key(KEY_ESCAPE, false)
	await key(KEY_ESCAPE); await key(KEY_ESCAPE, false); g._menu("sound"); await get_tree().process_frame; await get_tree().process_frame
	var s: HSlider = g.hud.sliders.Shots
	at = (s.global_position + s.size * Vector2(.3, .5)) * k; await click(at, true); await click(at, false)
	var bus := AudioServer.get_bus_index("Shots")
	check("slider turns the shots down (%d%%)" % s.value, s.value > 20 and s.value < 40 and absf(AudioServer.get_bus_volume_linear(bus) - pow(s.value / 100, 2)) < .001 and g.paused)
	await key(KEY_RIGHT); await key(KEY_RIGHT, false); check("arrow keys move it", is_equal_approx(Sfx.level.Shots * 100, s.value))
	await get_tree().create_timer(.4).timeout
	var c := ConfigFile.new(); c.load("user://settings.cfg"); check("levels are saved", is_equal_approx(c.get_value("sound", "Shots"), Sfx.level.Shots) and Sfx.level.Shots < .5)
	Sfx.set_level("Shots", 1); g._load(); g._options(); check("and come back", s.value < 50)
	await key(KEY_ESCAPE); check("Esc leaves the sound screen, not the menu", not g.hud.options.visible and g.paused); await key(KEY_ESCAPE, false); await key(KEY_ESCAPE); check("then the menu", not g.paused); await key(KEY_ESCAPE, false)
	Sfx.set_level("Shots", 1); g._save()
	# the Options screen, all through real clicks
	var op: Options = g.hud.options
	await key(KEY_ESCAPE); await key(KEY_ESCAPE, false); await press.call(g.hud._menu_b.options); check("the Options button opens it", op.visible)
	await press.call(op._tabs.Graphics); check("its Graphics group", op._pages.Graphics.is_visible_in_tree() and not op._pages.Game.visible)
	var was: int = g.quality; await press.call(op.picks.quality[2]); check("High is chosen", g.quality == 2 and op.now.quality == 2); await press.call(op.picks.quality[was]); check("and back", g.quality == was)
	await press.call(op.picks.fps[1]); check("the counter goes on", g.counting and g.hud.meter.visible); await press.call(op.picks.fps[0]); check("and off", not g.counting)
	await press.call(op._tabs.Game); await press.call(op.picks.chase[0]); check("the camera stays", not g.chasing); await press.call(op.picks.chase[1]); check("the camera follows", g.chasing); check("no teleport choice when alone", not op._rows.jumps.visible)
	await press.call(op._tabs.Controls); await press.call(op.keys); check("the list of keys opens over it", g.hud.controls.visible); await key(KEY_ESCAPE); await key(KEY_ESCAPE, false); check("Esc goes back to Options", op.visible and not g.hud.controls.visible)
	await key(KEY_ESCAPE); await key(KEY_ESCAPE, false); check("Esc goes back to the menu", not op.visible and g.paused and (g.hud.menu.get_child(0) as Control).visible); await press.call(g.hud._menu_b.resume); check("Resume", not g.paused)
	await key(KEY_N); check("N mutes", Sfx.muted); await key(KEY_N, false); await key(KEY_N); check("N unmutes", not Sfx.muted); await key(KEY_N, false)
	await key(KEY_W); for i in 20: g.tick(.016)
	check("W walks", g.phase == "roam" and Vector2(g.vel).length() > 1); await key(KEY_W, false)
	await key(KEY_M); check("M opens the map", g.hud.chart.visible); await key(KEY_M, false); await key(KEY_M); await key(KEY_M, false); check("and closes it", not g.hud.chart.visible)
	await key(KEY_G); check("G lifts the rangefinder", g.held.scope_up); await key(KEY_G, false); await key(KEY_G); await key(KEY_G, false); check("G lowers it", not g.held.scope_up)
	g.P.x = g.buggy.x - 1.5; g.P.z = g.buggy.z; await key(KEY_E); check("E gets in", g.phase == "drive"); await key(KEY_E, false); await key(KEY_E); check("E gets out", g.phase == "roam"); await key(KEY_E, false)
	g.phase = "done"; g._round_page(); g._capture(false)
	for i in 5: await get_tree().process_frame
	check("the page after a round is up", g.hud.round_end.visible); await click(mid, true); await click(mid, false); check("a click beside its buttons does nothing", g.phase == "done")
	await press.call(g.hud.round_end.again); check("Play again", g.phase != "done" and not g.scores.any(func(n: int) -> bool: return n > 0))
	await get_tree().create_timer(1).timeout; var before: int = Course.id
	g.phase = "menu"; g.hud.start.visible = true; g.hud.play.visible = false; g._capture(false); await press.call(g.hud._start_b.range)
	for w in 200: if g._moving or g.phase == "menu": await get_tree().process_frame
	check("the Driving range button", Course.mats.size() == 8 and g.phase == "aim" and not g.hud.start.visible and g.home == before)
	get_tree().quit()
