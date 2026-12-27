extends Node
## Whose turn it is in a group, and who wins at match play, with made-up friends. godot --headless tests/turns.tscn, or with "-- <folder>" in a window for pictures.
var g: Node3D
var n: Net
var ids: Array[String] = []
var bad := 0
var to := ""
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: bad += 1
func same(got: Variant, want: Variant, what: String) -> void: fail(got == want, "%s: %s%s" % [what, got, "" if got == want else ", not %s" % want])
## A friend on a hole: strokes played, how far short of the pin their ball lies, whether they are in the middle of a shot, and their scores.
func put(i: int, hole: int, s: int, far: float, busy := false, o: Array = [], done := false) -> void:
	var h: Dictionary = Course.holes[hole]
	var b: Vector2 = h.pin + Vector2(h.tx - h.gx, h.tz - h.gz).normalized() * far
	var v := [b.x, 0, b.y, 0, 0, b.x, Course.ground(b.x, b.y), b.y, b.x + 4, Course.ground(b.x, b.y), b.y, 0, 0, 0, 0, 0, 0, 0, b.x, b.y]
	n.known[ids[i]].pres.p = {"r": float(g.party._round), "h": 1.0 if busy else 0.0, "b": 1.0 if busy else 0.0, "c": 6.0, "s": float(s), "d": 1.0 if done else 0.0, "hl": float(hole), "t": 0.0, "q": "", "k": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
		"o": o.map(func(x: int) -> float: return float(x)), "v": v.map(func(a: Variant) -> float: return float(a))}
func me(hole: int, s: int, far: float, o: Array) -> void:
	var h: Dictionary = Course.holes[hole]
	g.scores.assign(o); g._timers.clear(); g.hole = hole; g.new_hole(); g.strokes = s; g.in_hand = s == 0
	if s:
		var b: Vector2 = h.pin + Vector2(h.tx - h.gx, h.tz - h.gz).normalized() * far
		g.ball.x = b.x; g.ball.z = b.y; g.ball.y = Course.ground(b.x, b.y) + Ball.RADIUS
	g.setup()
func t(secs := .1) -> void:
	for i in maxi(1, int(secs * 60)): g.party._process(1.0 / 60); g.tick(1.0 / 60)
