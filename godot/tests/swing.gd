extends Node
const OLD := [0, 2, 4, 6, 8, 10, 13] ## where the browser version's seven clubs are in the bag now
## Plays the same mouse movements as the browser version and checks the swing reads them the same way: the same speed, as Swing.eased counts it here. (Its line is recorded at a slightly later moment there, so that is only shown.) The ball lands and rolls differently now, by design. godot --headless tests/swing.tscn -- swing.json
func _ready() -> void:
	var g: Node3D = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false)
	g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go"); g.sw.pace = 1; g.sw.learns = false
	var skipped := 0
	var worst := 0.0
	var off: Array[float] = []
	for s: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0])):
		if not Course.surface(s.x, s.z) in ["fairway", "green"]: skipped += 1; continue # rough and sand play differently now
		g._timers.clear(); g.lined = {}; g.strokes = 1; g.set_wind(Vector2.ZERO); g.ball.x = s.x; g.ball.z = s.z; g.setup(); g.set_club(OLD[int(s.c)]); g.aim = s.aim; g.acc = 0.0; g.press()
		for i in 80: g.tick(1.0 / 60)
		for m: Array in s.m:
			var k := .0036 / Swing.PUTT if g.sw.club.putt else 1.0 # putts need a longer stroke here than in the browser
			g.move(m[0] * k, m[1] * (.00035 / .00024 if k > 1 else 1.0)); g.tick(1.0 / 60)
		var n := 0
		while g.ball.moving and n < 3600: g.tick(1.0 / 60); n += 1
		var d := Vector2(g.ball.x - s.end[0], g.ball.z - s.end[1]).length()
		off.append(d)
		var want := minf(s.rate, Swing.HARD) if g.sw.club.putt else minf(Swing.eased(s.rate), Swing.MOST) # a putt still stops at 120%
		worst = maxf(worst, absf(g.sw.rate - want))
		if absf(g.sw.rate - want) > .01: print("  %s from (%d, %d): %.1f m apart, speed %.2f vs %.2f, off line %.3f vs %.3f" % [Ball.CLUBS[OLD[int(s.c)]].n, s.x, s.z, d, g.sw.rate, s.rate, g.sw.off, s.off])
	off.sort()
	print("skipped from rough and sand: ", skipped)
	print("swings: %d, worst difference in speed %.4f, problems: %d" % [off.size(), worst, int(worst > .01)])
	get_tree().quit()
