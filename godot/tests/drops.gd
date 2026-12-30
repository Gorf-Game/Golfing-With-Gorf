extends Node
## After water or out of bounds you choose where to play from. godot --headless tests/drops.tscn, or with "-- <folder>" in a window for a picture; a number is the one course to look at.
var only := Array(OS.get_cmdline_user_args()).filter(func(w: String) -> bool: return w.is_valid_int()) ## one course, by its number
var a := Array(OS.get_cmdline_user_args()).filter(func(w: String) -> bool: return not w.is_valid_int())
var g: Node3D
var bad := 0
func t(n: int) -> void: for i in n: g.tick(1.0 / 60)
func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: bad += 1

## A shot from here that ends there, lost.
func lose(from: Vector2, at: Vector2, water: bool) -> void:
	g._timers.clear(); g._no_relief(); g.shots.clear(); g.strokes = 1; g.shots.append({club = 0}); g.in_hand = false; g.phase = "swing"; g.sw.done = true
	g.from = from; g.ball.moving = false; g.ball.x = at.x; g.ball.z = at.y; g.ball.y = Course.ground(at.x, at.y); g.ball.dry = from
	if water:
		var d := from.direction_to(at); var p := at
		while Course.surface(p.x, p.y) == "water": p -= d * .5
		g.ball.dry = p; g._splash()
	else: g._out()
	t(130)

