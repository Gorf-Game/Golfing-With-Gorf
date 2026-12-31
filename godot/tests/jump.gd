extends Node
## Jumps out of moving buggies and into them, alone and in free play with a friend. godot --headless tests/jump.tscn
var g: Node3D
var n: Net
var id := ""
var bad := 0
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: bad += 1
func t(secs := .1) -> void:
	for i in maxi(1, int(secs * 60)): g.party._process(1.0 / 60); g.tick(1.0 / 60)
func key(k: Key, down := true) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down
	Input.parse_input_event(e); Input.flush_buffered_events()
func tap(k: Key) -> void: key(k); key(k, false)
func stand(x: float, z: float) -> void: g.phase = "roam"; g.P = Vector3(x, Course.tread(x, z) + 1.66, z); g.vel = Vector2.ZERO; g._land()
func put(b: Buggy, x: float, z: float, yaw: float) -> void: b.x = x; b.z = z; b.yaw = yaw; b.halt(); b.snap = true; b.pose(0, false)
func feet() -> Vector2: return Vector2(g.P.x, g.P.z)
## Behind the wheel at this speed.
func at_speed(b: Buggy, v: float) -> void:
	put(b, 5, -110, .3); stand(3.6, -110); g.buggy = b; tap(KEY_E); t(.1); b.v = v; t(.05)
func friend(how: int, w: int, at: Vector2, yaw: float, q := "") -> void:
	var y := Course.ground(at.x, at.y)
	var v := [at.x, 0, at.y, yaw, -.05, 0, -50, 0, at.x, y, at.y, yaw, 0, 0, 0, 0, yaw, 0, at.x, at.y]
	n.known[id].pres.p = {"r": float(g.party._round), "h": float(how), "b": 0.0, "c": 6.0, "s": 0.0, "d": 0.0, "hl": 0.0, "t": 1.0, "q": q, "w": float(w), "k": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0], "o": [], "v": v.map(func(a: Variant) -> float: return float(a))}
func claim(k: int, by: String, at: Vector2, wheel: int) -> void:
	var a: Array = g.party.fleet.say.duplicate(true); a[k] = [float(a[k][0] + 1), by, at.x, at.y, .3, float(wheel)]; n.known[id].pres.c = {"r": float(g.party._round), "a": a}
var at := Vector2(5, -110)
## Sam's buggy goes on at this speed, with Sam at the wheel (3) or on foot (2).
func sam(secs: float, v: float, how: int, w: int) -> void:
	for i in int(secs * 60):
		at += Vector2(sin(.3), -cos(.3)) * v / 60
		if i % 4 == 0: friend(how, w, at, .3)
		t(1.0 / 60)

func alone() -> void:
	var b: Buggy = g.buggy
	at_speed(b, 14); fail(g.phase == "drive" and b.v > 13, "at the wheel, at speed")
	var from := Vector2(b.x, b.z); tap(KEY_E)
	fail(g.phase == "roam" and g.airborne and g.vel.length() > 12 and b.loose, "E jumps out at once, with the speed of the buggy")
	t(.3); fail(b.v > 9 and b.gap(g.P.x, g.P.z) > .9, "it rolls on beside you, not through you"); t(1); fail(not g.airborne and g.vel.length() < 1, "you land and come to a stop")
	t(4); var far := from.distance_to(Vector2(b.x, b.z)); fail(not b.loose and b.v == 0 and far > 10 and far < 26, "it stops by itself, after %.1f m" % far)
	at_speed(b, 14); tap(KEY_E); t(.2); var v := b.v; tap(KEY_E); fail(g.phase == "drive" and not b.loose and b.v == v and v > 9, "back in while it rolls, and it keeps its speed")
	key(KEY_W); t(1); key(KEY_W, false); fail(b.v > 12, "and drives on")
	b.v = .8; tap(KEY_E); fail(g.phase == "roam" and not b.loose and b.v == 0 and not g.airborne, "slowly you just step out")
	b.v = 0; at_speed(b, -4); tap(KEY_E); fail(b.loose and g.vel.dot(Vector2(sin(.3), -cos(.3))) < -3, "backwards too"); t(3); fail(not b.loose, "and it stops")
	# pressed a moment too early, as it comes past
	at_speed(b, 14); tap(KEY_E); stand(b.x + sin(.3) * 7.5, b.z - cos(.3) * 7.5); t(1.0 / 60); fail(not g._wheel_here, "still too far away"); tap(KEY_E); t(.3); fail(g.phase == "drive" and b.v > 8, "a press just before it is there counts")
	# at a green
	var h: Dictionary = Course.holes[0]; put(b, h.gx - h.ex * 30, h.gz - h.ez * 30, atan2(h.ex, -h.ez)); stand(b.x - 1, b.z); tap(KEY_E); b.v = 14; t(.1); tap(KEY_E); t(6)
	fail(not b.loose and Course.d_green(b.x, b.z) > 0, "it does not roll onto a green")
	at_speed(b, 14); tap(KEY_E); t(.1); stand(b.x + 40, b.z); g.call_buggy(); fail(not b.loose and b.v == 0 and b.gap(g.P.x, g.P.z) < 20, "called over, it stands still")
	for q: Array in [[0.0, 0.0], [0.3, 6.5]]: # boosting and in a drift
		at_speed(b, 15 + q[1]); b.boost = 1; b.drift = 1; b.charge = 2; tap(KEY_E); t(.1); fail(b.boost == 0 and b.drift == 0, "no boost without a driver"); t(5); fail(not b.loose, "and it stops")