func who() -> String: t(); var q: Dictionary = g.party.turn(); return g.party.named(q.id) if q else ""
func snap(name: String) -> void:
	if not to: return
	RenderingServer.render_loop_enabled = true
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [to, name]); RenderingServer.render_loop_enabled = false
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args(); if args: to = args[0]
	sums()
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.party.set_process(false); Sfx.muted = true
	if to: get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 720); g._scale(); g.quality = 1; g._options()
	for i in 5: g.tick(1.0 / 60)
	n = Net.new(); n.me = Net.PRE + "p" + "5".repeat(24); n.up = true; g.party.net = n; g.party.name_ = "Me"; g.party.code = "KTRW"
	for q: Array in [["Ann", "3"], ["Bob", "7"]]:
		var id: String = Net.PRE + "p" + q[1].repeat(24); ids.append(id); n.known[id] = {pres = {"n": q[0]}}
	g.party._put({e = 1, r = 0, st = "lobby", h = 0, c = 0, tp = true, mp = false, w = 7, pl = [n.me]}); g.party._sync()
	g._choose("scoring", 1); fail(g.party.g.mp and g.matched, "the host picks match play"); await snap("lobby")
	g._menu("options"); g.hud.options.open_tab("Game"); fail(g.hud.options._rows.scoring.visible, "the host can also change it in the options"); await snap("options"); g.hud.options.close()
	g.party.play(); t(1.5)
	fail(g.party.match_play() and g.party.g.pl.size() == 3, "a match of three starts")
	# the tee
	put(0, 0, 0, 300); put(1, 0, 0, 300); me(0, 0, 0, [])
	same(who(), "Me", "on the first tee the order of joining counts")
	me(0, 1, 160, []); same(who(), "Ann", "then the next on the tee, however close the others are")
	g.phase = "aim"; g.press(); same(g.phase, "aim", "you cannot swing before your turn"); await snap("waiting")
	put(0, 0, 1, 170); same(who(), "Bob", "everybody tees off first")
	put(1, 0, 1, 150, true); same(who(), "Bob", "while a ball rolls nobody else plays")
	# through the green
	put(1, 0, 1, 150); same(who(), "Ann", "the furthest from the pin plays")
	put(0, 0, 2, 9); same(who(), "Me", "then the next furthest"); fail(g.party.my_turn(), "which is you"); fail(g.hud.big.text == "Your turn", "and it says so")
	g.phase = "aim"; g.press(); same(g.phase, "swing", "now you can swing"); g.release(); t(1)
	me(0, 2, 2, []); put(1, 0, 2, 40); same(who(), "Bob", "off the green before on it")
	# someone just off the green, nearer than a long putt
	var h: Dictionary = Course.holes[0]; var edge := 0.0
	var dir := Vector2(h.tx - h.gx, h.tz - h.gz).normalized()
	while Course.surface(h.pin.x + dir.x * edge, h.pin.y + dir.y * edge) == "green": edge += .5
	put(1, 0, 3, edge + 1.5); me(0, 2, edge - 1, [])
	g.ball.x = h.pin.x - dir.x * 1.0; g.ball.z = h.pin.y - dir.y
	put(0, 0, 2, edge - 1); same(who(), "Bob", "even from the fringe")
	put(1, 0, 4, 1.5); same(who(), "Ann", "then the longest putt")
	put(0, 0, 3, 0, false, [3]); same(who(), "Bob", "and those who are in are out of it")
	# a tie for the honour
	put(0, 1, 0, 300, false, [4]); put(1, 1, 0, 300, false, [3]); me(1, 0, 0, [4]); same(who(), "Bob", "the winner of a hole tees off first")
	put(1, 1, 1, 100, false, [3]); same(who(), "Me", "then the order of before, if level")
	me(1, 1, 90, [4]); same(who(), "Ann", "and last the last")
	put(0, 0, 3, 0, false, [4]); same(who(), "Ann", "also while still walking off the green")
	# someone who does not play
	put(0, 1, 0, 300, false, [4]); t(50); fail(g.party.turn().id == ids[0], "there is time to walk to the ball")
	t(12); same(g.party.named(g.party.turn().id), "Bob", "after a minute the next may play")
	put(1, 1, 2, 5, false, [3]); t(.2); fail(g.party.my_turn(), "and the one after that")
	put(0, 1, 1, 200, false, [4]); same(who(), "Ann", "back in line after a shot")
	put(0, 1, 1, 200, true, [4]); t(62); fail(g.party.turn().id == n.me, "nor does a swing held for ever stop the rest")
	# someone leaves on their turn
	put(0, 1, 2, 180, false, [4]); same(who(), "Ann", "Ann's turn")
	var kept: Dictionary = n.known[ids[0]]; n.known.erase(ids[0]); g.party._seen[ids[0]] = -99.0; g.party._sync()
	same(who(), "Me", "who leaves is not waited for"); n.known[ids[0]] = kept; g.party._sync()
	# the match
	put(0, 2, 0, 300, false, [4, 5]); put(1, 2, 0, 300, false, [3, 4]); me(2, 0, 0, [4, 4]); t(3.5)
	same(g.hud.big.text, "The 2nd is halved", "it says who won a hole"); same(g.hud.small.text, "Bob leads on 1 hole, 16 to play", "and how it stands")
	g.show_card(true); t(1); await snap("card"); g.show_card(false)
	g._choose("scoring", 0); t(.5); fail(not g.party.match_play(), "back to stroke play")
	g._choose("scoring", 1)
	var o := []; for i in 17: o.append(4)
	put(0, 17, 5, 0, false, o + [5], true); put(1, 17, 3, 1, false, o); me(17, 4, 0, o + [4]); g.phase = "done"; t(.5)
	fail(not g.party._ended, "nothing is decided before all are in"); put(1, 17, 5, 0, false, o + [5], true); t(4)
	same(g.hud.big.text, "You win the match by 1 hole", "the match goes to the most holes")
	g.phase = "aim"
	print("problems %d" % bad); get_tree().quit(bad)
func rep(x: int, k: int) -> Array: var a := []; a.resize(k); a.fill(x); return a
func sums() -> void:
	var two := ["You", "Ann"]
	same(Tally.stands(two, Tally.holes([[4, 4], [4, 5]])), "You are 1 up, 16 to play", "one up")
	same(Tally.stands(two, Tally.holes([[4], [4]])), "All square, 17 to play", "level")
	same(Tally.stands(two, Tally.holes([rep(4, 16), rep(4, 13) + rep(3, 3)])), "Ann wins the match 3 and 2", "won early")
	same(Tally.stands(two, Tally.holes([rep(4, 18), rep(4, 13) + rep(3, 3) + rep(9, 2)])), "Ann wins the match 3 and 2", "which stays as it was")
	same(Tally.stands(two, Tally.holes([rep(4, 18), rep(4, 17) + [5]])), "You win the match 1 up", "on the last")
	same(Tally.stands(two, Tally.holes([rep(4, 18), rep(4, 18)])), "The match is halved", "halved")
	var card := func(all: Array) -> Array: var m := Tally.holes(all); return range(all.size()).map(func(i: int) -> String: return Tally.short(m, i))
	same(card.call([[4, 4], [4, 5]]), ["1 up", "1 down"], "on the card"); same(card.call([[4], [4]]), ["all square", "all square"], "level on the card")
	same(card.call([rep(4, 16), rep(4, 13) + rep(3, 3)]), ["lost", "3 & 2"], "won early on the card"); same(card.call([[4], [5], [5]]), ["1 won", "0 won", "0 won"], "three on the card")
	var x := Tally.holes([[4, 0, 3], [4, 5, 4], [5, 6]]); same([x.by, x.won], [[-1, 1], [0, 1, 0]], "ties, holes somebody missed, and one still open")
	same(Tally.strokes(two, [rep(4, 18), rep(4, 17) + [6]]), "You win by 2 strokes", "strokes")
	same(Tally.strokes(["You", "Ann", "Bob"], [rep(4, 18), rep(4, 18), rep(5, 18)]), "You and Ann tie on 72", "a tie")
