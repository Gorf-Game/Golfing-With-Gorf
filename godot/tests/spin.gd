extends Node
## Chooses spin with the real controls, for every club and lie, and checks what the ball does with it. godot --headless tests/spin.tscn
var g: Node3D
var bad := 0
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what); bad += int(not ok)
func t(n: int) -> void: for i in n: g.tick(1.0 / 60)
func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; g._unhandled_input(e)
func at(x: float, z: float, club: int) -> void:
	g._timers.clear(); g.hole = 0; g.new_hole(); g.lined = {}; g.phase = "aim"; g.in_hand = false; g.ball.x = x; g.ball.z = z; g.setup(); g.set_wind(Vector2.ZERO); g.set_club(club); t(3)
func choose(p: Vector2) -> void:
	key(KEY_C, true); var a: float = g.aim
	for i in 20: g.move(p.x * 12, -p.y * 12); t(1)
	key(KEY_C, false); if g.aim != a and g.club != Ball.PUTTER: fail(false, "choosing spin must not turn you")
## Hits it, straight, and says where it came down and stopped, from the ball: right of the line and along it, in yards.
func hit(power := 1.0) -> Dictionary:
	var o := Vector2(g.ball.x, g.ball.z); var f := Vector2(sin(g.aim), -cos(g.aim)); var r := Vector2(-f.y, f.x); var down := []
	var hear := func(_s: String, _v: float, p: Vector3, _d: float) -> void: down.append(Vector2(p.x, p.z))
	g.ball.bounced.connect(hear); key(KEY_SPACE, true); t(80)
	for i in 30: g.move(g.sw.max_back() * power / .0098 / 30, 0); t(1)
	t(12)
	for i in 70:
		if g.sw.done: break
		g.move(-g.sw.ref_speed() * .985 / 60 / .0098, 0); t(1)
	key(KEY_SPACE, false); var n := 0; var out: float = Vector2(g.ball.vx, g.ball.vz).normalized().dot(r)
	while g.ball.moving and n < 3000: t(1); n += 1
	g.ball.bounced.disconnect(hear)
	var e := Vector2(g.ball.x, g.ball.z) - o; var d: Vector2 = (down[0] if down else Vector2(g.ball.x, g.ball.z)) - o
	return {out = out, side = d.dot(r) * Course.YD, carry = d.dot(f) * Course.YD, run = (e - d).dot(f) * Course.YD, tilt = g.note}
func _ready() -> void:
	seed(2); g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go")
	var runs := [0.0, 0.0, 0.0]
	for c in Ball.PUTTER:
		var q: Dictionary = Ball.CLUBS[c]; var res := []
		var k := 1.0 # this test swings a little harder than full
		for p: Vector2 in [Vector2.ZERO, Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
			at(0, 0, c); choose(p); var m: Vector3 = g.landing(); var o := Vector2(m.x - g.ball.x, m.z - g.ball.z) * Course.YD; var want := Vector2(o.dot(Vector2(cos(g.aim), sin(g.aim))), o.dot(Vector2(sin(g.aim), -cos(g.aim)))); var r := hit(); r.want = want; res.append(r)
			if p == Vector2.ZERO: k = r.carry / want.y
			if absf(k - 1) > .05 or absf(r.carry / want.y / k - 1) > .06 or absf(r.side - want.x) > 7: fail(false, "%s %s lands near the ring: %s" % [q.n, p, r])
		print("%-15s normal %3.0f+%4.1f   back %3.0f+%4.1f   run %3.0f+%4.1f   left %5.1f (starts %+.3f)   right %5.1f (%+.3f)" % [q.n, res[0].carry, res[0].run, res[1].carry, res[1].run, res[2].carry, res[2].run, res[3].side, res[3].out, res[4].side, res[4].out])
		for i in 3: runs[i] += res[i].run / Ball.PUTTER
		if res[3].out < .015 or res[4].out > -.015: fail(false, "%s: starts out the other way, to bend the way you ask" % q.n)
		if maxf(absf(res[3].side), absf(res[4].side)) > 5: fail(false, "%s: and still comes down where you aim" % q.n)
	fail(runs[1] < runs[0] - 2 and runs[2] > runs[0] + 5, "on average it runs %.1f yd, %.1f with backspin and %.1f with run" % runs)
	at(5, -150, 11); choose(Vector2(0, -1)); var clean: Vector2 = g.spin(); fail(clean.y < -.9, "a wedge from the fairway can spin fully")
	for l: String in ["rough", "deep", "sand"]: fail(Swing.limits(Ball.CLUBS[11], l).y < .45, "much less from " + l)
	key(KEY_C, true); t(2); key(KEY_C, false); fail(g.pick == Vector2.ZERO, "a tap puts it back to normal")
	choose(Vector2(-1, 0)); hit(); fail(g.pick == Vector2.ZERO, "and so does playing the shot"); fail("spin to the left" in g.note, "it says so: " + g.note)
	at(5, -150, Ball.PUTTER); choose(Vector2(1, 0)); fail(g.pick == Vector2.ZERO and not g.hud.spin.visible, "no spin on a putt")
	at(5, -150, 6); key(KEY_C, true); g.pause(true); g.pause(false); fail(not g.picking, "the menu lets go of it"); key(KEY_C, false)
	# the view from above follows the club, and only takes a new picture when the place moves
	at(5, -150, 6); var was: int = g.hud.spot.pictures; t(30); fail(g.hud.spot.visible and g.hud.spot.pictures - was <= 1, "standing still takes no new pictures")
	was = g.hud.spot.pictures; var l0: Vector3 = g.landing(); g.set_club(10); t(5); fail(g.hud.spot.pictures == was + 1 and g.landing().distance_to(l0) > 20, "another club takes one, somewhere else")
	fail(g.hud.goal != Vector2.INF and "yd" in g.hud.goal_text, "the marker says " + g.hud.goal_text)
	print("problems: ", bad); get_tree().quit()
