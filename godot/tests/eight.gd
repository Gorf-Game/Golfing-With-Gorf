extends Node
## Free play with seven made-up friends: nobody waits for a turn, the next tee waits for all, and everything has room for eight.
## godot --headless tests/eight.tscn, or with "-- <folder>" in a window for pictures. Prints what the friends cost each frame.
var g: Node3D
var n: Net
var ids: Array[String] = []
var bad := 0
var to := ""
const NAMES := ["Ann", "Bob", "Cat", "Dan", "Eve", "Fay", "Gus", "Hal"]
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: bad += 1
func same(got: Variant, want: Variant, what: String) -> void: fail(got == want, "%s: %s%s" % [what, got, "" if got == want else ", not %s" % want])
## A friend on a hole, near a spot. how: 1 over the ball, 2 walking, 3 driving.
func put(i: int, hole: int, s: int, at: Vector2, how := 2, busy := false, o: Array = [], done := false) -> void:
	var y := Course.ground(at.x, at.y)
	var v := [at.x, 0, at.y, i * .8, -.05, at.x + .6, y + Ball.RADIUS, at.y, at.x + 3, y, at.y + 2, i * .8, 0, 0, 0, 1, i * .8, 0, at.x + .6, at.y]
	n.known[ids[i]].pres.p = {"r": float(g.party._round), "h": float(how), "b": 1.0 if busy else 0.0, "c": 6.0, "s": float(s), "d": 1.0 if done else 0.0, "hl": float(hole), "t": 1.0 if s == 0 else 0.0, "q": "", "k": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
		"o": o.map(func(x: int) -> float: return float(x)), "v": v.map(func(a: Variant) -> float: return float(a))}
func t(secs := .1) -> void:
	for i in maxi(1, int(secs * 60)): g.party._process(1.0 / 60); g.tick(1.0 / 60)
func snap(name: String) -> void:
	if not to: return
	RenderingServer.render_loop_enabled = true
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [to, name]); RenderingServer.render_loop_enabled = false
func join(i: int) -> void:
	var id: String = Net.PRE + "p" + str(i + 1).repeat(24); if not id in ids: ids.append(id)
	n.known[id] = {pres = {"n": NAMES[i]}}; g.party._sync()
## A friend at the wheel of a shared buggy, w from 1, or beside q.
func drive(i: int, w: int, at: Vector2, q := "") -> void:
	put(i, 0, 1, at, 3); var x: Dictionary = n.known[ids[i]].pres.p; x.w = float(w); x.q = q
	for k in 3: x.v[[Other.CX, Other.CZ, Other.CYAW][k]] = [at.x, at.y, .5][k]
func claim(i: int, k: int, count: int, by: String, at: Vector2, at_wheel := 1) -> void:
	var a := g.party.fleet.say.duplicate(true) as Array; a[k] = [float(count), by, at.x, at.y, .5, float(at_wheel)]; n.known[ids[i]].pres.c = {"r": float(g.party._round), "a": a}
