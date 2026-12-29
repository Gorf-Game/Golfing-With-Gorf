extends Node
## Plays all eighteen holes by itself through the real controls, tries the wrong tee, and checks nothing gets stuck. godot --headless tests/play.tscn -- [how many holes] [which course]
var g: Node3D
var seen := {}
func t(n: int) -> void:
	for i in n: g.tick(1.0 / 60); seen[g.phase] = true
func key(code: Key, down := true) -> void:
	var e := InputEventKey.new(); e.physical_keycode = code; e.keycode = code; e.pressed = down; g._unhandled_input(e)
func shot(share: float, dy := 0.0) -> void:
	key(KEY_SPACE); t(80)
	var back: float = g.sw.max_back() * share / (Swing.PUTT if g.sw.club.putt else Swing.FULL)
	for i in 30: g.move(back / 30, 0); t(1)
	t(12)
	for i in 70:
		if g.sw.done: break
		g.move(-g.sw.ref_speed() * 1.02 / 60 / (Swing.PUTT if g.sw.club.putt else Swing.FULL), dy); t(1)
	key(KEY_SPACE, false)
func wait_for(list: Array) -> bool:
	for w in 5000:
		if g.phase in list: return true
		if g.relief: drops += 1; g.take_drop(drops % 2)
		t(1)
	print("STUCK in ", g.phase, " on hole ", g.hole + 1); bad += 1
	return false
var bad := 0
var drops := 0
func fail(ok: bool, what: String) -> void:
	if not ok: bad += 1; print("FAIL ", what)

## Reads a putt as you would: how far to turn from the hole, and how hard, for the ball to drop. Zero if nothing does.
func read_putt() -> Vector2:
	var from := Vector2(g.ball.x, g.ball.z); var to: Vector2 = (Course.pin - from).normalized(); var d: float = from.distance_to(Course.pin)
	for pace: float in [.85, .92, 1.0, 1.1, 1.25]:
		var speed := sqrt(1.2 * d) * 1.1 * pace; var turn := 0.0
		for again in 8:
			var b := Ball.new(); var got := [false]; var off := 0.0; var go := to.rotated(turn)
			b.x = from.x; b.z = from.y; b.y = Course.ground(b.x, b.z) + Ball.RADIUS; b.vx = go.x * speed; b.vz = go.y * speed; b.rolling = true; b.gripped = true; b.moving = true
			b.holed.connect(func() -> void: got[0] = true)
			for n in 2000:
				b.step(1.0 / 60); var at := Vector2(b.x, b.z) - from
				if at.dot(to) < d: off = at.cross(to)
				if not b.moving: break
			if got[0]: return Vector2(turn, speed)
			turn += off / d * .8
	return Vector2.ZERO

func _ready() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 5); g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go")
	var a := OS.get_cmdline_user_args(); var c := int(a[1]) if a.size() > 1 else 0
	if Course.id != c: g.phase = "menu"; await g.change_course(c); fail(Course.id == c, "goes to course %d" % c); g._menu("fresh")
	var lies := {}; var wrong := 0
	var most := 18 if not a else int(a[0])
	while g.scores.size() < most and bad < 5:
		var hole: int = g.hole; var h: Dictionary = Course.holes[hole]
		fail(g.in_hand and g.strokes == 0, "hole %d starts clean" % (hole + 1))
		if g.phase == "roam": # stand on every other tee: none of them may let you play
			for i in 18:
				g.P = Vector3(Course.holes[i].tx, 0, Course.holes[i].tz); g.vel = Vector2.ZERO; key(KEY_SPACE); key(KEY_SPACE, false)
				if i != hole: fail(g.phase == "roam" and g.strokes == 0, "tee %d let you play hole %d" % [i + 1, hole + 1]); wrong += 1
				else: fail(g.phase == "aim", "tee %d is open" % (i + 1)); g.roam(false)
			g.line_up()
			var tee := Course.tee_xy(h, g.ball.x, g.ball.z)
			fail(absf(tee.x) <= Course.TEE_SIDE + .01 and tee.y > Course.TEE_BACK - .01 and tee.y < Course.TEE_FRONT + .01, "ball on tee %d" % (hole + 1))
		var last := Vector2.INF; var more := 0 # how often in a row the ball has hardly moved
		for n in 40:
			if not wait_for(["aim", "roam", "done"]) or g.hole != hole or g.phase == "done": break
			if g.phase == "roam": t(10); key(KEY_F); t(60); continue
			var lies_at := Vector2(g.ball.x, g.ball.z); more = more + 1 if lies_at.distance_to(last) < 3 else 0; last = lies_at
			var d: float = g.ball.to_pin(); var lie := Course.surface(g.ball.x, g.ball.z); lies[lie] = lies.get(lie, 0) + 1
			if d < 215: g.aim = atan2(Course.pin.x - g.ball.x, -(Course.pin.y - g.ball.z))
			if d < 9 and lie == "fairway": g.set_club(Ball.PUTTER)
			var read := read_putt() if g.sw.club.putt else Vector2.ZERO
			g.aim += read.x
			g.dirs(); var full: float = g.metres(g.sw.max_back())
			if read.y: shot(clampf(pow(read.y / g.sw.club.v, 2) * (1 + more * .15), .02, 1)); continue # harder if it stays put or keeps rolling back
			shot(clampf(d * 1.12 / full if g.sw.club.putt else pow(clampf(d * .95 / full, 0, 1), 1 / .78) * (1 + more * .15), .1, 1))
		if g.scores.size() <= hole and not g.phase == "done": print("gave up on hole ", hole + 1, " at ", g.ball.pos()); bad += 1; break
	print(Course.about.name, " scores ", g.scores, " total ", g.total(), "; shots from ", lies, "; wrong tees refused ", wrong, "; drops chosen ", drops)
	if most == 18:
		fail(g.phase == "done" and g.hud.round_end.visible and not g.dimming, "round ends with the scorecard"); key(KEY_SPACE); key(KEY_SPACE, false); t(60); fail(g.phase == "done", "a key does not start another round"); g.hud.round_end.again.pressed.emit(); t(60)
		fail(g.hole == 0 and g.scores.is_empty() and g.phase == "aim", "Play again starts a new round")
	# cancelling a swing, restarting while the ball flies, and the menu
	g.hole = 0; g.restart(); t(60); key(KEY_SPACE); t(70); g.move(60, 0); t(5); key(KEY_SPACE, false); t(120)
	fail(g.phase == "aim" and g.strokes == 0, "cancel a swing")
	shot(1); t(30); g.pause(true); fail(g.paused, "pause"); g._menu("restart"); t(60)
	fail(g.phase == "aim" and g.strokes == 0 and not g.ball.moving, "restart")
	print("phases seen ", seen.keys(), " problems: ", bad); get_tree().quit(bad)
