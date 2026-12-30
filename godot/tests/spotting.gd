extends Node
## Your ball and those of friends can be found through the rangefinder. godot --headless tests/spotting.tscn, or with "-- <folder>" in a window for pictures.
var g: Node3D
var n := Net.new()
var bad := 0
var to := ""
const ID := Net.PRE + "p" + "111111111111111111111111"
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: bad += 1
func t(count: int) -> void: for i in count: g.party._process(1.0 / 60); g.tick(1.0 / 60)
func snap(name: String) -> void:
	if not to: return
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [to, name])
func look_at(p: Vector3, aside := 0.0) -> void:
	for again in 3:
		var d: Vector3 = p - g.eye
		g.yaw = atan2(d.x, -d.z) + aside; g.tilt = atan2(d.y, Vector2(d.x, d.z).length()); t(40)

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args: to = args[0]
	g = load("res://main.tscn").instantiate(); add_child(g); g.introduced = true; g.set_process(false); g.party.set_process(false); Sfx.muted = true
	if to: get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 720); g._scale(); g.quality = 1; g._options()
	g.scores.clear(); g.hole = 0; g.new_hole(); g._menu("go"); g.set_wind(Vector2.ZERO); t(5)
	var h: Dictionary = Course.holes[0]
	var me := Vector2(h.tx, h.tz) + Vector2(h.dx, h.dz) * 98
	var mine := me + Vector2(h.dx, h.dz) * 90
	var theirs := mine + Vector2(-h.dz, h.dx) * 5
	g._timers.clear(); g.phase = "aim"; g.in_hand = false; g.strokes = 1; g.ball.moving = false; g.ball.x = mine.x; g.ball.z = mine.y; g.setup()
	g.roam(false); g.P = Vector3(me.x, Course.ground(me.x, me.y) + 1.66, me.y); t(20)
	# a friend whose ball lies beside yours, while they stand further on
	n.me = Net.PRE + "p" + "0".repeat(24); n.up = true; g.party.net = n; g.party.name_ = "George"; g.party.code = "KTRW"
	n.known[ID] = {pres = {"n": "Ann"}}
	g.party._put({e = 1, r = 0, st = "play", h = 0, c = Course.id, tp = true, mp = false, f = Sides.FREE, rf = Sides.FREE, tm = {}, w = 0, pl = [n.me, ID]})
	g.party.on = true
	var y := Course.ground(theirs.x, theirs.y); var s := theirs + Vector2(h.dx, h.dz) * 12
	var v := [s.x, 0, s.y, 0, 0, theirs.x, y + Ball.RADIUS, theirs.y, s.x + 3, y, s.y, 0, 0, 0, 0, 1, 0, 0, theirs.x, theirs.y]
	n.known[ID].pres.p = {"r": float(g.party._round), "h": 2.0, "b": 0.0, "c": 6.0, "s": 1.0, "d": 0.0, "hl": 0.0, "t": 0.0, "q": "", "k": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0], "o": [], "v": v.map(func(a: Variant) -> float: return float(a))}
	var spot: Vector3 = Vector3(mine.x, Course.ground(mine.x, mine.y) + Ball.RADIUS, mine.y)
	look_at(spot)
	var o: Other = g.party.players[ID]
	fail(g.hud.goal.is_finite() and o._mark.visible, "both are marked in the plain view"); await snap("plain")
	var wide: float = o._mark.pixel_size / tan(deg_to_rad(g.cam.fov / 2))
	g.scope(true); t(40); look_at(spot)
	var c: Control = g.hud.scope
	fail(c.visible and not g.hud.play.visible, "the rangefinder is up")
	fail(c.goal.distance_to(c.size / 2) < 12 and c.goal_text.begins_with("Ball"), "your ball is marked in the middle: %s at %s" % [c.goal_text, c.goal])
	fail(absf(float(c.distance) - g.eye.distance_to(spot) * Course.YD) < 3, "and reads the same with the aiming mark on it: %s" % c.distance)
	fail(o._mark.visible, "so is your friend's"); fail(not o._tag.visible, "without a name in the way")
	fail(absf(o._mark.pixel_size / tan(deg_to_rad(g.cam.fov / 2)) / wide - 1) < .1, "its dot is as large as in the plain view")
	await snap("glass")
	look_at(spot, .5); fail(c.goal.x < 0 or c.goal.distance_to(c.size / 2) > c.size.y * .46, "looking to its right, it is outside the glass"); await snap("rim")
	look_at(spot, PI); fail(c.goal.is_finite(), "with your back to it an arrow still points there")
	g.scope(false); t(40); fail(is_equal_approx(o._mark.pixel_size, Other.DOT) and g.hud.play.visible, "and all is as before when you put it away")
	g.P = Vector3(mine.x + 1, spot.y + 1.2, mine.y); t(5); g.scope(true); t(40); fail(not c.goal.is_finite(), "beside your ball there is no marker")
	g.scope(false); t(30); g.line_up(); t(60); g.scope(true); t(40); fail(g.phase == "aim" and c.visible and not c.goal.is_finite(), "nor over it")
	print("problems %d" % bad); get_tree().quit(bad)
