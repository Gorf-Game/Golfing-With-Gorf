extends Node
## Teams that share a ball, with made-up friends: alternate shot and scramble. godot --headless tests/teams.tscn, or with "-- <folder>" in a window for pictures.
var g: Node3D
var n: Net
var s: Sides
var ids: Array[String] = []
var bad := 0
var to := ""
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: bad += 1
func same(got: Variant, want: Variant, what: String) -> void: fail(got == want, "%s: %s%s" % [what, got, "" if got == want else ", not " + str(want)])
func sent(x: Variant) -> Variant: return JSON.parse_string(JSON.stringify(x)) # as it comes over the net
func spot(hole: int, far: float) -> Vector2:
	var h: Dictionary = Course.holes[hole]
	return h.pin + Vector2(h.tx - h.gx, h.tz - h.gz).normalized() * far
## What a friend tells about themselves.
func put(i: int, hole: int, k: int, far: float, busy := false, o: Array = [], done := false) -> void:
	var b := spot(hole, far)
	var v := [b.x + 1, 0, b.y, 0, 0, b.x, Course.ground(b.x, b.y) + Ball.RADIUS, b.y, b.x + 4, Course.ground(b.x, b.y), b.y, 0, 0, 0, 0, 0, 0, 0, b.x, b.y]
	n.known[ids[i]].pres.p = sent({"r": g.party._round, "h": 1 if busy else 2, "b": int(busy), "c": 6, "s": k, "d": int(done), "hl": hole, "t": int(k == 0), "q": "", "k": [0, 0, 0, 0, 0, 0], "o": o, "v": v})
## The ball of a friend's team, as that friend settled it.
func ball(i: int, o: Array, k: int, far: float, more := 0) -> void:
	var b := spot(mini(o.size(), 17), far); var list := []
	for x in k: list.append([6, 150.0, "Fairway", g.party.named(ids[i])])
	for x in more: list.append([-1])
	n.known[ids[i]].pres.b = sent({r = g.party._round, o = o, n = k, s = k + more, x = b.x, z = b.y, k = list, by = ids[i]})
func tries(i: int, hole: int, k: int, far: float, cost := 0, where := "Fairway") -> void:
	var b := spot(hole, far)
	n.known[ids[i]].pres.a = sent({r = g.party._round, h = hole, n = k, x = b.x, z = b.y, cost = cost, e = [3, 140.0, where, g.party.named(ids[i])]})
func t(secs := .1) -> void:
	for i in maxi(1, int(secs * 60)): g.party._process(1.0 / 60); g.tick(1.0 / 60)
func who() -> String: t(); var q: Dictionary = g.party.turn(); return g.party.named(q.id) if q else ""
func snap(name: String) -> void:
	if not to: return
	n._hosting = false; g.party._sync() # so that it does not say that nobody can reach you
	RenderingServer.render_loop_enabled = true
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [to, name]); RenderingServer.render_loop_enabled = false
## You swing, and the ball ends up this far from the pin.
func hit(far: float) -> void:
	g.phase = "aim"; g.press(); same(g.phase, "swing", "you can swing"); if g.phase != "swing": return
	g._impact(); g.ball.moving = true; t(.05); var b := spot(g.hole, far); g.ball.x = b.x; g.ball.z = b.y; g.ball.y = Course.ground(b.x, b.y) + Ball.RADIUS; g.ball.moving = false; g.sw.held = false; g._rest()
## You wait for somebody until you may play on without them, and choose that.
func play_on(name: String) -> void:
	t(80); same(g.party.slow(), "", "nobody is passed over yet"); t(12); same(g.party.slow(), name, "after a long wait you may play on without"); g.pause(true); g._menu("play_on"); t(.1)
## However you try, you cannot swing.
func barred(what: String) -> void:
	g.phase = "aim"; g.press(); same(g.phase, "aim", "you cannot swing " + what); t(); same(g.phase, "roam", "and step back from the ball"); g.press(); key(KEY_F); t(); same(g.phase, "roam", "nor can you line up")
