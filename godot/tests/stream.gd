extends Node
## Jumps into every stream with the real controls, wades along it and climbs out again on either side. godot --headless tests/stream.tscn -- [which course]
var g: Node3D
var bad := 0
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: bad += 1
func key(k: Key, down := true) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down
	Input.parse_input_event(e); Input.flush_buffered_events(); g._unhandled_input(e)
func t(n: int) -> void: for i in n: g.tick(1.0 / 60)
func stand(p: Vector2, yaw: float) -> void:
	for k: Key in [KEY_SPACE, KEY_W, KEY_SHIFT]: key(k, false)
	g.phase = "roam"; g.roam(false); g.P = Vector3(p.x, Course.tread(p.x, p.y) + 1.66, p.y); g.yaw = yaw; g._land(); g.vel = Vector2.ZERO
	g.buggy.x = p.x + 60; g.buggy.z = p.y; t(20)
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go"); g.in_hand = false; Sfx.muted = true
	for c: int in Courses.played() if not OS.get_cmdline_user_args() else [int(OS.get_cmdline_user_args()[0])]:
		if not Courses.ALL[c].has("streams"): continue
		if Course.id != c: g.phase = "menu"; await g.change_course(c); g._menu("go"); g.in_hand = false
		var tried := 0; var into := 0; var out := 0; var walked := 0; var waded := 0; var deep := 0.0; var worst := ""
		var all := 0; for q: Dictionary in Course.streams: all += q.pts.size()
		for q: Dictionary in Course.streams:
			for k in range(3, q.pts.size() - 3, 9 * ceili(all / 700.0)): # fewer places on a course with a lot of them
				var a: Vector2 = q.pts[k]
				var along: Vector2 = (q.pts[k + 1] - q.pts[k - 1]).normalized()
				for side: float in [-1, 1]:
					var off := along.orthogonal() * side
					var bank: Vector2 = a + off * (q.half[k] + 1.6)
					if not Course.wading(a.x, a.y) or Course.is_wet(bank.x, bank.y) or Course.is_out(bank.x, bank.y) or Course.d_house(bank.x, bank.y) < 1 or Course.deck(bank.x, bank.y) > -1e2: continue
					if Course.trees_near(a.x, a.y).any(func(e: Dictionary) -> bool: return Vector2(e.x, e.z).distance_to(a) < 5): continue
					tried += 1
					var to_it := atan2(-off.x, off.y)
					stand(bank, to_it); key(KEY_W); t(6); key(KEY_SPACE); key(KEY_SPACE, false)
					var n := 0
					while n < 90 and not (Course.wading(g.P.x, g.P.z) and not g.airborne): t(1); n += 1
					key(KEY_W, false); t(30)
					if Course.wading(g.P.x, g.P.z):
						into += 1
						var under: float = Course.level(g.P.x, g.P.z) - (g.P.y - 1.66)
						deep = maxf(deep, under)
						if under > 1.0 or g.P.y < Course.level(g.P.x, g.P.z) + .9: worst += " eyes too low at %s" % a
					stand(bank, to_it); key(KEY_W); n = 0 # and without a jump
					while n < 120 and not Course.wading(g.P.x, g.P.z): t(1); n += 1
					walked += int(n < 120)
					stand(a, atan2(along.x, -along.y)); var from := Vector2(g.P.x, g.P.z); key(KEY_W); t(60); waded += int(from.distance_to(Vector2(g.P.x, g.P.z)) > 1.0)
					stand(a, atan2(off.x, -off.y)); key(KEY_W); n = 0
					while n < 300 + q.half[k] * 30 and Course.is_wet(g.P.x, g.P.z): t(1); n += 1
					t(20); key(KEY_W, false); t(40) # on a steep bank the eyes come up a moment later
					if n < 300 + q.half[k] * 30 and absf(g.P.y - 1.66 - Course.tread(g.P.x, g.P.z)) < .1: out += 1
					else: worst += " stuck at %s" % a
		fail(tried > 0 and into >= tried * .9, "%s: jumped in at %d of %d places, up to %.2f m deep" % [Course.about.name, into, tried, deep])
		fail(walked == tried, "stepped in at %d" % walked)
		fail(waded >= tried * .9, "waded along at %d" % waded)
		fail(out == tried and worst == "", "climbed out at %d%s" % [out, worst.left(300)])
		if Course.seas or Course.lakes:
			var h: Dictionary = Course.holes[0]; var free := true
			for i in 4000:
				var x := randf_range(Course.X0 + 20, Course.X1 - 20); var z := randf_range(Course.Z0 + 20, Course.Z1 - 20)
				if Course.is_wet(x, z) and not Course.wading(x, z) and not g._kept_out(x, z): free = false
			fail(free, "lakes and the sea still keep you out")
	print("problems: ", bad); get_tree().quit()
