extends Node
## The scorecard and the map in the buggy: that they say what the round says, and are drawn only when something changed.
## godot --headless tests/dash.tscn, or in a window with "-- <folder> [size, such as 1920x1080]" for pictures.
var g: Node3D
var to := ""
var bad := 0
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: bad += 1
func t(n: int) -> void: for i in n: g.party._process(1.0 / 60); g.tick(1.0 / 60)
func snap(name: String) -> void:
	if not to: return
	RenderingServer.render_loop_enabled = true
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [to, name]); RenderingServer.render_loop_enabled = false
func sit(x: float, z: float, yaw: float) -> void:
	g.phase = "roam"; g.buggy.x = x; g.buggy.z = z; g.buggy.yaw = yaw; g.buggy.halt(); g.buggy.snap = true
	g.P = Vector3(x - 1.3, Course.ground(x, z) + 1.66, z); g._land(); t(2); g.ride(); g.yaw = yaw; g.tilt = -.07; t(30)
func play(hole: int, scores: Array, strokes: int, far: float) -> void: # with the ball so far along the hole
	g._timers.clear(); g.scores.assign(scores); g.hole = hole; g.new_hole(); g.strokes = strokes
	var h: Dictionary = Course.holes[hole]; var p: Array = Course.along(h, far)
	g.in_hand = strokes == 0; g.ball.moving = false; g.ball.x = p[0]; g.ball.z = p[1]; g.ball.y = Course.ground(p[0], p[1])
	var q: Array = Course.along(h, maxf(far - 25, 4)); sit(q[0] + 6, q[1], atan2(p[0] - q[0], q[1] - p[1]))
func friends(n: int, scores: Array) -> void:
	var net := Net.new(); net.me = Net.PRE + "p" + "5".repeat(24); net.up = true; g.party.net = net; g.party.name_ = "George"; g.party.code = "KTRW"
	var ids := [net.me]
	for i in n:
		var id := Net.PRE + "p" + str(i + 1).repeat(24); ids.append(id)
		net.known[id] = {pres = {"n": ["Sam", "Priya", "Christopher"][i], "l": null}, seq = {}, links = [], seen = 0.0}
	g.party._put({e = 1, r = 0, st = "lobby", h = 0, c = Course.id, tp = true, mp = false, w = 7, pl = ids}); g.party._sync(); g.party.play(); t(3)
	for i in n:
		var x: float = Course.holes[5].tx + 9 * i - 8; var z: float = Course.holes[5].tz + 30
		net.known[ids[i + 1]].pres.p = {"r": float(g.party._round), "h": 2.0, "c": 6.0, "s": 2.0, "d": 0.0, "hl": 5.0, "t": 0.0, "q": "", "k": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0], "o": scores[i].map(func(n: int) -> float: return float(n)), "v": [x, 0, z, 0, 0, x, -50, z, x + 3, Course.ground(x, z), z, 0, 0, 0, 0, 0, 0, 0, x, z].map(func(a: Variant) -> float: return float(a))}
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args(); if a: to = a[0]
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.party.set_process(false); Sfx.muted = true
	if to:
		var s := (a[1] if a.size() > 1 else "1600x900").split_floats("x")
		get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(s[0], s[1]); g._scale(); g.quality = 1; g._options()
	g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go"); t(30)
	var card: DashCard = g.dash.card; var map: HoleMap = g.dash.map
	play(3, [4, 2, 6], 1, 200.0)
	fail(g.phase == "drive" and card.players.size() == 1 and card.players[0].s == [4, 2, 6] and card.players[0].now == 1 and card.hole == 3, "alone, the card has your scores so far")
	fail(map.hole == 3 and map.pin == Course.pin and map.ball.is_equal_approx(Vector2(g.ball.x, g.ball.z)), "the map shows the fourth, with the pin and your ball")
	await snap("alone")
	var n: int = g.dash.drawn; t(120); fail(g.dash.drawn == n, "nothing is drawn while nothing changes")
	g.scores.append(5); t(20); fail(g.dash.drawn > n and card.players[0].s == [4, 2, 6, 5], "a new score is on it at once"); g.scores.pop_back()
	n = g.dash.drawn; g.buggy.x += 60; t(20); fail(g.dash.drawn > n, "driving moves you on the map")
	g.phase = "roam"; g.P = Vector3(g.buggy.x + 30, g.P.y, g.buggy.z); t(30); n = g.dash.drawn; g.buggy.x -= 10; t(30); fail(g.dash.drawn == n, "from far away it is left alone")
	for c in Courses.ALL.size() if a.size() < 3 else 0: # every hole of every course fits on the screen, the green above the tee
		Course.use(c); map.cart = Vector2(Course.holes[0].tx, Course.holes[0].tz); var out := 0
		for i in Course.holes.size():
			map.hole = i; map._fit(); var h: Dictionary = Course.holes[i]
			var room := Rect2(Vector2(HoleMap.WIDE, 0), map.size - Vector2(HoleMap.WIDE, 0))
			var tee := map.place(Vector2(h.tx, h.tz)); var green := map.place(Vector2(h.gx, h.gz))
			if not room.has_point(green) or not Course.mats and (not room.has_point(tee) or green.y > tee.y - 60): out += 1; print("  ", i + 1, tee, green)
		fail(out == 0, "every hole of %s fits" % Course.about.name)
	g._build(Courses.ALL.find_custom(func(c: Dictionary) -> bool: return c.has("mats"))); g.scores.clear(); g.hole = 0; g.new_hole(); g.hits = 12; g.longest = 251.0
	sit(Course.mats[3].x + 1, Course.mats[3].y - 9, 0.0); fail(card.players.is_empty() and card.range_words[0] == "Balls hit: 12", "on the range, how many balls and the longest"); await snap("range")
	if to: g.dash._views[0].get_texture().get_image().save_png(to + "/range_map.png")
	g._build(0)
	friends(3, [[4, 3, 5, 4, 5], [5, 4, 4, 3, 6], [7, 3, 8, 5, 4]]); play(5, [4, 2, 6, 5, 3], 1, 160.0); t(300)
	fail(card.players.map(func(p: Dictionary) -> String: return p.n) == ["George", "Sam", "Priya", "Christopher"] and card.players[3].s == [7, 3, 8, 5, 4], "with friends, everybody's scores")
	fail(map.others.size() == 3, "and where they are"); await snap("friends")
	if to:
		for v in 2: g.dash._views[v].get_texture().get_image().save_png("%s/friends_%s.png" % [to, ["map", "card"][v]])
	g.party.g.mp = true; t(30); fail(not card.tally.is_empty(), "in match play, who won which hole"); await snap("match")
	g.yaw += .5; g.tilt = -.25; g.aboard = g.party.players.keys()[0]; g.party.players[g.aboard].buggy.visible = true; g._cart_yaw = g.cart().yaw; g._cart_at = Vector2(g.cart().x, g.cart().z)
	fail(map.cart != Vector2(g.cart().x, g.cart().z), "a friend's buggy is somewhere else"); g._tell_dash(); fail(map.cart == Vector2(g.cart().x, g.cart().z), "in it, the map shows where that one is"); g.aboard = ""
	print("problems: ", bad); get_tree().quit()
