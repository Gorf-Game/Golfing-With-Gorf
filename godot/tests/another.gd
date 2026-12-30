extends "res://tests/greens.gd"
## Looks for a shape for each green that is neither too steep nor flat, for Course.ANOTHER: godot --headless tests/another.tscn -- <course>. A hole that still scores over 3 needs more tries.
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var c := int(a)
		Course.use(c)
		var out := []
		for h: Dictionary in Course.holes:
			var best := 0; var least := INF
			for w in 14:
				h.humps = Course._shape(h, w)
				var far: float = h.r * 1.2 + 9
				for j in range(floori((h.gz - far - Course.Z0) / 1.5), ceili((h.gz + far - Course.Z0) / 1.5) + 1):
					for i in range(floori((h.gx - far - Course.X0) / 1.5), ceili((h.gx + far - Course.X0) / 1.5) + 1):
						Course.grid[j * (Course.NX + 1) + i] = Course._raw(Course.X0 + i * 1.5, Course.Z0 + j * 1.5)
				h.pin = Course._pin(h); Course.pin = h.pin
				var here := []
				for i in range(-12, 13):
					for j in range(-12, 13):
						var p := Vector2(h.gx + i * 1.5, h.gz + j * 1.5)
						if Course.d_green(p.x, p.y) < -.3: here.append(Course.slope(p.x, p.y).length() * 100)
				here.sort()
				var steep: float = here[here.size() * 9 / 10]; var at: float = Course.slope(h.pin.x, h.pin.y).length() * 100
				var rest := 0.0; var n := 0
				for k in 8:
					var from: Vector2 = h.pin + Vector2.from_angle(k * TAU / 8) * 6
					if Course.d_green(from.x, from.y) > -.5: continue
					var r := putt(from, 0, 3.0); var e: float = r.at.distance_to(h.pin); rest += e + (20.0 if not r.rests else 0.0) + (4.0 if e > 5 else 0.0); n += 1
				var score := maxf(steep - 7.5, 0) * 1.2 + maxf(at - 3.2, 0) * 2 + maxf(rest / maxi(n, 1) - 2.0, 0) * 2 + (4.0 if here[here.size() / 2] < 2.4 else 0.0)
				if score < least - .3: least = score; best = w
			out.append("%d: %d" % [c * 100 + h.n, best]); prints(c, h.n, best, snappedf(least, .1))
		print("ANOTHER ", ", ".join(out))
	get_tree().quit()
