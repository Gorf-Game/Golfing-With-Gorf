extends Node
## What the wind does to a shot, played with the real controls, and whether the arrow points the way it blows. godot --headless tests/wind.tscn
var g: Node3D
var bad := 0
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what); bad += int(not ok)
func t(n: int) -> void: for i in n: g.tick(1.0 / 60)
func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; g._unhandled_input(e)
## A full, straight shot: where it first comes down, right of the line and along it, in yards. wind: across to the right and from behind, in mph.
func hit(club: int, wind: Vector2) -> Vector2:
	g._timers.clear(); g.hole = 0; g.new_hole(); g.lined = {}; g.phase = "aim"; g.in_hand = false; g.ball.x = 0; g.ball.z = 0; g.setup(); g.set_club(club); t(3)
	var o := Vector2(g.ball.x, g.ball.z); var f := Vector2(sin(g.aim), -cos(g.aim)); var r := Vector2(-f.y, f.x); var down := []
	g.set_wind((r * wind.x + f * wind.y) / 2.237); t(1)
	if wind: fail(Vector2(sin(g.hud.arrow_angle), cos(g.hud.arrow_angle)).dot(wind.normalized()) > .99, "the arrow points where it blows") if club == 0 else null
	var hear := func(_s: String, _v: float, p: Vector3, _d: float) -> void: down.append(Vector2(p.x, p.z))
	g.ball.bounced.connect(hear); key(KEY_SPACE, true); t(80)
	for i in 30: g.move(g.sw.max_back() / .0098 / 30, 0); t(1)
	t(12)
	for i in 70:
		if g.sw.done: break
		g.move(-g.sw.ref_speed() * .985 / 60 / .0098, 0); t(1)
	key(KEY_SPACE, false); var n := 0
	while g.ball.moving and not down and n < 900: t(1); n += 1
	g.ball.bounced.disconnect(hear)
	var d: Vector2 = (down[0] if down else Vector2(g.ball.x, g.ball.z)) - o
	return Vector2(d.dot(r), d.dot(f)) * Course.YD
## One wind for a round, a little different on each hole, and another one the next time.
func steady() -> void:
	var turn := 0.0; var change := 0.0; var same := 0; var ways := [0, 0, 0, 0]
	for w in range(1, 2001):
		var a: Vector2 = g.blow(w, 0)
		ways[posmod(floori(a.angle() / (PI / 2)), 4)] += 1
		for h in range(1, 18):
			var b: Vector2 = g.blow(w, h)
			turn = maxf(turn, absf(rad_to_deg(a.angle_to(b)))); change = maxf(change, maxf(a.length(), b.length()) / minf(a.length(), b.length()) - 1); same += int(a.is_equal_approx(b))
	fail(turn > 5 and turn <= 16.01 and change <= .18 and same == 0, "within a round it turns %.0f degrees and changes %.0f%% at most" % [turn, change * 100])
	fail(ways.min() > 400, "rounds have wind from every side: %s" % [ways])
## The real game: from hole to hole, playing a hole again, leaving and coming back, and a new round.
func again() -> void:
	g.weather = g._new_weather(); g.scores.clear(); g.hole = 0; g.new_hole(); var first: Vector2 = g.ball.wind; var was: int = g.weather
	g.new_hole(); fail(g.ball.wind == first, "the first hole again has the same wind")
	g.scores.assign([4, 5]); g.hole = 2; g.new_hole(); var third: Vector2 = g.ball.wind
	fail(third != first and absf(first.angle_to(third)) < deg_to_rad(16.1), "the third is close to it: %.1f and %.1f mph" % [first.length() * 2.237, third.length() * 2.237])
	g._save(); g.weather = 0; g._load(); g._take_up()
	fail(g.hole == 2 and g.weather == was and g.ball.wind == third, "a round you come back to has the wind it had")
	g.phase = "aim"; g.new_round(); fail(g.weather != was and g.weather == g.rounds[Course.id].wind, "a new round has another")
	g.rounds[Course.id].merge({scores = [], mid = [], wind = 5}, true); g._take_up(); fail(g.weather != 5, "so has one not started yet")
	g.rounds[Course.id].merge({scores = [4], mid = [], wind = 0}, true); g._take_up(); fail(g.weather > 0 and g.hole == 1, "a round kept before this gets one")
func _ready() -> void:
	seed(2); g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go")
	for c: int in [0, 6, 9, 11]:
		var o := hit(c, Vector2.ZERO)
		for mph: float in [5.0, 10.0, 15.0, 20.0]:
			var i := hit(c, Vector2(0, -mph)); var b := hit(c, Vector2(0, mph)); var s := hit(c, Vector2(mph, 0))
			if mph == 10: fail(i.y - o.y < -5 and b.y - o.y > 3 and s.x - o.x > 4, "%s feels it from every side" % Ball.CLUBS[c].n)
			print("%-15s %2d mph  still %3.0f   into it %+.0f   behind %+.0f   across %+.0f" % [Ball.CLUBS[c].n, mph, o.y, i.y - o.y, b.y - o.y, s.x - o.x])
	var blows := range(1000).map(func(i: int) -> float: return g.breeze(i / 999.0) * 2.237)
	var bands := [0, 0, 0, 0]
	for w in range(1, 20001): bands[clampi(floori(g.blow(w, w % 18).length() * 2.237 / 5), 0, 3)] += 1
	fail(bands[3] < bands[0] and bands[0] < bands[2] and bands[2] < bands[1], "3 to 5, 5 to 10, 10 to 15, 15 to 20 mph: %s %%" % [bands.map(func(n: int) -> float: return n / 200.0)])
	fail(blows[0] > 2 and blows[500] > 8 and blows[500] < 11 and blows[999] < 21, "from %.0f to %.0f mph, half of the rounds above %.0f" % [blows[0], blows[999], blows[500]])
	steady(); again()
	print("problems: ", bad); get_tree().quit()
