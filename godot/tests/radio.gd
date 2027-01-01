extends Node
## The radio in the buggies: the sound that comes out of a stream, which buggy is heard, and that friends hear the same station. Run it with tests/radio.sh.
var g: Node3D
var bad := 0
var at := ""
var dir := ""
func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what); bad += int(not ok)
func key(k: Key, down := true) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down
	Input.parse_input_event(e); Input.flush_buffered_events()
func t(n: int) -> void: for i in n: g.party._process(1.0 / 60); g.tick(1.0 / 60)
## Real time goes by, as a stream needs.
func wait(secs: float, until := Callable()) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000)
	while Time.get_ticks_msec() < end:
		t(1); await get_tree().process_frame
		if until and until.call(): return true
	return not until
func snap(name: String) -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 3: return
	RenderingServer.render_loop_enabled = true
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[2] + "/" + name + ".png"); RenderingServer.render_loop_enabled = false
func sit() -> void:
	g.phase = "roam"; g.P = Vector3(g.buggy.x - 1.3, g.P.y, g.buggy.z); g._land(); g.ride(); t(2)
func listeners() -> int:
	var h := HTTPRequest.new(); add_child(h); h.request(at + "/count"); var r: Array = await h.request_completed; h.queue_free()
	return r[3].get_string_from_utf8().to_int()
func same(name: String) -> void:
	var tu := Tuner.new(at + "/fast/" + name)
	var got := PackedVector2Array(); var end := Time.get_ticks_msec() + 8000
	while got.size() < tu.rate * 10.5 or not tu.rate:
		got.append_array(tu.take()); await get_tree().process_frame
		if Time.get_ticks_msec() > end: break
	var s := AudioStreamMP3.new(); s.data = FileAccess.get_file_as_bytes(dir + "/" + name)
	var p := s.instantiate_playback(); p.start(0)
	var all := p.mix_audio(AudioServer.get_mix_rate() / tu.rate, got.size())
	var off := 0
	for i in got.size(): off += int(not got[i].is_equal_approx(all[i]))
	check(got.size() > tu.rate * 10 and off == 0, "%s comes out as in one go: %.1f s, %d samples differ" % [name, got.size() / float(maxi(tu.rate, 1)), off])
	tu.stop(); check(tu.gone(true), "and it lets go")
