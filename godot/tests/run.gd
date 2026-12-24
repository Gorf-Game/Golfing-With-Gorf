extends Node
## Lands every kind of shot on flat ground of every kind, says how it bounces, skids and rolls, and checks that against real golf. godot --headless tests/run.tscn
class Flat extends Ball: ## a ball on an endless flat field
	var on := "fairway"
	func _ground(_x: float, _z: float) -> float: return 0.0
	func _surface(_x: float, _z: float) -> String: return on
	func _slope(_x: float, _z: float) -> Vector2: return Vector2.ZERO
## the least and most yards a full shot may run on after it lands
const REAL := {"0 fairway": [18, 32], "0 rough": [6, 18], "0 deep": [1, 9], "0 sand": [0, 4], "3 fairway": [10, 20], "6 fairway": [5, 12], "6 green": [4, 11], "9 green": [1, 5], "11 green": [-2, 3], "12 green": [-3, 2], "6 deep": [0, 3], "6 sand": [0, 2]}
func _ready() -> void:
	var bad := 0
	print("%-15s %-8s carry  first hop  hops  skid+roll  time on ground (yards, seconds)" % ["club", "lands on"])
	for c: int in [0, 1, 3, 6, 8, 9, 11, 12]:
		for s: String in ["fairway", "green", "rough", "deep", "sand"]:
			var q: Dictionary = Ball.CLUBS[c]; var b := Flat.new(); b.on = s; b.moving = true; b.y = .03
			var a := deg_to_rad(q.l); b.vy = q.v * sin(a); b.vz = -q.v * cos(a); b.wx = q.s * PI / 30
			var carry := -1.0; var hops: Array[float] = []; var t0 := 0.0; var top := 0.0; var high := 0.0; var back := 0.0
			b.bounced.connect(func(_s: String, _v: float, p: Vector3, _d: float) -> void: hops.append(-p.z))
			while b.moving and b.time < 44:
				b.step(1.0 / 240); top = maxf(top, -b.z)
				if hops.size() == 1: high = maxf(high, b.y)
				if hops and t0 == 0: t0 = b.time
			carry = hops[0]; back = top + b.z
			print("%-15s %-8s %5.0f %6.1f (%.2f m high) %3d %7.1f  %5.1f s%s" % [q.n, s, carry * Course.YD, ((hops[1] if hops.size() > 1 else -b.z) - carry) * Course.YD, high, hops.size(), (-b.z - carry) * Course.YD, b.time - t0, "  spins back %.1f" % (back * Course.YD) if back > .3 else ""])
			var run := (-b.z - carry) * Course.YD
			var r: Array = REAL.get("%d %s" % [c, s], [-5, 45])
			if run < r[0] or run > r[1] or hops.size() > 7: bad += 1; print("FAIL that is not like a golf ball")
	# putts: a stimpmeter lets a ball go at 1.83 m/s, and it runs 8 to 11 feet on a normal green
	var p := Flat.new(); p.on = "green"; p.rolling = true; p.moving = true; p.y = .03; p.vz = -1.83
	while p.moving: p.step(1.0 / 240)
	print("green speed (stimp): %.1f feet" % (-p.z * 3.2808)); if -p.z * 3.2808 < 8 or -p.z * 3.2808 > 11: bad += 1
	print("problems: ", bad); get_tree().quit()
