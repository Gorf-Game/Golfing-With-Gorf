extends Node
## A friend's golfer through the whole swing, as slowly and as fast as anybody swings, whatever their size: the hands stay on the club, and the body on its feet.
## godot --headless tests/swings.tscn. For pictures see tests/finish.tscn.
var bad := 0
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: bad += 1
func _ready() -> void:
	Course.use(0)
	var h: Dictionary = Course.holes[0]
	for sex in 2:
		for height: int in [0, 6, 12, 23, Look.TALL.size() - 1]:
			for weight: int in [0, 10, 20]:
				var l := Look.new(); l.v.merge({sex = sex, height = height, weight = weight}, true)
				var p := Other.new(0, ""); add_child(p); p.set_process(false); p.dress(l.pack())
				var off := 0.0; var low := 9.0; var where := ""; var there := ""
				for club: int in [0, 3, 6, 10, Ball.PUTTER]:
					var sw := Swing.new(); sw.club = Ball.CLUBS[club]
					for pace: float in [1.0, 6.0]: # shares of full power
						sw.reset(); sw.held = true
						for i in 200:
							if i < 90: sw.move(sw.max_back() / (Swing.PUTT if sw.club.putt else Swing.FULL) / 60, 0)
							else: sw.move(-sw.ref_speed() * pace / 60 / (Swing.PUTT if sw.club.putt else Swing.FULL), 0)
							for k in 4: sw.step(1.0 / 240)
							if i % 3: continue
							p.news = {h = 1, c = club, hand = false, q = "", r = 1, hl = 0}
							p.v = [h.tx, 0, h.tz, 0, 0, h.tx, Course.ground(h.tx, h.tz) + .02, h.tz, 900, 0, 900, 0, 0, sw.a, sw.hand, 1, 0, sw.off, h.tx, h.tz]
							p._pose(1.0 / 20)
							var body: Hero = p.body
							var say := "club %d, pace %.0f, club at %.1f, hands at %.1f" % [club, pace, sw.a, sw.hand]
							var o: float = maxf(body.missed[0], body.missed[1]); if o > off: off = o; where = say
							var y: float = (body._pos["pelvis"].y - Course.ground(h.tx, h.tz)) / body.tall; if y < low: low = y; there = say
				fail(off < .05 and low > .72, "%s, %d cm, build %d: hands at most %.1f cm off (%s), hips at least %.2f m up (%s)" % [["man", "woman"][sex], Look.TALL[height], weight, off * 100, where, low, there])
				p.free()
	for fall: float in [.4, .2, -.35]: # with the ball that much below the feet, or above them, a metre away
		var at := _slope(fall)
		for height: int in [0, 23, Look.TALL.size() - 1]:
			var l := Look.new(); l.v.height = height
			var p := Other.new(0, ""); add_child(p); p.set_process(false); p.dress(l.pack())
			var off := 0.0; var low := 9.0
			for a: float in [0, .5, 1, 2, 3.3, -.5, -1, -2, -3.5]:
				p.news = {h = 1, c = 3, hand = false, q = "", r = 1, hl = 0}
				p.v = [at.x, 0, at.y, 0, 0, at.x, Course.ground(at.x, at.y) + .02, at.y, 900, 0, 900, 0, 0, a, a, 1, 0, 0, at.x, at.y]
				p._pose(1.0 / 20)
				var body: Hero = p.body; var hip: Vector3 = body._pos["pelvis"]
				off = maxf(off, maxf(body.missed[0], body.missed[1])); low = minf(low, (hip.y - Course.ground(hip.x, hip.z)) / body.tall)
			fail(off < .05 and low > (.52 if fall > .3 else .68), "ground that falls %.2f to the ball, %d cm: hands at most %.1f cm off, hips at least %.2f m up" % [fall, Look.TALL[height], off * 100, low]); p.free()
	print("problems %d" % bad); get_tree().quit(bad)

## The steepest place up to this, across a shot that goes along -z.
func _slope(fall: float) -> Vector2:
	var most := -1.0; var at := Vector2.ZERO; seed(4)
	for i in 60000:
		var q: Dictionary = Course.holes[i % 18]
		var t := Vector2(lerpf(q.tx, q.gx, randf()), lerpf(q.tz, q.gz, randf())) + Vector2(randf_range(-60, 60), randf_range(-60, 60))
		if Course.is_wet(t.x, t.y) or Course.is_out(t.x, t.y): continue
		var is_ := (Course.ground(t.x - .8, t.y) - Course.ground(t.x, t.y)) / .8 * signf(fall)
		if is_ <= absf(fall) and is_ > most: most = is_; at = t
	return at
