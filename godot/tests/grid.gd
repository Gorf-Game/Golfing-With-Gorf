extends Node
## The net over a green: it lies still from the moment you putt until the next one is laid, and that only happens once the old one has faded.
var bad := 0
var g: Node3D
func check(ok: bool, what: String) -> void:
	if not ok: bad += 1; print("FAIL hole %d: %s" % [g.hole + 1, what])
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.scores.clear(); g._menu("go")
	for i in [1, 4, 8]:
		g.hole = i; g.new_hole(); g.phase = "aim"; g.in_hand = false; g.lined = {}
		var p: Vector2 = Course.holes[i].pin + Vector2.from_angle(i) * 7
		g.ball.x = p.x; g.ball.z = p.y; g.setup(); g.set_club(Ball.PUTTER)
		for k in 180: g.tick(1.0 / 60)
		check(g.contour > .9, "shown when lined up")
		var was: Array = g.world._net.duplicate()
		var way := (Course.holes[i].pin - p as Vector2).normalized().rotated(.5)
		check(absf((was[1] as Vector2).dot((Course.holes[i].pin - p).normalized())) > .999, "along the putt")
		g.shots.append({club = Ball.PUTTER}); g.from = p; g.ball.vx = way.x * 2.0; g.ball.vz = way.y * 2.5; g.ball.rolling = true; g.ball.moving = true; g.phase = "wait"
		var turned := 0
		for k in 1600:
			var before: float = g.contour
			g.tick(1.0 / 60)
			if g.world._net != was:
				turned += 1; was = g.world._net.duplicate()
				check(before < .05, "turned while seen: %.2f" % before)
			if not g.ball.moving and g.phase != "aim" and k < 1400: g._timers.clear(); g.phase = "aim"; g.setup(); g.set_club(Ball.PUTTER)
		check(turned == 1, "laid again once, not %d times" % turned)
		check(g.contour > .9, "shown for the next putt")
	print("problems ", bad); get_tree().quit()
