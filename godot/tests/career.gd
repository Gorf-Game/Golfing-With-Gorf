extends Node
## Your career: what is written down, and what is worked out from it. godot --headless tests/career.tscn, or with "-- <folder> [a career.jsonl]" in a window for pictures.
var g: Node3D
var bad := 0
var to := ""
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what); bad += int(not ok)
func t(secs: float) -> void:
	for i in int(secs * 60): g.party._process(1.0 / 60); g.tick(1.0 / 60)
func key(k: Key, down := true) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; g._unhandled_input(e)
## A real swing with the club in hand, as far as its share of a full one.
func swing(share := 1.0) -> void:
	key(KEY_SPACE); t(1.4)
	var full: float = Swing.PUTT if g.sw.club.putt else Swing.FULL
	for i in 30: g.move(g.sw.max_back() * share / full / 30, 0); t(1.0 / 60)
	t(.2)
	for i in 70:
		if g.sw.done: break
		g.move(-g.sw.ref_speed() * 1.02 / 60 / full, 0); t(1.0 / 60)
	key(KEY_SPACE, false)
	for i in 60:
		t(.5)
		if g.phase == "aim" and not g.ball.moving or g.phase in ["roam", "done"] or g.relief: return
## The ball drops from a little way off.
func hole_out(strokes: int) -> void:
	g._timers.clear(); g.in_hand = false; g.strokes = strokes - 1; g._put_ball(Course.pin.x + 1, Course.pin.y); g.phase = "aim"; g.setup(); g.set_club(Ball.PUTTER); g._impact()
	g.ball.moving = false; g.ball.x = Course.pin.x; g._holed(); t(3)
func lines(k: String) -> Array: return Career.read().filter(func(l: Dictionary) -> bool: return l.get("k") == k)
func value(p: Array, page: String, name: String, head := "") -> Variant:
	for q: Dictionary in p:
		if q.name != page: continue
		for b: Dictionary in q.blocks:
			for r: Array in b.rows:
				if r[0] == name and (head == "" or head == b.head): return r[1] if r.size() == 2 else r
	return "(no such row)"
func same(p: Array, page: String, name: String, want: Variant) -> void:
	var is_: Variant = value(p, page, name); fail(is_ == want, "%s, %s: %s" % [page, name, is_] + ("" if is_ == want else ", and not %s" % want))
## One made-up shot.
func shot(club: int, lie: String, nth: int, pin: float, end: String, left: float, far: float, more := {}) -> Array:
	var s := [club, "normal", lie, nth, 0.0, 0.0, pin, 0.0, -far, left, end, far, far * .95, 20.0, 100, 100, 0, 0, 0.0, 0.0]
	for k: int in more: s[k] = more[k]
	return s
