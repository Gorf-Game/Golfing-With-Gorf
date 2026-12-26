extends Node
## Checks that a shot takes its power from how the club moves as it meets the ball, and that slices and hooks curl. godot --headless tests/strikes.tscn
var bad := 0
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what); bad += int(not ok)
## Takes the club back this far and down at this speed, both as shares of full. stop: where the hands wait a while, before they go on at the speed then.
func swing(c: int, share: float, speed: float, stop := -INF, then := 0.0) -> Swing:
	var s := Swing.new(); s.club = Ball.CLUBS[c]; s.reset(); s.held = true
	var u := Swing.PUTT if s.club.putt else Swing.FULL; var back := s.max_back() * share; var wait := .4; var v := speed
	for i in 30: s.move(back / 30 / u, 0); for k in 4: s.step(1.0 / 240)
	for i in 12: for k in 4: s.step(1.0 / 240)
	for i in 900:
		if s.done: break
		if s.raw <= stop and wait > 0: wait -= 1.0 / 60; v = then
		else: s.move(-s.ref_speed() * v / 60 / u, 0)
		for k in 4: if not s.done: s.step(1.0 / 240)
	return s
func fly(s: Swing, off: float) -> Array:
	var b := Ball.new(); b.y = 0; s.off = off; var r := s.strike(b, 0, 0, 0, "fairway", 0); var way: Array[Vector2] = []; var v0 := atan2(b.vx, -b.vz)
	for i in 1500:
		b.fly(.01)
		if b.y < 0: break
		way.append(Vector2(b.x, -b.z))
	return [b.x, -b.z, way[way.bsearch_custom(Vector2(0, -b.z / 2), func(p: Vector2, q: Vector2) -> bool: return p.y < q.y)].x, v0, r]
func _ready() -> void:
	for c: int in [0, 6, Ball.PUTTER]:
		var n: String = Ball.CLUBS[c].n
		for v: float in [.3, .6, 1.0]:
			var s := swing(c, 1, v); fail(absf(s.rate - v) < .05, "%s, an even swing at %d%% counts as %d%%" % [n, v * 100, s.rate * 100])
		var most := 1.0 if c < Ball.PUTTER else .3
		var nudge := swing(c, 1, 1, most, .1); fail(nudge.done and nudge.rate < .25, "%s, fast down, stopped short and then a nudge: %d%%" % [n, nudge.rate * 100])
		if c == Ball.PUTTER: continue
		var full: float = fly(swing(c, 1, 1), 0)[1]; fail(fly(nudge, 0)[1] < full * .2, "which goes %d of %d m" % [fly(nudge, 0)[1], full])
		for side: float in [1, -1]:
			var s := swing(c, 1, 1); var a := fly(s, side * .063)
			fail(a[0] * side > full * .17 and a[2] * side < a[0] * side * .35 and a[3] * side < 0 and a[1] > full * .65, "%s, a bad %s: %d m aside, %d of them by halfway, and it still flies %d of %d m" % [n, "slice" if side > 0 else "hook", a[0], a[2], a[1], full])
			a = fly(s, side * .02); fail(a[0] * side > 2 and a[0] * side < 12, "a gentle one: %.1f m" % a[0])
		fail(absf(fly(swing(c, 1, 1), 0)[0]) < .5, "and a square one goes straight")
	print("problems: ", bad); get_tree().quit()