func shared() -> void:
	n = Net.new(); n.me = Net.PRE + "p" + "5".repeat(24); n.up = true; g.party.net = n; g.party.name_ = "Me"; g.party.code = "KTRW"
	id = Net.PRE + "p" + "7".repeat(24); n.known[id] = {pres = {"n": "Sam"}, seq = {}, links = [], seen = 0.0}
	g.party._put({e = 1, r = 0, st = "lobby", h = 0, c = 0, tp = true, mp = false, f = Sides.FREE, w = 7, pl = [n.me]}); g.party._sync(); g.party.play(); t(2)
	var f: Fleet = g.party.fleet; var c := f.carts[1]; fail(f.on, "free play")
	for i in 4: put(f.carts[i], 60 + i * 5, -60, 0)
	friend(2, 0, Vector2(100, -60), 0); t(.2)
	# you jump out
	put(c, 5, -110, .3); stand(3.6, -110); t(.1); tap(KEY_E); t(.2); c.v = 14; t(.1); var count: int = f.say[1][0]; tap(KEY_E); t(.3)
	fail(f.rolling(1) and f.driver(1) == "" and f.mine == 1 and f.say[1][0] == count, "your shared one rolls with nobody at the wheel")
	fail(n.mine.p.h == 2 and n.mine.p.w == 2 and absf(n.mine.p.v[Other.CX] - c.x) < 1.5 and absf(n.mine.p.v[Other.CZ] - c.z) < 1.5, "and your news says where it is")
	t(5); fail(not c.loose and f.mine == -1 and f.say[1][5] == 0 and f.say[1][0] == count + 1 and absf(f.say[1][3] - c.z) < .01, "until it has stopped, and then it is left there")
	# Sam jumps into yours
	put(c, 5, -110, .3); stand(3.6, -110); t(.1); tap(KEY_E); t(.2); c.v = 14; t(.1); tap(KEY_E); t(.3); at = Vector2(c.x, c.z); claim(1, id, at, 1); sam(.5, 10, 3, 2)
	fail(f.mine == -1 and not c.loose and f.driver(1) == id and g.phase == "roam" and c.gap(at.x, at.y) < 3, "a friend takes the wheel while it rolls, and you stay on foot")
	# you ride along, Sam jumps out
	stand(at.x + 1.4, at.y); g.vel = Vector2(sin(.3), -cos(.3)) * 10; tap(KEY_E); sam(.6, 10, 3, 2); fail(g.aboard == id and g._cart_v > 8, "you jump in beside them at speed")
	sam(.2, 9, 2, 2); fail(g.aboard == "" and g.phase == "drive" and f.mine == 1 and c.v > 5, "Sam jumps out: the wheel is yours, still rolling at %.1f" % c.v)
	tap(KEY_E); t(5)
	# Sam's rolls past and you catch it
	at = Vector2(5, -110); claim(1, id, at, 1); sam(.6, 10, 3, 2); sam(.2, 9, 2, 2); fail(f.rolling(1) and c.gap(at.x, at.y) < 3, "Sam's rolls on by itself, and you see it"); stand(c.x + 1.4, c.z); sam(.05, 9, 2, 2)
	fail(g._wheel_here, "you can take it"); tap(KEY_E); sam(.2, 8, 2, 0); fail(g.phase == "drive" and f.mine == 1 and c.v > 5, "and it goes on at %.1f with you" % c.v)
	# out of one and into another
	c.v = 14; t(.05); tap(KEY_E); t(.1); var d := f.carts[2]; stand(d.x - 1.4, d.z); t(.1); fail(g._wheel_here, "another is in reach"); tap(KEY_E); t(.2); fail(f.mine == 2 and g.buggy == d and not c.loose and f.say[1][5] == 0, "you take that, and the first stays")
	d.v = 14; tap(KEY_E); t(.1); g.party.fleet.follow(Vector3(0, 0, 0), 0); fail(not d.loose and f.mine == -1, "going to your ball leaves it")
	# whoever sits down wins over whoever leaves it
	fail(Fleet.newer([3, "b", 0, 0, 0, 1], [3, "a", 0, 0, 0, 0]) and not Fleet.newer([3, "a", 0, 0, 0, 0], [3, "b", 0, 0, 0, 1]), "sitting down counts before leaving")

func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.party.set_process(false); g.scores.clear(); g.introduced = true; g.hole = 0; g.new_hole(); Sfx.muted = true; g._menu("go"); t(2)
	alone(); shared(); print("problems: ", bad); get_tree().quit()