func key(k: Key) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = true; g._unhandled_input(e)
func at(far: float) -> bool: return Vector2(g.ball.x, g.ball.z).distance_to(spot(g.hole, far)) < .02
func start(format: int, friends: int) -> void:
	g.phase = "roam" if g.phase == "done" else g.phase
	for i in 3:
		n.known.erase(ids[i])
		if i < friends: n.known[ids[i]] = {pres = {"n": ["Ann", "Bob", "Cat"][i]}}
	for i in 3: g.party._seen[ids[i]] = -99.0
	g.party.on = false; g.party._put(g.party._with({st = "lobby", pl = [n.me], tm = {n.me: 0}})); g.party._sync()
	g._choose("format", format); fail(g.party.g.f == format, "the host picks %s" % Sides.NAMES[format])
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args(); if args: to = args[0]
	g = load("res://main.tscn").instantiate(); add_child(g); g.introduced = true; g.set_process(false); g.party.set_process(false); Sfx.muted = true; g.outfit = Look.new()
	if to: get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 720); g._scale(); g.quality = 0; g._options()
	for i in 5: g.tick(1.0 / 60)
	s = g.party.sides
	n = Net.new(); n.me = Net.PRE + "p" + "5".repeat(24); n.up = true; g.party.net = n; g.party.name_ = "Me"; g.party.code = "KTRW"
	for q: String in ["3", "7", "8"]: ids.append(Net.PRE + "p" + q.repeat(24))
	g.party._put({e = 1, r = 0, st = "lobby", h = 0, c = 0, tp = true, mp = false, w = 7, pl = [n.me]})
	for part: Callable in [alternate, buggies, scramble, together, joining, concede]: if args.size() < 2 or part.get_method() in args: await part.call()
	print("problems %d" % bad); get_tree().quit(bad)