func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args(); at = a[0]; dir = a[1]
	for n: String in ["44100_128k.mp3", "48000_64k.mp3", "22050_32k.mp3", "44100_320k.mp3"]: await same(n)
	Radio.stations = [["Classic Country", "One", at + "/live/44100_128k.mp3"], ["Old-Time Country", "Two", at + "/moved/48000_64k.mp3"], ["Bluegrass Country", "Three", at + "/nothing/here"]]
	g = load("res://main.tscn").instantiate(); add_child(g); g.set_process(false); g.party.set_process(false); Sfx.muted = false; Sfx.set_level("Radio", 1); Sfx.set_level("Master", .2)
	if a.size() > 2: get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(1280, 720); g._scale(); g.quality = 1; g._options()
	g.scores.clear(); g.hole = 0; g.new_hole()
	if a.size() > 2: g._menu("keys"); await snap("keys"); g.hud.controls.close(); g.hud.open_options("Sound"); await snap("sound"); g.hud.open_options("Controls"); await snap("cheat"); g.hud.options.close()
	g._menu("go"); t(60)
	var r: Radio = g.radio; var b: Buggy = g.buggy
	g.phase = "roam"; key(KEY_V); t(2); check(r.playing == 0, "the key does nothing on foot")
	sit(); g.yaw = b.yaw; g.tilt = -.25; t(30); await snap("off"); check(g.phase == "drive" and r.playing == 0, "it starts switched off")
	key(KEY_V); t(1); check(r.playing == 1 and r.state() == "tuning", "one press, the first station")
	check(await wait(6, func() -> bool: return r.state() == "on") and r._out.playing, "it plays"); t(5); await snap("on")
	var peak := AudioServer.get_bus_index("Radio"); await wait(1)
	check(AudioServer.get_bus_peak_volume_left_db(peak, 0) > -30, "and can be heard: %.0f dB" % AudioServer.get_bus_peak_volume_left_db(peak, 0))
	var dry := [0]
	await wait(12, func() -> bool: dry[0] += int(r.state() != "on"); return false)
	check(dry[0] == 0 and r._tuner.ahead() > .5, "twelve seconds without a gap, %.1f s ahead" % r._tuner.ahead())
	key(KEY_V); t(1); check(r.playing == 2 and await wait(6, func() -> bool: return r.state() == "on"), "the second station, which has moved"); await wait(.3); check(await listeners() == 1, "only one is ever fetched")
	key(KEY_V); check(await wait(8, func() -> bool: return r.state() == "lost"), "a station that is not there is lost"); t(3); await snap("lost")
	key(KEY_V); t(1); check(r.playing == 0 and r.state() == "", "off after the last"); await wait(.3); check(await listeners() == 0, "and nothing is fetched")
	key(KEY_V); t(1); Sfx.muted = true; t(2); check(r.playing == 0, "nothing is fetched with the sound off"); Sfx.muted = false; t(2); check(r.playing == 1, "and it comes back with the sound")
	b.halt(); g.ride(); await wait(4, func() -> bool: return r.state() == "on"); check(g.phase == "roam" and r._gain > 0, "it goes on when you get out")
	g.P.x += 30; t(60); var far := r._out.position.distance_to(g.cam.position); check(r._gain == 1 and far > 20, "heard from the buggy, %.0f m off" % far)
	g.P.x += 30; t(60); check(r._gain == 0 and r.playing == 1, "not heard further away"); t(600); check(r.playing == 0, "and then let go of")
	# with a friend
	var net := Net.new(); net.me = Net.PRE + "p" + "5".repeat(24); net.up = true; g.party.net = net; g.party.name_ = "George"; g.party.code = "KTRW"
	var id := Net.PRE + "p" + "1".repeat(24)
	net.known[id] = {pres = {"n": "Sam", "l": null}, seq = {}, links = [], seen = 0.0}
	for free: bool in [false, true]:
		g.party._put({e = 90 if free else 1, r = 5 if free else 0, st = "lobby", h = 0, c = Course.id, tp = true, mp = false, w = 7, tm = {}, rf = 0, f = Sides.FREE if free else 0, pl = [net.me, id]}); g.party._sync(); g.party.play(); t(150)
		g.phase = "roam"; var c0: Buggy = g.party.fleet.carts[2] if free else g.buggy
		if free: g.P = Vector3(c0.x, g.P.y, c0.z); t(2)
		sit(); var mine: String = g._radio_key(g.cart()); check(mine == ("2" if free else net.me), "your buggy is " + mine)
		key(KEY_V); t(2); check(r.playing == 1 and JSON.parse_string(JSON.stringify(net.mine.j))[mine] == [1.0, 1.0], "the others are told")
		net.known[id].pres.j = {mine: [2.0, 2.0]}; t(1); check(r.station(mine) == 2 and r.playing == 2, "Sam, beside you, changes it")
		net.known[id].pres.j = {mine: [1.0, 1.0]}; t(1); check(r.station(mine) == 2, "older news does not")
		var news: Dictionary = JSON.parse_string(JSON.stringify(net.mine.p)); news.q = ""; news.w = 2.0; news.v[Other.CX] = g.buggy.x + 12; news.v[Other.CZ] = g.buggy.z; news.v[Other.X] = g.buggy.x + 12
		for i in 20: net.known[id].pres.p = news.duplicate(true); t(1)
		var his := "1" if free else id
		key(KEY_V); key(KEY_V); t(1); check(r.station(mine) == 0 and r.playing == 0, "switched off")
		net.known[id].pres.j = {his: [1.0, 2.0]}; t(2); check(r.playing == 2 and r._out.position.distance_to(g._radios()[his].position) < 2, "then you hear Sam's from there")
		check(g._radios()[his]._face.text == "Old-Time Country", "and it is on its display")
	check(Radio.check({"1": [1, 99], "9": [1, 1], "x": 3, "2": [NAN, 1], "3": ["a", 1], id: [-4, -1]}) == {"1": [1, 3], id: [0, 0]} and Radio.check("no") == {}, "nonsense does no harm")
	g.party.net = null; t(1); check(r.set_to.is_empty(), "a new group starts with all of them off"); net.free()
	var c := ConfigFile.new(); c.set_value("keys", "call", KEY_V); c.set_value("keys", "since", 32); Keys.from(c); check(Keys.now.call == KEY_V and Keys.now.radio == 0, "whoever uses V for something else keeps it"); Keys.reset()
	var t0 := Time.get_ticks_msec(); g.radio._tune(1); g.queue_free(); await get_tree().process_frame; await get_tree().process_frame; check(Time.get_ticks_msec() - t0 < 600, "leaving the game does not hang: %d ms" % (Time.get_ticks_msec() - t0))
	print("problems: ", bad); get_tree().quit(int(bad > 0))
