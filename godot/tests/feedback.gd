extends Node
## Checks that the swing panel names what the ball really does. godot --headless tests/feedback.tscn
func _ready() -> void:
	var g: Node3D = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go"); g.sw.pace = 1
	var f: Feedback = g.hud.feedback; var bad := 0; var seen := {}
	if f.visible: bad += 1; print("FAIL shown before a swing")
	for spot: Vector2 in [Vector2(0, 0), Vector2(5, -150), Vector2(-6, -100), Vector2(45, -322)]:
		for c: int in ([Ball.PUTTER] if spot.x == 45 else [0, 6]):
			for dy: float in [-6, -1.5, 0, 1.5, 6]:
				for dx: float in [-18, -32, -60]:
					g._timers.clear(); g.lined = {}; g.strokes = 1; g.set_wind(Vector2.ZERO); g.ball.x = spot.x; g.ball.z = spot.y; g.setup(); g.set_club(c); g.press()
					for i in 80: g.tick(1.0 / 60)
					for i in 30: g.move(12 if c < Ball.PUTTER else 5, 0); g.tick(1.0 / 60)
					var n := 0
					while not g.sw.done and n < 200: g.move(dx, dy); g.tick(1.0 / 60); n += 1
					if not g.sw.done: print("no strike"); bad += 1; continue
					var aim := Vector2(sin(g.aim), -cos(g.aim)); var right := Vector2(-aim.y, aim.x); var v := Vector2(g.ball.vx, g.ball.vz); var side := v.normalized().dot(right)
					var o := Vector2(g.ball.x, g.ball.z)
					while g.ball.moving and not g.ball.rolling and g.ball.time < 2.0: g.tick(1.0 / 60)
					var turn := rad_to_deg(v.angle_to(Vector2(g.ball.vx, g.ball.vz))) # right is positive
					seen[f.title] = seen.get(f.title, 0) + 1
					var ok := absf(f.speed - g.sw.rate) < 1e-9 and f.struck and f.visible and f.trace.size() > 2
					if c == Ball.PUTTER: ok = ok and (f.title == "On line") == (absf(rad_to_deg(asin(side))) < .5) and (f.title == "On line" or (side > 0) == (f.title == "Pushed right"))
					elif f.title in ["Fade", "Slice"]: ok = ok and turn > 0
					elif f.title in ["Draw", "Hook"]: ok = ok and turn < 0
					else: ok = ok and absf(turn) < 3
					if not ok: bad += 1
					if not ok or OS.get_cmdline_user_args(): print("%s club %d dy %.1f dx %d: %s (%s) speed %.2f turned %.1f start %.2f" % ["ok  " if ok else "FAIL", c, dy, dx, f.title, f.reason, f.speed, turn, f.start])
	g._timers.clear(); g.ball.moving = false; g.setup(); g.press(); g.release(); for i in 200: g.tick(1.0 / 60)
	if f.visible: bad += 1; print("FAIL still shown after putting the club down")
	print("shapes seen ", seen, " problems: ", bad)
	get_tree().quit()
