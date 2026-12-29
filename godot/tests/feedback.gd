extends Node
## Checks that the swing panel names what the ball really does. godot --headless tests/feedback.tscn
func _ready() -> void:
	var g: Node3D = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go"); g.sw.pace = 1; g.sw.learns = false
	var f: Feedback = g.hud.feedback; var bad := 0; var seen := {}
	if f.visible: bad += 1; print("FAIL shown before a swing")
	for way: float in [1.0, -1.0]: # a left-hander's swing and curves are the mirror image
		var l := Look.new(); l.v.lefty = 0 if way > 0 else 1; g.dress(l)
		for spot: Vector2 in [Vector2(0, 0), Vector2(5, -150), Vector2(-6, -100), Vector2(45, -322)]:
			for c: int in ([Ball.PUTTER] if spot.x == 45 else [0, 6]):
				for dy: float in [-6, -1.5, 0, 1.5, 6]:
					for dx: float in [-18, -32, -60]:
						g._timers.clear(); g.lined = {}; g.strokes = 1; g.set_wind(Vector2.ZERO); g.ball.x = spot.x; g.ball.z = spot.y; g.setup(); g.set_club(c); g.press()
						for i in 80: g.tick(1.0 / 60)
						for i in 30: g.move((12 if c < Ball.PUTTER else 5) * way, 0); g.tick(1.0 / 60)
						if Vector2(g.eye.x - g.ball.x, g.eye.z - g.ball.z).dot(Vector2(cos(g.aim), sin(g.aim))) * way > (-.1 if c == Ball.PUTTER else -.3): bad += 1; print("FAIL standing on the wrong side of the ball")
						var n := 0
						while not g.sw.done and n < 200: g.move(dx * way, dy); g.tick(1.0 / 60); n += 1
						if not g.sw.done: print("no strike"); bad += 1; continue
						var aim := Vector2(sin(g.aim), -cos(g.aim)); var right := Vector2(-aim.y, aim.x); var v := Vector2(g.ball.vx, g.ball.vz); var side := v.normalized().dot(right)
						var up := rad_to_deg(atan2(g.ball.vy, v.length()))
						var o := Vector2(g.ball.x, g.ball.z)
						while g.ball.moving and not g.ball.rolling and not g.ball.landed and g.ball.time < 2.0: g.tick(1.0 / 60)
						var turn := rad_to_deg(v.angle_to(Vector2(g.ball.vx, g.ball.vz))) # right is positive
						seen[f.title] = seen.get(f.title, 0) + 1
						var ok := absf(f.speed - g.sw.rate) < 1e-9 and f.struck and f.visible and f.trace.size() > 2
						if c == Ball.PUTTER: ok = ok and (f.title == "On line") == (absf(rad_to_deg(asin(side))) < .5) and (f.title == "On line" or f.title == ("Pushed " if side * way > 0 else "Pulled ") + ("right" if side > 0 else "left"))
						elif f.title == "Topped": ok = ok and (g.bat().get("shot") == "deck" or f.speed > Swing.HARD) and up < 3 # a swing far too hard may do that with any club
						elif f.title == "Pure": ok = ok and f.speed > Swing.HARD and absf(turn) < 3.5
						elif f.title == "Thin": ok = ok and g.bat().get("shot") == "deck"
						elif f.title in ["Fade", "Slice"]: ok = ok and turn * way > 0
						elif f.title in ["Draw", "Hook"]: ok = ok and turn * way < 0
						else: ok = ok and absf(turn) < 3.5
						if not ok: bad += 1
						if not ok or OS.get_cmdline_user_args(): print("%s %s club %d dy %.1f dx %d: %s (%s) speed %.2f turned %.1f start %.2f" % ["ok  " if ok else "FAIL", "right" if way > 0 else "left", c, dy, dx, f.title, f.reason, f.speed, turn, f.start])
	# the same swing gives the exact mirror image, but the spin you choose bends the ball the way you point it, whichever hand you play with
	var out := []
	for way: float in [1.0, -1.0]:
		for bend: float in [0.0, .6]:
			for lie: String in ["fairway", "deep"]:
				var w := Swing.new(); w.club = Ball.CLUBS[3]; w.way = way; w.top = 2.8; w.rate = 1.45; w.off = .03; w.spin.x = bend
				var b := Ball.new(); out.append([w.strike(b, 0.0, 0.0, 0.0, lie, 0.0), b])
	for i in 2:
		if not is_equal_approx(out[i][1].vx, -out[4 + i][1].vx) or not is_equal_approx(out[i][0].tilt, -out[4 + i][0].tilt) or out[i][1].vz != out[4 + i][1].vz: bad += 1; print("FAIL a left-hander's shot is not the mirror image")
	for q in out.slice(2, 4) + out.slice(6): if q[0].spin_tilt <= 0: bad += 1; print("FAIL the spin went the wrong way")
	g.dress(Look.new()); g._timers.clear(); g.ball.moving = false; g.setup(); g.press(); g.release(); for i in 200: g.tick(1.0 / 60)
	if f.visible: bad += 1; print("FAIL still shown after putting the club down")
	print("shapes seen ", seen, " problems: ", bad)
	get_tree().quit()
