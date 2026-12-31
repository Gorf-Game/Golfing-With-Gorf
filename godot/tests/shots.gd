extends Node
## Every kind of shot with every club that can play it: how high, how far and how much it runs, and that the marker, the key and the lies agree. godot --headless tests/shots.tscn
class Flat extends Ball: ## a ball on an endless flat field
	var on := "green"
	func _ground(_x: float, _z: float) -> float: return 0.0
	func _surface(_x: float, _z: float) -> String: return on
	func _slope(_x: float, _z: float) -> Vector2: return Vector2.ZERO
var bad := 0
func fail(ok: bool, what: String) -> void:
	if not ok: bad += 1
	print("ok   " if ok else "FAIL ", what)

## A clean, full swing. Returns the height, the carry and the run, in yards but for the height.
func hit(c: Dictionary, lie: String, on := "green", back := 1.0, mess := 0.0) -> Vector3:
	var w := Swing.new(); w.club = c; w.top = w.max_back() * back; w.rate = 1
	var b := Flat.new(); b.on = on; b.y = .03; w.strike(b, 0, 0, 0, lie, mess)
	var high := 0.0; var down := []
	b.bounced.connect(func(_s: String, _v: float, p: Vector3, _d: float) -> void: down.append(-p.z))
	while b.moving and b.time < 44: b.step(1.0 / 240); high = maxf(high, b.y)
	var carry: float = down[0] if down else 0.0
	return Vector3(high, carry * Course.YD, (-b.z - carry) * Course.YD)

