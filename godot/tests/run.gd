extends Node
## Lands every kind of shot on flat ground of every kind, says how it bounces, skids and rolls, and checks that against real golf. godot --headless tests/run.tscn
class Flat extends Ball: ## a ball on an endless flat field
	var on := "fairway"
	func _ground(_x: float, _z: float) -> float: return 0.0
	func _surface(_x: float, _z: float) -> String: return on
	func _slope(_x: float, _z: float) -> Vector2: return Vector2.ZERO
## the least and most yards a full shot may run on after it lands
const REAL := {"0 fairway": [28, 40], "0 rough": [12, 24], "0 deep": [2, 9], "0 sand": [0, 4], "3 fairway": [17, 30], "6 fairway": [10, 17], "6 green": [10, 18], "9 green": [5, 10], "11 green": [2, 6], "12 green": [0, 4], "6 deep": [0, 3], "6 sand": [0, 2]}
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
	# chosen spin on a green: the most backspin, none, and the most run
	for c: int in [6, 9, 11, 12]:
		var got := []
		for pick: float in [-1.0, 0.0, 1.0]:
			var q: Dictionary = Ball.CLUBS[c]; var l := Swing.limits(q, "fairway"); var e := Swing.effect(Vector2(0, pick * (l.y if pick < 0 else l.z))); var b := Flat.new(); b.on = "green"; b.moving = true; b.y = .03
			var a := deg_to_rad(q.l + e.z); b.vy = q.v * e.w * sin(a); b.vz = -q.v * e.w * cos(a); b.wx = q.s * PI / 30 * e.x; var down := []
			b.bounced.connect(func(_s: String, _v: float, p: Vector3, _d: float) -> void: down.append(-p.z))
			while b.moving and b.time < 44: b.step(1.0 / 240)
			got.append((-b.z - down[0]) * Course.YD)
		print("%-15s on a green runs %.1f with backspin, %.1f, %.1f with run" % [Ball.CLUBS[c].n, got[0], got[1], got[2]])
		if got[0] > got[1] - 2 or got[2] < got[1] + 3: bad += 1; print("FAIL spin should matter more")
	# putts: a stimpmeter lets a ball go at 1.83 m/s, and it runs 8 to 11 feet on a normal green
	var p := Flat.new(); p.on = "green"; p.rolling = true; p.moving = true; p.y = .03; p.vz = -1.83
	while p.moving: p.step(1.0 / 240)
	print("green speed (stimp): %.1f feet" % (-p.z * 3.2808)); if -p.z * 3.2808 < 8 or -p.z * 3.2808 > 11: bad += 1
	# a nearly stopped ball must not trundle off down the fairway
	seed(4); var away: Array[float] = []; var n := 0
	while n < 600:
		var h: Dictionary = Course.holes[n % 18]; var q := Course.along(h, randf() * h.length)
		var b := Ball.new(); b.x = q[0] + randf_range(-14, 14); b.z = q[1] + randf_range(-14, 14); n += 1
		if not Course.surface(b.x, b.z) in ["fairway", "rough"]: continue
		var at := Vector2(b.x, b.z); var to := randf() * TAU; b.y = Course.ground(b.x, b.z) + .03; b.vx = sin(to); b.vz = cos(to); b.rolling = true; b.landed = true; b.moving = true
		while b.moving: b.step(1.0 / 240)
		away.append(Vector2(b.x, b.z).distance_to(at))
	away.sort(); print("slow balls on real slopes: usually stop within %.1f m, 9 in 10 within %.1f m, worst %.1f m" % [away[away.size() / 2], away[away.size() * 9 / 10], away[-1]])
	if away[away.size() * 9 / 10] > 8: bad += 1; print("FAIL balls run away downhill")
	# but one on a steep bank must: this one drops 15 degrees to the first green of the second course
	Course.use(1); var h1: Dictionary = Course.holes[0]; Course.pin = h1.pin; var q1 := Course.along(h1, h1.length - 23); var top := Vector2(q1[0], q1[1])
	var r := Ball.new(); r.x = top.x; r.z = top.y; r.y = Course.ground(r.x, r.z) + .03; r.vx = q1[2] * .5; r.vz = q1[3] * .5; r.rolling = true; r.landed = true; r.moving = true
	while r.moving: r.step(1.0 / 240)
	var far := top.distance_to(Vector2(r.x, r.z)); print("a slow ball on a 15 degree bank rolls %.1f m, to a slope of %.1f degrees" % [far, rad_to_deg(atan(Course.slope(r.x, r.z).length()))])
	if far < 4: bad += 1; print("FAIL it stopped on the bank")
	print("problems: ", bad); get_tree().quit()
