extends Node
## Tuning in your swing: it opens before a first game and from Options, teaches the game your speed, and leaves the round behind it alone. godot --headless tests/tune.tscn, or with "-- <folder>" in a window for pictures. It overwrites the saved settings: give it an XDG_DATA_HOME of its own.
var g: Node3D
var u: Tune
var bad := 0
var to := ""
func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what); bad += int(not ok)
func snap(n: String) -> void:
	if not to: return
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(to.path_join(n + ".png"))
func click(down: bool, at := Vector2(200, 200)) -> void:
	var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = at; e.global_position = at; get_viewport().push_input(e, true)
func mouse(dx: float) -> void:
	var e := InputEventMouseMotion.new(); e.screen_relative = Vector2(dx, 0); e.relative = e.screen_relative; get_viewport().push_input(e, true)
func key(k: Key, down := true) -> void:
	var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = down; get_viewport().push_input(e, true)
## One swing: this share of the way back, and through at so many pixels a frame. stop: let go halfway down.
func swing(share: float, px: float, held := func(on: bool) -> void: click(on)) -> void:
	held.call(true)
	for i in 30: mouse(u.sw.max_back() * share / 30 / Swing.FULL / g.sens.swing * u.sw.way); u._process(1.0 / 60)
	for i in 10: u._process(1.0 / 60)
	for i in 200:
		if u.sw.done: break
		mouse(-px * u.sw.way); u._process(1.0 / 60)
	if to and u.step == 0 and u.count == 3: await snap("through")
	held.call(false)
	for i in 240: u._process(1.0 / 60)
func state() -> Array: return [g.phase, g.strokes, g.ball.pos(), g.aim, g.club, g.hole, g.sw.top]

func _ready() -> void:
	var a := OS.get_cmdline_user_args(); if a: to = a[0]
	var none := ConfigFile.new(); none.save("user://settings.cfg")
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); Sfx.muted = true; u = g.hud.tune; u.set_process(false)
	if to: get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 720); g._scale(); g.quality = 0; g._options()
	check(not u.visible and not g.introduced, "it is not in the way of the title screen")
	g.scores.clear(); g.hole = 0; g.new_hole(); g.hud.pressed.emit("go"); u.set_process(false)
	check(u.visible and g.phase == "aim", "it opens before the first game"); await snap("full")
	var was := state()
	key(KEY_2); key(KEY_2, false); mouse(50); check(state() == was, "keys and the mouse do nothing to the game behind it")
	await swing(.3, 100); check(u.count == 0 and "further back" in u._say.text, u._say.text)
	click(true); for i in 30: mouse(12); u._process(1.0 / 60)
	click(false); for i in 200: u._process(1.0 / 60)
	check(u.count == 0 and not u._busy and u.sw.a < .02, "letting go puts the club down")
	for i in 5: await swing(1, [100, 130, 90, 110, 105][i]); if i < 4: check(u.count == i + 1 and u._say.text == "%d of 5" % (i + 1), u._say.text)
	check(u.step == 1 and g.sw.usual[1].size() == 5 and g.sw.usual[0].is_empty(), "five full swings are learnt, and short ones come next"); await snap("short")
	await swing(1, 100); check(u.count == 0 and "Not so far" in u._say.text, u._say.text)
	for i in 5: await swing(.25, 40, func(on: bool) -> void: key(KEY_SPACE, on))
	check(u.step == 2 and g.sw.usual[0].size() == 5, "and so are five short ones, with the space bar")
	await swing(1, 105); check("perfect" in u._say.text, u._say.text); await snap("done")
	await swing(1, 150); check("harder" in u._say.text, u._say.text)
	await swing(1, 60); check("gentler" in u._say.text, u._say.text)
	check(u.visible and state() == was, "you can go on trying, and the round has not moved")
	u._done.pressed.emit(); check(not u.visible and g.introduced, "Done closes it")
	var full: Array = g.sw.usual[1].duplicate(); g._load(); var kept: Array = g.sw.usual[1]; check(g.introduced and kept.size() == 5 and range(5).all(func(i: int) -> bool: return absf(kept[i] - full[i]) < 1e-4) and is_equal_approx(g.tuned_at, g.sens.swing), "it is remembered"); full = kept.duplicate()
	g.press(); for i in 80: g.tick(1.0 / 60)
	for i in 30: g.move(12, 0); g.tick(1.0 / 60)
	for i in 200:
		if g.sw.done: break
		g.move(-105, 0); g.tick(1.0 / 60)
	check(Swing.perfect(g.sw.rate) and g.strokes == 1, "the same swing in the game is perfect (%d%%)" % roundi(g.sw.rate * 100))
	# from Options, in the middle of a round
	g.hud.pressed.emit("go"); check(not u.visible, "it does not ask again")
	g.pause(true); g.hud.open_options("Game"); var o: Options = g.hud.options
	check(o._known[0].text == "Tuned in", o._known[0].text); await snap("options_game")
	g.sens.swing = .5; g._options(); check("changed" in o._known[1].text, "another sensitivity: " + o._known[1].text); o.open_tab("Controls"); await snap("options_controls")
	o.learn[1].pressed.emit(); u.set_process(false); check(u.visible and g.sw.usual[1] == full, "the button opens it, and what was known stays for now")
	for i in 2: await swing(1, 100)
	key(KEY_ESCAPE); check(not u.visible and o.visible and g.paused and g.sw.usual[1] == full, "Esc leaves it halfway: nothing has changed, and you are back in Options")
	o.learn[0].pressed.emit(); u.set_process(false)
	for i in 5: await swing(1, 100)
	check(g.sw.usual[1] != full and o._known[0].text == "Tuned in" and g.sw.usual[0].size() == 5, "five new swings replace the old ones"); u.close()
	# a left-hander takes it back to the left; someone who skips is not asked again
	var l := Look.new(); l.v.lefty = 1; g.dress(l); u.open(g.sw); u.set_process(false); check("sweep left" in u._how.text, "left-handed: the other way round")
	await swing(1, 100); check(u.count == 1, "and it counts"); u.close(); g.dress(Look.new())
	g.sw.forget(); g.introduced = false; g._introduce(); u.close(); g._introduce(); check(not u.visible, "skipped once, it does not come back by itself")
	g._options(); check(o._known[0].text == "Not known yet", o._known[0].text)
	print("problems: ", bad); get_tree().quit(1 if bad else 0)
