extends Node
## Rolls and hits balls at the flagstick from every side and at every speed. godot --headless tests/pin.tscn
class Flat extends Ball: ## a ball on an endless flat green
	func _ground(_x: float, _z: float) -> float: return 0.0
	func _surface(_x: float, _z: float) -> String: return "green"
	func _slope(_x: float, _z: float) -> Vector2: return Vector2.ZERO
var bad := 0
func fail(ok: bool, what: String) -> void:
	if not ok: bad += 1
	print("ok   " if ok else "FAIL ", what)

## A ball that reaches the hole at this speed, this far to the side of its middle. Returns whether it dropped, whether it hit the stick, and where it stopped, seen the way it was going.
func putt(speed: float, side: float, turn := 0.0) -> Array:
	var b := Flat.new(); var f := Vector2(0, -1).rotated(turn); var r := Vector2(-f.y, f.x)
	var at := Course.pin - f * .2 + r * side
	b.x = at.x; b.z = at.y; b.y = Ball.RADIUS; b.vx = f.x * speed; b.vz = f.y * speed; b.rolling = true; b.moving = true
	var got := [false, false, Vector2.ZERO]
	b.holed.connect(func() -> void: got[0] = true)
	b.hit_pole.connect(func(_s: float, _g: Vector2) -> void: got[1] = true)
	while b.moving: b.step(1.0 / 240)
	var to := Vector2(b.x, b.z) - Course.pin
	got[2] = Vector2(to.dot(r), to.dot(f))
	return got

func _ready() -> void:
	print("speed at the hole and distance off its middle: what the putt does")
	for v: float in [1.0, 1.7, 2.2, 2.6, 3.0, 4.0, 6.0]:
		var row := "%.1f m/s " % v
		for side: float in [0.0, .015, .03, .04, .06]:
			var q := putt(v, side)
			row += "| %2.0f mm: %s%s " % [side * 1000, "drops" if q[0] else "%4.1f m on, %4.1f across" % [q[2].y, q[2].x], ", clank" if q[1] else ""]
		print(row)
	var all := true; var clank := true
	for i in 24:
		var turn := i * TAU / 24
		for side: float in [-.03, 0.0, .03]:
			var q := putt(1.4, side, turn); all = all and q[0]; clank = clank and q[1]
	fail(all and clank, "a gentle putt drops in against the stick, from every side")
	fail(putt(2.4, 0)[0], "a putt a bit too hard drops if it hits the stick squarely")
	fail(not putt(2.4, .06)[0], "and runs on if it misses the stick")
	var hard := putt(6, 0); fail(not hard[0] and hard[1] and hard[2].y < -.1, "a far too hard putt comes back off it (%.1f m)" % -hard[2].y)
	var left := putt(6, -.03); var right := putt(6, .03)
	fail(left[2].x < -.3 and right[2].x > .3 and absf(left[2].x + right[2].x) < .1, "a glancing one goes off to its own side (%.1f and %.1f m)" % [left[2].x, right[2].x])
	# full shots: whatever the length of a step, it must never pass through, and must fly free above the top
	var through := 0; var over := 0; var fastest := 0.0
	for i in 300:
		var b := Flat.new(); b.x = Course.pin.x + randf_range(-.03, .03); b.z = Course.pin.y + 3 + randf(); b.y = randf_range(.3, 1.9) if i % 3 else randf_range(2.6, 4); b.vz = -randf_range(8 if i % 3 else 20, 65); b.moving = true
		var hit := [false]
		b.hit_pole.connect(func(_s: float, _g: Vector2) -> void: hit[0] = true)
		for n in 200:
			if not b.moving or b.z < Course.pin.y - 1 or hit[0]: break
			b.step(1.0 / 240)
		if i % 3:
			if not hit[0] and b.moving: through += 1
			fastest = maxf(fastest, b.vz)
		elif hit[0]: over += 1
	fail(through == 0, "no full shot passes through the stick (%d did)" % through)
	fail(over == 0, "nor hits it above its top (%d did)" % over)
	fail(fastest > 5 and fastest < 20, "the fastest comes back at %.0f m/s" % fastest)
	# the swing speed has a top
	var w := Swing.new(); w.club = Ball.CLUBS[0]; w.held = true
	for i in 120: w.move(8, 0); w.step(1.0 / 120)
	for i in 60:
		if not w.done: w.move(-4000, 0); w.step(1.0 / 120)
	fail(w.done and is_equal_approx(w.rate, Swing.MOST), "the wildest swing counts as %d%%" % roundi(w.rate * 100))
	print("problems: ", bad); get_tree().quit()
