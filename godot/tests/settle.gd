extends Node
## Drives that land all over the fairways of every course, or of those given: each ball has to come to rest by itself within half a minute or so, and only one that really lies out of bounds may be called out.
## godot --headless tests/settle.tscn [-- course ...]
const LONG := 35.0 ## seconds

func _ready() -> void:
	var bad := 0
	var which := Array(OS.get_cmdline_user_args()).map(func(q: String) -> int: return int(q))
	if not which: which = range(Courses.ALL.size()).filter(func(c: int) -> bool: return not Courses.ALL[c].has("mats"))
	for c: int in which:
		Course.use(c)
		var n := 0
		var wet := 0
		var wrong := 0
		var longest := 0.0
		for h: Dictionary in Course.holes:
			if h.par == 3: continue
			for s in range(100, int(h.length) - 60, 12):
				for off: float in [-9, 0, 9]:
					var at := _along(h, s, off)
					var p: Vector2 = at[0]
					if Course.d_fair(p.x, p.y) > -1 or Course.d_stream(p.x, p.y) < 3: continue
					if Course.is_out(p.x, p.y): wrong += 1; print("     hole %d: the fairway is out of bounds at %.0f, %.0f" % [h.n, p.x, p.y])
					n += 1
					var b := Ball.new()
					b.x = p.x; b.z = p.y; b.y = Course.ground(p.x, p.y) + .1
					b.vx = at[1].x * 26; b.vz = at[1].y * 26; b.vy = -18
					b.moving = true
					var called := [false]
					b.went_out.connect(func() -> void: called[0] = true)
					while b.moving and b.time < 100: b.step(1.0 / 60)
					longest = maxf(longest, b.time)
					if Course.is_wet(b.x, b.z): wet += 1
					if b.time > LONG or called[0] and not Course.is_out(b.x, b.z) and not Course.past_end(b.x, b.z):
						wrong += 1
						print("     hole %d, landing at %.0f, %.0f: %s after %.0f s at %.0f, %.0f" % [h.n, p.x, p.y, "called out" if called[0] else "stopped", b.time, b.x, b.z])
		bad += wrong
		print("%s %s: %d drives come to rest, %d of them in water, the longest after %.0f s" % ["FAIL" if wrong else "ok  ", Course.about.name, n, wet, longest])
	print("problems: %d" % bad)
	get_tree().quit(1 if bad else 0)

## A place so far along a hole and so far to the side, and which way the hole goes there.
func _along(h: Dictionary, s: float, off: float) -> Array[Vector2]:
	for k in h.line.size() - 1:
		var u := Vector2(h.line[k][0], h.line[k][1])
		var v := Vector2(h.line[k + 1][0], h.line[k + 1][1])
		var long := u.distance_to(v)
		if s <= long or k == h.line.size() - 2:
			var d := (v - u).normalized()
			return [u + d * s + d.orthogonal() * off, d]
		s -= long
	return []
