extends Node
## Hits a full, straight shot with every club and checks the bag is evenly spaced. godot --headless tests/clubs.tscn
func _ready() -> void:
	var g: Node3D = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go"); g.sw.pace = 1
	var bad := 0; var last := 1e9; var low := 0.0; var land := 0.0
	for c in Ball.PUTTER:
		g._timers.clear(); g.lined = {}; g.strokes = 1; g.set_wind(Vector2.ZERO); g.ball.x = 0; g.ball.z = 0; g.setup(); g.set_club(c); g.press()
		for i in 80: g.tick(1.0 / 60)
		for i in 40: g.move(12, 0); g.tick(1.0 / 60)
		while not g.sw.done: g.move(-32.6, 0); g.tick(1.0 / 60)
		var y0: float = g.ball.y; var top := 0.0; var fall := 0.0
		while g.ball.moving and not g.ball.rolling and not (g.ball.vy < 0 and g.ball.y < y0): # carry to the height it was hit from
			g.tick(1.0 / 240); top = maxf(top, g.ball.y - y0); fall = rad_to_deg(atan2(-g.ball.vy, Vector2(g.ball.vx, g.ball.vz).length()))
		if fall < 20: print("   down at ", g.ball.pos(), " from height ", y0, " ground ", Course.ground(g.ball.x, g.ball.z), " ", Course.surface(g.ball.x, g.ball.z), " rolling ", g.ball.rolling, " aim ", g.aim)
		var yd := Vector2(g.ball.x, g.ball.z).length() * Course.YD; var want: float = Ball.CLUBS[c].y
		var ok := absf(yd / want - 1) < .06 and yd < last and fall > land and me_ok(g, c)
		if not ok: bad += 1
		print("%s %-15s speed %.2f carry %.0f yd (listed %.0f), peak %.0f m, comes down at %.0f°" % ["ok  " if ok else "FAIL", Ball.CLUBS[c].n, g.sw.rate, yd, want, top, fall]); last = yd; land = fall
	# the suggested club from every distance
	var line := ""
	for lie: Vector2 in [Vector2(0, 0)]:
		for d in range(20, 340, 20):
			g.phase = "aim"; g.strokes = 1; g.in_hand = false; g.ball.z = Course.pin.y + d / Course.YD; g.ball.x = Course.fair_x(g.ball.z); line += "%d yd %s %s, " % [roundi(g.ball.to_pin() * Course.YD), Course.surface(g.ball.x, g.ball.z), Ball.CLUBS[g.auto_club()].n]
	print(line); print("problems: ", bad); get_tree().quit()
func me_ok(g: Node3D, c: int) -> bool:
	for k in g.me.heads.size():
		if g.me.heads[k].visible != (k == c): return false
	return true
