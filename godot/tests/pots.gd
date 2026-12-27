extends Node
## Out of every pot bunker by a green: a lob wedge, no harder than it needs to be, has to clear the wall and stop somewhere useful. godot --headless tests/pots.tscn
func _ready() -> void:
	var bad := 0
	for c: int in Courses.played():
		if not Courses.ALL[c].has("pots"): continue
		Course.use(c)
		var far := []
		for p: Dictionary in Course.pots:
			var pins: Array = Course.holes.map(func(h: Dictionary) -> Vector2: return h.pin - Vector2(p.x, p.z))
			pins.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length() < b.length())
			if pins[0].length() > 32: continue
			var ends := INF
			for v in range(4, 24):
				var b := Ball.new(); b.x = p.x; b.z = p.z; b.y = Course.ground(b.x, b.z) + Ball.RADIUS
				var l := deg_to_rad(Ball.CLUBS[Ball.PUTTER - 1].l)
				b.vx = pins[0].normalized().x * v * cos(l); b.vz = pins[0].normalized().y * v * cos(l); b.vy = v * sin(l); b.moving = true
				for n in 2400: if b.moving: b.step(1.0 / 240)
				if Course.d_pot(b.x, b.z) > 0: ends = Vector2(b.x - p.x, b.z - p.z).length(); break
			far.append(ends)
			if ends > 30: bad += 1; print("FAIL stuck in the one at %.0f, %.0f: %.0f m" % [p.x, p.z, ends])
		far.sort()
		print("%s: %d by the greens, a ball comes to rest %.0f m out, at most %.0f m" % [Course.about.name, far.size(), far[far.size() / 2], far[-1]])
	print("problems: ", bad); get_tree().quit()