func alternate() -> void:
	start(Sides.ALTERNATE, 3)
	same(g.party.g.tm.values(), [0, 1, 0, 1], "the teams fill up evenly"); await snap("lobby")
	g.party.move(ids[1]); fail(g.party.not_yet() != "" and g.hud._lobby_go.disabled, "not with three in a team"); await snap("lobby-uneven")
	g.party.move(ids[0]); same(g.party.g.tm.values(), [0, 0, 1, 1], "the host moves players"); fail(g.party.not_yet() == "", "and may start"); await snap("lobby-teams")
	g._choose("scoring", 1); g.party.play(); t(.05); t(2)
	same(s.mode, Sides.ALTERNATE, "alternate shot starts"); same(s.members(0).size(), 2, "with your partner")
	same(g.party.missing().size(), 3, "nobody else has loaded the course"); barred("before they have"); put(0, 0, 0, 300); put(1, 0, 0, 300); t(.1); same(g.party.wait_words(), "Waiting for Cat to load the course", "it says who is missing"); barred("while one is missing")
	for i in 3: put(i, 0, 0, 300)
	ball(1, [], 0, 0); ball(2, [], 0, 0); t(.1)
	same(who(), "Me", "the first of team 1 tees off on the 1st"); await snap("alt-tee")
	hit(200); t(.1); same([s.ball.n, s.ball.s, s.ball.by], [1, 1, n.me], "your team's ball is settled")
	t(2.5); same(g.phase, "roam", "you go and look for your ball"); same(who(), "Bob", "then the other team tees off")
	ball(1, [], 1, 190); same(who(), "Ann", "your partner plays the second")
	var lie := func() -> Array: return [1, 2].map(func(i: int) -> bool: return g.party.players[ids[i]].ball.visible)
	put(1, 0, 1, 190); put(2, 0, 1, 190); t(.3); same(lie.call(), [true, false], "the other team's ball lies there once")
	put(2, 0, 1, 190, true); t(.3); same(lie.call(), [false, true], "and is not left on the ground when Cat hits it")
	put(2, 0, 1, 190); t(.3)
	fail(not g.party.my_turn(), "not you"); g.walk(Callable()); t(1); barred("on your partner's shot"); same(g.party.wait_words(), "Ann plays this shot", "it says who"); await snap("alt-wait")
	put(0, 0, 1, 200, true); t(.3); barred("while your partner does"); fail(not g._ball_mesh.visible and g.party.players[ids[0]].ball.visible, "you see the ball your partner hits"); g.P.x += 30; t(.1); same(g.hud.goal, Vector2.INF, "with no arrow to where it lay"); g.P.x -= 30; same(g.party.turn().busy, true, "nobody plays meanwhile")
	put(0, 0, 2, 60); ball(0, [], 2, 60); t(.2)
	fail(at(60) and g.strokes == 2 and g.shots.size() == 2 and g.phase == "roam", "the ball is where your partner put it"); fail(g._ball_mesh.visible and not g.party.players[ids[0]].ball.visible, "and lies there once")
	same(who(), "Cat", "the other team is further away, and it is Cat's shot"); barred("on their shot"); ball(2, [], 2, 40); same(who(), "Me", "then it is your turn again"); same(g.hud.small.text, "Ann hit it 164 yd. 66 yd to the pin", "with where the ball lies")
	# a penalty does not change the order
	g.walk(Callable()); t(1); g.phase = "aim"; g.press(); g._impact(); g.ball.moving = false; g.sw.held = false; g._out(); t(1.7); same(g.relief.size(), 2, "out of bounds: where to drop"); fail("Ann plays the 5th" in g.hud._drop_b[0].text, "and who plays from there"); await snap("alt-drop")
	fail(g.party.turn().busy, "the others wait for that"); g.take_drop(0); t(.1); fail(s.ball.n == 2, "not settled until you have dropped it"); t(1); same([s.ball.n, s.ball.s], [3, 4], "one shot more and a penalty"); same(who(), "Ann", "your partner plays next")
	# your partner holes out
	put(0, 1, 0, 300, false, [6]); ball(0, [6], 0, 0); t(.2)
	same([g.hole, g.scores, g.strokes, g.in_hand], [1, [6], 0, true], "your partner holes out and you go on as well"); same(g.hud.big.text, "Double bogey", "and it says so")
	put(1, 1, 0, 300, false, [4]); put(2, 1, 0, 300, false, [4]); ball(2, [4], 0, 0); same(who(), "Cat", "the winners of a hole go first, and their second player tees off on the 2nd")
	ball(2, [4], 1, 200); same(who(), "Ann", "and yours too"); t(4); same(g.hud.big.text, "Bob and Cat win the 1st", "the hole goes to a team"); same(g.hud.small.text, "Bob and Cat are 1 up, 17 to play", "and how they stand")
	g.show_card(true); t(1); await snap("alt-card"); g.show_card(false)
	same(g.party._lines().size(), 2, "one line for each team"); print("     ", g.party._lines().map(func(q: Array) -> String: return q[1]))
	# somebody dawdles, then leaves
	barred("on Ann's shot"); play_on("Ann"); fail(g.party.my_turn(), "you may hit for a partner who takes for ever")
	ball(0, [6], 1, 150); ball(1, [4], 2, 100); t(.2); same([s.ball.n, g.strokes], [1, 1], "a shot of your partner still counts"); same(who(), "Me", "your turn"); 
	hit(50); t(2.5); ball(1, [4], 3, 20); same(who(), "Ann", "Ann's turn")
	n.known.erase(ids[0]); g.party._seen[ids[0]] = -99.0; g.party._sync(); t(.1); same(who(), "Me", "a partner leaves, and you play every shot"); fail(at(50) and g.strokes == 2, "from where the ball was")
	hit(4); t(3); same(who(), "Bob", "the others play on"); ball(1, [4], 4, 2); same(who(), "Me", "you again")
	g.ball.moving = false; g.phase = "aim"; g.press(); g._impact(); g.ball.moving = false; g._holed(); t(2); same(g.scores, [6, 4], "you hole out"); same(s.ball.o, [6, 4], "and the team has it")
	n.known.erase(ids[1]); n.known.erase(ids[2]); g.party._seen[ids[1]] = -99.0; g.party._seen[ids[2]] = -99.0; g.party._sync(); t(.2); same(who(), "Me", "alone, you can still play"); fail(not g.party.match_play(), "but there is no match")
