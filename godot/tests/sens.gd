extends Node
## The camera and the swing have a mouse sensitivity each. godot --headless tests/sens.tscn, or with "-- <folder>" in a window for pictures. It overwrites the saved settings: give it an XDG_DATA_HOME of its own.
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
func push(camera: float, swing: float, what: Callable) -> float:
	g.sens.camera = camera; g.sens.swing = swing
	var was: float = what.call(); mouse(20); return absf(what.call() - was)

func pair(name: String, what: Callable, swings: bool) -> void:
	var one := push(1, 1, what); var cam := push(2, 1, what); var sw := push(1, 2, what)
	check(one > 0 and is_equal_approx(cam / one, 1.0 if swings else 2.0) and is_equal_approx(sw / one, 2.0 if swings else 1.0), "%s follows the %s slider alone (%.2f, %.2f)" % [name, "swing" if swings else "camera", cam / one, sw / one])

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
	stored({}); check(g.sens == {camera = 1.0, swing = 1.0}, "a new player starts at 100% for both")
	stored({sensitivity = .37}); check(is_equal_approx(g.sens.camera, .37) and is_equal_approx(g.sens.swing, .37), "the old single setting is taken over for both")
	check(g.hud._sens.camera[0][0].value == 37 and g.hud._sens.swing[0][0].value == 37, "and both sliders show it")
	stored({sensitivity = .01, swing_sensitivity = 4.0}); check(is_equal_approx(g.sens.camera, .01) and is_equal_approx(g.sens.swing, 4), "each keeps its own, over the full range")
	for k: String in Hud.SENS:
		for q: Array in g.hud._sens[k]: check(q[0].min_value == 1 and q[0].max_value == 400, "%s goes from 1 to 400%%" % k)
	g.hud._sens.swing[1][0].value = 55
	check(is_equal_approx(g.sens.swing, .55) and is_equal_approx(g.sens.camera, .01) and g.hud._sens.swing[0][0].value == 55, "the swing slider sets the swing alone, on both screens")
	await get_tree().create_timer(.4).timeout; g._load()
	check(is_equal_approx(g.sens.swing, .55) and is_equal_approx(g.sens.camera, .01), "and it is still so after loading again")
	g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go")
	g.phase = "roam"; pair("looking around", func() -> float: return g.yaw, false)
	g.phase = "drive"; pair("looking from the buggy", func() -> float: return g.yaw, false)
	for putts: bool in [false, true]:
		var name := "a putt" if putts else "a full shot"
		g.club = Ball.PUTTER if putts else 0
		g.phase = "aim"; pair("aiming " + name, func() -> float: return g.aim, false)
		g.sw.club = Ball.CLUBS[g.club]; g.sw.reset(); g.sw.held = true; g.step = 1; g.phase = "swing"
		pair("swinging " + name, func() -> float: return g.sw.raw, true)
	if a:
		stored({sensitivity = 1.4, swing_sensitivity = .6}); g.phase = "aim"; g.pause(true)
		g._menu("options"); g.hud.options.open_tab("Controls"); await snap("options")
		g._menu("keys"); await snap("controls")
	print("problems ", bad); get_tree().quit(1 if bad else 0)
