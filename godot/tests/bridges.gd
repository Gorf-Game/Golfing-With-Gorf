extends Node
## Every bridge on every course holds you, the buggy and the ball, from one bank to the other and over its whole width.
## godot --headless tests/bridges.tscn
var bad := 0
func check(ok: bool, what: String) -> void:
	if not ok: bad += 1; print("FAIL course %d: %s" % [Course.id, what])
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var g: Node3D = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false)
	for c in Courses.ALL.size():
		Course.use(c)
		if not Course.links: continue
		if Course.id != g.world.get_meta("of", 0): g.phase = "menu"; await g.change_course(c)
		g.scores.clear(); g._menu("go")
		print("course ", c, ": ", Course.links.size(), " bridges")
		for q in Course.links:
			var n: Vector2 = q.dir.orthogonal()
			for side: float in [-.95, -.5, 0, .5, .95]: # no holes and no steps
				var last := INF
				for i in range(-20, int(q.long * 5) + 21):
					var p: Vector2 = q.a + q.dir * i * .2 + n * side * q.wide
					var h := Course.ground(p.x, p.y)
					if i >= 0 and i * .2 <= q.long:
						check(absf(h - lerpf(q.ya, q.yb, i * .2 / q.long) - q.top) < .02 or h > lerpf(q.ya, q.yb, i * .2 / q.long), "low deck at %.1f, %.2f" % [i * .2, side])
						check(not Course.is_wet(p.x, p.y), "wet deck")
					if absf(side) < .6: check(absf(h - last) < .16 or last == INF, "step of %.2f at %.1f of %.1f, %.2f" % [h - last, i * .2, q.long, side])
					last = h
			for back in 2: # on foot and in the buggy, there and back, pushing at a wall all the way
				var a: Vector2 = q.a - q.dir * 3.0 if not back else q.b + q.dir * 3.0
				var d: Vector2 = q.dir if not back else -q.dir
				for drive in 2:
					if drive and not q.stone: continue # it may not go on a green
					for push: float in [0, .25]:
						var way := d.rotated(push); var far := 0.0; var low := INF; var p := a
						g.P = Vector3(a.x, 0, a.y); g.vel = Vector2.ZERO; g.airborne = false; g.phase = "roam"
						g.buggy.x = a.x if drive else 9e3; g.buggy.z = a.y if drive else 9e3; g.buggy.v = 0.0; g.buggy.yaw = atan2(way.x, -way.y); g.buggy.mv = g.buggy.yaw; g.buggy.snap = true
						for k in 900:
							if drive:
								g.buggy.yaw = atan2(way.x, -way.y); g.buggy.drive(1.0 / 60, 1.0, 0.0, false); g.buggy.pose(1.0 / 60, true); p = Vector2(g.buggy.x, g.buggy.z)
							else:
								g.vel = way * 5; g._stride(1.0 / 60, g.yaw); p = Vector2(g.P.x, g.P.z)
							far = (p - a).dot(d)
							if far > 3 and far < q.long + 3: low = minf(low, (g.buggy.y if drive else Course.ground(p.x, p.y)) - lerpf(q.ya, q.yb, (p - q.a).dot(q.dir) / q.long))
							if far > q.long + 4: break
						check(far > q.long + 4, "%s stops after %.1f of %.1f, push %.2f" % ["buggy" if drive else "walker", far, q.long + 6, push])
						check(low > -.12, "%s sinks %.2f" % ["buggy" if drive else "walker", low])
			for at: float in [.3, .5, .7]: # balls: dropped on it, and rolled at the wall
				for push: float in [0, 1.5]:
					var b: Ball = Ball.new(); var ended := []
					for s: String in ["splashed", "stopped", "went_out", "holed"]: b.connect(s, func() -> void: ended.append(s))
					var p: Vector2 = q.a.lerp(q.b, at) + n * .4
					b.x = p.x; b.z = p.y; b.y = Course.ground(p.x, p.y) + ((.5 if q.stone else .03) if push else 6.0); b.vx = n.x * push * (2 if q.stone else .5); b.vz = n.y * push * (2 if q.stone else .5); b.moving = true
					for k in 240 * 30: if b.moving: b.step(1.0 / 240)
					check(ended != ["splashed"], "ball in the water from %.1f, push %.1f" % [at, push])
	print("problems ", bad); get_tree().quit()
