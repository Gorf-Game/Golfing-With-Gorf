extends Node
## Tees the ball up from many places on every tee: it goes in front of you, or as near as the markers and friends' balls allow. godot --headless tests/teeing.tscn, or with "-- <folder>" in a window for pictures.
var g: Node3D
var bad := 0
var n: Net
var id := ""
var friend := {} ## where the made-up friend and their ball are: at, ball, how
var to := ""
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what); bad += int(not ok)
func t(k: int) -> void:
	for i in k:
		if friend:
			var b: Vector2 = friend.ball; var y := Course.ground(b.x, b.y) + Ball.RADIUS
			var v := [friend.at.x, 0, friend.at.y, 0, -.05, b.x, y, b.y, b.x + 60, y, b.y + 60, 0, 0, 0, 0, 0, 0, 0, b.x, b.y]
			n.known[id].pres.p = {"r": float(g.party._round), "h": friend.how, "c": 0.0, "s": friend.get("s", 0.0), "d": 0.0, "hl": float(g.hole), "t": friend.hand, "y": 0.0, "k": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0], "o": [], "v": v.map(func(a: Variant) -> float: return float(a))}
			g.party._process(1.0 / 60)
		g.tick(1.0 / 60)
func key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = code; e.keycode = code; e.pressed = down; g._unhandled_input(e)
func where() -> Vector2: return Vector2(g.ball.x, g.ball.z)
## A place on the tee, from how far across and along it.
func on(x: float, z: float) -> Vector2:
	var h: Dictionary = g.here(); return Vector2(h.tx - h.dz * x + h.dx * z, h.tz + h.dx * x + h.dz * z)
func line() -> float: return atan2(g.here().dx, -g.here().dz)
## Stands you there, looking that way off the line of the hole.
func stand(at: Vector2, turned := 0.0) -> void:
	g.phase = "roam"; g.lined = {}; g.in_hand = true; g.vel = Vector2.ZERO; g.P = Vector3(at.x, Course.ground(at.x, at.y) + 1.66, at.y); g.yaw = line() + turned; g.tilt = -.07; t(2)
func snap(name: String) -> void:
	if not to: return
	RenderingServer.render_loop_enabled = true
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [to, name]); RenderingServer.render_loop_enabled = false

