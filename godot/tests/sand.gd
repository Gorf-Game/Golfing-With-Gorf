extends Node
## Shots from the sand: how high, how far and how much run with each wedge on flat ground, and then out of every bunker by a green, from its middle and from close under its face.
## godot --headless tests/sand.tscn [-- <number of a course> ...], all courses unless you name some.
class Flat extends Ball: ## a ball in sand beside an endless flat green
	func _ground(_x: float, _z: float) -> float: return 0.0
	func _surface(_x: float, _z: float) -> String: return "green"
	func _slope(_x: float, _z: float) -> Vector2: return Vector2.ZERO
const KINDS := ["normal", "splash", "flop"]
const LOB := Ball.PUTTER - 1
var bad := 0
func fail(ok: bool, what: String) -> void:
	if not ok: bad += 1
	print("ok   " if ok else "FAIL ", what)

## Launch in degrees, height in metres, carry and run in yards.
func hit(club: int, kind: String, back := 1.0) -> Vector4:
	var w := Swing.new(); w.club = Ball.shaped(club, kind); w.top = w.max_back() * back; w.rate = 1
	var b := Flat.new(); b.y = Ball.RADIUS; w.strike(b, 0, 0, 0, "sand", 0)
	var up := rad_to_deg(atan2(b.vy, -b.vz)); var high := 0.0; var down := []
	b.bounced.connect(func(_s: String, _v: float, p: Vector3, _d: float) -> void: down.append(-p.z))
	while b.moving and b.time < 44: b.step(1.0 / 240); high = maxf(high, b.y)
	return Vector4(up, high, down[0] * Course.YD, (-b.z - down[0]) * Course.YD)

## The same swing cut down until it carries this far.
func to_carry(club: int, kind: String, yards: float) -> Vector4:
	var a := .05; var z := 1.0
	for i in 14:
		var m := (a + z) / 2
		if hit(club, kind, m).z < yards: a = m
		else: z = m
	return hit(club, kind, z)

func edge(p: Vector2) -> float: return minf(Course.d_bunker(p.x, p.y), Course.d_pot(p.x, p.y) if Course.pots else INF)

## Whether some length of backswing gets the ball out from here towards the pin, and how far off the shortest of them stops, or INF.
func out(from: Vector2, pin: Vector2, kind: String) -> float:
	var go := (pin - from).normalized(); var s := Course.slope(from.x, from.y); var side := Vector2(-go.y, go.x)
	for back: float in [.15, .25, .35, .5, .7, 1.0]:
		var w := Swing.new(); w.club = Ball.shaped(LOB, kind); w.top = w.max_back() * back; w.rate = 1
		var b := Ball.new(); b.x = from.x; b.z = from.y; b.y = Course.ground(b.x, b.z) + Ball.RADIUS
		w.strike(b, atan2(go.x, -go.y), rad_to_deg(atan(s.dot(go))), rad_to_deg(atan(s.dot(side))), "sand", 0)
		while b.moving: b.step(1.0 / 120)
		if edge(Vector2(b.x, b.z)) > 0: return Vector2(b.x, b.z).distance_to(from)
	return INF

## In the game: what is said under the wall of a pot, and in the middle of a shallow bunker.
func _hint() -> void:
	var g: Node3D = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.scores.clear()
	Course.use(6); g.hole = 0; g.new_hole(); g._menu("go"); g.set_wind(Vector2.ZERO)
	var said := {}; var asked := 0
	for p: Dictionary in Course.pots:
		var pin := Course.pin; var mid := Vector2(p.x, p.z)
		if mid.distance_to(pin) > 300: continue
		var go := (pin - mid).normalized(); var at := mid
		while Course.d_pot((at + go * .7).x, (at + go * .7).y) < 0: at += go * .1
		for spot: Vector2 in [mid, at]:
			g.lined = {}; g.strokes = 1; g.in_hand = false; g.ball.x = spot.x; g.ball.z = spot.y; g.setup()
			for k: String in KINDS:
				g.set_shot(k); asked += 1
				var words: String = g.face_words(); if words: said[k + words] = said.get(k + words, 0) + 1
				if words and not words in g.hud.sub.text: fail(false, "the hint is not on screen")
				if k == "flop" and "only a flop" in words: fail(false, "a flop is told to be a flop")
	print("     hints in the pots, %d looked at: %s" % [asked, said])
	fail(said.keys().any(func(w: String) -> bool: return w.begins_with("splash. Steep face: only a flop clears it")), "a splash that runs into the wall says to flop it")
	g.queue_free(); Course.pin = Vector2(900, 900)