func _ready() -> void:
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go"); g.set_wind(Vector2.ZERO)
	for c: int in Courses.played() if not only else [int(only[0])]:
		if c > 0: g._build(c); g.scores.clear()
		var spots := 0; var wrong := 0; var kept := 0; var far := 0.0
		for n in 18:
			g.hole = n; g.new_hole()
			var h: Dictionary = g.here(); var tee := Vector2(h.tx, h.tz)
			for q: Vector2 in [Vector2(Course.X0 + 1, 0), Vector2(Course.X1 - 1, 0), Vector2(0, Course.Z0 + 1), Vector2(0, Course.Z1 - 1)]:
				for s: float in [.2, .5, .8]:
					var on: Array = Course.along(h, h.length * s)
					var at := Vector2(q.x if q.x else on[0], q.y if q.y else on[1])
					g.from = tee; g.ball.x = at.x; g.ball.z = at.y
					var p: Vector2 = g._edge_of_play(); spots += 1
					if p == tee: kept += 1; continue
					far = maxf(far, p.distance_to(Vector2(on[0], on[1])))
					if Course.is_out(p.x, p.y) or not Course.surface(p.x, p.y) in ["fairway", "rough"] or Course.line_at(h, p.x, p.y)[1] > Course.line_at(h, at.x, at.y)[1] + 12: wrong += 1
		check(wrong == 0 and kept < spots / 2, "%s: %d places to drop, none in trouble or further on (%d wrong, %d only from the tee)" % [Courses.ALL[c].name if "name" in Courses.ALL[c] else c, spots, wrong, kept])
	g._build(0); g.scores.clear(); g.hole = 0; g.new_hole()
	var h: Dictionary = g.here(); var tee := Vector2(h.tx, h.tz); var out := Vector2(Course.X0 + 1, -150)
	lose(tee, out, false)
	check(g.relief.size() == 2 and g.hud._drop.visible and g.strokes == 2 and g.relief[0].say == "Tee off again", "out of bounds from the tee asks where to play from")
	for b: Button in g.hud._drop_b: print("     ", b.text.replace("\n", " "))
	if a: await snap("drop")
	g.pause(true); check(not g.hud._drop.visible, "the Esc menu covers it"); g.take_drop(0); check(g.relief.size() == 2, "nothing is chosen behind the menu"); g.pause(false); check(g.hud._drop.visible, "and it is still there after")
	var m: Array = g._part_way(); check(m == [0, 2, tee.x, tee.y], "leaving now keeps the penalty, and you play again from the tee")
	g.hud._drop_b[0].pressed.emit(); t(60)
	print("     ", g.strokes, g.phase, Vector2(g.ball.x, g.ball.z), tee, g.club)
	check(g.strokes == 2 and g.phase == "aim" and Vector2(g.ball.x, g.ball.z).distance_to(tee) < .1 and g.club == 0, "again from the tee: one stroke, with the driver"); g.dirs(); g.tick(.016); check(g._peg.visible, "on a peg"); check(not g.hud._drop.visible, "the question is gone")
	lose(tee, out, false); g.take_drop(1); t(60)
	check(g.strokes == 3 and g.shots.size() == 3 and g.phase == "roam" and not g.ball.moving and not Course.is_out(g.ball.x, g.ball.z), "drop where it went out: two strokes, and you walk to it")
	var lie := Vector2(100, -200); lose(lie, out, false); check(g.relief[0].say == "Play again from the same spot", "not from the tee: the same spot")
	g.restart(); check(not g.relief and not g.hud._drop.visible, "restarting the hole takes the question away"); t(60); check(g.strokes == 0, "with no strokes")
	# water
	var wet := Vector2.INF
	for x in range(int(Course.X0), int(Course.X1), 4):
		for z in range(int(Course.Z0), int(Course.Z1), 4): if wet == Vector2.INF and Course.d_lake(x, z) < -4: wet = Vector2(x, z)
	for i in 2:
		var start := wet + Vector2(60, 0)
		lose(start, wet, true); check(g.relief.size() == 2 and g.strokes == 2, "in the water asks too")
		if a and i == 0: await snap("drop_water")
		g.take_drop(i); t(60)
		var p := Vector2(g.ball.x, g.ball.z)
		check(g.strokes == 2 and (p.distance_to(start) < .1 if i == 0 else not Course.is_wet(p.x, p.y) and p.distance_to(wet) < 60 and Course.d_lake(p.x, p.y) >= 7.9), ["again from the same spot, one stroke", "drop by the water, one stroke"][i])
	var e := InputEventKey.new(); e.physical_keycode = KEY_2; e.keycode = KEY_2; e.pressed = true
	lose(tee, out, false); Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame; check(not g.relief and g.strokes == 3, "the 2 key chooses the second")
	check(Sfx.FIRST.Master < .25, "a new player starts soft")
	var c := ConfigFile.new(); c.set_value("sound", "Master", 1.0); c.save("user://settings.cfg"); g._load(); check(Sfx.level.Master == 1.0, "a level that was saved stays")
	c = ConfigFile.new(); c.save("user://settings.cfg"); g._load(); check(is_equal_approx(Sfx.level.Master, Sfx.FIRST.Master), "nothing saved: soft")
	for q: Array in [[false, 0, Sfx.FIRST.Master, "the old start, never played: softer now"], [true, 0, .4, "the old start, but they have played: stays"], [false, 92, .4, "40% chosen since: stays"]]:
		c = ConfigFile.new(); c.set_value("sound", "Master", .4); c.set_value("game", "introduced", q[0])
		if q[1]: c.set_value("sound", "since", q[1])
		c.save("user://settings.cfg"); g._load(); check(is_equal_approx(Sfx.level.Master, q[2]), q[3])
	c = ConfigFile.new(); c.save("user://settings.cfg"); g._load()
	g._options(); var s: HSlider = g.hud._sens.camera[0][0]; s.value = 140; check(is_equal_approx(g.sens.camera, 1.4) and is_equal_approx(g.sens.swing, 1) and g.hud._sens.camera[1][0].value == 140 and g.hud._sens.swing[1][0].value == 100, "the camera slider sets the camera alone, on both screens")
	await get_tree().create_timer(.4).timeout; c.load("user://settings.cfg"); check(is_equal_approx(c.get_value("game", "sensitivity", 0), 1.4), "and it is saved")
	if a: g.phase = "aim"; g.pause(true); await snap("menu"); g._menu("keys"); await snap("controls")
	print("problems ", bad); get_tree().quit()

func snap(n: String) -> void:
	get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 760); g._scale(); g.quality = 1; g._options(); g.tick(.016)
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0] + "/" + n + ".png")