func made_up() -> void:
	const YD := 1 / 1.0936; const FT := 1 / 3.2808
	var all: Array[Dictionary] = []
	var hole := func(h: int, par: int, s: int, sh: Array, more := {}) -> void:
		var l := {k = "hole", c = 0, y = 1, h = h, p = par, l = 350.0, s = s, sh = sh, pin = [0.0, -100.0], w = [0, 0], wk = 100.0, bg = 200.0, sec = 60.0, re = 0, tm = 0, r = "", t = 1798500000}; l.merge(more, true)
		all.append(JSON.parse_string(JSON.stringify(l)))
	all.append({k = "old", c = 0, s = 80})
	# birdie: drive on the fairway, green, one putt of 9 ft
	hole.call(0, 4, 3, [shot(0, "tee", 1, 330 * YD, "fairway", 100 * YD, 270 * YD), shot(9, "fairway", 2, 100 * YD, "green", 9 * FT, 100 * YD), shot(13, "green", 3, 9 * FT, "hole", 0, 9 * FT)])
	# bogey: into the water, dropped, green, two putts
	hole.call(1, 4, 5, [shot(0, "tee", 1, 330 * YD, "water", 100 * YD, 240 * YD), shot(6, "rough", 3, 100 * YD, "green", 40 * FT, 100 * YD), shot(13, "green", 4, 40 * FT, "green", 2 * FT, 38 * FT), shot(13, "green", 5, 2 * FT, "hole", 0, 2 * FT)])
	# birdie after a bogey: a hole in one on a par 3 is better still
	hole.call(2, 3, 1, [shot(6, "tee", 1, 160 * YD, "hole", 0, 160 * YD)])
	# up and down from the sand for par, missed right
	hole.call(3, 4, 4, [shot(0, "tee", 1, 330 * YD, "rough", 100 * YD, 250 * YD, {Career.ASIDE: 25.0, Career.SHAPE: 70}), shot(9, "rough", 2, 100 * YD, "sand", 15 * YD, 90 * YD, {Career.TO_X: 14.0, Career.TO_Z: -100.0}), shot(11, "sand", 3, 15 * YD, "green", 5 * FT, 14 * YD, {Career.KIND: "splash"}), shot(13, "green", 4, 5 * FT, "hole", 0, 5 * FT)])
	# three putts, a hole you started before this was kept, a conceded one, and one a team played
	hole.call(4, 4, 5, [shot(0, "tee", 1, 330 * YD, "fairway", 100 * YD, 302 * YD), shot(9, "fairway", 2, 100 * YD, "green", 50 * FT, 90 * YD), shot(13, "green", 3, 50 * FT, "green", 6 * FT, 44 * FT), shot(13, "green", 4, 6 * FT, "green", 1 * FT, 5 * FT), shot(13, "green", 5, 1 * FT, "hole", 0, 1 * FT)])
	hole.call(5, 4, 4, [shot(13, "green", 4, 5 * FT, "hole", 0, 5 * FT)])
	hole.call(6, 4, Tally.GAVE, [])
	hole.call(7, 4, 3, [shot(0, "tee", 1, 330 * YD, "fairway", 60 * YD, 290 * YD)], {tm = 2, r = "x"})
	all.append({k = "round", c = 1, t = 1798500000, s = [4, 3, 5, 4, 4, 3, 4, 5, 4, 4, 3, 5, 4, 4, 5, 4, 4, 1], p = [4, 3, 5, 4, 4, 3, 4, 5, 4, 4, 3, 5, 4, 4, 5, 4, 4, 4], r = ""})
	all.append({k = "result", c = 0, how = "match", res = 1, won = 5, lost = 2, halved = 3, foes = [["Ann", 1], ["Bob", 1]], tm = 0}); all.append({k = "result", c = 0, how = "stroke", res = -1, won = 5, lost = 8, halved = 5, foes = [["Ann", -1]], tm = 0})
	all.append({k = "range", n = 30, far = 260.0}); all.append({k = "new kind"}); all.append({k = "hole", c = 99}); all.append({})
	var p := CareerStats.pages(all)
	same(p, "Scoring", "Rounds finished", "2"); same(p, "Scoring", "Rounds under par", "1"); same(p, "Scoring", "Average against par", "+2.5"); same(p, "Scoring", "Holes in one", "1  (16.7%)"); same(p, "Scoring", "Birdies", "1  (16.7%)"); same(p, "Scoring", "Bogeys", "2  (33.3%)")
	same(p, "Scoring", "Birdie or better after a bogey or worse", "50%  (1 of 2)"); same(p, "Scoring", "Penalty strokes a round", "3.6")
	same(p, "Scoring", "Back nine, against par", "-3.0")
	same(p, "Driving", "Fairways hit", "60%  (3 of 5)"); same(p, "Driving", "Missed right", "20%  (1 of 5)"); same(p, "Driving", "Average drive", "278 yd"); same(p, "Driving", "Of 300 yd or more", "25%  (1 of 4)"); fail(value(p, "Driving", "Longest drive").begins_with("302 yd  (Low Sun, 5th"), "the longest drive says where")
	same(p, "Approach", "All holes", "60%  (3 of 5)"); same(p, "Approach", "Par 4s", "50%  (2 of 4)"); same(p, "Approach", "Greens hit", "80%  (4 of 5)"); same(p, "Approach", "Right", "100%  (1 of 1)"); same(p, "Approach", "125 to 175 yd", ["125 to 175 yd", "100%  (1 of 1)", "0 yd"])
	same(p, "Short game", "Up and down from a bunker, within 50 yd", "100%  (1 of 1)"); same(p, "Short game", "Par or better after missing the green", "50%  (1 of 2)"); same(p, "Short game", "Out in one", "100%  (1 of 1)"); same(p, "Short game", "Splash", "1")
	same(p, "Putting", "Putts a round", "25.2"); same(p, "Putting", "Three putts or more", "20%  (1 of 5)"); same(p, "Putting", "No putt needed", "20%  (1 of 5)"); same(p, "Putting", "6 to 10 ft", "50%  (1 of 2)"); same(p, "Putting", "Under 3 ft", "100%  (2 of 2)"); fail(value(p, "Putting", "Longest putt holed").begins_with("9 ft"), "the longest putt")
	same(p, "Swing", "Your usual shape", "Straight"); same(p, "Swing", "Slice", "9%  (1 of 11)"); same(p, "Clubs", "Driver", ["Driver", "5", "278 yd", "302 yd", CareerStats.NONE])
	same(p, "Multiplayer", "Match play", ["Match play", "1", "0", "0"]); same(p, "Multiplayer", "Ann", ["Ann", "1", "0", "1"]); same(p, "Multiplayer", "Conceded by you", "1")
	same(p, "Just for fun", "Balls lost in water", "1"); same(p, "Just for fun", "Balls hit on the driving range", "30"); fail(value(p, "Records", "Holes at par or better").begins_with("2 "), "holes at par or better in a row")
	fail(CareerStats.finished(all) == 2 and CareerStats.lately(all, 1).size() < all.size() and CareerStats.lately(all, 5).size() == all.size(), "and only your last rounds")
	CareerStats.pages([]); fail(true, "nothing at all is fine too")
	# years of play
	var many: Array[Dictionary] = []
	for i in 1500: many.append_array(all.slice(1, 9))
	var from := Time.get_ticks_msec(); CareerStats.pages(many); print("     12,000 holes worked out in %d ms" % (Time.get_ticks_msec() - from))
