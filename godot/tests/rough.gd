extends Node
## From rough and long grass the marker shows the distance off a fairway, but the side the grass pulls the ball to. Sand and desert are still allowed for. godot --headless tests/rough.tscn
var g: Node3D
var bad := 0
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what); bad += int(not ok)

func at(p: Vector2, club: int) -> void:
	g._timers.clear(); g.lined = {}; g.strokes = 1; g.phase = "aim"; g.in_hand = false; g.ball.x = p.x; g.ball.z = p.y
	g.setup(); g.set_wind(Vector2.ZERO); g.set_club(club); g.tick(1.0 / 60)

## A point from the ball: right of the line and along it, in yards.
func seen(p: Vector3) -> Vector2:
	var d := Vector2(p.x - g.ball.x, p.z - g.ball.z) * Course.YD
	return Vector2(d.dot(Vector2(cos(g.aim), sin(g.aim))), d.dot(Vector2(sin(g.aim), -cos(g.aim))))

## The same shot played for real from that lie: straight, at the right speed, with average luck and no side slope.
func played(lie: String) -> Vector2:
	var s := Swing.new(); s.reset(); s.club = g.bat(); s.pace = g.sw.pace; s.top = s.max_back(); s.rate = 1; s.way = g.sw.way; s.spin = g.spin()
	var b := Ball.new(); b.x = g.ball.x; b.y = Course.ground(b.x, g.ball.z) + Ball.RADIUS; b.z = g.ball.z
	s.strike(b, g.aim, g.lie_slope().x, 0, lie, 0)
	for i in 1500:
		b.fly(.01)
		if b.vy < 0 and b.y <= Course.top(b.x, b.z) or i > 20 and b.y < Course.ground(b.x, b.z): break
	return seen(Vector3(b.x, 0, b.z))

func _ready() -> void:
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false)
	await get_tree().process_frame
	g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go"); seed(3)
	var spots := {}
	for i in 20000:
		var h: Dictionary = g.here(); var q := Course.along(h, randf_range(30, h.length * .6)); var p := Vector2(q[0], q[1]) + Vector2(randf_range(-45, 45), randf_range(-45, 45)); var s := Course.surface(p.x, p.y)
		if s in ["fairway", "rough", "deep", "sand"] and not spots.has(s): spots[s] = p
	fail(spots.has("rough") and spots.has("deep"), "found " + ", ".join(spots.keys()))
	for hand in [1.0, -1.0]:
		g.sw.way = hand
		for lie: String in spots:
			for club in [0, 1, Ball.IRON_7, 10]:
				at(spots[lie], club)
				var mark := seen(g.landing()); var real := played(lie); var clean := played("fairway")
				var who := "%s, %s from %s" % ["right-handed" if hand > 0 else "left-handed", g.bat().n, lie]
				var said: String = g.hud.gauge.text
				if lie in ["rough", "deep"]:
					fail(absf(mark.length() - clean.length()) < maxf(6, clean.length() * .04) and mark.length() > real.length() + 5, "%s: marker %.0f yd, off a fairway %.0f, really %.0f" % [who, mark.length(), clean.length(), real.length()])
					var turn := rad_to_deg(atan2(mark.x, mark.y) - atan2(real.x, real.y))
					fail(absf(turn) < 1.2 and mark.x * hand < 0, "it still shows the pull: %.0f yd aside, %.1f degrees from the real one" % [mark.x, turn])
					fail("clean lie" in said.to_lower(), said)
					fail("takes about" in g.hud.sub.text, g.hud.sub.text)
					fail(absf(g.metres(g.sw.max_back()) - g.reach().y) < .01, "the swing bar agrees")
				else:
					fail(mark.distance_to(real) < .5, "%s: marker as played, %.0f yd" % [who, mark.length()])
					fail(not "clean lie" in said.to_lower(), said)
	print("problems: ", bad); get_tree().quit()
