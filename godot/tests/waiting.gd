extends Node
## Practice swings while the others play: where you stand, without a ball, and without a word about it to whoever is up. godot --headless tests/waiting.tscn, or with "-- <folder>" in a window for pictures. It overwrites the saved settings: give it an XDG_DATA_HOME of its own.
var g: Node3D
var n: Net
var ann := Net.PRE + "p" + "3".repeat(24)
var bad := 0
var to := ""
func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: bad += 1
func t(secs := .1) -> void:
	for i in maxi(1, roundi(secs * 60)): g.party._process(1.0 / 60); g.tick(1.0 / 60)
func key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = code; e.keycode = code; e.pressed = down; g._unhandled_input(e)
func snap(name: String) -> void:
	if not to: return
	RenderingServer.render_loop_enabled = true
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [to, name]); RenderingServer.render_loop_enabled = false
## Ann, this far short of the pin.
func put(s: int, far: float, busy := false) -> void:
	var h: Dictionary = Course.holes[0]
	var b: Vector2 = h.pin + Vector2(h.tx - h.gx, h.tz - h.gz).normalized() * far
	var v := [b.x, 0, b.y, 0, 0, b.x, Course.ground(b.x, b.y), b.y, b.x + 4, Course.ground(b.x, b.y), b.y, 0, 0, 0, 0, 0, 0, 0, b.x, b.y]
	n.known[ann].pres.p = {"r": float(g.party._round), "h": 1.0 if busy else 0.0, "b": 1.0 if busy else 0.0, "c": 6.0, "s": float(s), "d": 0.0, "hl": 0.0, "t": 0.0, "q": "", "k": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0], "o": [], "v": v.map(func(a: Variant) -> float: return float(a))}
func me(s: int, far: float) -> void:
	var h: Dictionary = Course.holes[0]
	g.scores.clear(); g._timers.clear(); g.hole = 0; g.new_hole(); g.strokes = s; g.in_hand = s == 0
	if s:
		var b: Vector2 = h.pin + Vector2(h.tx - h.gx, h.tz - h.gz).normalized() * far
		g._put_ball(b.x, b.y)
	g.setup(); t(.6)
func swing() -> bool:
	g.press(); t(1.2)
	var putt: bool = g.sw.club.putt
	for i in 30: g.move((5 if putt else 12) * g.sw.way, 0); t(.01)
	var i := 0
	while not g.sw.done and i < 200: g.move((-14 if putt else -28) * g.sw.way, 0); t(.01); i += 1
	return g.sw.done
func state() -> Array:
	var b: Ball = g.ball
	return [b.x, b.y, b.z, b.moving, g.strokes, g.shots.size(), g.scores.size(), g.in_hand, g.party.hit.duplicate(), g.hole, g.lined.duplicate()]
