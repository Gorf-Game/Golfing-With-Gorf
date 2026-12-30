extends Node
## Rides beside a made-up friend with the real controls, and takes one along. godot --headless tests/ride.tscn, or with "-- <folder>" in a window for pictures.
var g: Node3D
var n: Net
var id := ""
var too := ""
var bad := 0
var to := ""
var news := {}
func fail(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok: bad += 1
func key(k: Key, down := true) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down
	Input.parse_input_event(e); Input.flush_buffered_events()
func tap(k: Key) -> void: key(k); key(k, false)
func say(who: String, how: int, x: float, z: float, cx: float, cz: float, yaw: float, q := "") -> void:
	var v := [x, 0, z, yaw, -.05, 0, -50, 0, cx, Course.ground(cx, cz), cz, yaw, 0, 0, 0, 0, yaw, 0, x, z]
	n.known[who].pres.p = {"r": float(g.party._round), "h": float(how), "c": 6.0, "s": 1.0, "d": 0.0, "hl": 0.0, "t": 1.0, "q": q, "k": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0], "o": [], "v": v.map(func(a: Variant) -> float: return float(a))}
## speed: how fast the friend drives, along yaw.
var at := Vector2(5, -110)
var yaw := .3
func t(k: int, speed := 0.0, how := 3) -> void:
	for i in k:
		at += Vector2(sin(yaw), -cos(yaw)) * speed / 60
		if i % 4 == 0: say(id, how, at.x, at.y, at.x, at.y, yaw)
		g.party._process(1.0 / 60); g.tick(1.0 / 60)
func snap(name: String) -> void:
	if not to: return
	RenderingServer.render_loop_enabled = true
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [to, name]); RenderingServer.render_loop_enabled = false
func stand(p: Vector2) -> void: g.phase = "roam"; g.P = Vector3(p.x, Course.ground(p.x, p.y) + 1.66, p.y); g.vel = Vector2.ZERO; g._land()
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args(); if args: to = args[0]
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.party.set_process(false); g.scores.clear(); g.hole = 0; g.new_hole(); Sfx.muted = true
	if to: get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 720); g._scale(); g.quality = 1; g._options()
	n = Net.new(); n.me = Net.PRE + "p" + "5".repeat(24); n.up = true; g.party.net = n; g.party.name_ = "Me"; g.party.code = "KTRW"
	id = Net.PRE + "p" + "7".repeat(24); too = Net.PRE + "p" + "3".repeat(24)
	for q: Array in [[id, "Sam"], [too, "Priya"]]: n.known[q[0]] = {pres = {"n": q[1], "l": null}, seq = {}, links = [], seen = 0.0}
	g.party._put({e = 1, r = 0, st = "lobby", h = 0, c = 0, tp = true, mp = false, w = 7, pl = [n.me]}); g.party._sync(); g.party.play()
	stand(at + Vector2(3, 0)); g.buggy.x = 200.0; g.buggy.z = 200.0; t(90); g._land(); stand(at + Vector2(3, 0)); t(30)
	fail(g._lift == id and "Sam" in g.hud.gauge.text, "it offers a ride: " + g.hud.gauge.text)
	stand(at + Vector2(30, 0)); t(10); fail(g._lift == "", "not from far away"); stand(at + Vector2(3, 0)); t(5)
	tap(KEY_E); t(30); fail(g.aboard == id and g.phase == "drive", "E gets you in beside Sam")
	fail(n.mine.p.q == id and n.mine.p.h == 3, "and the others hear it")
	var off: float = g.yaw - yaw; var own: float = g.buggy.x; t(120, 9.0); yaw += .8; t(90, 9.0); var c: Buggy = g.cart()
	fail(c != g.buggy and Vector2(g.P.x - c.x, g.P.z - c.z).length() < .1 and g.cam.position.distance_to(c.transform * Vector3(.27, 1.5, .36)) < .3, "you go where Sam drives, on the right"); fail(absf(Buggy.turned(g.yaw - yaw - off)) < .05, "the view turns with the buggy")
	print(own, " ", g.buggy.x); fail(absf(g.buggy.x - own) < .1, "your own stays where it was"); await snap("passenger")
	g.yaw -= 1.3; g.tilt = -.2; t(60, 9.0); await snap("driver"); tap(KEY_E); t(2, 9.0); fail(g.phase == "roam" and g.vel.length() > 6, "E jumps out at speed, and you keep going")
	stand(at + Vector2(1.5, 0)); tap(KEY_E); t(20, 9.0); fail(g.aboard == id and g._cart_v > 6, "and in again while it moves")
	t(90); tap(KEY_E); t(10); fail(g.phase == "roam" and g.aboard == "" and Vector2(g.P.x - at.x, g.P.z - at.y).length() < 2.5, "E gets you out when it stands still")
	tap(KEY_E); t(20); fail(g.aboard == id, "in again"); at += Vector2(60, 20); t(20); fail(g.aboard == "" and Vector2(g.P.x - at.x, g.P.z - at.y).length() > 40, "when the buggy is called away you stay behind")
	stand(at + Vector2(3, 0)); t(30); tap(KEY_E); t(10); say(too, 3, at.x, at.y, at.x + 40, at.y, yaw, id); t(30)
	fail(g.aboard == "", "two at once: one gets out again"); t(5); fail(g._lift == "", "and a full buggy offers nothing")
	say(too, 2, at.x + 40, at.y, at.x + 40, at.y, yaw); t(20); tap(KEY_E); t(10); fail(g.aboard == id, "free again"); tap(KEY_F); t(90); fail(g.aboard == "" and g.phase != "drive", "F still takes you to the tee")
	# somebody beside you
	g.phase = "roam"; g.buggy.x = 5.0; g.buggy.z = -110.0; g.buggy.yaw = .3; g.buggy.halt(); stand(Vector2(5, -108)); at = Vector2(80, -60); t(30, 0, 2); tap(KEY_E); fail(g.phase == "drive" and g.aboard == "", "you take the wheel of your own")
	say(too, 3, 5, -110, 45, -110, .3, n.me); t(90, 0, 2); var o: Other = g.party.players[too]
	fail(o.rode and o.body.head.global_position.distance_to(g.buggy.transform * Vector3(.27, 1.5, .4)) < .35, "Priya sits beside you"); g.yaw = .3 + 1.0; g.tilt = -.12; t(20, 0, 2); await snap("beside")
	key(KEY_W); for i in 90: say(too, 3, 5, -110, 45, -110, .3, n.me); g.party._process(1.0 / 60); g.tick(1.0 / 60)
	key(KEY_W, false); fail(g.buggy.v > 5 and o.body.head.global_position.distance_to(g.buggy.transform * Vector3(.27, 1.5, .4)) < .5, "and comes along when you drive")
	print("problems: ", bad); get_tree().quit()
