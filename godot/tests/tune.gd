extends Node
## Tuning in your swing: it starts before a first game and from Options, it takes practice swings with the club in your hands, and the round is as it was. godot --headless tests/tune.tscn, or with "-- <folder>" in a window for pictures. It overwrites the saved settings: give it an XDG_DATA_HOME of its own.
var g: Node3D
var u: Tune
var bad := 0
var to := ""
func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what); bad += int(not ok)
func snap(n: String) -> void:
	if not to: return
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(to.path_join(n + ".png"))
func t(secs: float) -> void:
	for i in maxi(1, roundi(secs * 60)): g.tick(1.0 / 60)
func click(down: bool) -> void:
	var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; g._unhandled_input(e)
func mouse(dx: float) -> void:
	var e := InputEventMouseMotion.new(); e.screen_relative = Vector2(dx, 0); g._unhandled_input(e)
func key(k: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = down; g._unhandled_input(e)
func escape() -> void:
	var e := InputEventAction.new(); e.action = "ui_cancel"; e.pressed = true; g._unhandled_input(e)
## One swing: this share of the way back, and through at so many pixels a frame. Returns how fast the club came through.
func swing(share: float, px: float, pic := "") -> float:
	click(true); t(1.2)
	for i in 30: mouse(g.sw.max_back() * share / 30 / Swing.FULL / g.sens.swing * g.sw.way); t(0)
	t(.15)
	if pic: await snap(pic + "_back")
	for i in 200:
		if g.sw.done: break
		mouse(-px * g.sw.way); t(0)
	click(false)
	var v: float = g.sw.rate
	if pic: t(1); await snap(pic + "_through")
	return v
## Everything about the round that has to stay as it is.
func state() -> Array: return [g.strokes, g.ball.pos(), g.ball.moving, g.hole, g.scores.duplicate(), g.shots.size(), g.in_hand, g.from, g.hits]
func hands() -> Array: return [g.club, g.shot, g.pick, g.pitch]

func _ready() -> void:
	var a := OS.get_cmdline_user_args(); if a: to = a[0]
	ConfigFile.new().save("user://settings.cfg")
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); Sfx.muted = true; u = g.hud.tune
	if to: get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 720); g._scale(); g.quality = 1; g._options()
	g.scores.clear(); g.hole = 0; g.new_hole(); g.hud.pressed.emit("go"); check(not g.tuning, "not before you stand on the tee"); var was := state(); var held := hands()
	t(.6); check(g.tuning and u.visible and g.phase == "aim" and g.club == Ball.IRON_7, "it starts there, before the first game, with a 7 iron"); await snap("start")
	for k: Key in [KEY_1, KEY_T, KEY_W, KEY_X, KEY_F]: key(k)
	t(.3); check(g.club == Ball.IRON_7 and g.phase == "aim" and g.tuning, "other keys do nothing")
	await swing(.3, 100); check(u.count == 0 and "further back" in u.said and not g.ball.moving, u.said); t(4)
	click(true); t(.8); click(false); t(1); check(u.count == 0 and g.phase == "aim", "letting go puts the club down")
	var speeds := []
	for i in 5:
		speeds.append(await swing(1, [100, 130, 90, 110, 105][i], "full" if i == 2 else ""))
		if i < 4: check(u.count == i + 1 and u.said == "%d of 5" % (i + 1), u.said)
		if i < 3: t(4); check(g.phase == "aim" and g._ball_mesh.visible, "and ready for the next")
	check(speeds.max() <= 1, "none of them was too hard")
	check(u.step == 1 and g.sw.usual[1].size() == 5 and state() == was, "five full swings are learnt, clicking on at once works as well, and nothing has counted")
	click(true); t(.6); check(g.club == 11 and g.sw.club == Ball.CLUBS[11] and g.phase == "swing", "the short ones are taken with a sand wedge"); click(false); t(1)
	await swing(1, 100); check(u.count == 0 and "not so far" in u.said, u.said); t(4)
	for i in 5:
		await swing(.25, 40, "short" if i == 1 else ""); t(4)
	check(u.step == 2 and g.sw.usual[0].size() == 5 and g.club == Ball.IRON_7, "and so are five short ones")
	check("sensitivity is now " + Hud.percent(g.swing_sens()) in u._how.text, u._how.text); await snap("outcome")
	await swing(1, 105, "try"); check("perfect" in u.said and g.hud.feedback.visible, u.said); t(4)
	await swing(1, 150); check("harder" in u.said, u.said); t(4)
	await swing(1, 60); check("gentler" in u.said, u.said); t(4)
	escape(); check(not g.tuning and not g.paused and not u.visible and g.introduced and state() == was and hands() == held and g.phase == "aim", "Esc ends it, and you stand on the tee with the club you had"); t(.5); await snap("after")
	g._load(); check(g.introduced and g.sw.usual[1].size() == 5 and g.sw.usual[0].size() == 5 and g.hud._sens.swing[0][1].text == Hud.percent(g.swing_sens()), "it is remembered")
	check(is_equal_approx(g.swing_sens(), g.sens.swing) and is_equal_approx(Swing.usually(g.sw.usual[1]), 1), "the mouse itself is set to %s" % Hud.percent(g.sens.swing))
	check(is_equal_approx(g.sens.putting, g.sens.swing), "and putting starts there too, for a new player"); g.sens.putting = .5
	var full: Array = g.sw.usual[1].duplicate()
	await swing(1, 105); check(Swing.perfect(g.sw.rate) and g.strokes == 1 and g.ball.moving, "the same swing is then perfect, and counts (%d%%)" % roundi(g.sw.rate * 100))
	# from Options, halfway through a round
	g.pause(true); g.hud.open_options("Game"); var o: Options = g.hud.options
	check("Sets" in o._known[0].text, o._known[0].text)
	o.learn[1].pressed.emit(); check(not o.visible and not g.paused and g._to_tune, "asked for while the ball is in the air")
	var n := 0
	while not g.tuning and n < 9000:
		n += 1; t(0)
		if g.relief: g.take_drop(1)
		if g.phase == "roam" and n % 60 == 0: key(KEY_F); click(true); click(false)
	check(g.tuning and g.strokes >= 1, "it waits until you stand over your ball"); was = state(); held = [g._before.club, g._before.shot, g._before.pick, g._before.pitch]
	var own: float = g.sens.swing
	for i in 2: await swing(1, 160); t(4)
	check(g.sens.swing < own * .8, "a faster mouse is turned down while you tune in")
	g.pause(true); g._save(); var c := ConfigFile.new(); c.load("user://settings.cfg"); check(c.get_value("game", "swing_long") == full and is_equal_approx(c.get_value("game", "swing_sensitivity"), own) and is_equal_approx(g.swing_sens(), own), "what is saved halfway is still the old one")
	g.pause(false); check(g.tuning, "the menu does not end it")
	escape(); t(.1); check(g.sw.usual[1] == full and is_equal_approx(g.sens.swing, own) and state() == was and hands() == held, "Esc after two: nothing has changed")
	g._ask_tune(); t(.1); for i in 5: await swing(1, 100); t(4)
	escape(); check(g.sw.usual[1] != full and g.sw.usual[0].size() == 5 and "Sets" in o._known[0].text, "five new ones replace the old, and the short ones are kept")
	var found := []
	for dpi: float in [1, 4]:
		g._ask_tune(); t(.1); for i in 5: await swing(1, [100, 110, 90, 105, 95][i] * dpi); t(4)
		escape(); found.append(g.sens.swing); click(true); t(1.2); mouse(60 * dpi); found.append(g.sw.raw); click(false); t(1.5)
	check(absf(found[2] / found[0] - .25) < .01 and absf(found[3] / found[1] - 1) < .03, "four times the dpi: %s instead of %s, and the same push takes the club equally far back" % [Hud.percent(found[2]), Hud.percent(found[0])])
	check(is_equal_approx(g.sens.putting, .5), "tuning in again leaves putting alone")
	g._ask_tune(); t(.1); check(g.tuning, "again"); g.restart(); t(.2); check(not g.tuning and not u.visible and g.sw.usual[1].size() == 5, "starting the hole again ends it")
	var l := Look.new(); l.v.lefty = 1; g.dress(l); g._ask_tune(); t(1.5); check(g.tuning and "sweep left" in u._how.text, "left-handed: the other way round"); await swing(1, 100); check(u.count == 1, "and it counts"); t(4); escape(); g.dress(Look.new())
	g.sw.forget(); g.introduced = false; g._introduce(); t(.1); escape(); g._introduce(); t(.1); check(not g.tuning, "skipped once, it does not come back by itself")
	# from the title screen: on the driving range
	g.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); u = g.hud.tune; var home: int = g.home
	g.hud.open_options("Game"); g.hud.options.learn[0].pressed.emit(); for i in 20: await get_tree().process_frame
	t(1); check(g.tuning and Course.mats and g.phase == "aim" and g.home == home, "from the title screen it takes you to the driving range"); await swing(1, 100, "range"); check(u.count == 1 and g.hits == 0, "a swing counts there too"); t(4); escape()
	check(not g.tuning and g.phase == "aim", "and then you can stay on the range")
	print("problems: ", bad); get_tree().quit(1 if bad else 0)