## A friend at the wheel of a shared buggy, w from 1, or beside q, or on foot there with w 0.
func sits(i: int, w: int, x: float, z: float, by := "") -> void:
	put(i, 0, 0, 300); var p: Dictionary = n.known[ids[i]].pres.p; p.h = 3.0 if w or by else 2.0; p.w = float(w); p.q = by; p.v[0] = x; p.v[2] = z; p.v[Other.CX] = x; p.v[Other.CZ] = z
func claim(i: int, k: int, x: float, z: float, wheel: int) -> void:
	var a: Array = g.party.fleet.say.duplicate(true); a[k] = [a[k][0] + 1, ids[i], x, z, .5, wheel]; n.known[ids[i]].pres.c = sent({r = g.party._round, a = a})
func by_cart(c: Buggy) -> void: g.phase = "roam"; g.P = Vector3(c.x - 1.4, Course.ground(c.x - 1.4, c.z) + 1.66, c.z)
## One buggy for each team in alternate shot, and as before in the other games.
func buggies() -> void:
	start(Sides.ALTERNATE, 3); g.party.move(ids[1]); g.party.move(ids[0]); g.party.play(); t(2); var p: Party = g.party; var f := p.fleet
	for i in 3: put(i, 0, 0, 300)
	t(.2); same([f.carts.size(), f.on, s.members(0).size()], [2, true, 2], "two buggies for four players"); fail(f.carts.all(func(c: Buggy) -> bool: return c.visible) and not f.own.visible and p.players.values().all(func(o: Other) -> bool: return not o.buggy.visible), "and nobody has one of their own")
	var h: Dictionary = g.here(); fail(f.carts.all(func(c: Buggy) -> bool: return c.gap(h.tx, h.tz) < 40), "they wait by the first tee"); same(f._colours, [s.colour(0), s.colour(1)], "in the colours of the teams"); fail(f._colours[0] != f._colours[1], "which differ"); await snap("buggies-tee")
	var a := f.carts[0]; var b := f.carts[1]
	by_cart(b); t(.2); fail(g.buggy == a, "the other team's is not yours"); g.ride(); same(g.phase, "roam", "so you cannot get in")
	by_cart(a); t(.2); g.ride(); t(.2); same([g.phase, f.mine, f.driver(0)], ["drive", 0, n.me], "your team's you can drive"); g.buggy.x += 6; t(.7); g.ride(); t(.2); same(f.mine, -1, "and leave")
	# your partner drives it
	var x := a.x + 30; var z := a.z
	claim(0, 0, x, z, 1); sits(0, 1, x, z); t(.5); same(f.driver(0), ids[0], "your partner drives the same one"); fail(a.gap(x, z) < .2, "and you see it go")
	g.phase = "roam"; g.P = Vector3(x + 60, 1.7, z); g.call_buggy(); same(g.hud.small.text, "Ann is driving your buggy", "you cannot call it away"); g.phase = "aim"; f.follow(Vector3(x + 90, 0, z), 0); fail(a.gap(x, z) < .2, "nor does it follow you"); g.phase = "roam"
	by_cart(a); t(.2); same(p.lift_near(g.P, 4), ids[0], "but you can sit beside them"); g.ride(); t(.4); same([g.phase, g.aboard], ["drive", ids[0]], "in it"); await snap("buggies-beside")
	claim(0, 0, x, z, 0); sits(0, 0, x + 2, z); t(.5); same([g.phase, g.aboard, f.mine], ["drive", "", 0], "when they get out you have the wheel"); g.ride(); t(.3); same(g.phase, "roam", "you get out as well")
	# calling it
	g.P = Vector3(x + 60, 1.7, z); t(.1); g.call_buggy(); same(g.hud.small.text, "Ann is beside your buggy", "not from under your partner's nose either")
	sits(0, 0, x + 90, z); sits(2, 0, x + 2, z); t(.2); g.call_buggy(); t(.1); fail(a.gap(g.P.x, g.P.z) < 46, "somebody of the other team there does not matter: it comes")
	sits(0, 0, x + 400, z); t(.1); var far := spot(0, 40); g.phase = "roam"; f.follow(Vector3(far.x, 0, far.y), 0); t(.1); fail(a.gap(far.x, far.y) < 46, "it comes along when you go straight to your ball"); var was := f.say[0][0] as int; f.follow(Vector3(far.x, 0, far.y), 0); same(f.say[0][0], was if a.gap(far.x, far.y) <= Fleet.FAR else was + 1, "and is left there if it is close")
	# the other team
	claim(1, 1, b.x + 5, b.z, 1); sits(1, 2, b.x + 5, b.z); t(.5); same(f.driver(1), ids[1], "the other team drives theirs"); by_cart(b); t(.2); g.ride(); t(.2); same(g.aboard, ids[1], "you may ride along"); claim(1, 1, b.x, b.z, 0); sits(1, 0, b.x + 30, b.z); t(.8); same([g.phase, g.aboard, f.mine], ["roam", "", -1], "but you do not get their wheel")
	fail(Fleet.check(sent({r = p._round, a = f.say}), p._round, 2).size() == 2 and Fleet.check(sent({r = p._round, a = f.say}), p._round).is_empty(), "what you send can be read, and not in free play")
	# a partner leaves
	n.known.erase(ids[0]); p._seen[ids[0]] = -99.0; p._sync(); t(.2); by_cart(a); t(.2); g.ride(); t(.2); same(f.mine, 0, "alone you still have your buggy"); g.ride(); t(.3)
	n.known.erase(ids[1]); n.known.erase(ids[2]); p._seen[ids[1]] = -99.0; p._seen[ids[2]] = -99.0; p._sync(); t(.2); fail(f.may(1), "and when the other team has left, theirs too")
	start(Sides.SCRAMBLE, 3); p.play(); t(2); for i in 3: put(i, 0, 0, 300)
	t(.3); fail(not f.on and f.own.visible and not a.visible and not b.visible and g.buggy == f.own, "in a scramble everyone has their own again"); fail(p.players.values().all(func(o: Other) -> bool: return o.buggy.visible), "the others too")
	start(Sides.FREE, 2); p.play(); t(1); same(f.carts.size(), 4, "free play has four"); same(f._colours, [-1, -1, -1, -1], "which are white")
	start(Sides.ALTERNATE, 3); p.play(); t(1); same([f.carts.size(), f.carts.filter(func(c: Buggy) -> bool: return c.visible).size(), f.get_children().filter(func(c: Buggy) -> bool: return c.visible).size()], [2, 2, 2], "and alternate shot two again")
