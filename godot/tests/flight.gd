extends Node
## godot --headless tests/flight.tscn -- ref.json   Compares heights and shots with the browser version.
func _ready() -> void:
	var c := Course
	var ref: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var worst := 0.0
	var wrong := 0
	for h: Array in ref.h:
		worst = maxf(worst, maxf(absf(c.height(h[0], h[1]) - h[2]), absf(c.ground(h[0], h[1]) - h[3])))
		if c.surface(h[0], h[1]) != h[4]: wrong += 1
	print("ground: worst height difference %.7f m, surfaces wrong %d of %d" % [worst, wrong, ref.h.size()])
	var off: Array[float] = []
	for f: Dictionary in ref.flight:
		var b := Ball.new()
		b.x = f.sx; b.z = f.sz; b.y = c.ground(f.sx, f.sz) + .03
		b.vx = f.v[0]; b.vy = f.v[1]; b.vz = f.v[2]
		b.wx = f.s[0]; b.wy = f.s[1]; b.wz = f.s[2]
		b.wind = Vector2(f.w[0], f.w[1]); b.rolling = int(f.c) == 6; b.moving = true
		var n := 0
		while b.moving and n < 240 * 60:
			b.step(1.0 / 240); n += 1
		var d := Vector2(b.x - f.end[0], b.z - f.end[2]).length()
		off.append(d)
		if d > .05: print("  shot club %d from %s wind %s: %.2f m apart" % [f.c, [f.sx, f.sz], f.w, d])
	off.sort()
	print("shots: %d, median difference %.5f m, worst %.4f m" % [off.size(), off[off.size() / 2], off[-1]])
	get_tree().quit()