func by_cart(c: Buggy) -> void: g.phase = "roam"; g.P = Vector3(c.x - 1.4, Course.ground(c.x - 1.4, c.z) + 1.66, c.z)
func buggies(tee: Vector2) -> void:
	var p: Party = g.party; var f := p.fleet; var far := tee + Vector2(-20, 0)
	fail(f.on and f.carts.size() == 4 and f.carts.all(func(c: Buggy) -> bool: return c.visible and c.gap(tee.x, tee.y) < 40), "four buggies wait by the first tee")
	fail(p.players.values().all(func(o: Other) -> bool: return not o.buggy.visible) and not f.own.visible, "and nobody has one of their own")
	for i in 7: put(i, 0, 1, far + Vector2(0, i * 3))
	by_cart(f.carts[2]); t(.2); fail(g.buggy == f.carts[2], "the nearest is the one you get into"); g.ride(); t(.2)
	fail(g.phase == "drive" and f.mine == 2 and f.say[2][1] == n.me and f.say[2][0] == 1, "you take the wheel, and say so")
	g.buggy.x += 5; t(1); g.ride(); t(.2); fail(f.mine == -1 and f.say[2][0] == 2 and absf(f.say[2][2] - f.carts[2].x) < .01, "you leave it where you got out")
	# a friend takes the same one
	var c := f.carts[2]; var at := Vector2(c.x + 8, c.z)
	claim(0, 2, 3, ids[0], at); drive(0, 3, at); t(.4); fail(f.driver(2) == ids[0] and c.gap(at.x, at.y) < .1, "then a friend drives it")
	by_cart(c); t(.2); fail(g.buggy != c, "so you cannot take its wheel"); same(p.lift_near(g.P, 4), ids[0], "but you can ride along")
	g.ride(); t(.2); same(g.aboard, ids[0], "beside them"); fail(g.cart() == c, "in that buggy")
	put(0, 0, 1, far); t(.2); fail(g.aboard == ids[0], "you stay in until it is certain that they got out"); claim(0, 2, 4, ids[0], at, 0); t(.4); fail(g.phase == "drive" and g.aboard == "" and f.mine == 2, "when they get out the wheel is yours")
	# two at once
	var low := ids[1]; claim(1, 2, f.say[2][0], low, at); drive(1, 3, at); t(.3)
	if low < n.me: fail(g.phase == "roam", "if two sit down at once one of them gets out")
	else: fail(f.mine == 2 and f.driver(2) == n.me, "if two sit down at once the lower id has it"); claim(1, 2, f.say[2][0] + 1, low, at); t(.3); fail(g.phase == "roam" and f.driver(2) == low, "and whoever was later gets out")
	# somebody who drops out leaves it there
	drive(1, 3, at + Vector2(4, 0)); t(.4); var kept: Dictionary = n.known[low]; n.known.erase(low); p._seen[low] = -99.0; p._sync(); t(.2); fail(f.driver(2) == "" and c.gap(at.x + 4, at.y) < .1, "a buggy stays where its driver dropped out"); n.known[low] = kept; p._sync()
	put(1, 0, 1, far); t(.2)
	# all in use
	for i in 4: claim(i, i, 9, ids[i], tee + Vector2(i * 4, 30)); drive(i, i + 1, tee + Vector2(i * 4, 30)); t(.3)
	drive(4, 0, tee + Vector2(0, 30), ids[0]); t(.3); fail(g.buggy == f.own and range(4).all(func(i: int) -> bool: return f.driver(i) == ids[i]), "all four can be driven at once"); g.P = Vector3(tee.x, 0, tee.y); g.call_buggy(); same(g.hud.small.text, "All four buggies are being used", "and then none comes when called")
	fail(p.players[ids[4]].body.head.global_position.distance_to(f.carts[0].transform * Vector3(.27, 1.5, .4)) < .4, "a friend sits beside another")
	fail(Fleet.check({"r": 1.0, "a": [[INF, "", 0, 0, 0, 0]]}, 1).is_empty() and Fleet.check("x", 1).is_empty() and Fleet.check({"r": 1.0, "a": [1, 2, 3, 4]}, 1).is_empty(), "nonsense is ignored")
	same(Fleet.check(JSON.parse_string(JSON.stringify({"r": 3, "a": f.say})), 3).size(), 4, "what you send can be read")
	for i in 7: put(i, 0, 1, far + Vector2(0, i * 3)); if i < 4: claim(i, i, 10, ids[i], tee + Vector2(i * 4, 30), 0)
	t(.3); g.phase = "aim"
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args(); if args: to = args[0]
	g = load("res://main.tscn").instantiate(); add_child(g); g.introduced = true; g.set_process(false); g.party.set_process(false); Sfx.muted = true
	if to: get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 720); g._scale(); g.quality = 1; g._options()
	for i in 5: g.tick(1.0 / 60)
	n = Net.new(); n.me = Net.PRE + "p" + "0".repeat(24); n.up = true; g.party.net = n; g.party.name_ = "George"; g.party.code = "KTRW"
	var p: Party = g.party
	p._put({e = 1, r = 0, st = "lobby", h = 0, c = 0, tp = true, mp = false, f = 0, rf = 0, tm = {}, w = 7, pl = [n.me]}); p._sync()
	# the lobby
	for i in 4: join(i)
	same(p.g.pl.size(), 4, "a game with turns takes four"); same(n.room, 4, "and the door turns the fifth away")
	g._choose("format", Sides.FREE); p._sync()
	same(n.room, 8, "free play opens it for eight"); same(p.g.pl.size(), 5, "the fifth is let in")
	for i in 8: join(i)
	same(p.g.pl.size(), 8, "and no more than eight"); same(p.not_yet(), "", "which can start"); n._hosting = false; g.hud.lobby(p); await snap("lobby"); n._hosting = true
	same(Party._good(JSON.parse_string(JSON.stringify(p.g))).pl.size(), 8, "the others read a group of eight"); same(Party._good(JSON.parse_string(JSON.stringify(p.g))).f, Sides.FREE, "that plays freely")
	n.known.erase(ids[7])
	for f in [Sides.OWN, Sides.ALTERNATE, Sides.SCRAMBLE, Sides.TOGETHER]: g._choose("format", f); fail(p.not_yet() != "", "%s does not start with eight" % Sides.NAMES[f])
	p.play(); fail(not p.on, "whatever is pressed"); g.hud.lobby(p); fail(g.hud._lobby_go.disabled, "and the button is off"); await snap("too many")
	g.hud.open_options("Game"); await snap("options"); g.hud.options.close()
	g._choose("format", Sides.FREE); p.play(); t(1.5)
	fail(p.on and p.at_will(), "free play starts"); same(p.wait_words(), "", "without waiting for anybody to load"); fail(p.my_turn(), "you may hit")
	# the first tee
	var h: Dictionary = g.here(); var tee := Vector2(h.tx, h.tz); var pin: Vector2 = h.pin
	var spots := []
	for s in 8:
		p.slot = s; g.new_hole(); var b := Vector2(g.ball.x, g.ball.z)
		if Course.d_tee_of(h, b.x, b.y) > -.3: fail(false, "place %d is off the tee" % s)
		for q: Vector2 in spots: if q.distance_to(b) < 1.4: fail(false, "place %d is taken" % s)
		spots.append(b)
	p.slot = 0; g.new_hole()
	var carts := []
	var cart := Buggy.new()
	for course in 1:
		for hole: Dictionary in Course.holes:
			carts.clear()
			for s in 8:
				cart.x = 0; cart.z = 0; cart.park(hole.tx, hole.tz, atan2(hole.dx, -hole.dz), s)
				if cart.gap(hole.tx, hole.tz) > 60: fail(false, "no room for buggy %d on the %s" % [s, g.nth(hole.n - 1)])
				for q: Vector2 in carts: if cart.gap(q.x, q.y) < 1.8: fail(false, "buggies on top of each other on the %s, %.1f m" % [g.nth(hole.n - 1), cart.gap(q.x, q.y)])
				carts.append(Vector2(cart.x, cart.z))
	cart.free()
	for i in 7: put(i, 0, 0, spots[i + 1] + Vector2(.3, 0), 1 if i == 0 else 2, i == 0)
	t(.3); same(p.players.size(), 7, "seven others are there"); g.setup(); same(g.phase, "aim", "while somebody else swings"); t(.2); same(g.phase, "aim", "you are left at your ball")
	g.press(); same(g.phase, "swing", "and swing at the same time"); g.release(); t(1); await snap("tee")
	fail(p.players.values().map(func(q: Other) -> int: return q.slot).all(func(s: int) -> bool: return s > 0 and p.players.values().filter(func(q: Other) -> bool: return q.slot == s).size() == 1), "everyone has a colour of their own")
	if to: # what drawing them costs, all of them close by
		RenderingServer.render_loop_enabled = true
		for many: int in [0, 3, 7]:
			var k := 0
			for q: Other in p.players.values(): q.visible = k < many; k += 1
			for i in 2: await RenderingServer.frame_post_draw
			var at := Time.get_ticks_usec(); for i in 4: await RenderingServer.frame_post_draw
			print("%d friends drawn: %.0f ms a frame, %d draw calls, %d triangles" % [many, (Time.get_ticks_usec() - at) / 4000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		RenderingServer.render_loop_enabled = false
	buggies(tee)
	# out on the hole
	for i in 7: put(i, 0, i % 3 + 1, pin.lerp(tee, .1 + i * .1) + Vector2(i % 2 * 6, 0), 1 + i % 3, i % 2 == 0)
	g.setup(); t(.3); fail(p.my_turn() and g.phase == "aim", "nobody is asked to wait on the way to the green"); fail(p._lines().all(func(q: Array) -> bool: return not "to play" in q[1]), "the list names nobody as next")
	# the next tee waits
	g.scores.assign([4]); g._timers.clear(); g.hole = 1; g.new_hole(); g.setup(); g.phase = "roam"
	for i in 7: put(i, 1 if i > 2 else 0, 0 if i > 2 else 3, pin, 2, false, [4] if i > 2 else [])
	t(.2); fail(not p.open(1), "the 2nd tee is shut while three still play"); var late := p.behind(1); late.sort(); same(late, ["Ann", "Bob", "Cat"] as Array[String], "and says who they are"); fail(not g.may_play(), "so you cannot tee off")
	t(100); same(p.slow(), Party.listed(p.behind(1)), "after a long wait you may play on without them")
	put(0, 1, 0, pin, 2, false, [5]); put(1, 1, 0, pin, 2, false, [5]); t(.2); fail(not p.open(1), "one is enough to keep it shut"); put(2, 1, 0, pin, 2, false, [6]); t(.2); fail(p.open(1), "it opens when all are in")
	same(Party.listed(["Ann", "Bob"]), "Ann and Bob", "two names"); same(Party.listed(NAMES.slice(0, 7)), "Ann, Bob and 5 others", "and seven")
	var hits := [[4, 3, 5, 4], [5, 3, 4, 6], [3, 4, 4, 4], [4, 2, 6, 5], [6, 5, 7, 7], [4, 4, 4, 4], [5, 4, 3, 5]]
	g.scores.assign([4, 2, 5, 4]); g.hole = 4; g.new_hole(); g.setup()
	var h4: Dictionary = g.here()
	for i in 7: put(i, 4, 1, Vector2(h4.tx + h4.dx * (6 + i * 2) - h4.dz * (i % 4 - 1.5) * 3, h4.tz + h4.dz * (6 + i * 2) + h4.dx * (i % 4 - 1.5) * 3), 1 + i % 3, false, hits[i])
	t(1); await snap("hole")
	g.phase = "roam"; g.show_card(true); t(1); await snap("card"); g.show_card(false); t(.5)
	g.phase = "roam"; g.P = Vector3(g.ball.x, 0, g.ball.z); g.P.y = Course.ground(g.P.x, g.P.z) + 1.66; for i in 7: put(i, 4, 1, Vector2(h4.gx + i * 3, h4.gz), 1, false, hits[i])
	t(.3); g.call_buggy(); t(.2); fail(g.buggy.gap(g.P.x, g.P.z) < 14, "a buggy comes when called"); g.P.x = g.buggy.x; g.P.z = g.buggy.z; g.ride(); t(1); await snap("buggy"); g.ride(); t(.3)
	# what the friends cost
	g.phase = "roam"; var all := 0.0; var worst := 0
	for k in 300:
		for i in 7: if k % 4 == 0: var q: Dictionary = n.known[ids[i]].pres.p.duplicate(true); q.v[0] += .1; n.known[ids[i]].pres.p = q
		var a := Time.get_ticks_usec(); p._process(1.0 / 60); a = Time.get_ticks_usec() - a; all += a; worst = maxi(worst, a)
	print("seven friends: %.2f ms of processor a frame, %.2f at worst" % [all / 300000, worst / 1000.0])
	# match play and the end
	g._choose("scoring", 1); t(.2); fail(p.match_play(), "match play works with it"); g._choose("scoring", 0)
	var o := func(i: int) -> Array: return range(18).map(func(k: int) -> int: return 3 + (k * 7 + i * 3) % 4)
	for i in 7: put(i, 17, 4, pin, 2, false, o.call(i), i > 0)
	g.scores.assign(o.call(9)); g.hole = 17; g.phase = "done"; t(.3); g.hud.round_end.visible = true; g._ending = ["Par on the last", "Round finished in 80, 8 over par"]; g._round_page()
	fail(g.hud.round_end.again.disabled and "Ann" in g.hud.round_end._note.text, "the round ends when the last one is in")
	put(0, 17, 4, pin, 2, false, o.call(0), true); t(.3); g._round_page(); fail(not g.hud.round_end.again.disabled, "and the host can start the next")
	fail("win" in g.hud.round_end._title.text or "tie" in g.hud.round_end._title.text, "with a winner: " + g.hud.round_end._title.text); await snap("end")
	g._choose("format", 0); g._round_page(); fail(g.hud.round_end.again.disabled, "but not with turns, for eight: " + g.hud.round_end._note.text)
	g.phase = "aim"; print("problems %d" % bad); get_tree().quit(bad)
