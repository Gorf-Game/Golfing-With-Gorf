extends Node
## The buggy's horn: when it sounds, from which buggy, and that friends hear every toot. godot --headless tests/horn.tscn, or in a window with "-- <folder>" for pictures of the words that name the key.
var g: Node3D
var bad := 0
func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what); bad += int(not ok)
func key(k: Key, down := true) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down
	Input.parse_input_event(e); Input.flush_buffered_events()
func t(n: int) -> void:
	for i in n:
		g.party._process(1.0 / 60); g.tick(1.0 / 60)
		for b: Buggy in g.find_children("*", "Buggy", true, false): if b.is_processing(): b._process(1.0 / 60)
func over(b: Buggy) -> bool: t(40); return not b.honking() and not b._horn.playing
func snap(name: String) -> void:
	var a := OS.get_cmdline_user_args()
	if not a: return
	RenderingServer.render_loop_enabled = true
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0] + "/" + name + ".png"); RenderingServer.render_loop_enabled = false
func sit() -> void:
	g.phase = "roam"; g.P = Vector3(g.buggy.x - 1.3, g.P.y, g.buggy.z); g._land(); g.ride(); t(2)
## What this player sends, as it arrives at another.
func sent() -> Dictionary: g.party._tell(); return JSON.parse_string(JSON.stringify(g.party.net.mine.p))
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.party.set_process(false)
	if OS.get_cmdline_user_args(): get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 720); g._scale(); g.quality = 0; g._options()
	g.scores.clear(); g.hole = 0; g.new_hole()
	await snap("title"); g._menu("keys"); await snap("keys"); g.hud.controls.close(); g._menu("how"); await snap("how"); g.hud.open_options("Controls"); await snap("cheat"); g.hud.options.close()
	g._menu("go"); t(60)
	var b: Buggy = g.buggy
	g.phase = "roam"; key(KEY_H); t(3); check(not b.honking(), "no horn on foot"); key(KEY_H, false)
	sit(); check(g.phase == "drive", "in the buggy"); await snap("drive")
	key(KEY_H); t(1); key(KEY_H, false); t(3); check(b.honking() and b._horn.playing, "a short press toots"); t(6); check(b._blow > 0, "for a moment at least"); check(over(b), "and it stops by itself")
	key(KEY_H); t(150); check(b.honking() and b._horn.volume_linear == 1 and absf(b._horn.pitch_scale - 1) < .01, "held, it goes on"); key(KEY_H, false); t(12); check(not b.honking(), "and ends soon after you let go")
	key(KEY_H); t(20); g.pause(true); check(over(b), "the menu silences it"); key(KEY_H, false); g.pause(false)
	key(KEY_H); t(20); g.buggy.halt(); g.ride(); check(g.phase == "roam" and over(b), "so does getting out"); key(KEY_H, false)
	check(b._horn.bus == &"Buggy", "the buggy slider sets its loudness")
	# with a friend
	var net := Net.new(); net.me = Net.PRE + "p" + "5".repeat(24); net.up = true; g.party.net = net; g.party.name_ = "George"; g.party.code = "KTRW"
	var id := Net.PRE + "p" + "1".repeat(24)
	net.known[id] = {pres = {"n": "Sam", "l": null}, seq = {}, links = [], seen = 0.0}
	for free: bool in [false, true]:
		g.party._put({e = 90 if free else 1, r = 5 if free else 0, st = "lobby", h = 0, c = Course.id, tp = true, mp = false, w = 7, tm = {}, rf = 0, f = Sides.FREE if free else 0, pl = [net.me, id]}); g.party._sync(); g.party.play(); t(150) # until you stand at the tee
		if free: check(g.party.fleet.on, "free play, with shared buggies")
		g.phase = "roam"; var c0: Buggy = g.party.fleet.carts[2] if free else g.buggy
		if free: g.P = Vector3(c0.x, g.P.y, c0.z); t(2)
		sit(); check(g.phase == "drive", "you sit in a buggy")
		var mine: Buggy = g.cart()
		var was: int = sent().f; check(was % 2 == 0, "the news says no horn")
		key(KEY_H); t(2); check(int(sent().f) == was + 1, "and says so when it sounds"); key(KEY_H, false); t(2); check(int(sent().f) == was + 2, "and when it is over"); over(mine)
		# Sam drives one of their own, then rides with you
		var news := sent(); news.f = 4.0; news.q = ""; news.w = 2.0; news.v[Other.CX] = mine.x + 30; news.v[Other.CZ] = mine.z
		var tell := func(f: float, h := 3.0) -> void: news = news.duplicate(true); news.f = f; news.h = h; net.known[id].pres.p = news; t(1)
		for i in 20: tell.call(4.0)
		var o: Other = g.party.players[id]; var his: Buggy = g.party.fleet.carts[1] if free else o.buggy
		check(o.honks == 4 and not his.honking() and not mine.honking(), "what Sam did before you came is not heard")
		tell.call(6.0); check(his.honking() and not mine.honking(), "a toot between two pieces of news is heard, from Sam's buggy"); check(over(his), "and ends")
		for i in 30: tell.call(7.0); t(3)
		check(his.honking() and his._blow > 0, "held, it goes on without a gap"); check(over(his), "and does not stick if Sam drops out")
		tell.call(8.0, 2.0); check(not his.honking(), "nobody sounds it on foot")
		news.q = net.me; news.w = 0.0; for i in 20: tell.call(8.0)
		check(g.phase == "drive", "you are still at the wheel"); tell.call(9.0); check(mine.honking() and not his.honking(), "riding with you, Sam sounds yours"); over(mine)
		for x: Variant in [null, "x", NAN, -3.0, 1e30, [1]]: news.f = x; var q := Other.check(news); check(q.f is int and q.f >= 0 and q.f <= 1_000_000, "nonsense does no harm: " + str(x))
		news.erase("f"); check(Other.check(news).f == 0, "nor an older build that says nothing")
	# keys saved before there was a horn
	var c := ConfigFile.new(); c.set_value("keys", "call", KEY_H); c.set_value("keys", "since", 32); Keys.from(c)
	check(Keys.now.call == KEY_H and Keys.now.horn == 0, "whoever uses H for something else keeps it"); Keys.from(ConfigFile.new()); check(Keys.now.horn == KEY_H and Keys.now.practice == KEY_T, "everybody else gets H")
	print("problems: ", bad); get_tree().quit(int(bad > 0))
