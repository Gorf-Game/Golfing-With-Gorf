extends Node
## The greens: how much they slope, whether a ball comes to rest on them, and how far a putt breaks. godot --headless tests/greens.tscn -- [which course]
var bad := 0
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what); bad += int(not ok)

## Rolls a putt from there. Returns how far off the line from there to the hole it was at the hole, where it ended, and whether it dropped.
func putt(from: Vector2, turn: float, speed: float) -> Dictionary:
	var to := (Course.pin - from).normalized()
	var go := to.rotated(turn)
	var b := Ball.new()
	b.x = from.x; b.z = from.y; b.y = Course.ground(b.x, b.z) + Ball.RADIUS
	b.vx = go.x * speed; b.vz = go.y * speed; b.rolling = true; b.gripped = true; b.moving = true; b.landed = false
	var out := {off = 0.0, dropped = false, near = INF}
	b.holed.connect(func() -> void: out.dropped = true)
	for n in 60 * 40:
		b.step(1.0 / 60)
		var d := Vector2(b.x, b.z) - from
		if d.dot(to) < from.distance_to(Course.pin): out.off = d.cross(to)
		if not b.moving: break
	out.at = Vector2(b.x, b.z)
	out.rests = not b.moving
	return out

func _ready() -> void:
	for c: int in Courses.played() if not OS.get_cmdline_user_args() else [int(OS.get_cmdline_user_args()[0])]:
		var t := Time.get_ticks_msec()
		Course.use(c)
		t = Time.get_ticks_msec() - t
		var all := []; var pins := []; var breaks := []; var worst := ""; var rest := []; var hard := 0; var putts := 0
		for h: Dictionary in Course.holes:
			Course.pin = h.pin
			var here := []
			for i in range(-12, 13):
				for j in range(-12, 13):
					var p := Vector2(h.gx + i * 1.5, h.gz + j * 1.5)
					if Course.d_green(p.x, p.y) < -.3: here.append(Course.slope(p.x, p.y).length() * 100)
			all.append_array(here)
			pins.append(Course.slope(h.pin.x, h.pin.y).length() * 100)
			here.sort()
			if here[here.size() * 9 / 10] > 12: worst += " %d (%.0f%%)" % [h.n, here[here.size() * 9 / 10]]
			var tried := 0
			var dropped := 0
			for k in 8: # six metres from the hole, hard enough to pass it a little: straight at it, and then aimed off for the break
				var from: Vector2 = h.pin + Vector2.from_angle(k * TAU / 8) * 6
				if Course.d_green(from.x, from.y) > -.5: continue
				var r := putt(from, 0, 3.0)
				breaks.append(absf(r.off) * 100)
				rest.append(r.at.distance_to(h.pin))
				if not r.rests: worst += " %d never stops" % h.n
				tried += 1
				for speed: float in [3.0, 2.7, 3.3, 2.4, 3.6]:
					var turn := 0.0
					for again in 7:
						r = putt(from, turn, speed)
						if r.dropped: break
						turn += r.off / 6 * .8
					if r.dropped: dropped += 1; break
			if dropped < tried: hard += tried - dropped
			putts += tried
		all.sort(); breaks.sort(); pins.sort()
		print("     %s: slope half %.1f%%, one in ten over %.1f%%, most %.1f%%. At the pin %.1f%%, most %.1f%%. A 6 m putt breaks %.0f cm, one in ten over %.0f cm. Loaded in %d ms" % [Course.about.name, all[all.size() / 2], all[all.size() * 9 / 10], all[-1], pins[9], pins[-1], breaks[breaks.size() / 2], breaks[breaks.size() * 9 / 10], t])
		rest.sort()
		fail(worst == "", "no green is too steep, and every ball comes to rest" + worst)
		fail(pins[-1] < 6, "the holes are cut where it is fairly level")
		fail(rest[rest.size() * 9 / 10] < 5.5, "a putt that misses ends %.1f m from the hole, nine in ten under %.1f m" % [rest[rest.size() / 2], rest[rest.size() * 9 / 10]])
		fail(hard <= putts / 50, "%d of %d putts can be holed by aiming off for the break" % [putts - hard, putts])
	print("problems: ", bad); get_tree().quit()