func scramble() -> void:
	start(Sides.SCRAMBLE, 3); g._choose("scoring", 0); g.party.play(); t(2)
	for i in 3: put(i, 0, 0, 300)
	ball(0, [], 0, 0); ball(2, [], 0, 0); t(.1)
	same(s.called(0), "You and Bob", "a scramble in teams"); same(who(), "Me", "you hit first")
	hit(200); t(.1); same(s.ball.n, 0, "nothing is settled yet"); t(2.5); same(who(), "Bob", "then your partner"); same(g.party.wait_words(), "Waiting for Bob to hit", "it says so"); fail(not g.party.my_turn(), "you only hit once")
	barred("twice")
	put(1, 0, 1, 170, true); t(.1); fail(not s.ready(), "not while the ball is in the air"); put(1, 0, 1, 170); tries(1, 0, 0, 170); t(.2)
	fail(s.ready() and g.hud._choice.visible, "both have hit, so you choose"); same(s.choices().map(func(c: Dictionary) -> String: return g.party.named(c.who)), ["Bob", "Me"], "the closest first"); print("     ", g.hud._choice_l.text.replace("\n", " | ")); await snap("scr-choose")
	same(who(), "Ann", "the other team does not have to wait")
	fail(g.party.players[ids[1]].ball.visible, "you can see your partner's ball"); key(KEY_1); t(.2); fail(at(170), "you play from Bob's ball"); same([g.strokes, s.ball.n, g.shots.size()], [1, 1, 1], "which is one stroke"); fail(not s.ready() and not g.hud._choice.visible, "and chosen")
	fail(not g.party.players[ids[1]].ball.visible, "one ball lies there")
	tries(0, 0, 0, 100); tries(2, 0, 0, 160); fail(not s.ready(), "the other team's shots are not yours"); ball(2, [], 1, 100); t(.1); same(who(), "Me", "the furthest team plays")
	# lost balls
	g.phase = "aim"; g.press(); g._impact(); g.ball.moving = false; g.sw.held = false; g._out(); t(3); same(g.strokes, 2, "out of bounds costs nothing yet"); fail(g.relief.is_empty() and g.phase == "roam", "and you need not choose where to drop")
	tries(1, 0, 1, 30, 1, "Water"); t(.2); var all := s.choices(); same(all.map(func(c: Dictionary) -> int: return c.cost), [1, 2, 1], "all lost: drop, or hit again"); print("     ", g.hud._choice_l.text.replace("\n", " | ")); await snap("scr-lost")
	s.pick(2); t(.1); fail(at(170), "you hit again from there"); same([g.strokes, s.ball.n], [3, 2], "for a stroke and a penalty")
	# two pick at once
	ball(2, [], 2, 1)
	tries(1, 0, 2, 20); g.phase = "aim"; hit(40); t(2.5); s.pick(1); fail(at(40), "you pick your own"); t(.1)
	ball(1, [], 3, 20, 1); t(.2); fail(at(40) == (n.me < ids[1]), "if two pick at once, both keep the same one")
	# a partner picks, then holes out
	var o: Dictionary = s.ball; tries(1, 0, 3, 3, 0, "Green"); g.phase = "aim"; hit(6); t(2.5); ball(1, [], 4, 3, 1); t(.2); fail(at(3) and g.strokes == 5, "a partner may pick as well"); same(g.hud.small.text if g.hud.big.text == "Your turn" else "From Bob's ball. 10 ft to the pin", "From Bob's ball. 10 ft to the pin", "it says which")
	ball(1, [6], 0, 0); put(1, 1, 0, 300, false, [6]); t(.2); same([g.hole, g.scores], [1, [6]], "one ball in the hole is enough")
	# someone who does not hit
	ball(2, [5], 1, 20); g.hud.hush(); hit(180); t(3); fail(not s.ready(), "you wait for Bob"); play_on("Bob"); fail(s.ready(), "but not for ever"); s.pick(0); same([g.strokes, s.ball.n], [1, 1], "and play on")
	hit(90); t(2.5); n.known.erase(ids[1]); g.party._seen[ids[1]] = -99.0; g.party._sync(); t(.2); same([g.strokes, s.ball.n], [2, 2], "a partner who leaves is not waited for"); fail(at(90), "you play your ball")
	hit(30); t(.1); same([g.strokes, s.ball.n], [3, 3], "by yourself every shot counts"); t(2.5)
