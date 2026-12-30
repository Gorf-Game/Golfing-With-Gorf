extends Node
## The recorded swing must run into the strike, once for each shot, at any speed. godot --headless tests/strike.tscn
var bad := 0
func check(what: String, ok: bool) -> void:
	print("ok   " if ok else "FAIL ", what); bad += int(not ok)
func playing(n: String) -> Array: return Sfx.get_children().filter(func(p: Node) -> bool: return p is AudioStreamPlayer and p.stream in Sfx._all[n])
func _ready() -> void:
	for kind: String in Sfx.LEAD:
		var clubs := Ball.CLUBS.filter(func(c: Dictionary) -> bool: return Sfx.kind_of(c) == kind)
		check("%s: %d clubs, both halves there" % [kind, clubs.size()], clubs.size() > 0 and "hit" + kind in Sfx._all and "to" + kind in Sfx._all)
		for fps in [60, 144]:
			for q: Array in [[3.4, .25], [3.4, .12], [2.0, .2], [1.0, .2], [.5, .3]]: # how far back, and how long the hand takes to come down
				var sw := Swing.new(); sw.club = clubs[0]; sw.reset(); sw.held = true
				for p in Sfx.get_children(): if p != null and p is AudioStreamPlayer and not p in Sfx._run.values(): p.free()
				Sfx._led = false
				var t := 0.0; var led := []; var hit := -1.0; var n := 0
				while t < 3 and hit < 0:
					var back := t < 1.0
					sw.raw = q[0] * minf(t / .7, 1) if back else q[0] - (q[0] + 1.5) * minf((t - 1.0) / q[1], 1)
					sw.step(1.0 / fps); t += 1.0 / fps
					if sw.done: hit = t
					Sfx.swing(sw)
					var now := playing("to" + kind).size()
					if now > n: led.append(t); n = now
				var gap: float = hit - led[0] if led.size() == 1 else -1.0
				check("%s, back %.1f, down in %.2f s, %d fps: the swing sound starts %.0f ms before the hit, and is %.0f ms long" % [kind, q[0], q[1], fps, gap * 1000, Sfx.LEAD[kind] * 1000], led.size() == 1 and absf(gap - Sfx.LEAD[kind]) < .035)
		Sfx.strike(clubs[0], 1, "fairway", 0); check(kind + " hits", playing("hit" + kind).size() == 1 and playing("clack").is_empty() and playing("snap").is_empty())
		Sfx.strike(clubs[0], 1, "fairway", 0, 1.0, true); check("  and a perfect one has more to it", playing("hit" + kind).size() == 2 and playing("snap" if kind == "iron" else "clack").size() == 1 and playing("clack" if kind == "iron" else "snap").is_empty())
		for p in Sfx.get_children(): if p is AudioStreamPlayer and not p in Sfx._run.values(): p.free()
		for q: Array in [[1.0, 0.0, true], [.95, 0.0, true], [1.05, 0.0, true], [.9, 0.0, false], [1.1, 0.0, false], [1.0, .05, false], [1.0, -.05, false]]: # speed, how far off line
			var s := Swing.new(); s.club = clubs[0]; s.reset(); s.top = s.max_back(); s.rate = q[0]; s.off = q[1]
			check("  %d%%, %.0f cm off line: %s" % [q[0] * 100, q[1] * 100, "perfect" if q[2] else "not perfect"], s.strike(Ball.new(), 0, 0, 0, "fairway", 0).perfect == q[2])
	for q: Array in [["normal", "iron"], ["punch", "iron"], ["splash", "iron"], ["flop", "putt"], ["bump", "putt"]]:
		var c := {putt = false, l = 56.0, h = "wedge", shot = q[0]}
		check("a wedge's %s sounds like the %s" % q, Sfx.kind_of(c) == q[1])
		for p in Sfx.get_children(): if p is AudioStreamPlayer and not p in Sfx._run.values(): p.free()
		Sfx.strike(c, .8, "fairway", 0); check("  and is heard", playing("hit" + q[1]).size() == 1)
	for p in Sfx.get_children(): if p is AudioStreamPlayer and not p in Sfx._run.values(): p.free()
	Sfx.strike(Ball.CLUBS[Ball.PUTTER], .5, "green", 0); check("the putter hits", playing("hitputt").size() == 1)
	var pw := Swing.new(); pw.club = Ball.CLUBS[Ball.PUTTER]; pw.reset(); pw.top = 1; pw.rate = 1
	check("and a putt is never called perfect", not pw.strike(Ball.new(), 0, 0, 0, "green", 0).perfect)
	var w := Swing.new(); w.club = Ball.CLUBS[Ball.PUTTER]; w.reset(); w.top = 1; w.a = .05; w.w = -3
	Sfx.swing(w); check("and makes no sound before it", ["todriver", "towood", "toiron"].all(func(n: String) -> bool: return playing(n).is_empty()))
	check("nine songs from real birds, three splashes for the ball", Sfx._all.bird.size() == 9 and Sfx._all.plunge.size() == 3)
	for p in Sfx.get_children(): if p is AudioStreamPlayer and not p in Sfx._run.values(): p.free()
	Sfx.play("plunge", Sfx.PLUNGE); check("the ball's splash is heard", playing("plunge").size() == 1)
	Sfx._bird = 0; Sfx._process(.01); check("a bird sings by itself", playing("bird").size() == 1)
	print("problems: ", bad); get_tree().quit()
