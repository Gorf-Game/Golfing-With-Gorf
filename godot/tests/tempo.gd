extends Node
## 100% is your own usual swing, whatever your mouse; a perfect speed is worth hitting, and a harder swing is a gamble. godot --headless tests/tempo.tscn, with "-- all" for the whole table. It overwrites the saved settings: give it an XDG_DATA_HOME of its own.
class Flat extends Ball: ## a ball on an endless flat fairway
	func _ground(_x: float, _z: float) -> float: return 0.0
	func _surface(_x: float, _z: float) -> String: return "fairway"
	func _slope(_x: float, _z: float) -> Vector2: return Vector2.ZERO
	func _trees(_dt: float) -> void: pass
var bad := 0
func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what); bad += int(not ok)

## Takes the club back by this share and swipes through at this many pixels a second, on a screen of this many frames a second.
func swipe(s: Swing, c: int, share: float, px: float, fps := 60) -> Swing:
	s.club = Ball.CLUBS[c]; s.reset(); s.held = true
	var u := Swing.PUTT if s.club.putt else Swing.FULL
	for i in 60: s.move(s.max_back() * share / 60 / u, 0); for k in 4: s.step(1.0 / 240)
	for i in 120: s.step(1.0 / 240)
	var acc := 0.0
	for i in 900:
		if s.done: break
		s.move(-px / fps, 0); acc += 1.0 / fps
		while acc >= 1.0 / 240 and not s.done: acc -= 1.0 / 240; s.step(1.0 / 240)
	return s

## How far a full swing goes and how far right it ends up, in yards.
func hit(c: int, rate: float, fate: float, off := 0.0, chance := .5) -> Vector2:
	var w := Swing.new(); w.club = Ball.CLUBS[c]; w.top = w.max_back(); w.rate = rate; w.off = off
	var b := Flat.new(); b.y = Ball.RADIUS; w.strike(b, 0, 0, 0, "fairway", 0, fate, chance)
	while b.moving and b.time < 44: b.step(1.0 / 240)
	return Vector2(b.x, -b.z) * Course.YD

func hit_kind(rate: float, chance: float) -> String:
	var w := Swing.new(); w.club = Ball.CLUBS[0]; w.top = w.max_back(); w.rate = rate
	var r := w.strike(Flat.new(), 0, 0, 0, "fairway", 0, 0, chance)
	return "top" if r.thin >= Swing.TOPPED else "pure" if r.pure else ""

