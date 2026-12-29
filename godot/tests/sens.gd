extends Node
## The camera, the swing and the putter have a mouse sensitivity each. godot --headless tests/sens.tscn, or with "-- <folder>" in a window for pictures. It overwrites the saved settings: give it an XDG_DATA_HOME of its own.
var a := OS.get_cmdline_user_args()
var g: Node3D
var bad := 0
func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: bad += 1

func mouse(dx: float, dy := 0.0) -> void:
	var e := InputEventMouseMotion.new(); e.screen_relative = Vector2(dx, dy); e.relative = e.screen_relative
	g._unhandled_input(e)

## How far one push of the mouse goes, with these two settings.
func push(camera: float, swing: float, putting: float, what: Callable) -> float:
	g.sens.camera = camera; g.sens.swing = swing; g.sens.putting = putting
	var was: float = what.call(); mouse(20); return absf(what.call() - was)

func pair(name: String, what: Callable, by: String) -> void:
	var one := push(1, 1, 1, what); var got := {camera = push(2, 1, 1, what) / one, swing = push(1, 2, 1, what) / one, putting = push(1, 1, 2, what) / one}
	check(one > 0 and got.keys().all(func(k: String) -> bool: return is_equal_approx(got[k], 2 if k == by else 1)), "%s follows the %s slider alone" % [name, by])

func stored(q: Dictionary) -> void:
	var c := ConfigFile.new()
	for k: String in q: c.set_value("game", k, q[k])
	c.save("user://settings.cfg"); g._load(); g._options()

func snap(n: String) -> void:
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0].path_join(n + ".png"))

func _ready() -> void:
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false)
	stored({}); check(g.sens == {camera = 1.0, swing = 1.0, putting = 1.0}, "a new player starts at 100% for all")
	stored({sensitivity = .37}); check(is_equal_approx(g.sens.camera, .37) and is_equal_approx(g.sens.swing, .37), "the old single setting is taken over for both")
	check(g.hud._sens.camera[0][0].value == 37 and g.hud._sens.swing[0][0].value == 37, "and both sliders show it")
	stored({sensitivity = .01, swing_sensitivity = 4.0}); check(is_equal_approx(g.sens.camera, .01) and is_equal_approx(g.sens.swing, 4), "each keeps its own, over the full range")
	for k: String in Hud.SENS:
		for q: Array in g.hud._sens[k]: check(q[0].min_value == 1 and q[0].max_value == 400, "%s goes from 1 to 400%%" % k)
	g.hud._sens.swing[1][0].value = 55
	check(is_equal_approx(g.sens.swing, .55) and is_equal_approx(g.sens.camera, .01) and g.hud._sens.swing[0][0].value == 55, "the swing slider sets the swing alone, on both screens")
	await get_tree().create_timer(.4).timeout; g._load()
	check(is_equal_approx(g.sens.swing, .55) and is_equal_approx(g.sens.camera, .01), "and it is still so after loading again")
	# once your swing is tuned in, the number is what makes it 100%
	var two := [2.0, 2.0, 2.0, 2.0, 2.0]
	stored({swing_sensitivity = .8, swing_long = two, swing_short = two, swing_tuned_at = .8})
	check(is_equal_approx(g.sens.swing, .8) and g.sw.usual == [two, two] and g.hud._sens.swing[0][1].text == "40%", "tuned in before this update: the swing is as it was, and the number is " + g.hud._sens.swing[0][1].text)
	g._save(); g._load(); g._options(); check(is_equal_approx(g.sens.swing, .8) and g.hud._sens.swing[1][0].value == 40, "looking at it and saving changes nothing")
	var plus: Button = g.hud._sens.swing[0][0].get_parent().get_child(3); var minus: Button = plus.get_parent().get_child(1)
	plus.pressed.emit(); check(g.hud._sens.swing[1][1].text == "41%" and is_equal_approx(g.sens.swing, .82) and g.sw.usual == [two, two], "one up is %s, and the mouse goes that much further" % g.hud._sens.swing[1][1].text)
	minus.pressed.emit(); minus.pressed.emit(); check(g.hud._sens.swing[0][1].text == "39%" and is_equal_approx(g.sens.swing, .78), "and one down " + g.hud._sens.swing[0][1].text)
	check(is_equal_approx(g.sens.putting, .8) and g.hud._sens.putting[0][1].text == "80%", "putting starts at what it was, and stays when the swing changes")
	g.hud._sens.putting[1][0].value = 65; g._save(); g._load(); g._options()
	check(is_equal_approx(g.sens.putting, .65) and is_equal_approx(g.sens.swing, .78) and g.hud._sens.putting[0][1].text == "65%", "it has a slider of its own, and is remembered")
	var speeds := []
	for n: float in [36, 40, 44]:
		g.hud._sens.swing[0][0].value = n; g.sw.club = Ball.CLUBS[0]; g.sw.reset(); g.sw.held = true
		for i in 60: g.sw.move(g.sw.max_back() / 60 / Swing.FULL, 0); for k in 4: g.sw.step(1.0 / 240)
		for i in 120: g.sw.step(1.0 / 240)
		for i in 900:
			if g.sw.done: break
			g.sw.move(-5000.0 / 240 * g.sens.swing, 0); g.sw.step(1.0 / 240)
		speeds.append(g.sw.rate)
	check(absf(speeds[1] - 1) < .02 and speeds[0] < speeds[1] - .03 and speeds[2] > speeds[1] + .03, "the same swipe is %d%% at 36, %d%% at 40 and %d%% at 44" % speeds.map(func(v: float) -> int: return roundi(v * 100)))
	stored({swing_sensitivity = 1.0, swing_long = [8.0, 8.0, 8.0, 8.0, 8.0]}); plus.pressed.emit()
	check(g.hud._sens.swing[0][1].text == "13%" and is_equal_approx(g.sens.swing, 1.04), "a very fast mouse goes in halves: 12.5 to " + g.hud._sens.swing[0][1].text)
	stored({}); g.sw.forget()
	g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go")
	g.phase = "roam"; pair("looking around", func() -> float: return g.yaw, "camera")
	g.phase = "drive"; pair("looking from the buggy", func() -> float: return g.yaw, "camera")
	for putts: bool in [false, true]:
		var name := "a putt" if putts else "a full shot"
		g.club = Ball.PUTTER if putts else 0
		g.phase = "aim"; pair("aiming " + name, func() -> float: return g.aim, "camera")
		g.sw.club = Ball.CLUBS[g.club]; g.sw.reset(); g.sw.held = true; g.step = 1; g.phase = "swing"
		pair("swinging " + name, func() -> float: return g.sw.raw, "putting" if putts else "swing")
	if a:
		stored({sensitivity = 1.4, swing_sensitivity = .6}); g.phase = "aim"; g.pause(true)
		g._menu("options"); g.hud.options.open_tab("Controls"); await snap("options")
		g._menu("keys"); await snap("controls")
	print("problems ", bad); get_tree().quit(1 if bad else 0)
