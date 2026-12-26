extends Node
## Crouching and sliding with the real controls, and what the rangefinder says. godot --headless tests/crouch.tscn
## In a window, with "-- <folder>", it takes pictures too.
var g: Node3D
var bad := 0
var to := ""
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: bad += 1
func key(k: Key, down := true) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down
	Input.parse_input_event(e); Input.flush_buffered_events(); g._unhandled_input(e)
func t(n: int) -> void: for i in n: g.tick(1.0 / 60)
func snap(name: String) -> void:
	if not to: return
	RenderingServer.render_loop_enabled = true
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [to, name]); RenderingServer.render_loop_enabled = false
func walk(x: float, z: float, yaw: float) -> void:
	for k: Key in [KEY_SPACE, KEY_W, KEY_C, KEY_SHIFT]: key(k, false)
	g.phase = "roam"; g.roam(false); g.P = Vector3(x, Course.ground(x, z) + 1.66, z); g.yaw = yaw; g.tilt = -.1; g._land(); g.vel = Vector2.ZERO; g.buggy.park(x + 60, z, 0); t(40)
## Runs, crouches and holds it: how far you slide, and how fast you get.
func slide(x: float, z: float, yaw: float) -> Vector2:
	walk(x, z, yaw); key(KEY_SHIFT); key(KEY_W); t(40); key(KEY_C); var a := Vector2(g.P.x, g.P.z); var top := 0.0; var n := 0
	t(2)
	while g.sliding and n < 1200: t(1); n += 1; top = maxf(top, g.vel.length())
	key(KEY_C, false); key(KEY_W, false); key(KEY_SHIFT, false)
	return Vector2(a.distance_to(Vector2(g.P.x, g.P.z)), top)
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args(); if args: to = args[0]
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go"); g.in_hand = false; Sfx.muted = true
	if to: get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 720); g._scale(); g.quality = 1; g._options()
	# on foot
	walk(5, -110, .35); var high: float = g.cam.position.y; key(KEY_C); t(40)
	fail(high - g.cam.position.y > .6 and high - g.cam.position.y < .85, "C brings your eyes down %.2f m" % (high - g.cam.position.y)); fail(not g.picking, "and is not spin there")
	key(KEY_W); t(60); fail(g.vel.length() < 2.3 and not g.sliding, "you creep at %.1f m/s" % g.vel.length()); key(KEY_W, false)
	key(KEY_C, false); t(60); fail(absf(g.cam.position.y - Course.ground(g.P.x, g.P.z) - 1.66) < .04, "and stand up again")
	# slides: the steepest long fall away from trees, up it, and somewhere level
	var best := Vector3.ZERO; var way := 0.0; var level := Vector3.ZERO; var flat := 9.0
	for i in range(-500, 500, 10):
		for j in range(-500, 420, 10):
			if Course.d_lake(i, j) < 60 or Course.d_fair(i, j) > 6 or Course.d_house(i, j) < 40 or Course.d_bunker(i, j) < 25 or Course.d_green(i, j) < 20 or Course.trees_near(i, j): continue
			var s := Course.slope(i, j); if s == Vector2.ZERO: continue
			var q := Vector2(i, j) - s.normalized() * 22
			var fall := Course.ground(i, j) - Course.ground(q.x, q.y)
			if fall > best.z: best = Vector3(i, j, fall); way = atan2(-s.x, s.y)
			var most := 0.0
			for a in 8: var p := Vector2(i, j) + Vector2.from_angle(a * TAU / 8) * 14; most = maxf(most, absf(Course.ground(p.x, p.y) - Course.ground(i, j)))
			if most < flat: flat = most; level = Vector3(i, j, 0)
	var on := slide(level.x, level.y, 1.0); var down := slide(best.x, best.y, way); var up := slide(best.x - sin(way) * -20, best.y + cos(way) * -20, way + PI)
	fail(on.x > 5 and on.x < 22 and on.y < 8.3, "on the level you slide %.1f m, %.1f m/s at most" % [on.x, on.y])
	fail(down.x > on.x * 1.6 and down.y > 8.3 and down.y <= 21.01, "down a fall of %.1f m in 22 m: %.1f m, %.1f m/s" % [best.z, down.x, down.y])
	fail(up.x < on.x, "uphill only %.1f m" % up.x)
	walk(best.x, best.y, way); key(KEY_SHIFT); key(KEY_W); t(40); key(KEY_C); t(30); fail(g.sliding, "sliding"); await snap("slide"); var fast: float = g.vel.length(); key(KEY_SPACE); t(3); fail(g.airborne and g.vel.length() > fast - .5, "a hop out of a slide keeps the speed"); key(KEY_SPACE, false); key(KEY_C, false); key(KEY_W, false); key(KEY_SHIFT, false); t(90)
	# behind a putt
	var h: Dictionary = Course.holes[4]; var p: Vector2 = h.pin + Vector2.from_angle(3) * 8
	g.hole = 4; g.new_hole(); g.phase = "aim"; g.in_hand = false; g.lined = {}; g.ball.x = p.x; g.ball.z = p.y; g.setup(); g.set_club(Ball.PUTTER); t(90)
	fail("pin" not in g.hud.pin.text + g.hud.sub.text and " ft" not in g.hud.pin.text + g.hud.sub.text, "no distance on the screen: %s / %s" % [g.hud.pin.text, g.hud.sub.text])
	var aim: float = g.aim; high = g.cam.position.y; await snap("putt"); key(KEY_C); t(60); fail(high - g.cam.position.y > 1 and g.cam.position.y > Course.ground(g.cam.position.x, g.cam.position.z) + .3 and g.aim == aim, "C gets you down behind a putt, %.2f m lower" % (high - g.cam.position.y)); await snap("low")
	key(KEY_SPACE); t(60); fail(g.phase == "swing" and g.duck == 0, "stepping up to the ball stands you up"); key(KEY_SPACE, false); key(KEY_C, false); t(60)
	# spin still works with the other clubs
	g.phase = "aim"; g.set_club(7); t(5); key(KEY_C); t(5); fail(g.picking and g.duck == 0, "with an iron C is spin"); key(KEY_C, false)
	# the rangefinder, from the ball
	for q: Array in [[4, 90.0], [2, 150.0], [7, 60.0], [16, 120.0]]:
		h = Course.holes[q[0]]; g.hole = q[0]; g.new_hole(); g.phase = "aim"; g.in_hand = false; g.lined = {}
		var a := Course.along(h, maxf(4, h.length - q[1])); g.ball.x = a[0]; g.ball.z = a[1]; g.setup(); t(60); g.scope(true); t(60)
		var s: Scope = g.hud.scope
		if not g._flag_clear(g.cam.position, Course.pin): print("     flag hidden on ", q[0] + 1)
		else:
			var d: float = Vector2(h.pin.x - a[0], h.pin.y - a[1]).length() * Course.YD; var rise: float = (Course.ground(h.pin.x, h.pin.y) - g.ball.y) * Course.YD
			fail(s.locked and absf(int(s.distance) - sqrt(d * d + rise * rise)) < 1.1 and absf(int(s.plays) - d - rise) < 1.1 and absf(tan(deg_to_rad(s.angle)) * d - rise) < 1, "hole %d: %s %s, %.1f degrees, plays %s" % [q[0] + 1, s.distance, s.unit, s.angle, s.plays])
		await snap("scope%d" % q[0]); g.scope(false); t(40)
	print("problems: ", bad); get_tree().quit()