func _ready() -> void:
	Course.pin = Vector2(900, 900)
	for i in Ball.PUTTER:
		var plain := hit(Ball.CLUBS[i], "fairway"); var lie := "fairway"
		for k: String in Ball.shots(i, "fairway").slice(1) + Ball.shots(i, "sand").filter(func(s: String) -> bool: return s == "splash"):
			lie = "sand" if k == "splash" else "fairway"
			var c := Ball.shaped(i, k); var q := hit(c, lie)
			print("%-32s %4.0f m high, carries %3.0f yd, runs %4.1f   (normally %.0f m, %.0f yd, %.1f)" % [c.n, q.x, q.y, q.z, plain.x, plain.y, plain.z])
			match k:
				"flop":
					var same := hit(Ball.CLUBS[i], "fairway", "green", pow(q.y / plain.y, 1.28)) # a normal shot of the same length
					if q.x < same.x * 1.5 or q.z > same.z - .5: fail(false, "a flop should go higher (%.1f m) and stop sooner (%.1f yd)" % [same.x, same.z])
				"punch": if q.x > plain.x * .62 or q.y < plain.y * .7: fail(false, "a punch should stay low and still go")
				"bump": if q.z < q.y * .35 or q.x > 5: fail(false, "a bump and run should run")
				"splash":
					var worst := hit(c, "sand", "green", 1.0, -.5); var best := hit(c, "sand", "green", 1.0, .5); var w0 := hit(Ball.CLUBS[i], "sand", "green", 1.0, -.5); var b0 := hit(Ball.CLUBS[i], "sand", "green", 1.0, .5)
					if (best.y - worst.y) / q.y > (b0.y - w0.y) / hit(Ball.CLUBS[i], "sand").y * .7: fail(false, "a splash should be surer out of sand")
					if q.y < 20 or q.z > 9: fail(false, "a splash should pop out and soon stop")
	fail(true, "heights, carries and runs looked at")
	var g: Node3D = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go"); g.set_wind(Vector2.ZERO)
	# the marker is where a perfect one comes down, for each kind, on the real course
	var spots := {}; seed(2)
	while spots.size() < 3:
		var h: Dictionary = g.here(); var q := Course.along(h, randf_range(30, h.length)); var p := Vector2(q[0], q[1]) + Vector2(randf_range(-30, 30), randf_range(-30, 30)); var s := Course.surface(p.x, p.y)
		if s in ["fairway", "rough", "sand"] and not spots.has(s): spots[s] = p
	var off := 0.0
	for lie: String in spots:
		g.lined = {}; g.strokes = 1; g.in_hand = false; g.ball.x = spots[lie].x; g.ball.z = spots[lie].y; g.setup()
		for i in Ball.CLUBS.size():
			g.set_club(i)
			for k: String in g.shots_here():
				g.set_shot(k)
				if g.sw.club != Ball.shaped(i, k): fail(false, "the club in hand is not a %s" % k)
				if Ball.CLUBS[i].putt: continue
				var say: Vector3 = g.landing(); var far: float = Vector2(say.x - g.ball.x, say.z - g.ball.z).length() * Course.YD
				if OS.get_cmdline_user_args(): print(lie, " ", g.bat().n, " ", far, " ", g.lie_slope())
				var flat := hit(Ball.shaped(i, k), "fairway"); # what the lie takes is not in the marker
				if k in ["flop", "splash"] or k == "normal" and lie != "sand": off = maxf(off, absf(far - flat.y) / maxf(flat.y, 30))
	fail(off < .45, "the marker follows the shot you choose (hills change the high ones by up to %d%%)" % roundi(off * 100))
	# the key
	g.ball.x = spots.fairway.x; g.ball.z = spots.fairway.y; g.lined = {}; g.setup(); g.set_club(10); g.set_shot("normal"); var got := []
	var was: float = g.aim
	var x := func(down: bool) -> void: var e := InputEventKey.new(); e.physical_keycode = KEY_X; e.keycode = KEY_X; e.pressed = down; g._unhandled_input(e)
	for way: Vector2 in [Vector2(60, 5), Vector2(-8, -70), Vector2(-70, 10), Vector2(3, 4), Vector2(0, -40)]:
		x.call(true); fail(g.hud.wheel.visible, "X opens the wheel"); g.move(way.x, way.y); g.set_club(0); x.call(false); got.append(g.shot_now())
	fail(got == ["flop", "normal", "bump", "bump", "normal"] and g.aim == was and g.club == 10, "the wheel picks the shot you push towards, a small nudge changes nothing: %s" % [got])
	x.call(true); g.move(80, 0); var tap := InputEventMouseButton.new(); tap.button_index = MOUSE_BUTTON_LEFT; tap.pressed = true; g._unhandled_input(tap)
	fail(g.shot_now() == "flop" and g.phase == "aim" and not g.hud.wheel.visible, "a click picks too, and does not swing"); x.call(false)
	g.set_club(0); x.call(true); fail(not g.hud.wheel.visible, "no wheel for a driver"); x.call(false); g.set_club(10)
	g.set_shot("bump"); g.set_club(0); fail(g.shot_now() == "deck", "a driver plays no bump and run"); g.set_club(8); fail(g.shot_now() == "bump", "but a 9 iron has it again")
	g.tick(1.0 / 60); fail(g.hud._shot_b.bump.visible and not g.hud._shot_b.flop.visible and g.hud._shots.modulate.a == 1, "the names on screen")
	g.press(); for i in 80: g.tick(1.0 / 60)
	for i in 30: g.move(12, 0); g.tick(1.0 / 60)
	var n := 0
	while not g.sw.done and n < 200: g.move(-32, 0); g.tick(1.0 / 60); n += 1
	fail(g.shots[-1].n == "9 iron, bump and run" and g.shot == "normal", "the card says %s, and the next shot starts from normal" % g.shots[-1].n)
	# the putter from off the green
	fail(Ball.shots(Ball.PUTTER, "fairway") == ["texas"] and Ball.shots(Ball.PUTTER, "green") == ["normal"], "the putter is a Texas wedge off the green only")
	var t := Ball.shaped(Ball.PUTTER, "texas"); var full := hit(t, "fairway", "fairway").z; var half := hit(t, "fairway", "fairway", .5).z
	fail(absf(full - t.d * Course.YD) < 2 and full > 25 and half > 6, "it rolls %.0f yd along the fairway, %.0f with half a stroke" % [full, half])
	print("problems: ", bad); get_tree().quit()
