extends Node
## However hard a putt is hit and however far the mouse goes on, the putter stops low and near the ball. godot --headless tests/putter.tscn. For pictures see tests/finish.tscn.
func _ready() -> void:
	var bad := 0
	for back: float in [.05, .3, .8, 1.3]:
		for pace: float in [.4, 1.0, 5.0]:
			for fps: int in [30, 144]:
				var sw := Swing.new(); sw.club = Ball.CLUBS[Ball.PUTTER]; sw.reset(); sw.held = true
				for i in fps:
					sw.move(back / Swing.PUTT / fps, 0)
					for k in 240 / fps: sw.step(1.0 / 240)
				var hit := 0.0; var after := 0.0; var most := 0.0
				for i in fps * 3:
					sw.move(-maxf(sw.ref_speed(), .3) * pace / fps / Swing.PUTT, 0)
					for k in 240 / fps:
						var was := sw.w; var struck := sw.done; sw.step(1.0 / 240); most = minf(most, sw.a)
						if sw.done and not struck: hit = sw.w
						elif hit and not after: after = sw.w
				var ok := sw.done and most > -Swing.FURTHEST - .01 and absf(sw.a - sw.finish()) < .02 and absf(after - hit) < maxf(.35, absf(hit) * .2) and absf(sw.hand - sw.a) < .05
				print("%s back %.2f, pace %.1f, %d fps: through to %.2f, speed at the ball %.2f and just after %.2f, struck %s" % ["ok  " if ok else "FAIL", back, pace, fps, most, hit, after, sw.done])
				if not ok: bad += 1
	print("problems %d" % bad); get_tree().quit(bad)
