extends Node
## Hits full straight shots from slopes with the real controls: ball above and below the feet, uphill and downhill, right and left-handed. godot --headless tests/lie.tscn
var g: Node3D
var bad := 0
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what); bad += int(not ok)
func t(n: int) -> void: for i in n: g.tick(1.0 / 60)
func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; g._unhandled_input(e)

## Stands the player at a ball there, lined up that way.
func at(p: Vector2, aim: float, club: int) -> void:
	g._timers.clear(); g.hole = 0; g.new_hole(); g.lined = {}; g.phase = "aim"; g.in_hand = false; g.ball.x = p.x; g.ball.z = p.y
	g.setup(); g.set_wind(Vector2.ZERO); g.set_club(club); g.aim = aim; g.aids(); t(3)

## Where it comes down: right of the line and along it, in yards, and how steeply it left.
func hit() -> Vector3:
	var o := Vector2(g.ball.x, g.ball.z); var f := Vector2(sin(g.aim), -cos(g.aim)); var down := []
	var hear := func(_s: String, _v: float, p: Vector3, _d: float) -> void: down.append(Vector2(p.x, p.z))
	g.ball.bounced.connect(hear); key(KEY_SPACE, true); t(80)
	for i in 30: g.move(g.sw.way * g.sw.max_back() / .0098 / 30, 0); t(1)
	t(12)
	for i in 70:
		if g.sw.done: break
		g.move(-g.sw.way * g.sw.ref_speed() * .985 / 60 / .0098, 0); t(1)
	key(KEY_SPACE, false)
	var up := rad_to_deg(atan2(g.ball.vy, Vector2(g.ball.vx, g.ball.vz).length()))
	for i in 2000:
		if not g.ball.moving or down: break
		t(1)
	g.ball.bounced.disconnect(hear)
	var d: Vector2 = (down[0] if down else Vector2(g.ball.x, g.ball.z)) - o
	return Vector3(d.dot(Vector2(-f.y, f.x)), d.dot(f), up) * Vector3(Course.YD, Course.YD, 1)

func _ready() -> void:
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false)
	await get_tree().process_frame
	g.quick_start() if g.has_method("quick_start") else null
	# an even slope on a fairway with nothing in the way, and which way is up it
	var spot := Vector2.INF; var up := 0.0
	for h: Dictionary in Course.holes:
		for i in range(20, 60):
			var q := Course.along(h, h.length * i / 70.0); var p := Vector2(q[0], q[1]); var s := Course.slope(p.x, p.y)
			if spot != Vector2.INF or Course.surface(p.x, p.y) != "fairway" or absf(rad_to_deg(atan(s.length())) - 6) > .8: continue
			var clear := true
			for k in 16:
				var e := p + Vector2.from_angle(k * TAU / 16) * 60
				clear = clear and not Course.is_out(e.x, e.y) and Course.slope(p.x + (e.x - p.x) * .02, p.y + (e.y - p.y) * .02).distance_to(s) < .04
			for k in range(-22, 23): # no tree in the way on either side of the slope
				var e := p + Vector2(-s.y, s.x).normalized() * k * 8
				clear = clear and Course.trees_near(e.x, e.y).all(func(w: Dictionary) -> bool: return Vector2(w.x, w.z).distance_to(e) > 11)
			if clear: spot = p; up = atan2(s.x, -s.y)
	print("     on a slope of %.1f degrees" % rad_to_deg(atan(Course.slope(spot.x, spot.y).length())))
	for hand in [1.0, -1.0]:
		var who := "right-handed" if hand > 0 else "left-handed"
		g.sw.way = hand
		var turned := {}
		for club in [0, Ball.IRON_7, 10]:
			for above in [true, false]:
				at(spot, up - PI / 2 * hand * (1 if above else -1), club)
				var lie: Vector2 = g.lie_slope()
				fail((lie.y * hand > 0) == above, "%s, %s, ball %s the feet (%.1f degrees)" % [who, g.bat().n, "above" if above else "below", lie.y])
				g.tick(1 / 60.0)
				var said: String = g.hud.lie.lines()[0]
				fail(g.hud.lie.visible and said == "Ball %s your feet" % ("above" if above else "below"), "it says so, and not where the ball will go: " + said)
				var mark: Vector3 = g.landing()
				var o := Vector3(g.ball.x, 0, g.ball.z)
				var misses: Array = g.risks().map(func(p: Vector3) -> float: return (p - o).dot(Vector3(cos(g.aim), 0, sin(g.aim))) * Course.YD)
				var h := hit()
				fail(signf(h.x) == (-hand if above else hand) and absf(h.x) > 3, "it comes out %.0f yd to the %s" % [absf(h.x), "right" if h.x > 0 else "left"])
				var f := Vector3(sin(g.aim), 0, -cos(g.aim))
				turned[club] = rad_to_deg(atan2(absf(h.x), h.y))
				var aside: float = (mark - o).dot(Vector3(-f.z, 0, f.x)) * Course.YD
				var far: float = (mark - o).dot(f) * Course.YD
				fail(absf(aside) < 1, "but the marker stays on the line (%.1f yd off it)" % aside)
				fail(absf(far - h.y) < maxf(8, h.y * .06), "at the right distance (%.0f yd, it went %.0f)" % [far, h.y])
				if club == 0: fail(misses.size() == 2 and absf(misses[0] + misses[1]) < 6, "and the outline of the small misses is round the line, give or take the hills it lands on (%s)" % [misses])
		fail(turned[10] > turned[Ball.IRON_7] and turned[Ball.IRON_7] > turned[0], "more with a wedge than with a wood (%.1f, %.1f, %.1f degrees)" % [turned[10], turned[Ball.IRON_7], turned[0]])
	g.sw.way = 1.0
	at(spot, up, Ball.IRON_7); var a := hit(); at(spot, up + PI, Ball.IRON_7); var b := hit()
	fail(a.z > b.z + 6, "uphill it leaves at %.0f degrees, downhill at %.0f" % [a.z, b.z])
	fail(absf(a.x) < 4 and absf(b.x) < 4, "and straight")
	print("problems: ", bad); get_tree().quit()
