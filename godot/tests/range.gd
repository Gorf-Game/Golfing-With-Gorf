extends Node
## Hits balls on the driving range through the real controls, alone and beside a made-up friend. godot --headless tests/range.tscn
var g: Node3D
var bad := 0
var n: Net
var id := ""
var with := Vector2.INF ## the mat the friend is at
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: bad += 1
func t(k: int) -> void:
	for i in k:
		if id and i % 4 == 0:
			var v := [with.x, 0, with.y, 0, -.05, with.x, Course.ground(with.x, with.y) + Ball.RADIUS, with.y, 30, 5, 320, 0, 0, 0, 0, 0, 0, 0, with.x, with.y]
			n.known[id].pres.p = {"r": float(g.party._round), "h": 0.0, "c": 0.0, "s": 0.0, "d": 0.0, "hl": 0.0, "t": 0.0, "y": 251.0, "k": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0], "o": [], "v": v.map(func(a: Variant) -> float: return float(a))}
		if id: g.party._process(1.0 / 60)
		g.tick(1.0 / 60)
func key(code: Key, down := true) -> void:
	var e := InputEventKey.new(); e.physical_keycode = code; e.keycode = code; e.pressed = down; g._unhandled_input(e)
func tap(code: Key) -> void: key(code); key(code, false)
func shot(share := 1.0) -> void:
	key(KEY_SPACE); t(80)
	var back: float = g.sw.max_back() * share / (Swing.PUTT if g.sw.club.putt else Swing.FULL)
	for i in 30: g.move(back / 30, 0); t(1)
	t(12)
	for i in 70:
		if g.sw.done: break
		g.move(-g.sw.ref_speed() * 1.02 / 60 / (Swing.PUTT if g.sw.club.putt else Swing.FULL), 0); t(1)
	key(KEY_SPACE, false)
func check_mark(from: float, what: String) -> void:
	t(1); fail(g.hud._aim_at.visible and absf(g.hud._aim_at.position.x / 320 - from) < .01, "the bar marks " + what)
func rest() -> void:
	for i in 2400:
		if not g.ball.moving and g.phase != "swing": return
		t(1)