func _ready() -> void:
	Course.pin = Vector2(900, 900)
	for i in range(Ball.WEDGE, Ball.PUTTER):
		for k: String in KINDS:
			if k == "flop" and i == Ball.WEDGE: continue
			var q := hit(i, k); var near := to_carry(i, k, 15)
			print("%-15s %-7s leaves at %2.0f°, %4.1f m high, carries %2.0f yd, runs %4.1f.  To carry 15: %3.1f m high, runs %3.1f" % [Ball.CLUBS[i].n, k, q.x, q.y, q.z, q.w, near.y, near.w])
	for i in range(Ball.WEDGE + 1, Ball.PUTTER):
		var s := to_carry(i, "splash", 15); var f := to_carry(i, "flop", 15); var n := to_carry(i, "normal", 15)
		fail(s.y < f.y * .7 and s.w > f.w + 1.5, "%s: a splash flies lower than a flop as long (%.1f and %.1f m) and runs on more (%.1f and %.1f yd)" % [Ball.CLUBS[i].n, s.y, f.y, s.w, f.w])
		fail(s.y > n.y * 1.1 and s.w < n.w, "  and higher than a normal shot, with less run (%.1f m, %.1f yd)" % [n.y, n.w])
	fail(Ball.shots(LOB, "sand") == ["normal", "splash", "flop"], "a lob wedge plays all three from sand")
	_hint()
	var which: Array = Array(OS.get_cmdline_user_args()).map(func(s: String) -> int: return int(s))
	for c: int in which if which else Courses.played():
		Course.use(c)
		var all: Array[Vector2] = []
		for b: Array in Course.bunkers: all.append(Vector2(b[0], b[1]))
		if Course.about.has("sandy"): # their bunkers are only outlines: the middle is where it is furthest to the edge
			for h: Dictionary in Course.holes:
				for i in range(-30, 31): for j in range(-30, 31):
					var p: Vector2 = h.pin + Vector2(i, j) * 1.5; var d := Course._sand(p.x, p.y)
					if d > -1.2: continue
					var least := true
					for u in range(-2, 3): for v in range(-2, 3): if (u or v) and Course._sand(p.x + u * 1.5, p.y + v * 1.5) < d: least = false
					if least and not all.any(func(q: Vector2) -> bool: return q.distance_to(p) < 4): all.append(p)
		for p: Dictionary in Course.pots: all.append(Vector2(p.x, p.z))
		var stuck := {}; var n := {}; var far := {}
		for mid in all:
			var pin := Vector2.INF
			for h: Dictionary in Course.holes: if h.pin.distance_to(mid) < pin.distance_to(mid): pin = h.pin
			if pin.distance_to(mid) > 45 or edge(mid) >= 0: continue
			var go := (pin - mid).normalized(); var face := mid
			while edge(face + go * .1) < 0: face += go * .1
			for spot: Array in [["middle", mid], ["face", face - go * 1.0]]:
				if edge(spot[1]) >= 0: continue
				for k: String in KINDS:
					var key: String = spot[0] + " " + k
					var d := out(spot[1], pin, k)
					n[key] = n.get(key, 0) + 1
					if d == INF:
						stuck[key] = stuck.get(key, 0) + 1
						if k == "splash": print("  stuck: %s, %s at %.0f, %.0f, %.0f m from the pin, slope %.0f°" % [Course.about.name, spot[0], spot[1].x, spot[1].y, pin.distance_to(spot[1]), rad_to_deg(atan(Course.slope(spot[1].x, spot[1].y).dot(go)))])
					else: far[key] = far.get(key, []) + [d]
		for key: String in n: if key != "face flop" and key != "middle flop" and stuck.get(key, 0) > maxi(1, n[key] / 15): fail(false, "%s: %d of %d stuck, %s" % [Course.about.name, stuck[key], n[key], key])
		for key: String in n: far.get(key, []).sort(); print("%-12s %-14s %3d bunkers, %3d not out, comes to rest %2.0f m off" % [Course.about.name, key, n[key], stuck.get(key, 0), far[key][far[key].size() / 2] if far.has(key) else -1.0])
	print("problems: ", bad); get_tree().quit()