func together() -> void:
	start(Sides.TOGETHER, 2); g._choose("scoring", 1); await snap("lobby-together"); g.party.play(); t(2)
	for i in 2: put(i, 0, 0, 300)
	t(.1); same(s.called(0), "You, Ann and Bob", "all in one team"); fail(not g.party.match_play(), "which plays against par"); same(who(), "Me", "one after the other")
	hit(200); t(2.5); same(who(), "Ann", "Ann"); tries(0, 0, 0, 150); same(who(), "Bob", "and Bob"); tries(1, 0, 0, 180); t(.1); fail(s.ready(), "then you choose"); await snap("together-choose"); s.pick(0); fail(at(150), "the best of three")
	fail(g.hud._group_box.visible, "the list is there for one team too"); print("     ", g.party._lines().map(func(q: Array) -> String: return q[1]))
	var o := []; for i in 18: o.append(4)
	g.scores.assign(o.slice(0, 17)); g.hole = 17; g.new_hole(); s.ball.o = o.slice(0, 17); g.phase = "roam"; var before: int = g.totals.size()
	for i in 2: put(i, 17, 4, 0, false, o, true)
	ball(0, o, 0, 0); t(.3); same(g.phase, "done", "the round ends for everyone"); same(g.scores.size(), 18, "with all the holes"); same(g.totals.size(), before, "and is not one of your own rounds"); fail("72" in g.hud.round_end._title.text, g.hud.round_end._title.text)