func _ready() -> void:
	seed(3); g = load("res://main.tscn").instantiate(); add_child(g); g.introduced = true; g.set_process(false); g.party.set_process(false); Sfx.muted = true
	await get_tree().process_frame; await get_tree().process_frame
	var home: int = Course.id; var left: Array = g.scores.duplicate()
	g._menu("range"); for i in 10: await get_tree().process_frame
	fail(Course.mats.size() == 8 and g.phase == "aim", "the button takes you to a mat"); t(60)
	fail(g.ball.x == Course.mats[g.mat].x and Course.surface(g.ball.x, g.ball.z) == "fairway" and absf(g.ball.y - Course._mesh(g.ball.x, g.ball.z) - Bays.LIFT - Ball.RADIUS) < .001, "the ball lies on it")
	fail(g.club == Ball.IRON_7 and g.aim == 0, "a 7 iron, straight ahead")
	fail(g.ball.wind == Vector2.ZERO and g.hud.wind.text == "No wind" and not g.hud.arrow.visible, "no wind here")
	for h: Dictionary in Course.holes: # what you came to see
		var eye: Vector3 = g.eye; var clear := true; var top := Course.ground(h.pin.x, h.pin.y) + .3
		for i in range(1, 100): if Course.ground(lerpf(eye.x, h.pin.x, i / 100.0), lerpf(eye.z, h.pin.y, i / 100.0)) > lerpf(eye.y, top, i / 100.0): clear = false
		fail(clear and absf(h.pin.distance_to(Vector2(0, 300)) * Course.YD - Course.yards(h.n - 1)) < 5, "the %d yd green shows from the mat" % Course.yards(h.n - 1))
	g.aim = .1; g.aids(); shot(); rest()
	print(g.hud.big.text, " | ", g.hud.small.text.replace("\n", " / "), " | carry ", g.carry)
	fail(g.phase == "wait" and g.carry > 120 and g.longest > g.carry and "Carried" in g.hud.small.text, "it says how the ball did"); t(200)
	fail(g.phase == "aim" and g.in_hand and g.strokes == 0 and g.ball.x == Course.mats[g.mat].x and g.club == Ball.IRON_7 and absf(g.aim - .1) < 1e-4, "and there is the next, same club and line")
	fail("Ball 2" in g.hud.sub.text and "Longest" in g.hud.sub.text, g.hud.sub.text)
	g.set_club(0); shot(); t(100); fail(g.ball.moving, "a drive in the air"); tap(KEY_SPACE); t(40); fail(g.phase == "aim" and not g.ball.moving and g.club == 0, "a click fetches the next one at once")
	shot(); rest(); print(g.hud.big.text, " | ", g.hud.small.text.replace("\n", " / ")); fail(g.shots[-1].d > 190, "a drive goes %d yd" % (g.shots[-1].d * Course.YD)); t(200)
	var p: Feedback = g.hud.feedback # and the panel says how high it went
	g.set_wind(Vector2.ZERO); g.aim = 0.0; g.set_club(0); g.aids(); check_mark(.94, "all the way back"); shot(); check_mark(.95 / Swing.MOST, "a perfect speed"); rest(); fail(absf(p.launch - 10.5) < 1.5 and p.high > 25 and p.high < 35 and p.back > .99 and "back" not in g.hud.gauge.text, "a drive leaves at %.1f° and climbs %d yd, off a full backswing" % [p.launch, p.high * Course.YD]); var far: float = g.shots[-1].d; t(260)
	g.set_club(0); g.aids(); shot(.6); t(2); fail(p.back < .94 and "%d%% back" % roundi(p.back * 100) in g.hud.gauge.text, g.hud.gauge.text); rest(); fail(g.shots[-1].d < far - 10, "a perfect speed off a short backswing goes %d yd less" % ((far - g.shots[-1].d) * Course.YD)); t(260)
	g.set_club(Ball.PUTTER); g.aids(); t(2); fail(not g.hud._aim_at.visible, "a putt has no mark"); g.set_club(Ball.IRON_7)
	var hit := {}
	for i in 30: # a lot of balls, all ways
		g.set_club(i % 13); g.aim = randf_range(-.35, .35); g.aids(); shot(randf_range(.5, 1)); rest(); hit[Course.surface(g.ball.x, g.ball.z)] = true; t(260)
		if g.phase != "aim": fail(false, "stuck in " + g.phase); break
	print("balls ended on ", hit.keys()); fail(g.world.bays._next > 20, "they stay lying about")
	g.set_club(8); g.aids(); g._impact(); g.ball.x = 39; g.ball.z = 181; g.ball.y = -1.4; g.ball.vx = 0; g.ball.vz = 0; g.ball.vy = -5; rest(); t(10); fail(g.phase == "wait" and g.hud.big.text == "In the water" and g.relief.is_empty(), "in the pond"); t(220); fail(g.phase == "aim", "no penalty, just the next ball")
	g._impact(); g.ball.x = Course.holes[2].pin.x + .3; g.ball.z = Course.holes[2].pin.y; g.ball.y = Course.ground(g.ball.x, g.ball.z) + Ball.RADIUS; g.ball.vx = -.8; g.ball.vz = 0; g.ball.vy = 0; g.ball.rolling = true; g.ball.gripped = true; rest(); fail(g.hud.big.text == "In the hole", "it can go in"); t(260); fail(g.phase == "aim" and g.scores.is_empty(), "and nothing is scored")
	tap(KEY_TAB); fail(not g.held.card_up, "no scorecard")
	g.roam(false); g.yaw = 0.0; g.P = Vector3(Course.mats[6].x - .9, 0, Course.mats[6].y); t(5); fail(g.near_ball(), "another mat: " + g.hud.gauge.text); tap(KEY_SPACE); t(30); fail(g.phase == "aim" and Course.mat_at(g.ball.x, g.ball.z) == 6 and g.ball.x < Course.mats[6].x - .5 and g.club == 8, "you play from there, with the ball in front of you")
	var lay := Vector2(g.ball.x, g.ball.z); shot(.5); rest(); t(260); fail(g.phase == "aim" and Vector2(g.ball.x, g.ball.z) == lay, "and so does the next ball")
	g.sw.way = -1.0; g.roam(false); g.P = Vector3(Course.mats[6].x + 1.5, 0, Course.mats[6].y); t(2); tap(KEY_SPACE); fail(absf(g.ball.x - Course.mats[6].x - .3) < .01 and Course.mat_at(g.ball.x, g.ball.z) == 6, "a left-hander stays clear of the basket"); g.sw.way = 1.0; t(30)
	g.roam(false); g.P = Vector3(0, 0, 200); t(5); fail(not g.near_ball() and "mat" in g.hud.goal_text, g.hud.goal_text); tap(KEY_F); t(60); fail(g.phase == "aim" and g.mat == 6, "F takes you back to it")
	var q: Vector2 = Course.marks[1]; g.scope(true)
	for again in 3: # you stand behind the ball, so turning moves your eye a little
		var to: Vector3 = Vector3(q.x, Course.ground(q.x, q.y) + 1.3, q.y) - g.eye; g.aim = atan2(to.x, -to.z); g.pitch = atan2(to.y, Vector2(to.x, to.z).length()); t(60)
	fail(g.hud.scope.locked and absi(int(g.hud.scope.distance) - 85) < 4, "the rangefinder reads a loose flag: %s" % g.hud.scope.distance); g.scope(false)
	g._save(); fail(g.home == home and g._part_way().is_empty(), "your course is still the one you left")
	# with a friend
	n = Net.new(); n.me = Net.PRE + "p" + "5".repeat(24); n.up = true; g.party.net = n; g.party.name_ = "Me"; g.party.code = "KTRW"; id = Net.PRE + "p" + "7".repeat(24); with = Course.mats[4]
	n.known[id] = {pres = {"n": "Sam", "l": null}, seq = {}, links = [], seen = 0.0}
	g.party._put({e = 1, r = 0, st = "lobby", h = 0, c = Course.id, tp = true, mp = false, w = 7, pl = [n.me]}); g.party._sync(); g.party.play(); t(120)
	fail(g.phase == "aim" and g.mat != 4 and Course.mats.size() == 8, "a group: you have mat %d, Sam 4" % g.mat); fail(g.party._lines().size() == 2 and "251" in g.party._lines()[1][1], str(g.party._lines().map(func(l: Array) -> String: return l[1])))
	g.roam(false); g.P = Vector3(with.x - .9, 0, with.y); t(5); fail(not g.near_ball(), "Sam's mat is taken"); with = Course.mats[g.mat]; t(10); g.P = Vector3(0, 0, 250); t(5); tap(KEY_F); t(60); fail(g.phase == "aim" and g.ball.x != with.x, "if Sam takes yours you get another")
	shot(); rest(); t(200); fail(g.phase == "aim", "and you hit on")
	var off := 0.0 # the boards say how far it is, from whichever mat
	var boards: Array = g.world.bays.get_children().filter(func(o: Node) -> bool: return o is Label3D)
	for l: Label3D in boards: for m: Vector2 in Course.mats: off = maxf(off, absf(Course.hyp(l.position.x - m.x, l.position.z - m.y) * Course.YD - float(l.text)))
	fail(boards.size() == 6 and off < 5, "%d boards, right to %.1f yd from every mat" % [boards.size(), off])
	print("problems: ", bad); get_tree().quit()