func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args(); if args: to = args[0]
	for c: int in Courses.played(): # the ground of every tee
		Course.use(c)
		var off := 0
		for h: Dictionary in Course.holes:
			for i in 13:
				for j in 12:
					var x := lerpf(-Course.TEE_SIDE, Course.TEE_SIDE, i / 12.0); var z := lerpf(Course.TEE_BACK, Course.TEE_FRONT, j / 11.0)
					var p := Vector2(h.tx - h.dz * x + h.dx * z, h.tz + h.dx * x + h.dz * z)
					var level := absf(Course.ground(p.x, p.y) - Course.ground(h.tx, h.tz)) < .12 and Course.trees_near(p.x, p.y).all(func(w: Dictionary) -> bool: return Vector2(w.x, w.z).distance_to(p) > .6)
					if not Course._tee_flat(p): off += 1
					elif not level or Course.d_tee(p.x, p.y) >= 0: fail(false, "%s, %d: a ball at %.1f, %.1f is not on level tee ground" % [Course.about.name, h.n, x, z])
			var s := Course.tee_spot(h, Vector2(h.tx, h.tz), func(_p: Vector2) -> bool: return true)
			if s.distance_to(Vector2(h.tx, h.tz)) > .01: fail(false, "%s, %d: the middle of the tee is no place for a ball" % [Course.about.name, h.n])
		fail(true, "%s: every tee is level, %d places left out" % [Course.about.name, off])
	Course.use(0)
	g = load("res://main.tscn").instantiate(); add_child(g); g.introduced = true; g.set_process(false); g.party.set_process(false); Sfx.muted = true
	if to: get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 720); g._scale(); g._options()
	await get_tree().process_frame
	g._menu("go"); t(90); g.restart(); t(60)
	for hand: float in [1.0, -1.0]:
		g.sw.way = hand; var who := "right-handed" if hand > 0 else "left-handed"
		for hole in [0, 4, 11]:
			g.hole = hole; g.new_hole(); g.setup()
			stand(on(1.2, -4)); var eye: Vector3 = g.eye; await snap("before%d_%d" % [hole, int(hand)]); key(KEY_SPACE); t(1)
			var f := Vector2(sin(line()), -cos(line()))
			var ahead := (where() - Vector2(g.P.x, g.P.z)).dot(f)
			fail(g.phase == "aim" and absf(ahead - 2.7) < .02 and Course.tee_xy(g.here(), g.ball.x, g.ball.z).distance_to(Vector2(1.2 + .12 * hand, -1.3)) < .02, "%s, hole %d: the ball is %.1f m in front of you" % [who, hole + 1, ahead])
			t(90); await snap("after%d_%d" % [hole, int(hand)])
			fail(Vector2(g.eye.x - eye.x, g.eye.z - eye.z).length() < 2.75, "and you hardly move")
			fail(absf(g.ball.y - Course.ground(g.ball.x, g.ball.z) - Ball.RADIUS) < .001 and g._peg.visible == (Ball.CLUBS[g.club].h == "wood"), "it stands on the ground or its peg")
			for q: Array in [[Vector2(-1, 4.5), 0.0, Vector2(-1, .3)], [Vector2(4.8, -1), 0.0, Vector2(2.4, .3)], [Vector2(-4.9, -5.9), 0.0, Vector2(-2.4, -3.2)], [Vector2(0, -5), PI, Vector2(0, -4.2)], [Vector2(0, -1), PI / 2, Vector2(2.4, -1)]]:
				stand(on(q[0].x, q[0].y), q[1]); key(KEY_SPACE)
				var got := Course.tee_xy(g.here(), g.ball.x, g.ball.z)
				fail(g.phase == "aim" and got.distance_to(q[2]) < .15, "from %s looking %d degrees round it goes to %s" % [q[0], roundi(rad_to_deg(q[1])), got.snapped(Vector2(.1, .1))])
	g.sw.way = 1.0
	# picked up and put down again
	g.hole = 4; g.new_hole(); g.setup(); stand(on(-1, -4)); key(KEY_SPACE); t(60)
	var first := where(); g.aim += .05; g.set_club(2); t(60); g.roam(false); t(2); fail(not g._ball_mesh.visible, "walk away and it is in your hand again")
	key(KEY_SPACE); t(30); fail(where().distance_to(first) < .02 and g.club == 2, "without a step it goes back where it was, for the same shot")
	g.roam(false); var p := on(2, -4); g.P.x = p.x; g.P.z = p.y; g.yaw = line(); t(1); key(KEY_SPACE); fail(Course.tee_xy(g.here(), g.ball.x, g.ball.z).x > 1.8 and g.club == 2, "or somewhere else")
	var spot := where(); t(60); g.roam(false); g.P = Vector3(spot.x + 60, 0, spot.y + 60); t(2); key(KEY_F); t(60); fail(g.phase == "aim" and where() == spot, "going straight back to the tee finds it there")
	var mid: Vector3 = g.landing(); fail(absf(g.ball.to_pin() - where().distance_to(Course.pin)) < .01 and absf(Course.hyp(mid.x - spot.x, mid.z - spot.y) - g.reach().y) < 40, "distances start from there: %.0f to the pin, a full shot lands %.0f away, %.0f on flat ground" % [g.ball.to_pin(), Course.hyp(mid.x - spot.x, mid.z - spot.y), g.reach().y])
	g.strokes = 0; g._impact(); fail(g.from == spot and not g.in_hand and g.strokes == 1, "and so does the shot"); g.ball.moving = false
	g.phase = "roam"; g.P = Vector3(spot.x, 0, spot.y); key(KEY_SPACE); fail(where() == spot, "a ball that has been hit stays where it lies")
	# the buggy
	g.new_hole(); p = on(0, -1); g.buggy.x = p.x; g.buggy.z = p.y; stand(on(0, -4)); key(KEY_SPACE); fail(where().distance_to(p) > 1.8, "not under the buggy"); g.buggy.x += 60
	# with a friend
	n = Net.new(); n.me = Net.PRE + "p" + "5".repeat(24); n.up = true; g.party.net = n; g.party.name_ = "Me"; g.party.code = "KTRW"; id = Net.PRE + "p" + "7".repeat(24)
	n.known[id] = {pres = {"n": "Sam", "l": null}, seq = {}, links = [], seen = 0.0}
	g.party._put({e = 1, r = 0, st = "lobby", h = 0, c = Course.id, tp = true, mp = false, w = 7, pl = [n.me]}); g.party._sync(); g.party.play(); t(90)
	friend = {at = on(1, -4), ball = on(1, -1.3), how = 0.0, hand = 0.0}; t(10)
	stand(on(1, -4)); key(KEY_SPACE); var d := where().distance_to(friend.ball); fail(g.phase == "aim" and d > 1.2 and d < 1.7, "beside a friend's ball, %.1f m from it" % d); t(60); await snap("friend")
	g.party._tell(); var told: Array = n.mine.p.v; fail(absf(told[Other.BX] - g.ball.x) < .001 and absf(told[Other.BZ] - g.ball.z) < .001 and n.mine.p.t == 0, "they are told where yours is")
	friend.how = 2.0; friend.hand = 1.0; t(5); stand(on(1, -4)); key(KEY_SPACE); fail(where().distance_to(on(1.12, -1.3)) < .02, "a ball in their pocket is not in the way")
	friend = {at = on(-2, -4), ball = where(), how = 0.0, hand = 0.0}; g.roam(false); t(3); g.P.x += 80; key(KEY_F); t(60); fail(g.phase == "aim" and where().distance_to(friend.ball) > 1.2, "nor do you go back to a spot they have taken")
	print("problems: ", bad); get_tree().quit(bad)