func groups() -> void:
	var mine := func(r: Dictionary) -> bool: return r.id == "me"
	var a := range(18).map(func(_i: int) -> int: return 4); var b := a.duplicate(); b[3] = 5; var c := a.duplicate(); c[3] = 3
	var r := Career.against([{id = "me", n = "Me", s = a}, {id = "x", n = "Ann", s = b}], mine, false); fail(r.res == 1 and r.foes == [["Ann", 1]] and r.won == 1 and r.halved == 17, "a round won")
	r = Career.against([{id = "me", n = "Me", s = a}, {id = "x", n = "Ann", s = b}, {id = "y", n = "Bob", s = c}], mine, false); fail(r.res == -1 and r.foes == [["Ann", 1], ["Bob", -1]], "beaten by one of two")
	r = Career.against([{id = "me", n = "Me", s = a}, {id = "x", n = "Ann", s = a}], mine, true); fail(r.res == 0, "a match halved")
	b[5] = Tally.GAVE; fail(Career.against([{id = "me", n = "Me", s = a}, {id = "x", n = "Ann", s = b}], mine, false).is_empty(), "nothing to compare with a round that was not finished")
	fail(Career.against([{id = "me", n = "Me", s = a}], mine, false).is_empty(), "nor alone")
func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [to, n]); RenderingServer.render_loop_enabled = false
func _ready() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 5)
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args(); if args: to = args[0]
	Career.file = "user://test_career.jsonl"; Career.parts_file = "user://test_part.json"
	for f: String in [Career.file, Career.parts_file]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	made_up(); groups()
	g = load("res://main.tscn").instantiate(); add_child(g); g.introduced = true; g.set_process(false); g.party.set_process(false); Sfx.muted = true
	if to:
		get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 720); g._scale(); g.quality = 0; g._options()
		if args.size() > 1: Career.file = args[1]
		await snap("title"); g._menu("career")
		for i in g.hud.career._pages.size(): g.hud.career.look(i, 0); await snap("%02d %s" % [i, g.hud.career._pages[i].name])
		get_tree().quit(); return
	fail(g.hud._start_b.career.visible, "it is on the title screen")
	if Course.id != 0: await g.change_course(0)
	g._menu("fresh"); t(1)
	g.rehearse(true); swing(); fail(g.career.now.sh.is_empty(), "a practice swing is not written down"); g.rehearse(false); t(1)
	if g.phase != "aim": g.walk(Callable()); t(1)
	swing(); var s: Array = g.career.now.sh; fail(s.size() == 1 and s[0][Career.LIE] == "tee" and s[0][Career.TO_LIE] != "" and s[0][Career.FAR] > 100 and s[0][Career.HIGH] > 5 and s[0][Career.NTH] == 1, "a drive is: %s" % [s])
	g._save(); var was := s.duplicate(true)
	g._take_up(); fail(g.career.now.sh == was and g.strokes == g.career.now.sh[-1][Career.NTH] + int(was[0][Career.TO_LIE] in ["water", "out"]), "you carry on with it after a break, %d strokes, %s" % [g.strokes, was[0][Career.TO_LIE]]); g.career = Career.new(g); g._take_up(); fail(g.career.now.sh.size() == was.size() and is_equal_approx(g.career.now.sh[0][Career.FAR], was[0][Career.FAR]), "also when the game was closed")
	g._menu("go"); t(1); g.restart(); t(1); fail(g.career.now.sh.is_empty() and g.career.now.re == 1, "a hole started again")
	hole_out(1); var l := lines("hole"); fail(l.size() == 1 and l[0].s == 1 and l[0].re == 1 and l[0].sh.size() == 1 and l[0].sh[0][Career.TO_LIE] == "hole", "the hole is written down"); fail(g.hole == 1 and g.career.now.h == 1, "and the next one begins")
	g.roam(false); g.vel = Vector2.ZERO; Input.action_press("ui_up"); Input.action_release("ui_up")
	for i in 120: g.P.x += .05; g.career.tick(1.0 / 60)
	g.P.x += 50; g.career.tick(1.0 / 60); fail(absf(g.career.now.wk - 6) < .2, "walked %.1f m, and being put somewhere is not walking" % g.career.now.wk)
	while g.hole < 17 and g.phase != "done": hole_out(4)
	hole_out(4); l = lines("round"); fail(g.phase == "done" and lines("hole").size() == 18 and l.size() == 1 and l[0].s.size() == 18, "a whole round")
	fail(lines("result").is_empty(), "alone there is nobody to beat")
	g.hud.round_end.career.pressed.emit(); fail(g.hud.career.visible, "it opens after a round"); key(KEY_ESCAPE); fail(not g.hud.career.visible and g.phase == "done" and not g.paused, "Esc closes only that")
	# in a group
	var n := Net.new(); n.me = Net.PRE + "p" + "5".repeat(24); n.up = true; g.party.net = n; g.party.name_ = "Me"; g.party.code = "KTRW"
	var ann := Net.PRE + "p" + "3".repeat(24); n.known[ann] = {pres = {n = "Ann"}}
	g.party._put({e = 1, r = 0, st = "lobby", h = 0, c = Course.id, tp = true, mp = false, w = 7, pl = [n.me, ann], tm = {}, f = 0, rf = 0, sk = []}); g.party._sync(); g.party.play(); t(2)
	var o := []; for i in 17: o.append(5)
	g._timers.clear(); g.scores.assign(o); g.hole = 17; g.new_hole(); var b := Course.pin
	var tell := func(all: Array, done: bool) -> void: n.known[ann].pres.p = JSON.parse_string(JSON.stringify({r = g.party._round, h = 2, b = 0, c = 6, s = 0, d = int(done), hl = 17, t = 0, q = "", k = [0, 0, 0, 0, 0, 0], o = all, v = [b.x, 0, b.y, 0, 0, b.x, 0, b.y, b.x, 0, b.y, 0, 0, 0, 0, 0, 0, 0, b.x, b.y]}))
	tell.call(o, false); t(.2); hole_out(4); t(2); fail(g.phase == "done" and lines("result").is_empty(), "no result while Ann still plays")
	tell.call(o + [6], true); t(4); l = lines("result"); fail(l.size() == 1 and l[0].res == 1 and l[0].foes == [["Ann", 1.0]] and l[0].how == "stroke", "then it is written down, once: %s" % [l])
	fail(lines("hole")[-1].r != "" and lines("hole")[-1].r == l[0].r, "the hole knows its round")
	g.party.net = null
	# a line that was cut short
	var f := FileAccess.open(Career.file, FileAccess.READ_WRITE); f.seek_end(); f.store_string("{\"k\":\"hole\",\"c\":\n"); f.close(); var many := Career.read().size(); fail(many == 18 + 1 + 1 + 1 + 1, "a damaged line is left out: %d" % many)
	for q: String in [Career.file, Career.parts_file]: DirAccess.remove_absolute(ProjectSettings.globalize_path(q))
	print("problems: ", bad); get_tree().quit(bad)
