extends Node
## Where the others see you: beside your ball from the first moment of a round, also on a course you have only just loaded, and never jumping
## ahead to where the ball you have hit came down. godot --headless tests/spots.tscn
var g: Node3D
var n: Net
var bad := 0
var most := 0.0 ## how far from the given spot the others have seen you
var at := Vector2.ZERO
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: bad += 1
func told() -> Vector2: return Vector2(n.mine.p.v[Other.X], n.mine.p.v[Other.Z])
func tee() -> Vector2: return Vector2(g.here().tx, g.here().tz)
func t(secs: float) -> void:
	for i in maxi(1, int(secs * 60)):
		g.tick(1.0 / 60); g.party._process(1.0 / 60); g.party._tell()
		most = maxf(most, told().distance_to(at))
func watch(from: Vector2) -> void: at = from; most = 0
## The ball flies far off and comes to rest, with the camera behind it.
func hit(far: float) -> void:
	g.phase = "aim"; t(.1); watch(told()); g.press(); t(.5); g._impact(); g.ball.moving = true; t(.1)
	var to := Vector2(g.ball.x, g.ball.z) + Vector2(sin(g.aim), -cos(g.aim)) * far
	g.ball.x = to.x; g.ball.z = to.y; g.ball.y = Course.ground(to.x, to.y) + Ball.RADIUS; g.ball.moving = false; g.chase.on = true; g.sw.held = false; g._rest()
func start(course: int, format: int, mine_first: bool) -> void:
	var pl := [n.me, n.known.keys()[0]]
	if not mine_first: pl.reverse()
	g.party._put({e = 1, r = g.party._round + 1, st = "play", h = 0, c = course, tp = true, mp = false, w = 7, f = format, rf = format, tm = {pl[0]: 0, pl[1]: 0}, pl = pl})
	g.party.host = true; watch(Vector2.ZERO); g.party._sync()
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	g = load("res://main.tscn").instantiate(); add_child(g); g.introduced = true; g.set_process(false); g.party.set_process(false); Sfx.muted = true; g.chasing = true
	t_quiet(5)
	n = Net.new(); n.me = Net.PRE + "p" + "5".repeat(24); n.up = true; g.party.net = n; g.party.name_ = "Me"
	n.known[Net.PRE + "p" + "3".repeat(24)] = {pres = {"n": "Ann"}}
	for format in [Sides.OWN, Sides.ALTERNATE]:
		for first in [true, false]:
			start(9, format, first)
			watch(tee()); t(.3); fail(most < 8, "%s, %s: on the tee from the start, at most %.1f m from it" % [Sides.NAMES[format], "first" if first else "second", most])
			watch(tee()); t(3); fail(most < 8 and g.phase == ("aim" if first and not g.party.missing() else "roam"), "and still once the round has begun, at most %.1f m (%s)" % [most, g.phase])
			g._build(0) # as if the next round were on a course not loaded yet
			g.ball.x = 0; g.ball.z = 0
	g._build(9); g.hole = 0; g.new_hole(); g.setup()
	start(Courses.ALL.find_custom(func(c: Dictionary) -> bool: return c.has("mats")), Sides.OWN, true); t(1)
	hit(150); t(4.5); fail(most < 3 and g.phase == "aim", "on the range you stay on your mat until the next ball, at most %.1f m away (%s)" % [most, g.phase])
	g.party.on = false; start(0, Sides.OWN, true); t(1); g.party._skipped = []
	hit(150); var was := at; t(.3); fail(most < 3, "on the course you stay where you hit it, at most %.1f m away" % most)
	watch(was); t(5); fail(most < 3 or most > 120, "until you go to your ball: %.1f m (%s)" % [most, g.phase])
	# a partner holes out on the last while you are on your way
	g.phase = "roam"; g.P = Vector3(was.x, 0, was.y) + Vector3(200, 2, 0); g.from = was; t(.1); g.scores.resize(18); g.scores.fill(4); g.strokes = 4; g.hole = 17; watch(told()); g._finish(); t(1)
	fail(g.phase == "done" and most < 5, "at the end of a round you stay where you are, at most %.1f m away" % most)
	print("problems %d" % bad); get_tree().quit(bad)
func t_quiet(k: int) -> void:
	for i in k: g.tick(1.0 / 60)
