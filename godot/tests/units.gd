extends Node
## Feet for a ball on the green, yards for everything else, however near. godot --headless tests/units.tscn
var g: Node3D
var bad := 0
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: bad += 1
func t(n: int) -> void: for i in n: g.tick(1.0 / 60)

## Puts the ball down there, lines you up and looks at the flag through the rangefinder.
func read(at: Vector2, club: int) -> void:
	g._timers.clear(); g.phase = "aim"; g.in_hand = false; g.lined = {}; g.strokes = 1
	g.ball.moving = false; g.ball.x = at.x; g.ball.z = at.y; g.setup(); g.set_club(club); t(60)
	g.scope(true)
	for again in 3:
		var to: Vector3 = Vector3(Course.pin.x, Course.ground(Course.pin.x, Course.pin.y) + 1.3, Course.pin.y) - g.eye
		g.aim = atan2(to.x, -to.z); g.pitch = atan2(to.y, Vector2(to.x, to.z).length()); t(40)

func _ready() -> void:
	g = load("res://main.tscn").instantiate(); add_child(g); g.introduced = true; g.set_process(false); g.scores.clear(); g.hole = 4; g.new_hole(); g._menu("go"); g.set_wind(Vector2.ZERO)
	var on := Vector2.INF; var off := Vector2.INF
	for i in 64:
		for d: float in [6.0, 8.0, 10.0, 12.0, 14.0, 16.0]:
			var p := Course.pin + Vector2.from_angle(i * TAU / 64) * d
			var s := Course.surface(p.x, p.y)
			if s == "green" and not on.is_finite() and d >= 8: on = p
			if s in ["fairway", "rough"] and not off.is_finite(): off = p
	fail(on.is_finite() and off.is_finite(), "places to try, %s on the green and %s off it" % [on, off])
	read(off, Ball.PUTTER - 1)
	var s: Control = g.hud.scope
	var far := off.distance_to(Course.pin)
	fail(s.locked and s.unit == "YD" and absf(float(s.distance) - far * Course.YD) < 2, "a chip of %.1f m reads %s %s, plays %s" % [far, s.distance, s.unit, s.plays])
	g.scope(false); t(20)
	fail(" yd" in g.hud.gauge.text and " ft" not in g.hud.gauge.text, "chipping: " + g.hud.gauge.text)
	fail(" yd" in Course.pin_text(off.x, off.y), "off the green it is " + Course.pin_text(off.x, off.y))
	read(on, Ball.PUTTER)
	far = on.distance_to(Course.pin)
	fail(s.locked and s.unit == "FT" and absf(float(s.distance) - far * Course.FT) < 4, "a putt of %.1f m reads %s %s, plays %s" % [far, s.distance, s.unit, s.plays])
	g.scope(false); t(20); g.press(); t(80)
	for i in 20: g.move(2, 0); t(1)
	fail(" ft" in g.hud.gauge.text and " yd" not in g.hud.gauge.text, "putting: " + g.hud.gauge.text)
	fail(Course.dist_text(25, true) == "82 ft" and Course.dist_text(5) == "5 yd", "a long putt stays in feet, a short chip in yards")
	g.phase = "aim"; g.setup(); t(5)
	# the scorecard tells each shot the same way
	g.shots.assign([{c = Ball.PUTTER - 1, n = "Wedge", d = 10.0, to = "Green"}, {c = Ball.PUTTER, n = "Putter", d = 5.0, to = "Green"}])
	g.show_card(true)
	fail("11 yd" in g.held.card.shots[0] and "16 ft" in g.held.card.shots[1], str(g.held.card.shots))
	print("problems ", bad); get_tree().quit()
