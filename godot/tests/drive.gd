extends Node
## Drives the buggy along every path, then at things it must not go through, and checks hazards cost what they say. godot --headless tests/drive.tscn -- [which course]
var g: Node3D
var bad := 0
func fail(ok: bool, what: String) -> void:
	if not ok: bad += 1; print("FAIL ", what)
func step(b: Buggy, th: float, st: float) -> void: b.drive(1.0 / 60, th, st, false); b.pose(1.0 / 60, true)
func _ready() -> void:
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go")
	var on := int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args() else 0
	if Course.id != on: g.phase = "menu"; await g.change_course(on); g._menu("go")
	var b: Buggy = g.buggy; var all := 0.0; var secs := 0.0
	for i in 18 if not Course.drawn else 0: # where the paths are those of a real place, they do not go from hole to hole
		var p := Course.paths[i]
		b.x = p[0].x; b.z = p[0].y; b.yaw = atan2(p[3].x - p[0].x, -(p[3].y - p[0].y)); b.halt(); b.snap = true; b.pose(0, false)
		var k := 1; var time := 0.0; var n := 0
		while k < p.size() and time < 150:
			while k < p.size() and p[k].distance_to(Vector2(b.x, b.z)) < 6: k += 1
			if k >= p.size(): break
			var turn := Buggy.turned(atan2(p[k].x - b.x, -(p[k].y - b.z)) - b.yaw)
			step(b, 1.0 if b.v < (6.0 if absf(turn) > .3 else 14.0) else -.2, clampf(turn * 2.5, -1, 1)); time += 1.0 / 60; n += 1
			fail(not Course.is_wet(b.x, b.z) and Course.d_green(b.x, b.z) > 0 and not Course.is_out(b.x, b.z) and absf(b.y - Course.ground(b.x, b.z)) < 7, "path %d keeps to dry land, at %s green %.1f height %.1f lake %.1f" % [i + 1, Vector2(b.x, b.z), Course.d_green(b.x, b.z), b.y - Course.ground(b.x, b.z), Course.d_lake(b.x, b.z)])
			if bad > 8: break
		fail(k >= p.size(), "path %d can be driven to the end, stuck near %s" % [i + 1, Vector2(b.x, b.z)])
		var next: Dictionary = Course.holes[(i + 1) % 18]
		fail(Course.hyp(b.x - next.tx, b.z - next.tz) < 22, "path %d ends by the next tee" % (i + 1))
		secs += time
	print("drove all paths in ", roundi(secs), " s")
	var run: Dictionary = Course.holes[0]; var l: Array = Course.lakes[3] if Course.lakes.size() > 3 else []; var at_house := Vector2(Course.house[0], Course.house[1])
	if Course.ponds: l = [Course.ponds[-1][0].x, Course.ponds[-1][0].y]
	var shore := [] # from the last green to the nearest water, where there is a sea to drive into
	if Course.seas and Course.relief:
		var last: Dictionary = Course.holes[17]
		for k in 2400 * 18: # or from another green, where the last lies far inland
			last = Course.holes[17 - k / 2400]
			var p := Vector2(last.gx, last.gz) + Vector2.from_angle(k % 24 * TAU / 24) * (20 + k % 2400 / 24 * 4)
			if Course.d_sea(p.x, p.y) < -3: shore = [p.x, p.y]; break
		var to := Vector2(shore[0] - last.gx, shore[1] - last.gz).normalized()
		shore = [last.gx + to.x * (last.r + 6), last.gz + to.y * (last.r + 6), atan2(to.x, -to.y)]
	if not shore and not l and Course.streams and not Course.lakes: # the broadest stream will do
		var pool: Dictionary = Course.streams[-1]; var mid: Vector2 = pool.pts[pool.pts.size() / 2]; shore = [mid.x, mid.y - pool.half[pool.pts.size() / 2] - 12, PI]
	for q: Array in [["green", run.gx - run.ex * 35, run.gz - run.ez * 35, atan2(run.ex, -run.ez)], ["lake", shore[0], shore[1], shore[2]] if shore else ["lake", l[0] - 70 if l else Course.X1 - 180, l[1] if l else 600.0, PI / 2], ["clubhouse", at_house.x, at_house.y - 27, PI], ["edge", 0, maxf(-540, Course.Z0 + 30), 0.0] if not Course.is_wet(0, maxf(-540, Course.Z0 + 30)) else ["edge", 0, Course.Z1 - 30, PI]] if on else [["green", 45, -300, 0.0], ["lake", 20, -205, PI / 2], ["clubhouse", -22, 45, PI], ["edge", 0, -540, 0.0]]: # straight at it for ten seconds
		b.x = q[1]; b.z = q[2]; b.yaw = q[3]; b.halt(); b.snap = true; b.pose(0, false)
		for i in 600: step(b, 1, 0)
		fail(Course.d_green(b.x, b.z) > 0 and not Course.is_wet(b.x, b.z) and Course.d_house(b.x, b.z) > 0 and not Course.is_out(b.x, b.z), "stopped by the " + q[0])
	if Course.trees.size() > 400:
		var tree: Dictionary = Course.trees[400]; b.x = tree.x - 12; b.z = tree.z; b.yaw = PI / 2; b.halt(); b.snap = true
		for i in 300: step(b, 1, 0); fail(Course.hyp(b.x - tree.x, b.z - tree.z) > .4, "stopped by a tree")
	for i in 18: # parked near every tee and green, somewhere allowed
		for at: Vector2 in [Vector2(Course.holes[i].tx, Course.holes[i].tz), Vector2(Course.holes[i].gx, Course.holes[i].gz)]:
			b.x = 9999; b.park(at.x, at.y, 0); fail(b.x < 9000 and Course.d_green(b.x, b.z) > 0 and not Course.is_wet(b.x, b.z), "parks by hole %d" % (i + 1))
	# in, along, out, through the real controls
	g.roam(false); b.park(g.P.x, g.P.z, 0); g.P.x = b.x - 1.5; g.P.z = b.z; g.ride(); fail(g.phase == "drive", "gets in"); b.v = 12
	g.ride(); fail(g.phase == "roam" and b.loose and b.v > 11, "jumps out at speed, and it rolls on")
	for i in 120: g.tick(1.0 / 60)
	g.tick(1.0 / 60)
	fail(not b.loose and b.v == 0, "it stops by itself")
	if on: print("problems: ", bad); get_tree().quit(); return
	# the same full swing from each lie, forty times
	for c: int in [0, 6, 11]:
		var line: String = Ball.CLUBS[c].n + ": "
		for lie: String in ["fairway", "rough", "deep", "sand"]:
			var ds := []; var side := []
			for n in 40:
				var s: Swing = g.sw; s.reset(); s.club = Ball.CLUBS[c]; s.top = s.max_back(); s.rate = 1.0; s.off = 0
				var ball := Ball.new(); ball.y = 0; s.strike(ball, 0, 0, 0, lie, (n + .5) / 40 - .5)
				while ball.vy > 0 or ball.y > 0: ball.fly(1.0 / 120)
				ds.append(Course.hyp(ball.x, ball.z) * Course.YD); side.append(ball.x * Course.YD)
			line += "%s %d to %d yd, %d left to %d right.  " % [lie, ds.min(), ds.max(), -side.min(), side.max()]
		print(line)
	print("problems: ", bad); get_tree().quit()
