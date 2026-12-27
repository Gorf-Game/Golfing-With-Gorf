extends Node
## The driver off the ground, beside the 3 wood and the driver from a tee: how high, how far, and what a miss costs. godot --headless tests/deck.tscn
class Flat extends Ball: ## a ball on an endless flat fairway
	func _ground(_x: float, _z: float) -> float: return 0.0
	func _surface(_x: float, _z: float) -> String: return "fairway"
	func _slope(_x: float, _z: float) -> Vector2: return Vector2.ZERO
var bad := 0
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what); bad += int(not ok)

## A full swing that is off line by this many metres, at this speed. Returns the height in metres, and the carry, the whole length and how far it ends up to the right, in yards.
func hit(c: Dictionary, lie: String, off := 0.0, rate := 1.0, mess := 0.0, way := 1.0) -> Vector4:
	var w := Swing.new(); w.club = c; w.way = way; w.top = w.max_back(); w.rate = rate; w.off = off
	var b := Flat.new(); b.y = Ball.RADIUS; w.strike(b, 0, 0, 0, lie, mess)
	var high := 0.0; var down := []
	b.bounced.connect(func(_s: String, _v: float, p: Vector3, _d: float) -> void: down.append(-p.z))
	while b.moving and b.time < 44: b.step(1.0 / 240); high = maxf(high, b.y)
	return Vector4(high, (down[0] if down else 0.0) * Course.YD, -b.z * Course.YD, b.x * Course.YD)

func _ready() -> void:
	Course.pin = Vector2(9000, 9000)
	var deck := Ball.shaped(0, Ball.shots(0, "fairway")[0])
	fail(deck.get("shot") == "deck" and Ball.shots(0, "fairway", true) == ["normal"] and Ball.shaped(0, "normal") == Ball.CLUBS[0], "the driver is only another club without a tee")
	var tee := Ball.CLUBS[0]; var wood := Ball.CLUBS[1]
	if OS.get_cmdline_user_args(): # the whole table
		for lie: String in ["fairway", "rough", "deep", "sand", "desert"]:
			for c: Dictionary in [tee, deck, wood]:
				for q: Vector2 in [Vector2(0, 1), Vector2(.01, 1), Vector2(.015, 1), Vector2(.02, 1), Vector2(.03, 1), Vector2(.045, 1), Vector2(0, 1.08), Vector2(0, 1.15)]:
					var h := hit(c, lie, q.x, q.y)
					print("     %-8s %-24s off %.3f speed %.2f: %4.1f m high, carries %3.0f, in all %3.0f, %3.0f to the right" % [lie, c.n, q.x, q.y, h.x, h.y, h.z, h.w])
	var d := hit(deck, "fairway"); var t := hit(tee, "fairway"); var w := hit(wood, "fairway")
	fail(d.x < t.x * .85 and d.x < w.x * .85, "a clean one flies lower: %.0f m, %.0f from a tee, %.0f with a 3 wood" % [d.x, t.x, w.x])
	fail(d.z > w.z + 8 and d.z <= t.z, "and goes further than a 3 wood, but not than from a tee: %.0f, %.0f and %.0f yd" % [d.z, w.z, t.z])
	fail(d.z - d.y > t.z - t.y and d.z - d.y > w.z - w.y, "it runs on more: %.0f yd, %.0f from a tee, %.0f with a 3 wood" % [d.z - d.y, t.z - t.y, w.z - w.y])
	fail(hit(deck, "fairway", 0, 1.05).z > hit(wood, "fairway", 0, 1.1).z, "even beside a 3 wood swung as hard as it can take")
	var was := d
	for off: float in [.01, .015, .02, .03, .045]:
		var h := hit(deck, "fairway", off); var o := hit(wood, "fairway", off); var l := hit(deck, "fairway", off, 1, 0, -1)
		fail(h.z < was.z and d.z - h.z > 2 * (w.z - o.z), "off line by %.3f it loses %.0f yd, a 3 wood %.0f" % [off, d.z - h.z, w.z - o.z])
		fail(absf(h.w + l.w) < .5 and absf(h.z - l.z) < .5, "the same for a left-hander, the other way round")
		if off <= .03: fail(h.w / h.z > o.w / o.z * 1.3 and h.w > 0, "and it bends more: %.0f yd in %.0f, a 3 wood %.0f in %.0f" % [h.w, h.z, o.w, o.z])
		was = h
	fail(hit(deck, "fairway", .015).z < w.z, "a small miss is worse than the 3 wood would have been")
	fail(was.z < 60 and was.x < .5, "a bad one is topped: %.0f yd along the ground" % was.z)
	fail(hit(deck, "fairway", 0, 1.15).z < hit(wood, "fairway", 0, 1.15).z, "swinging too hard costs more than it gives")
	var luck := [hit(deck, "fairway", .015, 1, -.5).z, hit(deck, "fairway", .015, 1, .5).z]
	fail(luck[0] > luck[1] and luck[0] - luck[1] < 40 and hit(deck, "fairway", 0, 1, .5).z == d.z, "luck makes a miss a little better or worse (%.0f to %.0f yd), and never spoils a clean one" % luck)
	for lie: String in ["rough", "deep", "sand", "desert"]: fail(hit(deck, lie).z < hit(wood, lie).z * .9, "a poor choice from %s: %.0f yd, a 3 wood %.0f" % [lie, hit(deck, lie).z, hit(wood, lie).z])
	# in the game
	var g: Node3D = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go"); g.set_wind(Vector2.ZERO)
	g.set_club(0); g.tick(1.0 / 60)
	fail(g.shot_now() == "normal" and g.risks().is_empty() and g._risk.mesh == null, "from the tee nothing is different")
	g.lined = {}; g.strokes = 1; g.in_hand = false; g.ball.x = 5; g.ball.z = -150; g.setup(); g.set_club(1); g.tick(1.0 / 60)
	fail(g.risks().is_empty(), "nor with a 3 wood")
	g.set_club(0); g.tick(1.0 / 60)
	fail(g.shot_now() == "deck" and g.risks().size() == 2 and g._risk.mesh != null and g._risk.visible, "off the ground the outline is there")
	fail("small miss" in g.hud.gauge.text and "small miss" in g.hud.sub.text, g.hud.gauge.text)
	g.set_club(1); g.tick(1.0 / 60); fail(g._risk.mesh == null, "and it goes away with the club")
	print("problems: ", bad); get_tree().quit()