## You join a round that is under way, on another hole than the host.
func joining() -> void:
	start(Sides.ALTERNATE, 3); g.party.play(); t(.05); g.phase = "roam"
	g.scores.assign([0, 0, 0, 0]); g.hole = 4; g.new_hole(); s.begin()
	put(1, 3, 2, 120, false, [4, 5, 3]); ball(1, [4, 5, 3], 2, 120); t(.1); t(1)
	same([g.hole, g.scores, g.strokes], [3, [4, 5, 3], 2], "you take over your team's round"); fail(at(120) and g.near_ball(), "at its ball"); barred("before your partner has")
	n.known[ids[1]].pres.b = {"o": "x", "k": 3}; n.known[ids[1]].pres.a = [1]; t(.1); same(g.hole, 3, "nonsense from outside is ignored")
	n.known[ids[1]].pres.b = sent({r = g.party._round, o = [4, 5, "x"], n = 1e30, s = -4, x = "a", z = 1e30, k = [[1, 2], 5, [99, 1, 3, 4]], by = "me"}); t(.1); same(g.hole, 3, "and half nonsense")
## Match play: giving up a hole on the green.
func hold(secs: float) -> void:
	var e := InputEventKey.new(); e.physical_keycode = Keys.now.concede; e.keycode = Keys.now.concede; e.pressed = true; Input.parse_input_event(e); Input.flush_buffered_events()
	t(secs); e = e.duplicate(); e.pressed = false; Input.parse_input_event(e); Input.flush_buffered_events()
