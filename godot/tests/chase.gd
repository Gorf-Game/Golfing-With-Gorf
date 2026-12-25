extends Node
## Hits shots all over the course and checks the camera that follows the ball: never in the ground, water or a tree, the ball in the middle of the picture, and back to you after.
## godot --headless tests/chase.tscn    With -- <folder> it also takes pictures of a drive.
var g: Node3D
var bad := 0
var a := OS.get_cmdline_user_args()
func fail(ok: bool, what: String) -> void:
	if not ok: bad += 1; print("FAIL ", what)
func snap(n: String) -> void:
	if a.is_empty(): return
	for i in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0] + "/chase_" + n + ".png")
func hit(x: float, z: float, hole: int, club: int, share: float, turn: float, name := "") -> Dictionary:
	g._timers.clear(); g.hole = hole; g.new_hole(); g.phase = "aim"; g.ball.moving = false; g.in_hand = false; g.ball.x = x; g.ball.z = z; g.setup(); g.aim += turn; g.set_club(club)
	for i in 30: g.tick(1.0 / 60)
	g.press(); for i in 80: g.tick(1.0 / 60)
	var unit: float = .0036 if g.sw.club.putt else .0098
	for i in 30: g.move(g.sw.max_back() * share / unit / 30, 0); g.tick(1.0 / 60)
	for i in 12: g.tick(1.0 / 60)
	for i in 70:
		if g.sw.done: break
		g.move(-g.sw.ref_speed() / 60 / unit, 0); g.tick(1.0 / 60)
	g.release()
	var me: Vector3 = g.eye; var r := {low = 99.0, tree = 0, off = 0.0, far = 0.0, jump = 0.0, end = 0.0, on = false}; var was: Vector3 = g.cam.position; var n := 0; var still := 0
	while g.phase == "wait" or g.ball.moving:
		if g.relief: g.take_drop(1)
		g.tick(1.0 / 60); n += 1
		if n > 3000: fail(false, "stuck"); break
		if not g.phase == "wait" and not g.ball.moving: break
		if name and n in [20, 60, 150, 260]: await snap(name + str(n))
		var c: Vector3 = g.cam.position
		if not g.chase.on: was = c; continue
		r.on = true
		r.low = minf(r.low, c.y - maxf(Course.ground(c.x, c.z), Course.WATER)); r.jump = maxf(r.jump, c.distance_to(was)); was = c
		for t: Dictionary in Course.trees_near(c.x, c.z): if Vector2(c.x - t.x, c.z - t.z).length() < Course.canopy(t.k, (c.y - t.y) / t.s) * t.s * .9: r.tree += 1
		if n > 90: r.off = maxf(r.off, rad_to_deg((-g.cam.global_basis.z).angle_to(g.ball.pos() - c))); r.far = maxf(r.far, c.distance_to(g.ball.pos()))
		if not g.ball.moving:
			still += 1
			if still == 50: r.end = c.distance_to(g.ball.pos()); if name: await snap(name + "_end")
	g.tick(1.0 / 60)
	fail(g.phase == "fading" or not g.chase.on and (g.cam.position.distance_to(me) < 1.5 or g.in_hand), "the camera comes back to you, in %s" % g.phase)
	for i in 60: g.tick(1.0 / 60)
	fail(not g.dimming and g.hud.fade.modulate.a < .01, "the picture comes back")
	return r
func _ready() -> void:
	seed(3); g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go"); g.chasing = true
	if a: # pictures
		get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1100, 660); g._scale(); g.quality = 1; g._options()
		await hit(Course.holes[0].tx, Course.holes[0].tz, 0, 0, 1, 0, "drive"); get_tree().quit(); return
	var w := {low = 99.0, tree = 0, off = 0.0, far = 0.0, jump = 0.0, end = 0.0}; var n := 0; var went := 0
	for h in 18:
		var q: Dictionary = Course.holes[h]
		for s: Array in [[0, 1.0, 0.0], [0, 1.0, .35], [6, .9, -.4], [10, .6, .1]]:
			var r: Dictionary = await hit(q.tx, q.tz, h, s[0], s[1], s[2]); n += 1; went += int(r.on)
			for k: String in ["tree", "off", "far", "jump", "end"]: w[k] = maxf(w[k], r[k])
			w.low = minf(w.low, r.low)
			if r.off > 30 or r.low < .3 or r.end > 12: print("hole ", h + 1, " club ", s[0], " turn ", s[2], " ", r)
		var p := Course.pin; await hit(p.x + 6, p.y + 5, h, Ball.PUTTER, .5, 0); n += 1
	print(n, " shots, followed ", went, " of ", 72, ": worst ", w)
	fail(w.low > .3, "stays above the ground"); fail(w.off < 30, "keeps the ball in the picture"); fail(w.end < 12, "ends beside the ball"); fail(went > 68, "follows full shots")
	g.chasing = false; var r: Dictionary = await hit(Course.holes[0].tx, Course.holes[0].tz, 0, 0, 1, 0); fail(not r.on, "stays with you when turned off")
	print("problems: ", bad); get_tree().quit()
