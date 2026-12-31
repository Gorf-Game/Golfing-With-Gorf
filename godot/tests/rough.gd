extends Node
## From rough, long grass, sand and desert the marker shows the distance off a fairway, but the side the grass pulls the ball to, and the words say truly how much the lie takes. godot --headless tests/rough.tscn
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

## What the words above say it takes, against the real flight on flat ground, for every shot this club has here.
func honest(lie: String) -> void:
	for k: String in g.shots_here():
		g.set_shot(k); g.aids()
		var far := []
		for l: String in [lie, "fairway"]:
			var s := Swing.new(); s.reset(); s.club = g.bat(); s.pace = g.sw.pace; s.top = s.max_back(); s.rate = 1; s.way = g.sw.way
			var b := Ball.new(); b.y = 1000; s.strike(b, 0, 0, 0, l, 0)
			while b.vy > 0 or b.y > 1000: b.fly(.01)
			far.append(Vector2(b.x, b.z).length())
		var took: float = 100 - 100 * far[0] / far[1]
		var said: String = g.hud.sub.text
		var told := said.get_slice("takes about ", 1).get_slice("%", 0).to_int() if "takes about " in said else 0
		fail(absf(told - took) < 2.6, "%s from %s loses %.0f%%: %s" % [g.bat().n, lie, took, said])
	g.set_shot(g.shots_here()[0])

## And after a real swing, half and full: what it says the lie took fits how lucky it was.
func after(lie: String) -> void:
	for back: float in [1.0, .5]:
		at(Vector2(g.ball.x, g.ball.z), 10); var usual: float = g.toll(lie, 0, back) * 100; var few: float = g.toll(lie, .5, back) * 100; var many: float = g.toll(lie, -.5, back) * 100
		var p := Vector2(g.ball.x, g.ball.z); g.phase = "swing"; g.sw.reset(); g.sw.top = g.sw.max_back() * back; g.sw.rate = 1; g._impact()
		var told: int = g.note.get_slice(" took ", 1).get_slice("%", 0).to_int()
		fail(told > few - 1 and told < many + 1, "a %d%% backswing with a wedge from %s, usually %.0f%%, %.0f to %.0f: %s" % [roundi(back * 100), lie, usual, few, many, g.note])
		g.ball.moving = false; g.ball.x = p.x; g.ball.z = p.y

func _ready() -> void:
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false)
	await get_tree().process_frame
	await lies(0, ["fairway", "rough", "deep", "sand"])
	await lies(8, ["fairway", "sand", "desert"])
	print("problems: ", bad); get_tree().quit()

func lies(course: int, all: Array) -> void:
	Course.use(course); print("     ", Course.about.name)
	g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go"); g.set_wind(Vector2.ZERO); seed(3)
	var spots := {}
	for i in 20000:
		var h: Dictionary = g.here(); var q := Course.along(h, randf_range(30, h.length * .6)); var p := Vector2(q[0], q[1]) + Vector2(randf_range(-45, 45), randf_range(-45, 45)); var s := Course.surface(p.x, p.y)
		if s in all and not spots.has(s): spots[s] = p
	fail(spots.size() == all.size(), "found " + ", ".join(spots.keys()))
	for hand in [1.0, -1.0]:
		g.sw.way = hand
		for lie: String in spots:
			for club in [0, 1, Ball.IRON_7, 10]:
				at(spots[lie], club)
				var mark := seen(g.landing()); var real := played(lie); var clean := played("fairway")
				if hand > 0 and club == 10 and lie != "fairway": after(lie); at(spots[lie], club)
				var who := "%s, %s from %s" % ["right-handed" if hand > 0 else "left-handed", g.bat().n, lie]
				var said: String = g.hud.gauge.text
				if lie != "fairway":
					fail(absf(mark.length() - clean.length()) < maxf(6, clean.length() * .04) and mark.length() > real.length() + 5, "%s: marker %.0f yd, off a fairway %.0f, really %.0f" % [who, mark.length(), clean.length(), real.length()])
					var turn := rad_to_deg(atan2(mark.x, mark.y) - atan2(real.x, real.y))
					fail(absf(turn) < 1.2 and (mark.x * hand < 0 or lie == "sand"), "it still shows the pull: %.0f yd aside, %.1f degrees from the real one" % [mark.x, turn])
					fail("clean lie" in said.to_lower(), said)
					honest(lie)
					fail(absf(g.metres(g.sw.max_back()) - g.reach().y) < .01, "the swing bar agrees")
				else:
					fail(mark.distance_to(real) < .5, "%s: marker as played, %.0f yd" % [who, mark.length()])
					fail(not "clean lie" in said.to_lower(), said)