func mine(far: float) -> void: g.in_hand = false; g.strokes = 2; var b := spot(g.hole, far); g._put_ball(b.x, b.y); g.phase = "roam"
func concede() -> void:
	start(Sides.OWN, 1); g._choose("scoring", 1); g.party.play(); t(2)
	put(0, 0, 2, 3); mine(60); t(.1); fail(not g.may_concede() and not g.hud._give.visible, "you cannot concede from the fairway"); hold(2); same(g.scores, [], "not by holding the key either")
	mine(5); t(.1); fail(g.hud._give.visible, "on the green you can"); same(g.hud._give_l.text, "Hold K to concede the hole", "and it names the key"); await snap("concede")
	hold(1); t(.1); same([g.scores, g.conceding], [[], 0.0], "letting go early changes nothing"); hold(1.7); same([g.scores, g.hole, g.in_hand], [[Tally.GAVE], 1, true], "after a second and a half the hole is given up"); same(g.hud.big.text, "You conceded the 1st", "it says so")
	put(0, 1, 0, 300, false, [Tally.GIVEN]); t(4); same(g.hud.big.text, "Ann wins the 1st", "Ann wins it"); same(who(), "Ann", "and goes first"); same(g.party._lines()[0][1].contains("1 down"), true, "you are 1 down"); g.show_card(true); t(.5); await snap("concede-card"); g.show_card(false)
	mine(100); put(0, 2, 0, 300, false, [Tally.GIVEN, Tally.GAVE]); t(.2); same(g.scores, [Tally.GAVE, Tally.GIVEN], "Ann gives you the 2nd"); fail(g.stood.keys() == [0, 1] and g.stood[0] >= Course.holes[0].par + 3 and g.stood[1] > 0, "and both count for something on the leaderboards: %s" % g.stood); same(g.hud.big.text, "The 2nd is yours", "and it says so"); same(g.hud.small.text, "Ann conceded it. The 3rd tee is next.", "with who"); same(g.party.standing().t.won, [1, 1], "one each")
	g._choose("scoring", 0); mine(5); t(.1); fail(not g.may_concede(), "not in stroke play"); g._choose("scoring", 1)
	mine(5); g.phase = "swing"; t(.05); fail(not g.may_concede(), "nor in the middle of a swing"); g.phase = "roam"
	var o := []; for i in 17: o.append(4)
	g.scores.assign(o); g.hole = 17; g.new_hole(); put(0, 17, 2, 2, false, o); mine(4); hold(1.7); same(g.phase, "done", "conceding the last hole ends the round"); fail(g.hud.round_end._title.text == "Round finished", g.hud.round_end._title.text + ", " + g.hud.round_end._text.text)
	# three play on
	start(Sides.OWN, 2); g.party.play(); t(2)
	put(0, 1, 0, 300, false, [Tally.GAVE]); put(1, 0, 2, 5); mine(4); t(.2); same(g.scores, [], "with three, the hole goes on when one concedes")
	put(1, 1, 0, 300, false, [Tally.GAVE]); t(.2); same(g.scores, [Tally.GIVEN], "and is yours when both have"); same(g.hud.small.text, "Ann and Bob conceded it. The 2nd tee is next.", "it names both")
	same(Tally.holes([[Tally.GAVE], [5], [4]]).by, [2], "else the best of the rest wins"); same(Tally.holes([[Tally.GAVE], [Tally.GAVE]]).by, [Tally.HALVED], "two at once: halved")
	# teams
	start(Sides.ALTERNATE, 3); g.party.play(); t(2); for i in 3: put(i, 0, 1, 300)
	ball(1, [], 1, 5); ball(0, [], 2, 4); t(.2); fail(g.may_concede(), "either partner may, even if it is not their turn"); hold(1.7); same([g.scores, s.ball.o], [[Tally.GAVE], [Tally.GAVE]], "for the whole team")
	put(1, 1, 0, 300, false, [Tally.GAVE]); ball(1, [Tally.GAVE], 0, 0); put(2, 1, 0, 300, false, [Tally.GIVEN]); put(0, 1, 0, 300, false, [Tally.GIVEN]); ball(2, [Tally.GIVEN], 0, 0); t(.2)
	same(g.party.standing().t.won.max(), 1, "the other team wins it")
	var other := 1 - s.mine(); var i := ids.find(s.members(other)[0]); var h: int = g.hole
	ball(i, [Tally.GIVEN, Tally.GAVE], 0, 0); t(.2); same([g.scores.size(), g.scores[-1]], [h + 1, Tally.GIVEN], "a team that concedes gives you the hole"); fail(g.hud.small.text.begins_with(g.party.named(ids[i]) + " conceded it"), g.hud.small.text)
	var mate: String = s.members(s.mine()).filter(func(id: String) -> bool: return id != n.me)[0]; i = ids.find(mate)
	ball(i, g.scores + [Tally.GAVE], 0, 0); t(.2); same(g.hud.big.text, "%s conceded the 3rd" % g.party.named(mate), "you hear that your partner conceded")