func feet() -> Vector2: return Vector2(g.P.x, g.P.z)
## What the others are told.
func told() -> Dictionary: g.party._tell(); return JSON.parse_string(JSON.stringify(n.mine.p))
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args(); if a: to = a[0]
	g = load("res://main.tscn").instantiate(); add_child(g); g.introduced = true; g.set_process(false); g.party.set_process(false); Sfx.muted = true
	if to: get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 720); g._scale(); g.quality = 1; g._options()
	for i in 5: g.tick(1.0 / 60)
	g.sw.learns = false
	n = Net.new(); n.me = Net.PRE + "p" + "5".repeat(24); n.up = true; g.party.net = n; g.party.name_ = "Me"
	n.known[ann] = {pres = {"n": "Ann"}}
	g.party.host = true
	g.party._put({e = 1, r = 1, st = "play", h = 0, c = 0, tp = true, mp = false, w = 7, pl = [n.me, ann]}); g.party._sync(); t(1.5)
	put(0, 300); t(.3)
	for q: Array in [["beside your ball", 1, 150.0], ["on the tee", 0, 0.0], ["on the green", 3, 6.0]]:
		var name: String = q[0]
		for way: float in ([1.0, -1.0] if q[1] == 1 else [1.0]):
			var l := Look.new(); l.v.lefty = 0 if way > 0 else 1; g.dress(l)
			put(1, 400); me(q[1], q[2])
			if q[1] == 0: put(0, 300); g.party.g.pl = [ann, n.me]; t(.2)
			check(g.phase == "roam" and not g.party.my_turn(), name + ": Ann is up, so you stand and wait")
			check(g.hud._practice.modulate.a == 1 and "practice swing" in g.hud._practice.text, "and it says that you can practise")
			var was := state(); var stood := feet(); var turn: Dictionary = g.party.turn()
			key(KEY_T); t(.5); check(g.loose() and g.phase == "aim" and Vector2(g.eye.x, g.eye.z).distance_to(stood) < .05, name + ": T gives you a club where you stand (%s)" % Ball.CLUBS[g.club].n)
			check(not g._ring.visible and not g._aim_line.visible and not g.hud.spot.visible and not g.hud.spin.visible and not g.teed(), "with nothing to aim at")
			if way > 0: await snap("ready " + name)
			check(swing() and state() == was, name + ": the club comes through, and the ball, the score and your next shot stay as they were")
			check(g.sw.rate > .3 and g.hud.feedback.struck and g.hud.big.text == "Practice swing", "you can read how it was: " + g.hud.small.text)
			var seen := Other.check(told())
			check(seen.h == 1 and not seen.b and seen.s == q[1] and seen.hand == (q[1] == 0) and Vector2(seen.v[Other.OX], seen.v[Other.OZ]).distance_to(stood) < 1.2 and seen.v[Other.A] != 0, "the others see it, and not as a shot")
			check(g.party.turn().id == turn.id and not g.party.turn().busy, "Ann is still up")
			if way > 0: await snap("through " + name)
			t(3); check(g.phase == "aim" and g.loose() and swing() and state() == was, name + ": and again"); t(3)
			g.set_club(4); g.aim += 1; t(.1); check(g.club == 4, "with another club, and another way round")
			g.press(); t(.8)
			put(2, 1.0 if q[1] else 100.0); t(.3)
			if g.party.my_turn(): check(g.loose() and g.phase == "swing", name + ": your turn comes, and you may finish a swing")
			g.release(); t(1.5); check(not g.practice and g.phase == "aim" and state().slice(3 if q[1] == 0 else 0, 9) == was.slice(3 if q[1] == 0 else 0, 9) and Vector2(g.ball.x - was[0], g.ball.z - was[2]).length() < .1 and Vector2(g.eye.x - g.ball.x, g.eye.z - g.ball.z).length() < 4, name + ": then you are over your ball, for real (%s)" % g.phase)
			check(g.club == was[10].club and is_equal_approx(g.aim, was[10].aim), "with the club and the line you had")
			g.press(); t(1); check(g.phase == "swing" and not g.practice, "and you can play"); g.release(); t(1)
			if q[1] == 0: g.party.g.pl = [n.me, ann]
	g.dress(Look.new())
	# anywhere else
	put(1, 400); me(1, 150); g.P += Vector3(20, 0, 0); t(.3); var far := feet(); key(KEY_T); t(.4); check(g.loose() and swing(), "far from your ball too")
	put(2, 1); t(2); check(not g.practice and g.phase == "roam" and feet().distance_to(far) < .3, "when it is your turn you stand there again")
	key(KEY_T); t(.3); check(g.loose() and swing(), "you can still practise there on your turn"); t(3); check(g.loose(), "for as long as you like"); key(KEY_T); check(g.phase == "roam", "until T again")
	put(1, 400); me(1, 150); key(KEY_T); t(.3); g.roam(false); t(.1); check(not g.practice and g.phase == "roam", "walking off ends it")
	g.hopping = true; t(.15); if g.airborne: key(KEY_T); check(not g.practice, "not in the air")
	t(2); g.show_card(true); key(KEY_T); check(not g.practice, "nor with the scorecard out"); g.show_card(false)
	key(KEY_T); t(.3); g._put_ball(g.ball.x + 5, g.ball.z); g.walk(Callable()); t(1); check(not g.practice and not g.loose(), "being put somewhere else ends it")
	# a friend who practises, as you see them
	var o: Other = g.party.players[ann]
	put(1, 150); me(1, 120); t(.5); key(KEY_T); t(.4); swing(); t(.3); var news: Dictionary = told(); key(KEY_T); t(.1)
	news.v[Other.BX] += 30.0; n.known[ann].pres.p = news; t(1)
	check(o.news.h == 1 and o._gaze.dot(Vector3(sin(o.v[Other.AIM]), 0, -cos(o.v[Other.AIM]))) > .8, "a friend who practises looks along the swing, not at a ball far away")
	g.P = Vector3(o.v[Other.OX], 0, o.v[Other.OZ]) + Vector3(cos(o.v[Other.AIM]), 0, sin(o.v[Other.AIM])) * 4; g.yaw = atan2(o.v[Other.OX] - g.P.x, -(o.v[Other.OZ] - g.P.z)); g.tilt = -.1; g.phase = "roam"; g._aside = Vector3.INF; t(1.5); await snap("friend")
	print("problems ", bad); get_tree().quit(1 if bad else 0)
