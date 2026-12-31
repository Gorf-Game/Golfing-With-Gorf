extends Node
## Practice swings: nothing about the ball, the score or the turn changes, and they read the same as the real thing. godot --headless tests/practice.tscn, or with "-- <folder>" in a window for pictures. It overwrites the saved settings: give it an XDG_DATA_HOME of its own.
var g: Node3D
var bad := 0
var to := ""
func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: bad += 1
func t(secs: float) -> void:
	for i in maxi(1, roundi(secs * 60)): g.tick(1.0 / 60)
func key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = code; e.keycode = code; e.pressed = down; g._unhandled_input(e)
func snap(n: String) -> void:
	if not to: return
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(to.path_join(n + ".png"))
## Puts you over a ball lying here.
func at(x: float, z: float, club: int, stroke := 1) -> void:
	g._timers.clear(); g.lined = {}; g.strokes = stroke; g.in_hand = stroke == 0; g.set_wind(Vector2.ZERO); g.ball.moving = false
	g.ball.x = x; g.ball.z = z; g.setup(); g.set_club(club); g.aim = .1; g.acc = 0.0; t(.5)
## A swing, down to the moment the club comes through. Returns how fast and how far off line it was.
func swing(dx: float, dy: float) -> Array:
	g.press(); t(1.3)
	var putt: bool = g.sw.club.putt
	for i in 30: g.move((5 if putt else 12) * g.sw.way, 0); g.tick(1.0 / 60)
	var n := 0
	while not g.sw.done and n < 200: g.move(dx * g.sw.way, dy); g.tick(1.0 / 60); n += 1
	return [g.sw.done, g.sw.rate, g.hud.feedback.hit_off, g.hud.feedback.title]
## Everything a practice swing has to leave alone.
func state() -> Array:
	var b: Ball = g.ball
	return [b.x, b.y, b.z, b.moving, g.strokes, g.shots.size(), g.scores.size(), g.in_hand, g.hits, g.pick, g.shot, g.club, g.party.hit.duplicate(), g.hole, g.aim]

func _ready() -> void:
	var a := OS.get_cmdline_user_args(); if a: to = a[0]
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); Sfx.muted = true
	if to: get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 720); g._scale(); g.quality = 1; g._options()
	g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go"); g.sw.pace = 1; g.sw.learns = false
	var h: Dictionary = Course.holes[0]
	for way: float in [1.0, -1.0]:
		var l := Look.new(); l.v.lefty = 0 if way > 0 else 1; g.dress(l)
		for q: Array in [["a driver on the tee", h.tx, h.tz, 0, 0, -30.0], ["an iron", 5.0, -150.0, 6, 1, -28.0], ["an iron off line", 5.0, -150.0, 6, 1, -28.0, 4.0], ["a putt", 45.0, -322.0, Ball.PUTTER, 1, -14.0]]:
			var name: String = q[0] + (" left-handed" if way < 0 else "")
			var dy: float = q[6] if q.size() > 6 else 0.0
			at(q[1], q[2], q[3], q[4]); key(KEY_T)
			check(g.practice, name + ": T turns it on")
			var was := state()
			var tried := swing(q[5], dy)
			check(tried[0] and state() == was, name + ": the club comes through and nothing else changes")
			check(g.teed() == (q[4] == 0) and not g.party._busy(), name + ": the ball stays on its peg, and it is no turn")
			t(.1); if way > 0: await snap("through " + name)
			t(3); check(g.phase == "aim" and state() == was and g.hud.feedback.visible, name + ": you are back over the ball, and can still read the panel")
			if way > 0: await snap("after " + name)
			var twice := swing(q[5], dy); check(twice[0] and state() == was, name + ": and again")
			g.press(); t(.5); check(g.phase == "swing" and not g.sw.done and g.sw.held, name + ": a click while the club is up goes straight on")
			g.release(); t(2); check(g.phase == "aim" and state() == was, name + ": letting go puts it down")
			key(KEY_T); check(not g.practice and not g.hud.feedback.visible, name + ": T turns it off")
			t(.5); var hit := swing(q[5], dy)
			check(hit[0] and g.ball.moving and g.strokes == was[4] + 1, name + ": the next one counts")
			check(is_equal_approx(hit[1], tried[1]) and is_equal_approx(hit[2], tried[2]) and hit[3] == tried[3], "%s: the readings are the same (%.3f %.4f %s)" % [name, tried[1], tried[2], tried[3]])
	# when it can not be turned on or off
	g.dress(Look.new()); at(5, -150, 6); g.press(); t(.8); key(KEY_T); check(not g.practice, "not halfway through a real swing")
	g.release(); t(1); key(KEY_T); g.press(); t(.8); key(KEY_T); check(g.practice, "nor off halfway through a practice one"); g.release(); t(1)
	g.pick = Vector2(.5, 0); swing(-28, 0); check(g.pick == Vector2(.5, 0), "the spin you chose is kept"); t(3)
	g.roam(false); t(.2); check(not g.practice and not g.hud.feedback.visible, "walking away ends it")
	key(KEY_T); t(.3); check(g.loose() and g.phase == "aim", "on foot you swing where you stand, see tests/waiting"); key(KEY_T); check(not g.practice and g.phase == "roam", "and stop again")
	g.line_up(); t(.5); check(g.phase == "aim" and not g.practice, "stepping up is for real again")
	key(KEY_T); swing(-28, 0); g.restart(); t(3); check(not g.practice and g.strokes == 0, "starting the hole again ends it as well")
	# the game learns your usual speed from them too
	g.sw.learns = true; g.sw.forget(); at(5, -150, 6); key(KEY_T)
	for i in 5: swing(-28, 0); t(3)
	check(g.sw.usual[1].size() == 5 and not g.sw.learning() and g.strokes == 1, "five practice swings teach the game your speed, without a stroke")
	key(KEY_T); swing(-28, 0); check(absf(g.sw.rate - 1) < .03 and g.strokes == 2, "and the same swing for real is then 100%% (%.2f)" % g.sw.rate); g.sw.forget()
	# a key somebody already uses for something else
	var f := ConfigFile.new(); f.set_value("keys", "map", KEY_T); Keys.from(f); check(Keys.now.map == KEY_T and Keys.now.practice == 0, "whatever was on T before stays there"); Keys.reset()
	print("problems ", bad); get_tree().quit(1 if bad else 0)