func _ready() -> void:
	Course.pin = Vector2(9000, 9000)
	for px: float in [1000, 2500, 5000, 9000, 16000]:
		var s := Swing.new(); s.learns = true; var most := 0.0; var n := 0
		for i in 5: swipe(s, 0, 1, px * [1.1, .85, 1.0, 1.2, .95][i], [60, 165][i % 2]); most = maxf(most, s.rate); n = s.learn()
		check(n == 5 and most <= 1 and not s.learning(), "a mouse at %d px a second: known after five swings, and none of them was too hard" % px)
		var got := [.5, .9, 1.0, 1.1, 1.25, 1.4, 2.1].map(func(k: float) -> float: return swipe(s, 0, 1, px * k, 165).rate)
		check(absf(got[2] - 1) < .02 and got[1] >= .945 and got[3] <= 1.055, "your usual swing is %d%%, a tenth slower or faster %d%% and %d%%" % [got[2] * 100, got[1] * 100, got[3] * 100])
		check(got[0] > .4 and got[0] < .65 and got[4] > 1.08 and got[4] < 1.17 and got[5] > 1.15 and got[6] > 1.45, "half as fast is %d%%, a quarter faster %d%%, 1.4 times %d%% and twice as fast %d%%" % [got[0] * 100, got[4] * 100, got[5] * 100, got[6] * 100])
		check(s.learn() == 0 and s.usual[1].size() == 5 and s.usual[0].is_empty(), "and it is not learnt again")
		for i in 5: swipe(s, 12, .2, px * .4); s.learn()
		check(absf(swipe(s, 12, .2, px * .4).rate - 1) < .02 and absf(swipe(s, 0, 1, px).rate - 1) < .02, "short swings have a usual speed of their own")
	var p := Swing.new(); var q := Swing.new(); q.learns = true; q.usual = [[4.0, 4.0, 4.0, 4.0, 4.0], [4.0, 4.0, 4.0, 4.0, 4.0]]
	check(swipe(p, Ball.PUTTER, .5, 700).rate == swipe(q, Ball.PUTTER, .5, 700).rate and p.rate > .2, "putts are as they were")
	for c: int in [0, 1, 6, 11]:
		var n: String = Ball.CLUBS[c].n; var full := hit(c, 1, 0); var luck := range(-10, 11).map(func(i: int) -> float: return i / 10.0)
		check(hit(c, .96, 1).distance_to(full) < .1 and hit(c, 1.05, -1).distance_to(full) < .1, "%s: 95 to 105%% is all the same shot, %d yd" % [n, full.y])
		check(hit(c, .94, 0).y < full.y - 1, "just short of it loses %.0f yd" % (full.y - hit(c, .94, 0).y))
		check(hit(c, 1, 0, .013).distance_to(full) < .1 and absf(hit(c, .94, 0, .02).x) > 1.2 * absf(hit(c, 1, 0, .02).x), "a perfect speed forgives a small miss")
		for r: float in ([1.07, 1.1, 1.15, 1.2] if OS.get_cmdline_user_args() else [1.1, 1.2]):
			var all := luck.map(func(f: float) -> Vector2: return hit(c, r, f)); var side := 0.0; var far := 0.0; var fair := 0
			for v: Vector2 in all: side += absf(v.x) / 21; far += v.y / 21; fair += int(absf(v.x) < 16)
			print("     %s at %d%%: straight %.0f yd, on average %.0f yd and %.0f aside, worst %.0f yd and %.0f aside, %d of 21 within 16 yd" % [n, r * 100, hit(c, r, 0).y, far, side, all[20].y, all[20].x, fair])
			check(hit(c, r, 0).y > full.y + 1 and all[20].y < hit(c, r, 0).y and absf(all[20].x + all[0].x) < 1 and side > 0, "a gamble at %d%%" % (r * 100))
	var full := hit(0, 1, 0).y
	var bit := range(-10, 11).map(func(i: int) -> Vector2: return hit(0, 1.1, i / 10.0))
	check(bit.all(func(v: Vector2) -> bool: return absf(v.x) < 10 and v.y > full), "110%% is forgiven: %.0f to %.0f yd further, and never more than %.0f aside" % [bit[0].y - full, bit[10].y - full, absf(bit[20].x)])
	var pure := hit(0, 1.5, 1, 0, .99); var top := hit(0, 1.5, 0, 0, .01)
	check(pure.y > 300 and pure.y < 312 and absf(pure.x) < 1, "the hardest swing of all, struck pure, goes %.0f yd" % pure.y)
	check(top.y < 80 and hit(6, 1.5, 0, 0, .01).y < 60, "and topped %.0f" % top.y)
	check(absf(hit(0, 1.5, 0).y - hit(0, 1.2, 0).y) < .1 and absf(hit(0, 1.5, 1).x) > absf(hit(0, 1.2, 1).x) + 10, "most often it is no longer than at 120%, only wilder")
	check(hit(0, 1.2, 0, 0, 0) == hit(0, 1.2, 0, 0, 1), "none of that up to 120%")
	var usually := [0, 0]
	for i in 1000: usually[0] += int(hit_kind(1.5, i / 1000.0) == "top"); usually[1] += int(hit_kind(1.5, i / 1000.0) == "pure")
	check(absi(usually[0] - 330) < 5 and absi(usually[1] - 100) < 5, "at 150%% it is topped %d times in 1000 and pure %d times" % usually)
	var putter := Swing.new(); check(swipe(putter, Ball.PUTTER, .5, 9000).rate <= 1.2, "a putt never counts as more than 120%")
	# in the game
	var g: Node3D = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false)
	g.sw.forget(); g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go"); g.set_wind(Vector2.ZERO)
	check(g.sw.learns and g.sw.usual == [[], []], "the game starts out not knowing you")
	for i in 7:
		g._timers.clear(); g.lined = {}; g.strokes = 1; g.in_hand = false; g.ball.moving = false; g.ball.x = 5; g.ball.z = -150; g.setup(); g.set_club(4); g.press()
		for k in 80: g.tick(1.0 / 60)
		for k in 30: g.move(12.5, 0); g.tick(1.0 / 60)
		for k in 200:
			if g.sw.done: break
			g.move(-130 if i < 6 else -180, 0); g.tick(1.0 / 60)
		if i in [0, 4]: check(g.hud.small.text == ["Learning your full swing: 1 of 5", "", "", "", "That is your usual full swing, so it counts as 100% now. Swing sensitivity: " + Hud.percent(g.swing_sens())][i], g.hud.small.text)
		if i == 5: check(absf(g.sw.rate - 1) < .03 and "perfect speed" in g.note.to_lower(), g.note)
		if i == 6: check(g.sw.rate > 1.15 and "too hard" in g.note, g.note)
	await get_tree().process_frame
	var was: Array = g.sw.usual.duplicate(true); g.sw.forget(); g._load()
	check(g.sw.usual == was and was[1].size() == 5, "and it is remembered")
	g._menu("relearn"); check(g._to_tune and g.sw.usual == was, "and stays until you have tuned in another")
	print("problems: ", bad); get_tree().quit(1 if bad else 0)
